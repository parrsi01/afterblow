import AfterblowEngine

public enum FaceExpression: String, Sendable, Equatable, CaseIterable {
    case neutral, fierce, hurt, happy, closed
}

/// Pictures are this many pixels for each unit the engine measures in.
public enum ArtScale {
    public static let density = 1.8

    /// A length in engine units as whole pixels.
    public static func pixels(_ units: Double) -> Int { Int((units * density).rounded()) }
}

extension ColorSet {
    /// Its place among the palettes of a dyed file.
    var index: Int { Self.allCases.firstIndex(of: self)! }
}

/// Every drawing of one fighter, in all colour sets.
public struct FighterSheet: Sendable {
    public let id: FighterID
    let file: ArtFile
    private let first: [PoseKey.Action: Int]

    /// One drawing on a page.
    public struct Cel: Sendable {
        /// Top left corner on the page.
        public let x: Int
        public let y: Int
        public let width: Int
        public let height: Int
        /// From the point on the floor between the feet to the top left corner, y down.
        public let left: Int
        public let top: Int
    }

    init(_ id: FighterID) throws {
        file = try ArtFile(named: id.rawValue).dyed(for: id)
        self.id = id
        var first: [PoseKey.Action: Int] = [:]
        for action in PoseKey.Action.allCases {
            guard let entry = file.actions[action.rawValue], entry.count == 2,
                  entry[1] == PoseKey.count(action, for: id.spec), entry[0] + entry[1] <= file.pictures.count
            else { throw ArtFile.Problem.damaged(id.rawValue) }
            first[action] = entry[0]
        }
        self.first = first
    }

    func index(_ key: PoseKey) -> Int {
        let count = PoseKey.count(key.action, for: id.spec)
        return (first[key.action] ?? 0) + min(max(0, key.frame), count - 1)
    }

    /// Where a drawing's top left corner is, from the point on the floor between the feet.
    public func place(_ key: PoseKey) -> (left: Int, top: Int) {
        let picture = file.pictures[index(key)]
        return (picture.x, picture.y)
    }

    public func image(_ key: PoseKey, colors: ColorSet = .first) -> (image: PixelImage, left: Int, top: Int) {
        let index = index(key), picture = file.pictures[index]
        return (file.image(index, set: colors.index), picture.x, picture.y)
    }

    /// All drawings on one page, and where each of them is.
    public func page(colors: ColorSet) -> (page: ArtFile.Page, cels: [PoseKey: Cel]) {
        let keys = PoseKey.all(for: id.spec)
        let indices = keys.map(index)
        let page = file.page(indices, set: colors.index)
        var cels: [PoseKey: Cel] = [:]
        for (slot, key) in keys.enumerated() {
            let picture = file.pictures[indices[slot]], place = page.places[slot]
            cels[key] = Cel(x: place.x, y: place.y, width: picture.width, height: picture.height,
                            left: picture.x, top: picture.y)
        }
        return (page, cels)
    }
}

/// The fighters' pictures. The same request always gives the same pixels.
public enum FighterArt {
    /// A canvas every standing drawing fits on, for menus.
    public static let width = 320
    public static let height = 288
    /// The pixel on it that sits on the fighter's position on the floor.
    public static let anchorX = 138
    public static let anchorY = 266
    /// Portraits are square.
    public static let portraitSize = 144

    public static func sheet(_ id: FighterID) -> FighterSheet {
        do { return try FighterSheet(id) } catch { fatalError("The game's pictures of \(id.rawValue) cannot be read: \(error)") }
    }

    /// Head and shoulders, for menus and dialogue.
    public static func portrait(_ id: FighterID, expression: FaceExpression = .neutral, colors: ColorSet = .first) -> PixelImage {
        do {
            let file = try ArtFile(named: id.rawValue + ".face").dyed(for: id)
            guard let entry = file.actions[expression.rawValue] else { throw ArtFile.Problem.missing(expression.rawValue) }
            let picture = file.pictures[entry[0]]
            var image = PixelImage(width: portraitSize, height: portraitSize)
            image.draw(file.image(entry[0], set: colors.index), x: picture.x, y: picture.y)
            return image
        } catch { fatalError("The game's portrait of \(id.rawValue) cannot be read: \(error)") }
    }

