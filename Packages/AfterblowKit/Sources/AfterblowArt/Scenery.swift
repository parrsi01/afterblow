import AfterblowEngine

/// A solid object for a stage, lit and dithered like the fighters. Coordinates are picture
/// pixels with y downwards.
struct Prop {
    private var art: Sculpt
    /// Size in design coordinates; the picture is `scale` times this.
    let width: Int
    let height: Int
    private let scale: Double

    init(_ width: Int, _ height: Int, scale: Double = 1) {
        self.width = width
        self.height = height
        self.scale = scale
        art = Sculpt(
            width: Int((Double(width) * scale).rounded(.up)), height: Int((Double(height) * scale).rounded(.up)),
            scale: scale, origin: V(0, Double(height) * scale))
    }

    private func at(_ x: Double, _ y: Double) -> V { V(x, Double(height) - y) }

    mutating func paint(_ hex: UInt32, flat: Bool = false, glows: Bool = false) -> Int {
        art.paint(hex, flat: flat, glows: glows)
    }

    /// A round mass.
    mutating func ball(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ m: Int, z: Int = 0, tone: Int = 0) {
        art.ellipse(at(x, y), rx, ry, m, z, tone: tone)
    }

    /// A round bar, from a radius `r` to `end`.
    mutating func bar(
        _ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ r: Double, _ m: Int, z: Int = 0,
        end: Double? = nil, tone: Int = 0
    ) {
        art.capsule(at(x0, y0), at(x1, y1), r, end ?? r, m, z, tone: tone)
    }

    /// A flat face. `tilt` leans its surface right and up, `round` curves it like a drum.
    mutating func face(
        _ points: [(Double, Double)], _ m: Int, z: Int = 0, tilt: (Double, Double) = (-0.1, 0),
        round: Double = 0, tone: Int = 0
    ) {
        art.polygon(points.map { at($0.0, $0.1) }, m, z, facing: V(tilt.0, tilt.1), round: round, tone: tone)
    }

    mutating func rect(
        _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ m: Int, z: Int = 0,
        tilt: (Double, Double) = (-0.1, 0), round: Double = 0, tone: Int = 0
    ) {
        face([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], m, z: z, tilt: tilt, round: round, tone: tone)
    }

    /// A block with bevelled edges: bright on top and to the right, dark below and left.
    mutating func block(
        _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ m: Int, z: Int = 0, bevel b: Double = 2,
        tone: Int = 0
    ) {
        face([(x, y), (x + w, y), (x + w - b, y + b), (x + b, y + b)], m, z: z, tilt: (0, 0.7), tone: tone)
        face([(x, y), (x + b, y + b), (x + b, y + h - b), (x, y + h)], m, z: z, tilt: (-0.6, 0), tone: tone)
        face([(x + w, y), (x + w, y + h), (x + w - b, y + h - b), (x + w - b, y + b)], m, z: z,
             tilt: (0.65, 0), tone: tone)
        face([(x, y + h), (x + b, y + h - b), (x + w - b, y + h - b), (x + w, y + h)], m, z: z,
             tilt: (0, -0.7), tone: tone)
        rect(x + b, y + b, w - b * 2, h - b * 2, m, z: z, tone: tone)
    }

    mutating func disc(
        _ cx: Double, _ cy: Double, _ r: Double, _ m: Int, z: Int = 0,
        tilt: (Double, Double) = (-0.1, 0), tone: Int = 0
    ) {
        var points: [(Double, Double)] = []
        for i in 0..<36 {
            let a: Double = Double(i) / 36 * 2 * Double.pi
            points.append((cx + cosine(a) * r, cy + sine(a) * r))
        }
        face(points, m, z: z, tilt: tilt, tone: tone)
    }

    /// One picture pixel, placed by design coordinates.
    mutating func dot(_ x: Int, _ y: Int, _ m: Int, z: Int = 9, tone: Int = 0) {
        art.dot(Int((Double(x) + 0.5) * scale), Int((Double(y) + 0.5) * scale), m, z, tone: tone)
    }

    func image(outline: Bool = true) -> PixelImage { art.render(rim: nil, outline: outline) }
}

/// The things stages are furnished with. All of it is drawn here, and none of it is taken
/// from anywhere.
enum Scenery {
    // MARK: Sky and land

