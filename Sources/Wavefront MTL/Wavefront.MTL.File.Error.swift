extension Wavefront.MTL.File {
    @frozen public struct Error: Swift::Error, Hashable {
        public var line: Int
        public var reason: Reason
    }
}
