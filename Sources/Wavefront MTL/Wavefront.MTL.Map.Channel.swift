extension Wavefront.MTL.Map {
    @frozen public enum Channel: String, Hashable, Sendable, CaseIterable {
        case ambient = "map_Ka"
        case diffuse = "map_Kd"
        case specular = "map_Ks"
        case emission = "map_Ke"
        case shine = "map_Ns"
        case dissolve = "map_d"
        case displacement = "disp"
        case decal
        case bump
        case reflection = "refl"
    }
}