    /// A heap of round puffs on a flat base.
    static func cloud(width: Int, color: UInt32, seed: UInt64) -> PixelImage {
        var dice = Dice(seed: seed)
        let w = Double(width)
        let height = width * 2 / 5 + 4
        let base = Double(height) - 3
        var prop = Prop(width, height + 8)
        let puff = prop.paint(color)
        let count = max(3, width / 22)
        for i in 0..<count {
            let t: Double = (Double(i) + 0.5) / Double(count)
            let lift: Double = 1 - abs(t - 0.5) * 2
            let r: Double = min(base - 3, w * 0.09 + lift * w * 0.11 + dice.unit() * 3)
            prop.ball(r + 1 + t * (w - r * 2 - 2), base - r * 0.55, r, r, puff, z: i % 2)
        }
        prop.ball(w / 2, base - 3, w * 0.42, 5, puff)
        var image = prop.image(outline: false)
        image.clear(rowsFrom: Int(base))
        return image
    }

    /// A rounded hill with soft upright bands.
    static func hill(width: Int, height: Int, color: UInt32) -> PixelImage {
        var prop = Prop(width, height + 1)
        let grass = prop.paint(color)
        let w = Double(width), h = Double(height)
        prop.ball(w / 2, h, w / 2 - 1, h - 1, grass)
        for (at, size) in [(0.27, 0.10), (0.5, 0.13), (0.73, 0.10)] {
            prop.ball(w * at, h, w * size / 2, h * (at == 0.5 ? 0.9 : 0.66), grass, z: 1, tone: 1)
        }
        var image = prop.image(outline: false)
        image.clear(rowsFrom: height)
        return image
    }

    /// A round crown on a straight trunk.
    static func tree(height: Int, leaves: UInt32, trunk: UInt32) -> PixelImage {
        let h = Double(height)
        let r = h * 0.3
        var prop = Prop(Int(r * 2.6) + 4, height + 2)
        let wood = prop.paint(trunk), green = prop.paint(leaves)
        let c = Double(prop.width) / 2
        prop.bar(c, h, c, h * 0.45, max(1.6, h * 0.05), wood)
        prop.ball(c - r * 0.55, r * 1.45, r * 0.7, r * 0.7, green, z: 2)
        prop.ball(c + r * 0.55, r * 1.45, r * 0.7, r * 0.7, green, z: 2)
        prop.ball(c, r + 1, r, r, green, z: 2)
        return prop.image()
    }

    /// A round pine under snow.
    static func pine(height: Int, leaves: UInt32) -> PixelImage {
        let h = Double(height)
        let width = height * 3 / 5 + 6
        var prop = Prop(width, height + 2)
        let green = prop.paint(leaves), snow = prop.paint(0xDDE8FA), wood = prop.paint(0x4A3340)
        let c = Double(width) / 2
        prop.bar(c, h, c, h * 0.8, 2, wood)
        for tier in 0..<3 {
            let t = Double(tier)
            let y: Double = h * (0.34 + t * 0.22)
            let rx: Double = h * (0.15 + t * 0.06)
            prop.ball(c, y, rx, h * 0.14, green, z: 3 - tier)
            prop.ball(c, y - h * 0.09, rx * 0.66, h * 0.07, snow, z: 3 - tier)
        }
        return prop.image()
    }

    static func moon(radius: Int) -> PixelImage {
        let r = Double(radius)
        let size = radius * 2 + 2
        var prop = Prop(size, size)
        let pale = prop.paint(0xF1E9CF)
        let c = r + 1
        prop.ball(c, c, r, r, pale, tone: 1)
        prop.ball(c - r * 0.35, c - r * 0.2, r * 0.22, r * 0.2, pale, z: 1, tone: -1)
        prop.ball(c + r * 0.28, c + r * 0.38, r * 0.18, r * 0.16, pale, z: 1, tone: -1)
        prop.ball(c + r * 0.3, c - r * 0.42, r * 0.11, r * 0.1, pale, z: 1, tone: -1)
        return prop.image(outline: false)
    }

    // MARK: Onlookers

    static let spectatorPoses = 4
    static let spectatorScale = 1.22
    /// Where a spectator's feet and middle are in the picture.
    static let spectatorFeet = 68, spectatorMiddle = 21

