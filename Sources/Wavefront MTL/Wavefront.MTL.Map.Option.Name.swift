extension Wavefront.MTL.Map.Option {
    @frozen public enum Name: String, Hashable, Sendable, CaseIterable {
        case blendU = "-blendu"
        case blendV = "-blendv"
        case bump = "-bm"
        case boost = "-boost"
        case correction = "-cc"
        case clamp = "-clamp"
        case channel = "-imfchan"
        case range = "-mm"
        case offset = "-o"
        case scale = "-s"
        case turbulence = "-t"
        case resolution = "-texres"
        case type = "-type"
    }
}

extension Wavefront.MTL.Map.Option.Name {
    var arguments: ClosedRange<Int> {
        switch self {
        case .offset, .scale, .turbulence: 1...3
        case .range: 2...2
        case .blendU, .blendV, .bump, .boost, .correction, .clamp, .channel, .resolution, .type: 1...1
        }
    }
}
