import AfterblowEngine

/// What flies about when the tool of somebody's trade lands: letters, flour, gears, bubbles.
/// Drawn in code like the other sparks, and centred on the blow.
extension EffectArt {
    public static let flourishFrames = 10
    /// Sixtieths of a second each picture lasts.
    public static let flourishPace = 3

    /// `big` belongs to the end of a surge.
    public static func flourish(_ who: FighterID, big: Bool, frame: Int) -> PixelImage {
        let size = big ? 440 : 250, c = Double(size) / 2
        var image = PixelImage(width: size, height: size)
        let t = Double(min(flourishFrames - 1, max(0, frame))) + 1
        var dice = Dice(seed: UInt64(300 + (FighterID.allCases.firstIndex(of: who) ?? 0)))
        for k in 0..<(big ? 32 : 12) {
            // Mostly upwards, slowed by the air and pulled down again.
            let a = dice.range(-0.35...3.5), speed = big ? dice.range(9...27) : dice.range(8...15), brake = 1 - 0.04 * t
            let x = c + cosine(a) * speed * t * brake, y = c - sine(a) * speed * t * brake + 0.62 * t * t
            let s = (big ? dice.range(8...16) : dice.range(6.5...11)) * (t < 2 ? 0.75 : t > 7 ? 1 - (t - 7) * 0.24 : 1)
            piece(of: who, k, on: &image, x, y, s, dice.range(0...6.28) + dice.range(-0.5...0.5) * t)
        }
        return image
    }

    private static let ink = Tint(0x1A1030)