    /// Someone watching. Poses: 0 standing, 1 clapping, 2 and 3 cheering.
    static func spectator(seed: UInt64, pose: Int) -> PixelImage {
        var dice = Dice(seed: seed &* 2654435761 &+ 7)
        let skins: [UInt32] = [0xF2C7A0, 0xD89A6A, 0xB0744A, 0x7A4A30]
        let shirts: [UInt32] = [0xE8504A, 0x3A9AD8, 0x4CB85C, 0xF2B23A, 0x9A5AD0, 0xE86AA8, 0x2FB4A8, 0xD8D4EA]
        let trousers: [UInt32] = [0x3A3660, 0x6A4634, 0x2E4A7A, 0x55556A]
        let hairs: [UInt32] = [0x2E2238, 0x6A3A24, 0xD9A03A, 0xC94A2A, 0xE8E4F0]
        let skinColor = dice.pick(skins), shirtColor = dice.pick(shirts)
        let legColor = dice.pick(trousers), hairColor = dice.pick(hairs), capColor = dice.pick(shirts)
        let style = dice.int(0...3)
        let lift: Double = pose == 3 ? 3 : 0

        var prop = Prop(34, 56, scale: spectatorScale)
        let skin = prop.paint(skinColor), shirt = prop.paint(shirtColor), legs = prop.paint(legColor)
        let hair = prop.paint(hairColor), cap = prop.paint(capColor), dark = prop.paint(0x241A2C, flat: true)
        let top: Double = 5 - lift
        prop.bar(14, top + 34, 13, top + 47, 2.8, legs)
        prop.bar(20, top + 34, 21, top + 47, 2.8, legs)
        prop.ball(12.5, top + 48.5, 3.6, 2.3, dark, z: 1)
        prop.ball(21.5, top + 48.5, 3.6, 2.3, dark, z: 1)
        prop.bar(17, top + 24, 17, top + 34, 6.6, shirt, z: 2, end: 5.2)
        if style == 1 {
            prop.bar(10, top + 10, 9, top + 23, 2.8, hair, z: 1)
            prop.bar(24, top + 10, 25, top + 23, 2.8, hair, z: 1)
        }
        prop.ball(17, top + 12, 7.8, 8.2, skin, z: 4)
        prop.dot(14, Int(top) + 12, dark)
        prop.dot(20, Int(top) + 12, dark)
        if pose >= 2 {
            prop.dot(16, Int(top) + 16, dark)
            prop.dot(17, Int(top) + 16, dark)
        }
        switch style {
        case 0:
            prop.ball(17, top + 6.5, 8.4, 4.8, hair, z: 5)
        case 1:
            prop.ball(17, top + 6.5, 8.8, 5, hair, z: 5)
        case 2:
            prop.ball(17, top + 6, 8.4, 4.8, cap, z: 5)
            prop.bar(10, top + 8.5, 26, top + 8.5, 1.2, cap, z: 6)
        default:
            prop.ball(17, top + 6.5, 8.4, 4.8, hair, z: 5)
            prop.ball(17, top + 1, 3.6, 3.2, hair, z: 5)
        }
        for side in [-1.0, 1.0] {
            let shoulder: Double = 17 + side * 6
            if pose == 0 {
                prop.bar(shoulder, top + 25, 17 + side * 9, top + 36, 2.4, shirt, z: side < 0 ? 1 : 3)
                prop.ball(17 + side * 9.3, top + 37.5, 2.5, 2.5, skin, z: 3)
            } else if pose == 1 {
                prop.bar(shoulder, top + 25, 17 + side * 7, top + 32, 2.4, shirt, z: 6)
                prop.bar(17 + side * 7, top + 32, 17 + side * 2, top + 28, 2.2, shirt, z: 6)
                prop.ball(17 + side * 1.8, top + 27.5, 2.5, 2.7, skin, z: 7)
            } else {
                prop.bar(shoulder, top + 25, 17 + side * 12, top + 17, 2.4, shirt, z: 3)
                prop.bar(17 + side * 12, top + 17, 17 + side * 12.5, top + 8, 2.1, shirt, z: 3)
                prop.ball(17 + side * 12.5, top + 6.5, 2.7, 2.8, skin, z: 6)
            }
        }
        return prop.image()
    }

