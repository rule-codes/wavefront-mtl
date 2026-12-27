import Testing
import Wavefront_MTL

@Suite struct `Wavefront.MTL.File Tests` {
    typealias File = Wavefront.MTL.File

    struct Failure: Equatable {
        var line: Int
        var reason: File.Error.Reason
    }

    static func failure(_ body: () throws(File.Error) -> File) -> Failure? {
        do throws(File.Error) {
            _ = try body()
            return nil
        } catch { return Failure(line: error.line, reason: error.reason) }
    }

    static func error(_ text: String) -> Failure? {
        failure { () throws(File.Error) in try File(parsing: text) }
    }

    static func statements(_ text: String) throws -> [Wavefront.MTL.Statement] {
        try File(parsing: "newmtl a\n" + text).materials[0].statements
    }
}

extension `Wavefront.MTL.File Tests` {
    @Test
    func `named materials are read in order, each with its own statements`() throws {
        let file = try File(parsing: "# library\n\nnewmtl Red paint\nKd 1 0 0\r\n\tNs 250\nnewmtl glass\nd 0.25\n")
        #expect(file.comments == [" library"])
        #expect(file.materials.map(\.name) == ["Red paint", "glass"])
        #expect(file["Red paint"]?.diffuse == .rgb(red: 1, green: 0, blue: 0))
        #expect(file["Red paint"]?.shine == 250)
        #expect(file["glass"]?.dissolve == 0.25)
        #expect(file["glass"]?.diffuse == nil)
        #expect(file["steel"] == nil)
    }

    @Test
    func `a colour is given as rgb, as xyz or by a spectral file`() throws {
        let material = try File(
            parsing: "newmtl a\nKa 0.5\nKd 0.1 0.2 0.3\nKs xyz 0.4 0.5 0.6\nTf spectral a.rfl 2\nKe spectral b.rfl"
        ).materials[0]
        #expect(material.ambient == .rgb(red: 0.5, green: 0.5, blue: 0.5))
        #expect(material.diffuse == .rgb(red: 0.1, green: 0.2, blue: 0.3))
        #expect(material.specular == .xyz(x: 0.4, y: 0.5, z: 0.6))
        #expect(material.transmission == .spectral(file: "a.rfl", factor: 2))
        #expect(material.emission == .spectral(file: "b.rfl", factor: 1))
    }

    @Test
    func `opacity, shine, sharpness, refraction and illumination are read`() throws {
        let material = try File(
            parsing: "newmtl a\nd -halo 0.5\nd 0.75\nNs 10\nsharpness 60\nNi 1.5\nillum 2\nNs 20"
        ).materials[0]
        #expect(material.halo == 0.5)
        #expect(material.dissolve == 0.75)
        #expect(material.shine == 20)
        #expect(material.sharpness == 60)
        #expect(material.refraction == 1.5)
        #expect(material.illumination == 2)
    }

    @Test(arguments: Wavefront.MTL.Map.Channel.allCases)
    func `each map is read and written`(channel: Wavefront.MTL.Map.Channel) throws {
        let material = try File(parsing: "newmtl a\n\(channel.rawValue) wood grain.png").materials[0]
        #expect(material.map(channel) == .init(channel, name: "wood grain.png"))
        #expect(material.statements.map(\.description) == ["\(channel.rawValue) wood grain.png"])
    }

    @Test
    func `map options are read before the file, with their optional values`() throws {
        let read = try Self.statements("map_Kd -o 0.5 -s 1 2 3 -t 0 1 -mm 0 1 -clamp on -blendu off 4.png")
        #expect(
            read == [
                .map(
                    .init(
                        .diffuse,
                        options: [
                            .init(.offset, ["0.5"]), .init(.scale, ["1", "2", "3"]), .init(.turbulence, ["0", "1"]),
                            .init(.range, ["0", "1"]), .init(.clamp, ["on"]), .init(.blendU, ["off"]),
                        ],
                        name: "4.png"
                    )
                )
            ]
        )
        #expect(try Self.statements("map_Bump -bm 0.2 b.png") == [.map(.init(.bump, options: [.init(.bump, ["0.2"])], name: "b.png"))])
    }

    @Test
    func `a statement that is not read is kept as its text, and a comment too`() throws {
        #expect(
            try Self.statements(" Tr 0.5 \n# a #b\nmap_aat on\n")
                == [.other("Tr 0.5"), .comment(" a #b"), .other("map_aat on")]
        )
    }

    @Test(
        arguments: [
            ("Kd", .argumentCount(0)), ("Kd 1 2", .argumentCount(2)), ("Kd 1 2 x", .number("x")),
            ("Kd inf", .number("inf")), ("Kd spectral", .argumentCount(1)), ("Ns", .argumentCount(0)),
            ("d 1 2", .argumentCount(2)), ("d -halo", .argumentCount(0)), ("illum", .argumentCount(0)),
            ("illum -1", .number("-1")), ("newmtl", .argumentCount(0)), ("map_Kd", .argumentCount(0)),
            ("map_Kd -mm 1", .option("-mm")), ("map_Kd -zz 1 a.png", .option("-zz")), ("bump -bm 1", .argumentCount(0)),
        ] as [(String, File.Error.Reason)]
    )
    func `a malformed statement is refused with its line`(line: String, reason: File.Error.Reason) {
        #expect(Self.error("newmtl a\n\n" + line) == Failure(line: 3, reason: reason))
    }

    @Test
    func `a statement before the first material is refused`() {
        #expect(Self.error("# a\nKd 1 1 1") == Failure(line: 2, reason: .outsideMaterial))
    }
}

