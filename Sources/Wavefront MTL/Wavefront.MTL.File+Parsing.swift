extension Wavefront.MTL.File {

    public init(
        parsing text: some StringProtocol,
        skipping isSkipped: (Self.Error) -> Bool = { _ in false }
    ) throws(Error) {
        var comments: [String] = []
        var materials: [Wavefront.MTL.Material] = []
        var material: Wavefront.MTL.Material?
        var rest: Substring? = Substring(String(text))
        var number = 0
        while let unread = rest {
            number += 1
            let line: Substring
            if let end = unread.firstIndex(where: \.isLineEnd) {
                line = unread[..<end]
                rest = unread[unread.index(after: end)...]
            } else {
                line = unread
                rest = nil
            }
            let (written, comment) = line.partedAtComment
            do throws(Error.Reason) {
                switch try Line(written) {
                case .blank: break

                case .material(let name):
                    if let material { materials.append(material) }
                    material = Wavefront.MTL.Material(name: String(name))

                case .statement(let statement):
                    if material != nil {
                        material?.statements.append(statement)
                    } else if case .comment(let comment) = statement {
                        comments.append(comment)
                    } else {
                        throw .outsideMaterial
                    }
                }
            } catch {
                let error = Error(line: number, reason: error)
                guard isSkipped(error) else { throw error }
            }
            guard let comment else { continue }
            if material != nil {
                material?.statements.append(.comment(String(comment)))
            } else {
                comments.append(String(comment))
            }
        }
        if let material { materials.append(material) }
        self.init(validated: comments, materials: materials)
    }
}

extension Wavefront.MTL.File.Line {
    init(_ line: Substring) throws(Wavefront.MTL.File.Error.Reason) {
        let text = line.trimmed
        guard !text.isEmpty else {
            self = .blank
            return
        }
        let (keyword, rest) = text.firstWord
        if keyword == "newmtl" {
            guard !rest.isEmpty else { throw .argumentCount(0) }
            self = .material(rest)
        } else if text.first == "#" {
            self = .statement(.comment(String(line.drop(while: \.isBlank).dropFirst())))
        } else {
            self = .statement(try Wavefront.MTL.Statement(keyword, rest, of: text))
        }
    }
}

extension Character {
    var isLineEnd: Bool { self == "\n" || self == "\r\n" || self == "\r" }
    fileprivate var isBlank: Bool { self == " " || self == "\t" }
}

extension Substring {
    var partedAtComment: (written: Substring, comment: Substring?) {
        let text = drop(while: \.isBlank)
        guard let first = text.first, first != "#" else { return (text, nil) }
        var isWordStart = false
        for index in text.indices {
            if isWordStart, text[index] == "#" { return (text[..<index], text[index...].dropFirst()) }
            isWordStart = text[index].isBlank
        }
        return (text, nil)
    }

    fileprivate var trimmed: Substring {
        var rest = drop(while: \.isBlank)
        while rest.last?.isBlank == true { rest = rest.dropLast() }
        return rest
    }

    fileprivate var firstWord: (word: Substring, rest: Substring) {
        guard let end = firstIndex(where: \.isBlank) else { return (self, Substring()) }
        return (self[..<end], self[end...].drop(while: \.isBlank))
    }

    fileprivate var words: [Substring] { split(whereSeparator: \.isBlank) }
}

extension Wavefront.MTL.Statement {
    fileprivate init(
        _ keyword: Substring,
        _ rest: Substring,
        of text: Substring
    ) throws(Wavefront.MTL.File.Error.Reason) {
        switch keyword {
        case "Ka": self = .ambient(try Wavefront.MTL.Color(rest))
        case "Kd": self = .diffuse(try Wavefront.MTL.Color(rest))
        case "Ks": self = .specular(try Wavefront.MTL.Color(rest))
        case "Ke": self = .emission(try Wavefront.MTL.Color(rest))
        case "Tf": self = .transmission(try Wavefront.MTL.Color(rest))

        case "illum":
            guard let model = UInt(rest) else { throw rest.isEmpty ? .argumentCount(0) : .number(String(rest)) }
            self = .illumination(model)

        case "d":
            let (option, factor) = rest.firstWord
            self = option == "-halo" ? .halo(try Self.number(factor)) : .dissolve(try Self.number(rest))

        case "Ns": self = .shine(try Self.number(rest))
        case "sharpness": self = .sharpness(try Self.number(rest))
        case "Ni": self = .refraction(try Self.number(rest))
        case "map_bump", "map_Bump": self = .map(try Wavefront.MTL.Map(.bump, parsing: rest))

        default:
            self =
                if let channel = Wavefront.MTL.Map.Channel(rawValue: String(keyword)) {
                    .map(try Wavefront.MTL.Map(channel, parsing: rest))
                } else {
                    .other(String(text))
                }
        }
    }

    private static func number(_ text: Substring) throws(Wavefront.MTL.File.Error.Reason) -> Double {
        let words = text.words
        guard words.count == 1 else { throw .argumentCount(words.count) }
        return try Double(finite: words[0])
    }
}

extension Double {
    fileprivate init(finite word: Substring) throws(Wavefront.MTL.File.Error.Reason) {
        guard let number = Double(word), number.isFinite else { throw .number(String(word)) }
        self = number
    }
}

extension Wavefront.MTL.Color {
    fileprivate init(_ text: Substring) throws(Wavefront.MTL.File.Error.Reason) {
        let words = text.words
        switch words.first {
        case "spectral":
            let arguments = words.dropFirst()
            guard let file = arguments.first, arguments.count <= 2 else { throw .argumentCount(words.count) }
            let factor = if let factor = arguments.dropFirst().first { try Double(finite: factor) } else { 1.0 }
            self = .spectral(file: String(file), factor: factor)

        case "xyz":
            let (x, y, z) = try Self.components(words.dropFirst())
            self = .xyz(x: x, y: y, z: z)

        default:
            let (red, green, blue) = try Self.components(words[...])
            self = .rgb(red: red, green: green, blue: blue)
        }
    }

    private static func components(
        _ words: ArraySlice<Substring>
    ) throws(Wavefront.MTL.File.Error.Reason) -> (Double, Double, Double) {
        guard let first = words.first, words.count == 1 || words.count == 3 else { throw .argumentCount(words.count) }
        let value = try Double(finite: first)
        let others = words.dropFirst()
        guard let second = others.first, let third = others.last else { return (value, value, value) }
        return (value, try Double(finite: second), try Double(finite: third))
    }
}

extension Wavefront.MTL.Map {
    fileprivate init(_ channel: Channel, parsing text: Substring) throws(Wavefront.MTL.File.Error.Reason) {
        var rest = text
        var options: [Option] = []
        while rest.first == "-" {
            let (word, values) = rest.firstWord
            guard let name = Option.Name(rawValue: String(word)) else { throw .option(String(word)) }
            rest = values
            var option = Option(name, [])
            while option.values.count < name.arguments.upperBound {
                let (value, next) = rest.firstWord
                let isOptional = option.values.count >= name.arguments.lowerBound
                if value.isEmpty || isOptional && Double(value) == nil { break }
                option.values.append(String(value))
                rest = next
            }
            guard name.arguments.contains(option.values.count) else { throw .option(String(word)) }
            options.append(option)
        }
        guard !rest.isEmpty else { throw .argumentCount(0) }
        self.init(channel, options: options, name: String(rest))
    }
}