    /// A wind-up figure, the only audience inside the clock.
    static func toy(seed: UInt64, pose: Int) -> PixelImage {
        var dice = Dice(seed: seed &* 97 &+ 3)
        let paints: [UInt32] = [0xD8964A, 0x4AA0A8, 0xC85A4A, 0x8A72C8]
        let bodyColor = dice.pick(paints)
        let lift: Double = pose == 3 ? 3 : 0
        var prop = Prop(36, 50)
        let body = prop.paint(bodyColor), brass = prop.paint(0xE0A93E), iron = prop.paint(0x5A4A68)
        let eye = prop.paint(0xFFE9A0, glows: true), dark = prop.paint(0x241A2C, flat: true)
        let top: Double = 4 - lift
        prop.bar(13, top + 34, 12, top + 42, 2.4, iron)
        prop.bar(23, top + 34, 24, top + 42, 2.4, iron)
        prop.ball(11.5, top + 43, 4, 2.4, brass, z: 1)
        prop.ball(24.5, top + 43, 4, 2.4, brass, z: 1)
        prop.ball(18, top + 27, 9.5, 10, body, z: 3)
        prop.bar(12, top + 27, 24, top + 27, 1.1, brass, z: 4)
        prop.ball(18, top + 12, 7.5, 6.8, brass, z: 5)
        prop.ball(15, top + 12, 2, 2, dark, z: 6)
        prop.ball(21, top + 12, 2, 2, dark, z: 6)
        prop.dot(15, Int(top) + 12, eye)
        prop.dot(21, Int(top) + 12, eye)
        prop.bar(18, top + 6, 18, top + 2, 1, iron, z: 4)
        prop.ball(18, top + 1.6, 1.8, 1.8, eye, z: 5)
        for side in [-1.0, 1.0] {
            let up = pose >= 2
            prop.bar(18 + side * 9, top + 24, 18 + side * 13, top + (up ? 14 : 31), 1.8, iron, z: 2)
            prop.ball(18 + side * 13.5, top + (up ? 12.5 : 32.5), 2.5, 2.5, brass, z: 4)
        }
        // The key in its back, turning.
        let turn: Double = Double(pose % 2) * Double.pi / 2
        let kx: Double = 6, ky: Double = top + 22
        let dx: Double = cosine(turn) * 4, dy: Double = sine(turn) * 4
        prop.bar(kx, ky, 11, ky + 2, 1.1, brass, z: 1)
        prop.ball(kx - dx * 0.8, ky - dy * 0.8, 2.4, 2.4, brass, z: 1)
        prop.ball(kx + dx * 0.8, ky + dy * 0.8, 2.4, 2.4, brass, z: 1)
        return prop.image()
    }

    /// An accordion player and the two ends of a squeeze.
    static func musician(frame: Int) -> PixelImage {
        var prop = Prop(44, 58)
        let skin = prop.paint(0xD89A6A), coat = prop.paint(0x8A3A5A), legs = prop.paint(0x2E3466)
        let hat = prop.paint(0x2E2238), red = prop.paint(0xE8504A), white = prop.paint(0xEDE8F8)
        let dark = prop.paint(0x241A2C, flat: true)
        prop.bar(19, 40, 17, 53, 3, legs)
        prop.bar(25, 40, 27, 53, 3, legs)
        prop.ball(16, 54.5, 4, 2.4, dark, z: 1)
        prop.ball(28, 54.5, 4, 2.4, dark, z: 1)
        prop.bar(22, 28, 22, 40, 7.2, coat, z: 2, end: 6)
        prop.ball(22, 16, 7.6, 8, skin, z: 4)
        prop.ball(22, 10, 7.6, 4.4, hat, z: 5)
        prop.bar(13, 12, 31, 12, 1.3, hat, z: 6)
        prop.dot(19, 16, dark)
        prop.dot(25, 16, dark)
        prop.ball(22, 20, 4.5, 2, hat, z: 6)
        let open: Double = frame % 2 == 0 ? 8 : 12
        prop.block(22 - open - 3, 29, 4, 14, red, z: 7, bevel: 1)
        prop.block(22 + open - 1, 29, 4, 14, red, z: 7, bevel: 1)
        var x: Double = 22 - open + 1
        var i = 0
        while x < 22 + open - 1 {
            prop.rect(x, 30, 2, 12, i % 2 == 0 ? white : dark, z: 7, tilt: (i % 2 == 0 ? 0.5 : -0.5, 0))
            x += 2
            i += 1
        }
        prop.bar(15, 28, 22 - open - 2, 36, 2.6, coat, z: 8)
        prop.bar(29, 28, 22 + open + 2, 36, 2.6, coat, z: 8)
        prop.ball(22 - open - 2, 36, 2.5, 2.5, skin, z: 9)
        prop.ball(22 + open + 2, 36, 2.5, 2.5, skin, z: 9)
        return prop.image()
    }