extension `Wavefront.MTL.File Tests` {
    @Test
    func `a file that is written reads back the same`() throws {
        let file = try File(
            parsing: """
                # two materials
                newmtl Red
                Ka 0.1
                Kd 1 0 0
                Ks xyz 1 1 1
                Ke 0 0 0
                Tf spectral a.rfl 0.5
                illum 2
                d -halo 0.5
                Ns 96.078431
                sharpness 60
                Ni 1.45
                # its map
                map_Kd -s 1 1 1 -o 0 0 red.png
                map_bump -bm 0.5 bumps.png
                Tr 0.5
                newmtl Blue
                d 1
                """
        )
        #expect(try File(parsing: file.description) == file)
        #expect(try File(comments: file.comments, materials: file.materials) == file)
    }

    @Test
    func `every statement is written on its own line`() throws {
        let file = try File(
            comments: [" library"],
            materials: [
                .init(
                    name: "Red paint",
                    statements: [
                        .ambient(.rgb(red: 0.1, green: 1, blue: -1.5)), .diffuse(.xyz(x: 1, y: 2, z: 3)),
                        .specular(.spectral(file: "a.rfl", factor: 0.5)), .emission(.rgb(red: 0, green: 0, blue: 0)),
                        .transmission(.rgb(red: 1, green: 1, blue: 1)), .illumination(2), .dissolve(0.25), .halo(0.5),
                        .shine(96.07843137254902), .sharpness(60), .refraction(1.45), .comment(" map"),
                        .map(.init(.diffuse, options: [.init(.scale, ["1", "2", "3"])], name: "red.png")), .other("Tr 0.5"),
                    ]
                ),
                .init(name: "Blue"),
            ]
        )
        #expect(
            file.description == """
                # library
                newmtl Red paint
                Ka 0.1 1.0 -1.5
                Kd xyz 1.0 2.0 3.0
                Ks spectral a.rfl 0.5
                Ke 0.0 0.0 0.0
                Tf 1.0 1.0 1.0
                illum 2
                d 0.25
                d -halo 0.5
                Ns 96.07843137254902
                sharpness 60.0
                Ni 1.45
                # map
                map_Kd -s 1 2 3 red.png
                Tr 0.5
                newmtl Blue

                """
        )
    }

    @Test(
        arguments: [
            (.rgb(red: 1, green: 0, blue: 0.5), "1.0 0.0 0.5"), (.xyz(x: 1, y: 2, z: 3), "xyz 1.0 2.0 3.0"),
            (.spectral(file: "a.rfl", factor: 0.5), "spectral a.rfl 0.5"),
        ] as [(Wavefront.MTL.Color, String)]
    )
    func `a colour alone is written without its keyword`(color: Wavefront.MTL.Color, text: String) {
        #expect(color.description == text)
    }

    @Test
    func `a map alone is written as its statement`() {
        let map = Wavefront.MTL.Map(.bump, options: [.init(.bump, ["0.5"])], name: "bumps.png")
        #expect(map.description == "bump -bm 0.5 bumps.png")
    }

    @Test(
        arguments: [
            .shine(.nan), .comment("a\nb"), .other("Ns 1"), .other(""), .diffuse(.spectral(file: "a b", factor: 1)),
            .map(.init(.bump, name: "")), .map(.init(.bump, options: [.init(.range, ["1"])], name: "a")),
            .map(.init(.bump, options: [.init(.offset, ["1"])], name: "2")),
        ] as [Wavefront.MTL.Statement]
    )
    func `a statement that would not read back is refused`(statement: Wavefront.MTL.Statement) {
        #expect(throws: File.Error.self) { try File(materials: [.init(name: "a", statements: [statement])]) }
    }

    @Test(arguments: ["a\nb", "a\r", " a", "a\t"])
    func `a material name that would not read back is refused`(name: String) {
        #expect(throws: File.Error.self) { try File(materials: [.init(name: name)]) }
    }

    @Test
    func `the refused statement is named by its line`() {
        #expect(Self.failure { () throws(File.Error) in try File(comments: ["a"], materials: [.init(name: "a", statements: [.other("Ns 1"), .other("b")])]) } == Failure(line: 3, reason: .unwritable))
        #expect(Self.failure { () throws(File.Error) in try File(materials: [.init(name: "")]) } == Failure(line: 1, reason: .argumentCount(0)))
    }
}