    /// Everybody's large picture for a cutscene, on a canvas of this size. Its lower edge cuts them off.
    public static let cutWidth = 372
    public static let cutHeight = 256

    public static func cutIn(_ id: FighterID, colors: ColorSet = .first) -> PixelImage {
        do {
            let file = try ArtFile(named: id.rawValue + ".cut").dyed(for: id)
            guard let entry = file.actions["cut"] else { throw ArtFile.Problem.missing("cut") }
            let picture = file.pictures[entry[0]]
            var image = PixelImage(width: cutWidth, height: cutHeight)
            image.draw(file.image(entry[0], set: colors.index), x: cutWidth / 2 + picture.x, y: cutHeight + picture.y)
            return image
        } catch { fatalError("The game's cutscene picture of \(id.rawValue) cannot be read: \(error)") }
    }

    /// The colour a fighter's name plate and effects use.
    public static func accent(_ id: FighterID, colors: ColorSet = .first) -> UInt32 {
        switch colors {
        case .first: accent(id)
        case .second: alternate(accent(id))
        case .frozen: 0xA8E0FF
        case .gold: 0xFFD24A
        case .midnight: 0xFFCF5C
        case .ink: 0xF2414A
        case .candy: 0xFF8CBC
        case .phosphor: 0x7CF486
        }
    }

    private static func accent(_ id: FighterID) -> UInt32 {
        switch id {
        case .juno: 0xFF7A45
        case .bram: 0xF2D7A0
        case .sable: 0xC08CFF
        case .rook: 0x6C9CFF
        case .mika: 0x58E0BC
        case .ines: 0x8CE07A
        case .tobias: 0xF5CE4C
        case .vesper: 0xE05BF6
        case .kato: 0xFF9F2E
        case .nova: 0x8D9BFF
        case .wen: 0x8FE27A
        case .dex: 0xFF57B0
        case .ysolde: 0xE8E2FF
        case .bolt: 0x62E6FF
        case .odile: 0x4FC0E0
        case .pim: 0xFF8C5A
        case .ash: 0xFF5A36
        case .silas: 0xE04850
        case .lumen: 0xFFC65C
        case .warden: 0xFFC93A
        }
    }

    /// The same colour in the second set, as `Tools/Blender/body.py` works it out.
    static func alternate(_ color: UInt32) -> UInt32 {
        let r = Double(color >> 16 & 255) / 255, g = Double(color >> 8 & 255) / 255, b = Double(color & 255) / 255
        let most = max(r, g, b), least = min(r, g, b), span = most - least
        var hue = 0.0
        if span > 0 {
            if most == r { hue = (g - b) / span } else if most == g { hue = 2 + (b - r) / span } else { hue = 4 + (r - g) / span }
            hue = (hue / 6 + 1).truncatingRemainder(dividingBy: 1)
        }
        let saturation = most > 0 ? span / most : 0
        if saturation >= 0.22 { return hex(hue + 150.0 / 360, saturation * 0.95, most) }
        if most < 0.85 { return hex(188.0 / 360, saturation + 0.36, most * 1.1 + 0.05) }
        return color
    }

    private static func hex(_ hue: Double, _ saturation: Double, _ value: Double) -> UInt32 {
        let h = hue.truncatingRemainder(dividingBy: 1) * 6, s = min(1, max(0, saturation)), v = min(1, max(0, value))
        let sector = Int(h), part = h - Double(sector)
        let p = v * (1 - s), q = v * (1 - s * part), t = v * (1 - s * (1 - part))
        let (r, g, b) = switch sector % 6 {
        case 0: (v, t, p)
        case 1: (q, v, p)
        case 2: (p, v, t)
        case 3: (p, q, v)
        case 4: (t, p, v)
        default: (v, p, q)
        }
        func byte(_ x: Double) -> UInt32 { UInt32((x * 255).rounded()) }
        return byte(r) << 16 | byte(g) << 8 | byte(b)
    }
}