    /// Notes drifting up from the accordion.
    static func notes(frame: Int) -> PixelImage {
        var prop = Prop(24, 40)
        let gold = prop.paint(0xFFE08A, glows: true)
        for (index, base) in [(0, 36.0), (1, 24.0), (2, 12.0)] {
            let y: Double = base - Double(frame) * 4
            let x: Double = 7 + Double((index + frame / 3) % 3) * 4
            guard y > 6 else { continue }
            prop.ball(x, y, 2.2, 1.8, gold)
            prop.bar(x + 1.8, y, x + 1.8, y - 6, 0.6, gold)
            prop.bar(x + 1.8, y - 6, x + 4, y - 4.5, 0.6, gold)
        }
        return prop.image(outline: false)
    }

    static func cat(frame: Int, coat: UInt32) -> PixelImage {
        var prop = Prop(26, 22)
        let fur = prop.paint(coat), eye = prop.paint(0xFFE46A, glows: true), dark = prop.paint(0x241A2C, flat: true)
        let tails: [(Double, Double)] = [(3, 5), (1.5, 8), (4, 3), (1.5, 8)]
        let tip = tails[frame % tails.count]
        prop.bar(7, 16, 3, 13, 1.7, fur)
        prop.bar(3, 13, tip.0, tip.1, 1.7, fur, end: 1.2)
        prop.ball(11, 15.5, 7, 5.5, fur, z: 1)
        prop.face([(14, 9), (14.5, 1.5), (19, 6)], fur, z: 2, tilt: (-0.2, 0.2))
        prop.face([(18, 6), (22.5, 1.5), (23, 9)], fur, z: 2, tilt: (0.3, 0.2))
        prop.ball(18.5, 10, 5.2, 4.8, fur, z: 3)
        prop.dot(16, 9, eye)
        prop.dot(20, 9, eye)
        prop.dot(18, 11, dark)
        return prop.image()
    }

    /// Wings up, level, down, level.
    static func gull(frame: Int) -> PixelImage {
        var prop = Prop(26, 20)
        let white = prop.paint(0xF0EEF8), grey = prop.paint(0x9AA0C0), beak = prop.paint(0xF2A62E)
        let dark = prop.paint(0x241A2C, flat: true)
        let tips: [(Double, Double)] = [(5, 1), (2, 9), (5, 18), (2, 9)]
        let tip = tips[frame % tips.count]
        prop.face([(10, 9), tip, (15, 10)], grey, z: 0, tilt: (-0.1, 0.4))
        prop.ball(12, 11, 7, 3.6, white, z: 1)
        prop.face([(5, 10), (1, 8), (1, 13), (6, 12)], white, z: 1)
        prop.ball(18.5, 9, 3.6, 3.4, white, z: 2)
        prop.face([(21, 8.5), (25, 10), (21, 11)], beak, z: 3)
        prop.dot(19, 8, dark)
        return prop.image()
    }

    /// A gull standing on a post.
    static func perched(frame: Int) -> PixelImage {
        var prop = Prop(22, 20)
        let white = prop.paint(0xF0EEF8), grey = prop.paint(0x9AA0C0), beak = prop.paint(0xF2A62E)
        let dark = prop.paint(0x241A2C, flat: true)
        let nod: Double = frame % 4 == 3 ? 2 : 0
        prop.bar(9, 15, 9, 19, 0.8, beak)
        prop.bar(12, 15, 12, 19, 0.8, beak)
        prop.ball(10, 12, 7, 4.4, white, z: 1)
        prop.ball(8.5, 11.5, 5, 3, grey, z: 2)
        prop.ball(15.5, 7 + nod, 3.8, 3.6, white, z: 3)
        prop.face([(18, 6.5 + nod), (22, 8 + nod), (18, 9.5 + nod)], beak, z: 4)
        prop.dot(16, 6 + Int(nod), dark)
        return prop.image()
    }

    // MARK: Furniture

    static func lantern(color: UInt32) -> PixelImage {
        var prop = Prop(16, 22)
        let paper = prop.paint(color, glows: true), rib = prop.paint(color, flat: true), wood = prop.paint(0x3A2436)
        prop.ball(8, 11, 6.6, 7.6, paper)
        for y in [8, 11, 14] {
            for x in [3, 4, 12] { prop.dot(x, y, rib, tone: -1) }
        }
        prop.rect(5, 2, 6, 2.5, wood, z: 1)
        prop.rect(5, 17.5, 6, 2.5, wood, z: 1)
        prop.bar(8, 20, 8, 21, 0.6, wood)
        return prop.image()
    }