    /// One of them, about `s` pixels from the middle to the edge and turned by `a`.
    private static func piece(of who: FighterID, _ k: Int, on image: inout PixelImage, _ x: Double, _ y: Double, _ s: Double, _ a: Double) {
        func at(_ along: Double, _ across: Double) -> (Double, Double) {
            (x + cosine(a) * along - sine(a) * across, y + sine(a) * along + cosine(a) * across)
        }
        func line(_ from: (Double, Double), _ to: (Double, Double), _ wide: Double, _ tint: Tint) {
            let p = at(from.0, from.1), q = at(to.0, to.1)
            stroke(&image, p.0, p.1, q.0, q.1, wide, tint)
        }
        /// A card of some size with a dark rim.
        func card(_ long: Double, _ tall: Double, _ tint: Tint) {
            slab(&image, x, y, long + 1.4, tall + 1.4, a, ink)
            slab(&image, x, y, long, tall, a, tint)
        }
        func dot(_ r: Double, _ tint: Tint, _ along: Double = 0, _ across: Double = 0) {
            let p = at(along, across)
            disc(&image, p.0, p.1, r, tint)
        }
        switch who {
        case .juno:
            card(s, s * 0.66, Tint(k % 4 == 0 ? 0xD8E8FF : 0xFFF4DC))
            line((-s, -s * 0.62), (0, s * 0.12), 1.8, Tint(0xB8946A))
            line((s, -s * 0.62), (0, s * 0.12), 1.8, Tint(0xB8946A))
            dot(s * 0.24, Tint(0xE8403A), 0, s * 0.12)
        case .bram:
            if k % 4 == 0 {
                dot(s * 0.86, ink)
                dot(s * 0.72, Tint(0xC87A34))
                dot(s * 0.40, Tint(0xF2B868), -s * 0.18, -s * 0.2)
            } else {
                dot(s * 0.95, Tint(0xE6D8C4).opacity(0.75))
                dot(s * 0.68, Tint(0xFFFFFF).opacity(0.95), -s * 0.15, -s * 0.18)
            }
        case .sable:
            for tooth in 0..<4 {
                let turn = a + Double(tooth) * Double.pi / 4
                slab(&image, x, y, s * 1.02, s * 0.24, turn, ink)
                slab(&image, x, y, s * 0.90, s * 0.15, turn, Tint(0xF0B83A))
            }
            dot(s * 0.74, ink)
            dot(s * 0.62, Tint(k % 3 == 0 ? 0xC9CEDC : 0xF0B83A))
            dot(s * 0.26, ink)
        case .rook:
            if k % 5 == 0 { card(s * 0.8, s * 1.05, Tint(0xD83838)) } else {
                card(s * 0.7, s, Tint(0xFFFDF2))
                for row in [-0.5, -0.1, 0.3] { line((-s * 0.45, s * row), (s * 0.45, s * row), 1.4, Tint(0x9AA0B4)) }
            }
        case .mika:
            if k % 3 == 0 {
                dot(s * 0.78, ink)
                dot(s * 0.66, Tint(0xFFD23A))
                dot(s * 0.28, Tint(0xFFFFFF))
            } else {
                rays(of: 4, &image, x, y, s * 1.25, s * 0.42, a, Tint(k % 2 == 0 ? 0x58F0C8 : 0xFF6FB0))
            }
        case .ines:
            let color = Tint(k % 3 == 0 ? 0xFF8CE0 : 0x8CFF6A)
            dot(s * 0.95, color.opacity(0.42))
            ring(&image, x, y, s * 0.95, s * 0.95, 1.9, color)
            disc(&image, x - s * 0.34, y - s * 0.36, s * 0.24, Tint(0xFFFFFF))
        case .tobias:
            if k % 5 == 0 {
                // A few scales.
                dot(s * 0.62, ink)
                dot(s * 0.50, Tint(0xDCEBFF))
                dot(s * 0.30, Tint(0x7CB4E8), s * 0.12, 0)
            } else { drop(&image, x, y, s, Tint(0x2E7CE0), Tint(0x9CE0FF)) }
        case .vesper:
            card(s * 0.68, s, Tint(k % 4 == 0 ? 0x7A3AD0 : 0xFFFFFF))
            rays(of: 4, &image, x, y, s * 0.55, s * 0.32, a, Tint(k % 4 == 0 ? 0xFFD23A : k % 2 == 0 ? 0xE8304A : 0x201838))
        case .kato:
            for (wide, tint) in [(s * 0.62, Tint(0x1E8CE0)), (s * 0.24, Tint(0xF0FFFF))] {
                line((-s * 1.2, -s * 0.2), (-s * 0.1, s * 0.35), wide, tint)
                line((-s * 0.1, s * 0.35), (s * 0.1, -s * 0.35), wide, tint)
                line((s * 0.1, -s * 0.35), (s * 1.2, s * 0.2), wide, tint)
            }
        case .nova:
            rays(of: 5, &image, x, y, s * 1.25, s * 0.55, a, Tint(k % 3 == 0 ? 0x8D9BFF : 0xFFE27A))
            dot(s * 0.34, Tint(0xFFFFFF))
        case .wen:
            let color = Tint(k % 3 == 0 ? 0x7CD85A : 0xFF9CC0)
            for (share, tint) in [(1.0, ink), (0.80, color)] {
                dot(s * 0.52 * share, tint, -s * 0.28)
                dot(s * 0.44 * share, tint, s * 0.18)
                dot(s * 0.24 * share, tint, s * 0.62)
            }
            line((-s * 0.6, 0), (s * 0.7, 0), 1.4, color.mixed(with: Tint(0xFFFFFF), 0.6))
        case .dex:
            let tint = Tint([0xFF57B0, 0x5CE8FF, 0xFFE23A][k % 3])
            for (wide, color) in [(1.0, ink), (0.62, tint)] {
                disc(&image, x - s * 0.3, y + s * 0.6, s * 0.36 + wide * 1.6, color)
                stroke(&image, x + s * 0.02, y + s * 0.6, x + s * 0.02, y - s * 0.95, 2.4 + wide * 2.4, color)
                stroke(&image, x + s * 0.02, y - s * 0.90, x + s * 0.72, y - s * 0.35, 2.4 + wide * 2.4, color)
            }
        case .ysolde:
            if k % 4 == 0 { card(s * 0.9, s * 0.24, Tint(0xE03A4A)) } else {
                rays(of: 4, &image, x, y, s * 1.7, s * 0.22, a, Tint(0xC8D8FF))
                dot(s * 0.26, Tint(0xFFFFFF))
            }
        case .bolt:
            if k % 3 == 0 {
                card(s * 0.8, s * 0.62, Tint(0xF2414A))
                line((-s * 0.45, 0), (s * 0.45, 0), 2.2, Tint(0xFFFFFF))
            } else {
                rays(of: 6, &image, x, y, s * 1.02, s * 0.62, a, ink)
                rays(of: 6, &image, x, y, s * 0.86, s * 0.52, a, Tint(0xB8C4D8))
                dot(s * 0.34, ink)
            }
        case .odile:
            if k % 4 == 0 {
                ring(&image, x, y, s + 1.4, s + 1.4, s * 0.62 + 1.4, ink)
                ring(&image, x, y, s, s, s * 0.52, Tint(0xFFFFFF))
                for side in 0..<4 {
                    let turn = a + Double(side) * Double.pi / 2
                    disc(&image, x + cosine(turn) * s * 0.73, y + sine(turn) * s * 0.73, s * 0.26, Tint(0xE8403A))
                }
            } else {
                dot(s * 0.80, Tint(0x54B8E8).opacity(0.8))
                dot(s * 0.56, Tint(0xF2FCFF), -s * 0.16, -s * 0.16)
            }
        case .pim:
            let tint = Tint([0xFF5A4A, 0xFFD23A, 0x4CB4F4, 0x7CD85A][k % 4])
            line((0, s * 0.9), (-s * 0.5, s * 1.9), 1.8, Tint(0xFFF6D8))
            for (reach, color) in [(1.0, ink), (0.82, tint)] {
                triangle(&image, at(0, -s * reach), at(s * 0.72 * reach, -s * 0.1), at(0, s * 1.1 * reach), color)
                triangle(&image, at(0, -s * reach), at(-s * 0.72 * reach, -s * 0.1), at(0, s * 1.1 * reach), reach < 1 ? color.mixed(with: Tint(0xFFFFFF), 0.45) : color)
            }
        case .ash:
            if k % 2 == 0 {
                dot(s, Tint(0xC4D4E8).opacity(0.9))
                dot(s * 0.74, Tint(0xFFFFFF), -s * 0.16, -s * 0.18)
            } else {
                dot(s * 0.62, Tint(0xE8401E))
                dot(s * 0.42, Tint(0xFFA02E))
                dot(s * 0.20, Tint(0xFFF2B0))
            }
        case .silas:
            // Turning over as it falls.
            let flat = max(0.22, abs(cosine(a * 1.7)))
            oval(&image, x, y, s * 0.92 * flat + 1.4, s * 0.92 + 1.4, ink)
            oval(&image, x, y, s * 0.92 * flat, s * 0.92, Tint(0xE09A1E))
            oval(&image, x, y, s * 0.66 * flat, s * 0.66, Tint(0xFFD85A))
        case .lumen:
            dot(s * 1.1, Tint(0xFF9A2E).opacity(0.30))
            dot(s * 0.66, Tint(0xFFC65C).opacity(0.85))
            dot(s * 0.32, Tint(0xFFFBE0))
        case .warden:
            for (wide, tint) in [(s * 0.62, ink), (s * 0.32, Tint(0xFFD24A))] {
                switch k % 3 {
                case 0:
                    line((-s * 0.6, -s), (s * 0.6, s), wide, tint)
                    line((s * 0.6, -s), (-s * 0.6, s), wide, tint)
                case 1:
                    line((-s * 0.6, -s), (0, s), wide, tint)
                    line((s * 0.6, -s), (0, s), wide, tint)
                default:
                    line((0, -s), (0, s), wide, tint)
                }
            }
        }
    }

