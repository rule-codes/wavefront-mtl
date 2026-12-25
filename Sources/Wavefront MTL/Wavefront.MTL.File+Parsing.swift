extension Wavefront.MTL.File {

    public init(
        parsing text: some StringProtocol,
        skipping isSkipped: (Self.Error) -> Bool = { _ in false }
    ) throws(Error) {
        var comments: [String] = []
        var materials: [Wavefront.MTL.Material] = []
        var rest: Substring? = Substring(String(text))
        var number = 0
        while let unread = rest {
            number += 1
            let end = unread.firstIndex(where: \.isLineEnd)
            rest = end.map { unread[unread.index(after: $0)...] }
            let line = unread[..<(end ?? unread.endIndex)]
            let mark = line.trailingComment ?? line.endIndex
            do throws(Error.Reason) {
                switch try Line(line[..<mark]) {
                case .blank: break
                case .material(let name): materials.append(Wavefront.MTL.Material(name: String(name)))

                case .statement(let statement):
                    if let last = materials.indices.last {
                        materials[last].statements.append(statement)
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
            guard mark < line.endIndex else { continue }
            let comment = String(line[mark...].dropFirst())
            if let last = materials.indices.last {
                materials[last].statements.append(.comment(comment))
            } else {
                comments.append(comment)
            }
        }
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
    var trailingComment: Index? {
        let start = drop(while: \.isBlank).startIndex
        guard start < endIndex, self[start] != "#" else { return nil }
        var isWordStart = false
        for index in self[start...].indices {
            if isWordStart, self[index] == "#" { return index }
            isWordStart = self[index].isBlank
        }
        return nil
    }

    fileprivate var trimmed: Substring {
        var rest = drop(while: \.isBlank)
        while rest.last?.isBlank == true { rest.removeLast() }
        return rest
    }

    fileprivate var firstWord: (word: Substring, rest: Substring) {
        let word = prefix { !$0.isBlank }
        return (word, self[word.endIndex...].drop(while: \.isBlank))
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
            guard 2...3 ~= words.count else { throw .argumentCount(words.count) }
            self = .spectral(file: String(words[1]), factor: words.count == 3 ? try Double(finite: words[2]) : 1)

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
        guard words.count == 3 else { return (value, value, value) }
        return (value, try Double(finite: words[words.startIndex + 1]), try Double(finite: words[words.startIndex + 2]))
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
