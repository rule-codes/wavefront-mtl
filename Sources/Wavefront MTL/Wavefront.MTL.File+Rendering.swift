extension Wavefront.MTL.File: CustomStringConvertible {
    public var description: String {
        var text = ""
        text.reserveCapacity(
            min(
                max(
                    0,
                    materials.reduce(comments.reduce(0) { $0 &+ $1.utf8.count &+ 2 }) { total, material in
                        material.statements.reduce(total &+ material.name.utf8.count &+ 8) { $0 &+ $1.capacity &+ 1 }
                    }
                ),
                1 << 29
            )
        )
        for comment in comments { Wavefront.MTL.Statement.comment(comment).append(line: "\n", to: &text) }
        for material in materials {
            text += "newmtl "
            text += material.name
            text += "\n"
            for statement in material.statements { statement.append(line: "\n", to: &text) }
        }
        return text
    }
}

extension Wavefront.MTL.Statement: CustomStringConvertible {
    public var description: String {
        var text = ""
        append(line: "", to: &text)
        return text
    }

    var capacity: Int {
        switch self {
        case .map(let map): map.options.reduce(map.name.utf8.count + 16) { $1.values.reduce($0 &+ 9) { $0 &+ $1.utf8.count &+ 1 } }
        case .comment(let text), .other(let text): text.utf8.count + 1

        case .ambient(.spectral(let file, _)), .diffuse(.spectral(let file, _)), .specular(.spectral(let file, _)),
            .emission(.spectral(let file, _)), .transmission(.spectral(let file, _)):
            file.utf8.count + 37

        case .ambient, .diffuse, .specular, .emission, .transmission: 81
        default: 34
        }
    }

    func append(line end: String, to text: inout String) {
        switch self {
        case .ambient(let color): color.append("Ka ", to: &text)
        case .diffuse(let color): color.append("Kd ", to: &text)
        case .specular(let color): color.append("Ks ", to: &text)
        case .emission(let color): color.append("Ke ", to: &text)
        case .transmission(let color): color.append("Tf ", to: &text)
        case .illumination(let model): Self.append("illum ", String(model), to: &text)
        case .dissolve(let factor): Self.append("d ", factor, to: &text)
        case .halo(let factor): Self.append("d -halo ", factor, to: &text)
        case .shine(let exponent): Self.append("Ns ", exponent, to: &text)
        case .sharpness(let value): Self.append("sharpness ", value, to: &text)
        case .refraction(let index): Self.append("Ni ", index, to: &text)
        case .map(let map): map.append(to: &text)
        case .comment(let comment): Self.append("#", comment, to: &text)
        case .other(let other): text += other
        }
        text += end
    }

    static func append(_ keyword: String, _ value: some TextOutputStreamable, to text: inout String) {
        text += keyword
        value.write(to: &text)
    }
}

extension Wavefront.MTL.Color: CustomStringConvertible {
    public var description: String {
        var text = ""
        append("", to: &text)
        return text
    }

    func append(_ keyword: String, to text: inout String) {
        text += keyword
        switch self {
        case .rgb(let red, let green, let blue): append("", red, green, blue, to: &text)
        case .xyz(let x, let y, let z): append("xyz ", x, y, z, to: &text)

        case .spectral(let file, let factor):
            Wavefront.MTL.Statement.append("spectral ", file, to: &text)
            Wavefront.MTL.Statement.append(" ", factor, to: &text)
        }
    }

    private func append(_ keyword: String, _ first: Double, _ second: Double, _ third: Double, to text: inout String) {
        Wavefront.MTL.Statement.append(keyword, first, to: &text)
        Wavefront.MTL.Statement.append(" ", second, to: &text)
        Wavefront.MTL.Statement.append(" ", third, to: &text)
    }
}

extension Wavefront.MTL.Map: CustomStringConvertible {
    public var description: String {
        var text = ""
        append(to: &text)
        return text
    }

    func append(to text: inout String) {
        text += channel.rawValue
        for option in options {
            Wavefront.MTL.Statement.append(" ", option.name.rawValue, to: &text)
            for value in option.values { Wavefront.MTL.Statement.append(" ", value, to: &text) }
        }
        Wavefront.MTL.Statement.append(" ", name, to: &text)
    }
}
