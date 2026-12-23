extension Wavefront.MTL {
    @frozen public enum Color: Hashable, Sendable {
        case rgb(red: Double, green: Double, blue: Double)
        case xyz(x: Double, y: Double, z: Double)
        case spectral(file: String, factor: Double)
    }
}