    static func lamp(height: Int) -> PixelImage {
        let h = Double(height)
        var prop = Prop(26, height + 2)
        let iron = prop.paint(0x3A3A5E), glass = prop.paint(0xFFE2A0, glows: true), gold = prop.paint(0xD8A040)
        prop.bar(13, 16, 13, h - 2, 2, iron, end: 2.8)
        prop.block(7, h - 8, 12, 8, iron, z: 1)
        prop.ball(13, h * 0.45, 3.4, 2.2, gold, z: 1)
        prop.ball(13, 10, 7, 7, glass, z: 1)
        prop.face([(5, 5), (13, 0.5), (21, 5)], iron, z: 2, tilt: (-0.1, 0.5))
        prop.rect(8, 16, 10, 2.5, iron, z: 2)
        return prop.image()
    }

    static func barrel() -> PixelImage {
        var prop = Prop(26, 32)
        let wood = prop.paint(0xB0703E), iron = prop.paint(0x55556E)
        prop.face([(5, 4), (21, 4), (24.5, 16), (21, 31), (5, 31), (1.5, 16)], wood, round: 0.9)
        prop.ball(13, 4.5, 8, 2.4, wood, z: 1, tone: 1)
        prop.bar(3, 10, 23, 10, 1.2, iron, z: 2)
        prop.bar(3, 25, 23, 25, 1.2, iron, z: 2)
        return prop.image()
    }

    static func crate(width: Int, height: Int, color: UInt32) -> PixelImage {
        var prop = Prop(width + 2, height + 2)
        let wood = prop.paint(color)
        let w = Double(width), h = Double(height)
        prop.block(1, 1, w, h, wood, bevel: 2)
        prop.block(4, 4, w - 6, h - 6, wood, z: 1, bevel: 1.5, tone: -1)
        prop.bar(5, h - 2, w - 2, 5, 1.6, wood, z: 2, tone: 0)
        return prop.image()
    }

    /// Round goods heaped in a tray.
    static func goods(width: Int, color: UInt32) -> PixelImage {
        var prop = Prop(width, 16)
        let fruit = prop.paint(color)
        var x: Double = 5
        var i = 0
        while x < Double(width) - 4 {
            prop.ball(x, 11, 4, 4, fruit, z: i % 2)
            if x + 4 < Double(width) - 4 { prop.ball(x + 4, 6, 3.6, 3.6, fruit, z: 2) }
            x += 8
            i += 1
        }
        return prop.image()
    }

    static func chimney(height: Int) -> PixelImage {
        let h = Double(height)
        var prop = Prop(36, height + 2)
        let brick = prop.paint(0xC0605A), cap = prop.paint(0x8A4A70), dark = prop.paint(0x3A2436, flat: true)
        var y: Double = 10
        var row = 0
        while y < h - 1 {
            var x: Double = row % 2 == 0 ? 4 : -3
            while x < 32 {
                let left: Double = max(4, x), right: Double = min(32, x + 13)
                if right - left > 3 { prop.block(left, y, right - left, min(7, h - y + 1), brick, bevel: 1) }
                x += 14
            }
            y += 7
            row += 1
        }
        prop.block(1, 4, 34, 8, cap, z: 1)
        prop.ball(18, 4, 9, 3.6, cap, z: 1)
        prop.ball(18, 3.6, 5, 1.6, dark, z: 2)
        return prop.image()
    }

    static func weathervane() -> PixelImage {
        var prop = Prop(34, 44)
        let iron = prop.paint(0x55508A), gold = prop.paint(0xF2B23A)
        prop.bar(17, 16, 17, 43, 1.2, iron)
        prop.bar(8, 30, 26, 30, 1, iron)
        prop.ball(8, 30, 2, 2, gold, z: 1)
        prop.ball(26, 30, 2, 2, gold, z: 1)
        prop.bar(4, 15, 29, 15, 1.1, iron, z: 1)
        prop.face([(29, 11), (33, 15), (29, 19)], gold, z: 2)
        // A cockerel.
        prop.ball(16, 10, 6, 4, gold, z: 2)
        prop.ball(21, 6, 3, 3, gold, z: 3)
        prop.face([(10, 10), (4, 1), (12, 7)], gold, z: 2)
        prop.face([(23, 5), (26, 6.5), (23, 8)], gold, z: 3)
        return prop.image()
    }

    // MARK: Vehicles and landmarks

