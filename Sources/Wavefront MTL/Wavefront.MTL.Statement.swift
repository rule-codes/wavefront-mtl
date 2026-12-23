extension Wavefront.MTL {
    @frozen public enum Statement: Hashable, Sendable {
        case ambient(Color)
        case diffuse(Color)
        case specular(Color)
        case emission(Color)
        case transmission(Color)
        case illumination(UInt)
        case dissolve(Double)
        case halo(Double)
        case shine(Double)
        case sharpness(Double)
        case refraction(Double)
        case map(Map)
        case comment(String)
        case other(String)
    }
}
