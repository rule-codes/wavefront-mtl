extension Wavefront.MTL.File.Error {
    @frozen public enum Reason: Swift::Error, Hashable {
        case number(String)
        case argumentCount(Int)
        case option(String)
        case outsideMaterial
        case unwritable
    }
}