    static func locomotive() -> PixelImage {
        var prop = Prop(176, 82)
        let black = prop.paint(0x4A4A74), red = prop.paint(0xD8404A), gold = prop.paint(0xF2B23A)
        let iron = prop.paint(0x6A6A8E), glass = prop.paint(0xFFE29A, glows: true)
        let dark = prop.paint(0x241A2C, flat: true)
        // Cab to the right, boiler and chimney to the left.
        prop.block(116, 14, 50, 50, red, z: 1, bevel: 3)
        prop.block(112, 8, 58, 8, black, z: 2)
        prop.rect(127, 22, 28, 18, dark, z: 3)
        prop.rect(129, 24, 24, 14, glass, z: 4)
        prop.rect(140, 24, 2, 14, dark, z: 5)
        prop.bar(34, 44, 112, 44, 19, black, z: 1)
        for x in [50.0, 78, 106] { prop.bar(x, 26, x, 62, 1.6, gold, z: 2) }
        prop.ball(30, 44, 9, 19, iron, z: 2)
        prop.ball(27, 44, 4, 4, gold, z: 3)
        prop.bar(46, 26, 44, 9, 5, black, z: 3, end: 7)
        prop.block(35, 3, 18, 7, gold, z: 4, bevel: 1.5)
        prop.ball(84, 25, 11, 9, gold, z: 3)
        prop.ball(34, 24, 5, 5, glass, z: 4)
        prop.block(24, 58, 144, 8, red, z: 3)
        prop.face([(6, 76), (24, 60), (26, 76)], gold, z: 3, tilt: (-0.4, 0.3))
        for (x, r) in [(46.0, 9.0), (78, 14), (110, 14), (146, 11)] {
            let y: Double = 80 - r
            prop.disc(x, y, r, iron, z: 5, tone: -1)
            prop.disc(x, y, r - 3, black, z: 6)
            prop.ball(x, y, 3, 3, gold, z: 8)
            prop.bar(x - r + 4, y, x + r - 4, y, 0.9, iron, z: 7)
            prop.bar(x, y - r + 4, x, y + r - 4, 0.9, iron, z: 7)
        }
        prop.bar(78, 66, 110, 66, 1.6, gold, z: 9)
        return prop.image()
    }

    static func carriage(color: UInt32) -> PixelImage {
        var prop = Prop(190, 74)
        let body = prop.paint(color), trim = prop.paint(0xF2B23A), roof = prop.paint(0xD6E0F6)
        let iron = prop.paint(0x55556E), glass = prop.paint(0xFFE29A, glows: true)
        let dark = prop.paint(0x241A2C, flat: true), shade = prop.paint(0x8A5A6A, flat: true)
        prop.bar(8, 12, 182, 12, 7, roof, z: 1)
        prop.block(4, 14, 182, 44, body, z: 2, bevel: 3)
        prop.rect(6, 44, 178, 3, trim, z: 3, tilt: (0, 0.5))
        var x: Double = 14
        var i = 0
        while x < 170 {
            prop.rect(x - 1, 21, 22, 19, dark, z: 3)
            prop.rect(x + 1, 23, 18, 15, glass, z: 4)
            if i % 3 != 2 {
                // Someone waiting to leave.
                prop.ball(x + 9, 33, 4, 4.2, shade, z: 5)
                prop.rect(x + 3, 35, 12, 3, shade, z: 5)
            }
            x += 28
            i += 1
        }
        for wheel in [26.0, 50, 140, 164] {
            prop.disc(wheel, 63, 9.5, iron, z: 4, tone: -1)
            prop.disc(wheel, 63, 4, trim, z: 5)
        }
        return prop.image()
    }

    static func steam(frame: Int) -> PixelImage {
        var prop = Prop(60, 72)
        let cloud = prop.paint(0xC8CCE8)
        for puff in 0..<4 {
            let age: Int = (puff * 3 + frame) % 12
            let t: Double = Double(age) / 12
            let r: Double = 5 + t * 8
            prop.ball(14 + t * 24, 62 - t * 48, r, r * 0.85, cloud, z: puff)
        }
        return prop.image(outline: false)
    }

