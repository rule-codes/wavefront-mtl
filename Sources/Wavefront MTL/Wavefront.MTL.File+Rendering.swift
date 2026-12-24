extension Wavefront.MTL.File: CustomStringConvertible {
    public var description: String { lines.reduce(into: "") { $0 += $1 + "\n" } }

    var lines: [String] {
        comments.map { "#\($0)" }
            + materials.flatMap { [$0.heading] + $0.statements.map(\.description) }
    }
}

extension Wavefront.MTL.Material {
    var heading: String { "newmtl \(name)" }
}

extension Wavefront.MTL.Statement: CustomStringConvertible {
    public var description: String {
        switch self {
        case .ambient(let color): "Ka \(color)"
        case .diffuse(let color): "Kd \(color)"
        case .specular(let color): "Ks \(color)"
        case .emission(let color): "Ke \(color)"
        case .transmission(let color): "Tf \(color)"
        case .illumination(let model): "illum \(model)"
        case .dissolve(let factor): "d \(factor)"
        case .halo(let factor): "d -halo \(factor)"
        case .shine(let exponent): "Ns \(exponent)"
        case .sharpness(let value): "sharpness \(value)"
        case .refraction(let index): "Ni \(index)"
        case .map(let map): map.description
        case .comment(let text): "#\(text)"
        case .other(let text): text
        }
    }
}

extension Wavefront.MTL.Color: CustomStringConvertible {
    public var description: String {
        switch self {
        case .rgb(let red, let green, let blue): "\(red) \(green) \(blue)"
        case .xyz(let x, let y, let z): "xyz \(x) \(y) \(z)"
        case .spectral(let file, let factor): "spectral \(file) \(factor)"
        }
    }
}

extension Wavefront.MTL.Map: CustomStringConvertible {
    public var description: String {
        options.reduce(into: channel.rawValue) { text, option in
            text += " \(option.name.rawValue)"
            for value in option.values { text += " \(value)" }
        } + " \(name)"
    }
}
