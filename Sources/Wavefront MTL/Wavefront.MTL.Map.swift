extension Wavefront.MTL {
    @frozen public struct Map: Hashable, Sendable {
        public var channel: Channel
        public var options: [Option]
        public var name: String

        public init(_ channel: Channel, options: [Option] = [], name: String) {
            self.channel = channel
            self.options = options
            self.name = name
        }
    }
}