    static func ship() -> PixelImage {
        var prop = Prop(168, 92)
        let hull = prop.paint(0x5A4694), red = prop.paint(0xD8505A), white = prop.paint(0xEDE8F8)
        let funnel = prop.paint(0xF2A62E), iron = prop.paint(0x3A3460)
        let glass = prop.paint(0xFFE29A, glows: true)
        prop.bar(40, 44, 40, 4, 1.4, iron)
        prop.face([(41, 6), (60, 11), (41, 17)], red, z: 1)
        prop.block(58, 40, 74, 22, white, z: 1)
        prop.block(72, 28, 46, 14, white, z: 1)
        prop.rect(88, 6, 18, 24, funnel, z: 2, round: 0.9)
        prop.rect(88, 9, 18, 6, iron, z: 3, round: 0.9)
        prop.face([(8, 58), (160, 58), (142, 86), (28, 86)], hull, z: 3, round: 0.45)
        prop.face([(21, 74), (149, 74), (142, 86), (28, 86)], red, z: 4, round: 0.45)
        for x in stride(from: 64, through: 122, by: 12) {
            prop.rect(Double(x), 47, 6, 6, glass, z: 5)
        }
        for x in stride(from: 36, through: 132, by: 16) { prop.ball(Double(x), 66, 2.6, 2.6, glass, z: 5) }
        return prop.image()
    }

    static func lighthouse() -> PixelImage {
        var prop = Prop(44, 128)
        let red = prop.paint(0xD8505A), white = prop.paint(0xEDE8F8), iron = prop.paint(0x3A3460)
        let glass = prop.paint(0xFFF0B0, glows: true), rock = prop.paint(0x4A5A8E)
        prop.ball(22, 126, 21, 10, rock, z: 1)
        for i in 0..<5 {
            let top: Double = 30 + Double(i) * 18
            let inner: Double = 8 + Double(i), outer: Double = 9 + Double(i)
            prop.face([(22 - inner, top), (22 + inner, top), (22 + outer, top + 18), (22 - outer, top + 18)],
                      i % 2 == 0 ? red : white, round: 0.9)
        }
        prop.block(10, 27, 24, 5, iron, z: 2)
        prop.rect(14, 15, 16, 12, glass, z: 2)
        prop.rect(21, 15, 2, 12, iron, z: 3)
        prop.face([(10, 16), (22, 4), (34, 16)], red, z: 3, tilt: (-0.1, 0.4))
        prop.ball(22, 4, 2, 2, iron, z: 4)
        return prop.image()
    }

    /// A gear turned `turn` radians. With fifteen teeth and five holes it looks the same
    /// again after a fifth of a turn.
    static func gear(radius: Int, color: UInt32, turn: Double, teeth: Int = 15) -> PixelImage {
        let r = Double(radius)
        let tooth: Double = max(4, r * 0.17)
        let size = Int((r + tooth) * 2) + 4
        var prop = Prop(size, size)
        let metal = prop.paint(color), hole = prop.paint(0x2A1622, flat: true)
        let c = Double(size) / 2
        let half: Double = Double.pi / Double(teeth) * 0.6
        for i in 0..<teeth {
            let a: Double = Double(i) / Double(teeth) * 2 * Double.pi + turn
            func point(_ angle: Double, _ d: Double) -> (Double, Double) {
                (c + cosine(angle) * d, c + sine(angle) * d)
            }
            prop.face([point(a - half, r - 2), point(a - half * 0.55, r + tooth), point(a + half * 0.55, r + tooth),
                       point(a + half, r - 2)], metal, tilt: (cosine(a) * 0.55, 0.15 - sine(a) * 0.55))
        }
        prop.ball(c, c, r, r, metal, tone: -1)
        prop.disc(c, c, r * 0.8, metal, z: 2)
        for i in 0..<5 {
            let a: Double = Double(i) / 5 * 2 * Double.pi + turn
            prop.disc(c + cosine(a) * r * 0.49, c + sine(a) * r * 0.49, max(2, r * 0.17), hole, z: 4)
        }
        prop.ball(c, c, max(3, r * 0.22), max(3, r * 0.22), metal, z: 5, tone: 1)
        prop.disc(c, c, max(1.5, r * 0.08), hole, z: 7)
        return prop.image()
    }

    /// The pendulum, swung `angle` radians from hanging straight.
    static func pendulum(angle: Double, length: Double) -> PixelImage {
        let width = Int(length * 0.7) + 48
        var prop = Prop(width, Int(length) + 26)
        let brass = prop.paint(0xE0A038), iron = prop.paint(0x8A6A50)
        let pivot = Double(width) / 2
        let x: Double = pivot + sine(angle) * length, y: Double = cosine(angle) * length
        prop.bar(pivot, 2, x, y, 2.4, iron)
        prop.ball(x, y, 19, 19, brass, z: 2)
        prop.disc(x, y, 12, brass, z: 4, tilt: (0.25, 0.25))
        prop.ball(x, y, 5, 5, brass, z: 6, tone: 1)
        return prop.image()
    }
}
