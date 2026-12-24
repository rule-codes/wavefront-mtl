extension Wavefront.MTL.File {
    enum Line: Equatable {
        case blank
        case material(Substring)
        case statement(Wavefront.MTL.Statement)
    }
}
