extension Wavefront.MTL {
    @frozen public struct Material: Hashable, Sendable {
        public var name: String
        public var statements: [Statement]

        public init(name: String, statements: [Statement] = []) {
            self.name = name
            self.statements = statements
        }
    }
}

extension Wavefront.MTL.Material {
    public var ambient: Wavefront.MTL.Color? { last { if case .ambient(let color) = $0 { color } else { nil } } }
    public var diffuse: Wavefront.MTL.Color? { last { if case .diffuse(let color) = $0 { color } else { nil } } }
    public var specular: Wavefront.MTL.Color? { last { if case .specular(let color) = $0 { color } else { nil } } }
    public var emission: Wavefront.MTL.Color? { last { if case .emission(let color) = $0 { color } else { nil } } }
    public var transmission: Wavefront.MTL.Color? {
        last { if case .transmission(let color) = $0 { color } else { nil } }
    }

    public var illumination: UInt? { last { if case .illumination(let model) = $0 { model } else { nil } } }
    public var dissolve: Double? { last { if case .dissolve(let factor) = $0 { factor } else { nil } } }
    public var halo: Double? { last { if case .halo(let factor) = $0 { factor } else { nil } } }
    public var shine: Double? { last { if case .shine(let exponent) = $0 { exponent } else { nil } } }
    public var sharpness: Double? { last { if case .sharpness(let value) = $0 { value } else { nil } } }
    public var refraction: Double? { last { if case .refraction(let index) = $0 { index } else { nil } } }

    public func map(_ channel: Wavefront.MTL.Map.Channel) -> Wavefront.MTL.Map? {
        last { if case .map(let map) = $0, map.channel == channel { map } else { nil } }
    }

    private func last<Value>(_ value: (Wavefront.MTL.Statement) -> Value?) -> Value? {
        for statement in statements.reversed() {
            if let value = value(statement) { return value }
        }
        return nil
    }
}
