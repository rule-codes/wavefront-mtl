extension Wavefront.MTL {
    public struct File: Hashable, Sendable {
        public let comments: [String]
        public let materials: [Material]

        init(validated comments: [String], materials: [Material]) {
            self.comments = comments
            self.materials = materials
        }
    }
}

extension Wavefront.MTL.File {
    public init(comments: [String] = [], materials: [Wavefront.MTL.Material]) throws(Error) {
        let written = Self(validated: comments, materials: materials)
        let read = try Self(parsing: written.description)
        guard read == written else {
            let same = zip(read.lines, written.lines).prefix { $0 == $1 }.count
            throw Error(line: same + 1, reason: .unwritable)
        }
        self = read
    }

    public subscript(_ name: String) -> Wavefront.MTL.Material? { materials.first { $0.name == name } }
}
