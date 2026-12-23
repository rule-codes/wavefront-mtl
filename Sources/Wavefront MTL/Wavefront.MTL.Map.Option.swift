extension Wavefront.MTL.Map {
    @frozen public struct Option: Hashable, Sendable {
        public var name: Name
        public var values: [String]

        public init(_ name: Name, _ values: [String]) {
            self.name = name
            self.values = values
        }
    }
}