extension `Wavefront.MTL.File Tests` {
    @Test
    func `a comment may follow a statement`() throws {
        let file = try File(parsing: "newmtl a # paint\nd 0.4 # half\nmap_d mask#1.png\n")
        #expect(file.materials.map(\.name) == ["a"])
        #expect(
            file.materials[0].statements == [
                .comment(" paint"), .dissolve(0.4), .comment(" half"), .map(.init(.dissolve, name: "mask#1.png")),
            ]
        )
        #expect(try File(parsing: file.description) == file)
        let name = Self.failure { () throws(File.Error) in try File(materials: [.init(name: "a # b")]) }
        #expect(name == Failure(line: 1, reason: .unwritable))
    }

    @Test
    func `the caller may skip a faulty line and is told of each one`() throws {
        var faults: [Failure] = []
        let file = try File(parsing: "newmtl a\nd x\nmap_d -imfchan\nd 0.5\n") { error in
            faults.append(Failure(line: error.line, reason: error.reason))
            return true
        }
        #expect(faults == [Failure(line: 2, reason: .number("x")), Failure(line: 3, reason: .option("-imfchan"))])
        #expect(file.materials[0].statements == [.dissolve(0.5)])
    }

    @Test
    func `a comment behind a skipped line before the first material belongs to the file`() throws {
        let file = try File(parsing: "Kd 1 1 1 # grey\nnewmtl a\n") { _ in true }
        #expect(file.comments == [" grey"])
        #expect(file.materials == [.init(name: "a")])
    }

    @Test
    func `a file comment that would not read back is refused`() {
        let refused = Self.failure { () throws(File.Error) in try File(comments: ["a", "b\nKd 1"], materials: []) }
        #expect(refused == Failure(line: 2, reason: .unwritable))
    }

    @Test
    func `a property is found among the other statements, and is nil where none states it`() throws {
        let statements = "Ka 0.1\nKd 0.2\nKs 0.3\nKe 0.4\nTf 0.5\nillum 1\nd 0.6\nd -halo 0.7\nNs 8\nsharpness 9\nNi 1.5\nmap_d a.png\n"
        let file = try File(parsing: "newmtl a\n" + statements + "# end\nnewmtl b\n# none")
        let gray = { (value: Double) in Wavefront.MTL.Color.rgb(red: value, green: value, blue: value) }
        let full = file.materials[0]
        #expect([full.ambient, full.diffuse, full.specular, full.emission, full.transmission] == [0.1, 0.2, 0.3, 0.4, 0.5].map(gray))
        #expect([full.dissolve, full.halo, full.shine, full.sharpness, full.refraction] == [0.6, 0.7, 8, 9, 1.5])
        #expect(full.illumination == 1)
        #expect(full.map(.dissolve)?.name == "a.png")
        let empty = file.materials[1]
        #expect([empty.ambient, empty.diffuse, empty.specular, empty.emission, empty.transmission].allSatisfy { $0 == nil })
        #expect([empty.dissolve, empty.halo, empty.shine, empty.sharpness, empty.refraction].allSatisfy { $0 == nil })
        #expect(empty.illumination == nil)
        #expect(empty.map(.dissolve) == nil)
    }

    @Test
    func `blanks around words, comments and lines are not part of them`() throws {
        let file = try File(parsing: "\t \n \tnewmtl  Red paint \t# a\r  Ns\t10 \t\r\n # b \n d 1#x") { _ in true }
        #expect(file.materials.map(\.name) == ["Red paint"])
        #expect(file.materials[0].statements == [.comment(" a"), .shine(10), .comment(" b ")])
    }
}
