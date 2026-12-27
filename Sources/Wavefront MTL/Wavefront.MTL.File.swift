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
        var number = 0
        for comment in comments {
            number += 1
            try Self.check("#\(comment)", readsAs: .statement(.comment(comment)), at: number)
        }
        for material in materials {
            number += 1
            try Self.check("newmtl \(material.name)", readsAs: .material(material.name[...]), at: number)
            for statement in material.statements {
                number += 1
                try Self.check(statement.description, readsAs: .statement(statement), at: number)
            }
        }
        self.init(validated: comments, materials: materials)
    }

    public subscript(_ name: String) -> Wavefront.MTL.Material? { materials.first { $0.name == name } }

    private static func check(_ written: String, readsAs line: Line, at number: Int) throws(Error) {
        do throws(Error.Reason) {
            guard !written.contains(where: \.isLineEnd), written[...].partedAtComment.comment == nil, try Line(written[...]) == line else { throw .unwritable }
        } catch {
            throw Error(line: number, reason: error)
        }
    }
}