    // MARK: Dizzy

    public static let dizzyFrames = 8

    /// Three stars going round above somebody's head. The last picture leads back to the first.
    public static func dizzy(frame: Int) -> PixelImage {
        var image = PixelImage(width: 104, height: 44)
        let turn = Double(frame % dizzyFrames) / Double(dizzyFrames) * 2 * Double.pi / 3
        let stars = (0..<3).map { turn + Double($0) * 2 * Double.pi / 3 }.sorted { sine($0) < sine($1) }
        for a in stars {
            // Those behind the head are smaller and further up.
            let near = (sine(a) + 1) / 2, x = 52 + cosine(a) * 38, y = 20 + sine(a) * 9, r = 6.5 + 4 * near
            rays(of: 5, &image, x, y, r + 2.2, r * 0.62 + 1.6, -Double.pi / 2, Tint(0x3A2408))
            rays(of: 5, &image, x, y, r, r * 0.5, -Double.pi / 2, Tint(0xE8A01E).mixed(with: Tint(0xFFE05A), near))
        }
        return image
    }

    // MARK: Shapes

    /// A rectangle that may be turned: half its length, half its height.
    static func slab(_ image: inout PixelImage, _ x: Double, _ y: Double, _ long: Double, _ tall: Double, _ a: Double, _ tint: Tint) {
        let c = cosine(a), s = sine(a)
        func at(_ u: Double, _ v: Double) -> (Double, Double) { (x + c * u - s * v, y + s * u + c * v) }
        triangle(&image, at(-long, -tall), at(long, -tall), at(long, tall), tint)
        triangle(&image, at(-long, -tall), at(long, tall), at(-long, tall), tint)
    }

    /// A star: `long` to its tips, `wide` to the corners between them.
    static func rays(
        of points: Int, _ image: inout PixelImage, _ x: Double, _ y: Double, _ long: Double, _ wide: Double, _ turn: Double, _ tint: Tint
    ) {
        let step = Double.pi / Double(points)
        func at(_ a: Double, _ r: Double) -> (Double, Double) { (x + cosine(a) * r, y + sine(a) * r) }
        for p in 0..<points {
            let a = turn + Double(p) * 2 * step
            triangle(&image, at(a, long), at(a - step, wide), (x, y), tint)
            triangle(&image, at(a, long), at(a + step, wide), (x, y), tint)
        }
    }

    static func oval(_ image: inout PixelImage, _ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ tint: Tint) {
        guard rx > 0, ry > 0 else { return }
        let lowY = max(0, Int(cy - ry)), highY = min(image.height - 1, Int(cy + ry + 1))
        guard lowY <= highY else { return }
        for y in lowY...highY {
            let dy = (Double(y) + 0.5 - cy) / ry, rest = 1 - dy * dy
            guard rest > 0 else { continue }
            let half = rest.squareRoot() * rx, from = max(0, Int((cx - half).rounded())), to = min(image.width, Int((cx + half).rounded()))
            for x in from..<max(from, to) { image.blend(x, y, tint) }
        }
    }

    private static func drop(_ image: inout PixelImage, _ x: Double, _ y: Double, _ s: Double, _ deep: Tint, _ light: Tint) {
        disc(&image, x, y + s * 0.25, s * 0.66, deep)
        triangle(&image, (x, y - s), (x - s * 0.56, y + s * 0.02), (x + s * 0.56, y + s * 0.02), deep)
        disc(&image, x - s * 0.12, y + s * 0.30, s * 0.40, light)
        disc(&image, x - s * 0.24, y + s * 0.10, s * 0.15, Tint(0xFFFFFF))
    }
}
