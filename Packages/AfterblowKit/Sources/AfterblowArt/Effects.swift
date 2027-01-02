import AfterblowEngine

/// Things that fly, fall and flash. Every picture is centred on the thing it shows and
/// faces right. Lengths are pixels; `ArtScale.density` of them make one unit.
public enum EffectArt {
    // MARK: Things

    /// Projectiles and power-ups, rendered in Blender by `Tools/Blender/things.py`.
    private static let things: ArtFile = {
        do { return try ArtFile(named: "things") } catch { fatalError("The game's small pictures cannot be read: \(error)") }
    }()

    public static let projectileFrames = 6

    public static func projectile(_ visual: Visual, frame: Int) -> PixelImage { thing(visual.rawValue, frame) }

    public static func pickup(_ kind: PickupKind, frame: Int = 0) -> PixelImage { thing("pickup." + kind.rawValue, frame) }

    /// Names that never fly: beams, bursts and the glow of healing are drawn below.
    static let withoutPicture: Set<Visual> = [.none, .lightBeam, .goldBeam, .cyanBeam, .net, .flame, .leaf]

    static func hasPicture(_ name: String) -> Bool { things.actions[name] != nil }

    private static func thing(_ name: String, _ frame: Int) -> PixelImage {
        guard let entry = things.actions[name] else { return PixelImage(width: 1, height: 1) }
        let index = entry[0] + (frame % entry[1] + entry[1]) % entry[1], picture = things.pictures[index]
        // Back to a canvas whose middle is the middle of the thing.
        let half = (x: max(-picture.x, picture.x + picture.width), y: max(-picture.y, picture.y + picture.height))
        var image = PixelImage(width: half.x * 2, height: half.y * 2)
        image.draw(things.image(index), x: half.x + picture.x, y: half.y + picture.y)
        return image
    }

    // MARK: Goods

    /// Perks and things from the shop, rendered by `Tools/Blender/goods.py`.
    private static let goods: ArtFile = {
        do { return try ArtFile(named: "goods") } catch { fatalError("The game's pictures of the goods cannot be read: \(error)") }
    }()

    /// They are square.
    public static let goodSize = 144

    public static func good(_ perk: Perk) -> PixelImage { good(perk.rawValue) }
    public static func good(_ extra: Extra) -> PixelImage { good(extra.rawValue) }

    static func hasGood(_ name: String) -> Bool { goods.actions[name] != nil }

    private static func good(_ name: String) -> PixelImage {
        var image = PixelImage(width: goodSize, height: goodSize)
        guard let entry = goods.actions[name] else { return image }
        let picture = goods.pictures[entry[0]]
        image.draw(goods.image(entry[0]), x: goodSize / 2 + picture.x, y: goodSize / 2 + picture.y)
        return image
    }

    // MARK: Beams

    public static let beamFrames = 6

    /// A beam leaving the hands. The picture's left edge is where it starts.
    public static func beam(_ visual: Visual, length: Int, frame: Int) -> PixelImage {
        let height = 72, mid = Double(height) / 2, long = Double(max(1, length))
        var image = PixelImage(width: max(1, length), height: height)
        let (edge, body, light): (UInt32, UInt32, UInt32) = switch visual {
        case .water: (0x2268C8, 0x4CB4F4, 0xE6FAFF)
        case .cyanBeam: (0x1480C0, 0x54E4FF, 0xF4FFFF)
        case .lightBeam: (0xF0C050, 0xFFEE9A, 0xFFFFF0)
        default: (0xF08A2A, 0xFFC93A, 0xFFFBE0)
        }
        let turn = Double(frame) / Double(beamFrames) * 2 * Double.pi
        for x in 0..<image.width {
            let t = Double(x) / long
            var half: Double
            if visual == .lightBeam {
                // A torch beam widens and fades.
                half = 6 + t * 24
            } else {
                half = 18 + 3.4 * sine(Double(x) * 0.105 - turn) + 1.8 * sine(Double(x) * 0.27 - turn * 2)
                if x < 26 { half *= 0.55 + 0.45 * (Double(x) / 26).squareRoot() }
                if length - x < 24 { half *= (Double(length - x) / 24).squareRoot() }
            }
            for y in 0..<height {
                let off = Double(y) + 0.5 - mid, d = abs(off) / max(0.5, half)
                guard d <= 1 else { continue }
                let ripple = 0.08 * sine(Double(x) * 0.16 - turn * 2 + off * 0.3)
                var color = d + ripple < 0.36 ? light : d + ripple < 0.74 ? body : edge
                // Brighter threads run along it.
                if visual != .lightBeam, d > 0.36, (Int(off * 1.3 + 40) + Int(sine(Double(x) * 0.05 - turn) * 4)) % 9 == 0 { color = light }
                let alpha = visual == .lightBeam ? (1 - t * 0.8) * (d < 0.36 ? 0.75 : 0.5) : d < 0.74 ? 1 : 0.82
                image.blend(x, y, Tint(color).opacity(alpha))
            }
            if visual != .lightBeam, (x + frame * 9) % 17 < 3 {
                let lift = Int(half) + 2 + (x + frame * 5) % 5
                for side in [-1, 1] { image.blend(x, Int(mid) + side * lift, Tint(light)) }
            }
        }
        if visual != .lightBeam {
            // Where it leaves the hands.
            let r = 25 + 2 * sine(turn)
            disc(&image, 4, mid, r, Tint(edge).opacity(0.7))
            disc(&image, 4, mid, r * 0.74, Tint(body))
            disc(&image, 4, mid, r * 0.44, Tint(light))
        }
        return image
    }

    // MARK: Bursts

    public static let burstFrames = 8

    /// An eruption around the attacker, centred on the middle of its box.
    public static func burst(_ visual: Visual, radius: Int, frame: Int) -> PixelImage {
        let size = radius * 2 + 72, c = Double(size) / 2
        var image = PixelImage(width: size, height: size)
        let i = min(burstFrames - 1, max(0, frame)), t = Double(i + 1) / Double(burstFrames)
        let r = Double(radius + 24) * (1 - (1 - t) * (1 - t) * (1 - t) * 0.92)
        let fade = t < 0.6 ? 1.0 : max(0, 1 - (t - 0.6) * 2.4)
        var dice = Dice(seed: 83)
        switch visual {
        case .flame:
            for k in 0..<110 {
                let a = dice.unit() * 2 * Double.pi, d = r * (0.28 + 0.72 * dice.unit())
                let s = (5 + 11 * dice.unit()) * (1.25 - t * 0.85), rise = t * (10 + 26 * dice.unit())
                let x = c + cosine(a) * d, y = c + sine(a) * d * 0.94 - rise
                if t > 0.7, k % 3 == 0 {
                    disc(&image, x, y, s * 0.8, Tint(0x4A3040).opacity(0.55 * fade))
                    continue
                }
                disc(&image, x, y, s, Tint(0xD9341E).opacity(0.92 * fade))
                disc(&image, x, y + s * 0.18, s * 0.68, Tint(0xFF8A1E).opacity(fade))
                disc(&image, x, y + s * 0.30, s * 0.40, Tint(0xFFD23A).opacity(fade))
                disc(&image, x, y + s * 0.36, s * 0.18, Tint(0xFFF8D0).opacity(fade))
            }
        case .net:
            let rope = Tint(0xE8D8A8).opacity(fade), knot = Tint(0xA88A54).opacity(fade)
            for k in 0..<14 {
                let a = Double(k) / 14 * 2 * Double.pi
                stroke(&image, c, c, c + cosine(a) * r, c + sine(a) * r * 0.86, 2, rope)
            }
            for k in [0.30, 0.52, 0.76, 1.0] {
                ring(&image, c, c, r * k, r * k * 0.86, 2.4, rope)
                for j in 0..<14 {
                    let a = Double(j) / 14 * 2 * Double.pi
                    disc(&image, c + cosine(a) * r * k, c + sine(a) * r * k * 0.86, k == 1 ? 4.5 : 2.6, k == 1 ? Tint(0x5C6A94).opacity(fade) : knot)
                }
            }
        case .soundRing:
            for (k, color) in [(1.0, 0xFF3FA0), (0.80, 0x5CE8FF), (0.60, 0xFFE23A), (0.40, 0xB46CFF)] as [(Double, UInt32)] {
                let wave = 1 + 0.03 * sine(t * 20 + k * 9)
                ring(&image, c, c, r * k * wave, r * k * wave, 7.5 * (1.15 - t * 0.6), Tint(color).opacity(fade))
                ring(&image, c, c, r * k * wave - 1.5, r * k * wave - 1.5, 2, Tint(0xFFFFFF).opacity(0.9 * fade))
            }
            for k in 0..<18 {
                let a = Double(k) / 18 * 2 * Double.pi + 0.1, d = r * (0.92 + 0.16 * dice.unit())
                star(&image, c + cosine(a) * d, c + sine(a) * d, 4, 7, 2, a, Tint(0xFFF6C0).opacity(fade))
            }
        case .blast:
            // Time itself, pushed away: two rings, hour marks and hands.
            disc(&image, c, c, r * 0.94, Tint(0x5A34C0).opacity(0.26 * fade))
            ring(&image, c, c, r, r, 8, Tint(0x6A3CE0).opacity(0.9 * fade))
            ring(&image, c, c, r * 0.90, r * 0.90, 4, Tint(0xFFC83A).opacity(fade))
            for k in 0..<12 {
                let a = Double(k) / 12 * 2 * Double.pi, long = k % 3 == 0 ? 0.60 : 0.70
                stroke(&image, c + cosine(a) * r * long, c + sine(a) * r * long, c + cosine(a) * r * 0.84, c + sine(a) * r * 0.84,
                       k % 3 == 0 ? 5 : 3, Tint(0xFFF6D8).opacity(fade))
            }
            stroke(&image, c, c, c, c - r * 0.60, 4, Tint(0xFFF6D8).opacity(fade))
            stroke(&image, c, c, c - r * 0.07, c - r * 0.40, 6, Tint(0xFFF6D8).opacity(fade))
            disc(&image, c, c, 6, Tint(0xFFC83A).opacity(fade))
        default:
            // Daybreak.
            disc(&image, c, c, r * 0.74, Tint(0xFFB02E).opacity(0.38 * fade))
            var spikes: [(Double, Double)] = []
            for k in 0..<20 { spikes.append((Double(k) / 20 * 2 * Double.pi + t * 0.5, r * (k % 2 == 0 ? 1.0 : 0.72))) }
            burstStar(&image, c, c, spikes, r * 0.44, Tint(0xFFD24A).opacity(0.95 * fade))
            burstStar(&image, c, c, spikes.map { ($0.0, $0.1 * 0.76) }, r * 0.34, Tint(0xFFF0A0).opacity(fade))
            disc(&image, c, c, r * 0.33, Tint(0xFFFFFF).opacity(fade))
        }
        return image
    }

    // MARK: Sparks

    public enum Spark: Sendable, Hashable, CaseIterable {
        case hit, heavy, block, counter, clash, dust, heal, warp, echo, pickup, sting, slow
        /// The floor shakes.
        case quake

        /// Whether it takes on the colours of whoever has landed the blow.
        var isDressed: Bool { self == .hit || self == .heavy || self == .counter }

        public var frames: Int {
            switch self {
            case .hit, .block, .clash: 6
            case .slow: 12
            default: 8
            }
        }

        /// Sixtieths of a second each picture lasts.
        public var pace: Int {
            switch self {
            case .dust, .heal: 3
            case .slow: 5
            default: 2
            }
        }
    }

    /// `dress`: what whoever lands the blow is wearing. The sets from the shop have sparks of their own.
    public static func spark(_ kind: Spark, frame: Int, dress: ColorSet = .first) -> PixelImage {
        let i = min(kind.frames - 1, max(0, frame)), t = Double(i + 1) / Double(kind.frames)
        let fade = t < 0.55 ? 1.0 : max(0, 1 - (t - 0.55) * 1.9)
        let own = glitter(dress)
        switch kind {
        case .hit:
            return impact(size: 128, reach: 46, points: 9, t: t, fade: fade, seed: 5, hot: own?.hot ?? 0xFF8A1E, warm: own?.warm ?? 0xFFD84A, flat: 0.92, dress: dress)
        case .heavy:
            return impact(size: 232, reach: 92, points: 13, t: t, fade: fade, seed: 9, hot: own?.hot ?? 0xFF4A1E, warm: own?.warm ?? 0xFFB82E, flat: 0.86,
                          ringed: true, dress: dress)
        case .counter:
            return impact(size: 232, reach: 96, points: 8, t: t, fade: fade, seed: 14, hot: own?.hot ?? 0xE8203A, warm: own?.warm ?? 0xFF7A8A, flat: 0.95,
                          ringed: true, dress: dress)
        case .quake:
            // A ring along the floor, and bits of it that jump up.
            var image = PixelImage(width: 300, height: 112)
            let wide = 36 + 110 * (1 - (1 - t) * (1 - t))
            ring(&image, 150, 82, wide, wide * 0.14 + 3, 5.5 * (1.2 - t), Tint(0xF6EEDC).opacity(fade))
            var dice = Dice(seed: 91)
            for k in 0..<13 {
                let side = dice.range(-1...1), up = dice.range(20...58), high = up * 4 * t * (1 - t) * 1.2
                let s = dice.range(3...7) * (1.15 - t * 0.7), x = 150 + side * wide * 0.86
                slab(&image, x, 82 - high, s + 1.2, s * 0.8 + 1.2, side * 6 * t, Tint(0x2A2238).opacity(fade))
                slab(&image, x, 82 - high, s, s * 0.8, side * 6 * t, Tint(k % 3 == 0 ? 0xE8DCC4 : 0xA89CB4).opacity(fade))
            }
            return image
        case .clash: return impact(size: 128, reach: 48, points: 8, t: t, fade: fade, seed: 21, hot: 0x2E7CF0, warm: 0x9CE4FF, flat: 1)
        case .block:
            // A shell of light that bends under the blow.
            var image = PixelImage(width: 112, height: 128)
            let r = 34 + 20 * t, cx = 40.0, cy = 64.0
            for y in 0..<image.height {
                for x in 0..<image.width {
                    let dx = Double(x) + 0.5 - cx, dy = (Double(y) + 0.5 - cy) * 0.9
                    let d = (dx * dx + dy * dy).squareRoot(), thick = 13 * (1.1 - t)
                    guard dx > abs(dy) * 0.35 - 6, d < r, d > r - thick else { continue }
                    let k = (r - d) / thick
                    image.blend(x, y, (k < 0.25 ? Tint(0xFFFFFF) : k < 0.6 ? Tint(0x8CD8FF) : Tint(0x2E7CF0)).opacity(fade))
                }
            }
            var dice = Dice(seed: 33)
            for _ in 0..<9 {
                let a = (dice.unit() - 0.5) * 2.2, d = r + 26 * t * dice.unit()
                shard(&image, cx + cosine(a) * d, cy + sine(a) * d, a, 9 * (1.2 - t), 2.6, Tint(0xD8F2FF).opacity(fade))
            }
            return image
        case .dust:
            var image = PixelImage(width: 168, height: 64)
            for (side, start, big, delay) in [(-1.0, 8.0, 13.0, 0.0), (1, 8, 13, 0), (-1, 20, 10, 0.1), (1, 22, 10, 0.1), (-1, 2, 8, 0.2), (1, 3, 8, 0.2), (0, 0, 9, 0.12)] {
                let q = max(0, t - delay)
                let x = 84 + side * (start + 46 * q), y = 53 - 15 * q * (big / 13)
                let s = big * (0.55 + 0.9 * q) * (t > 0.6 ? 1 - (t - 0.6) * 1.8 : 1)
                disc(&image, x, y, s, Tint(0xB8AFC4).opacity(0.92))
                disc(&image, x - s * 0.18, y - s * 0.22, s * 0.74, Tint(0xDCD6E4).opacity(0.95))
                disc(&image, x - s * 0.30, y - s * 0.38, s * 0.40, Tint(0xF8F6FF))
            }
            return image
        case .heal:
            var image = PixelImage(width: 112, height: 144)
            for (k, spot) in [(-26.0, 30.0), (20.0, 44.0), (-4.0, 12.0), (32.0, 8.0), (-34.0, -4.0), (8.0, 62.0)].enumerated() {
                let x = Int(56 + spot.0), y = Int(72 + spot.1 - t * 52 - Double(k * 3)), s = k % 2 == 0 ? 3 : 2
                for (grow, tint) in [(1, Tint(0x1E8A4A).opacity(fade)), (0, Tint(k % 3 == 0 ? 0xE8FFE0 : 0x7CF08C).opacity(fade))] {
                    image.fill(x: x - s - grow, y: y - s * 3 - grow, width: s * 2 + grow * 2, height: s * 6 + grow * 2, tint)
                    image.fill(x: x - s * 3 - grow, y: y - s - grow, width: s * 6 + grow * 2, height: s * 2 + grow * 2, tint)
                }
            }
            return image
        case .warp:
            var image = PixelImage(width: 144, height: 176)
            var dice = Dice(seed: 19)
            for k in 0..<26 {
                let a = dice.unit() * 2 * Double.pi + t * 1.6, d = 10 + 44 * dice.unit()
                let x = 72 + cosine(a) * d * (0.6 + 0.7 * t), y = 88 + sine(a) * d * 1.35 * (0.6 + 0.6 * t)
                let s = (7 + 9 * dice.unit()) * (1 - t * 0.75)
                disc(&image, x, y, s, Tint(0x4A2A9A).opacity(0.9 * fade))
                disc(&image, x - s * 0.2, y - s * 0.25, s * 0.62, Tint(k % 3 == 0 ? 0xF05AD0 : 0x9A6CF0).opacity(fade))
                disc(&image, x - s * 0.3, y - s * 0.4, s * 0.26, Tint(0xF4E8FF).opacity(fade))
            }
            for _ in 0..<8 { star(&image, 72 + (dice.unit() - 0.5) * 120 * t, 88 + (dice.unit() - 0.5) * 160 * t, 4, 7 * (1.2 - t), 2, 0, Tint(0xFFFFFF).opacity(fade)) }
            return image
        case .echo:
            var image = PixelImage(width: 176, height: 176)
            for (k, tint) in [(1.0, Tint(0x3CC8F0)), (0.78, Tint(0x9FF4FF)), (0.52, Tint(0xFFFFFF))] {
                ring(&image, 88, 88, 86 * t * k, 86 * t * k, 6 * (1.15 - t), tint.opacity(fade * (0.5 + 0.5 * k)))
            }
            return image
        case .sting:
            // Thistles: thin spines that shoot out, and a few petals.
            var image = PixelImage(width: 144, height: 144)
            var dice = Dice(seed: 27)
            for k in 0..<14 {
                let a = (Double(k) + 0.6 * dice.unit()) / 14 * 2 * Double.pi, far = (20 + 34 * dice.unit()) * (0.5 + 0.5 * t)
                shard(&image, 72 + cosine(a) * far, 72 + sine(a) * far, a, 17 * (1.2 - t), 3.4 * (1.2 - t) + 0.6,
                      Tint(k % 3 == 0 ? 0xF4FFC8 : k % 3 == 1 ? 0x8CE84A : 0xE85AD8).opacity(fade))
            }
            for _ in 0..<7 {
                let a = dice.unit() * 2 * Double.pi, d = 14 + 40 * t * (0.6 + 0.4 * dice.unit())
                disc(&image, 72 + cosine(a) * d, 72 + sine(a) * d, 4.6 * (1.15 - t), Tint(0xE85AD8).opacity(fade))
                disc(&image, 71 + cosine(a) * d, 71 + sine(a) * d, 2.2 * (1.15 - t), Tint(0xFFD0F8).opacity(fade))
            }
            return image
        case .slow:
            // The face of a clock round the whole body, and a hand that takes its time.
            var image = PixelImage(width: 184, height: 184)
            let shade = Tint(0x2A3A78).opacity(0.75), light = Tint(0xBFD4FF)
            ring(&image, 92, 92, 88, 88, 7, shade)
            ring(&image, 92, 92, 86, 86, 3, light)
            for k in 0..<12 {
                let a = Double(k) / 12 * 2 * Double.pi, from = k % 3 == 0 ? 68.0 : 74
                stroke(&image, 92 + cosine(a) * from, 92 + sine(a) * from, 92 + cosine(a) * 80, 92 + sine(a) * 80, k % 3 == 0 ? 4 : 2.4, light)
            }
            let at = Double(i) / Double(kind.frames) * 2 * Double.pi - Double.pi / 2
            stroke(&image, 92 + cosine(at) * 50, 92 + sine(at) * 50, 92 + cosine(at) * 80, 92 + sine(at) * 80, 7, shade)
            stroke(&image, 92 + cosine(at) * 50, 92 + sine(at) * 50, 92 + cosine(at) * 79, 92 + sine(at) * 79, 3.4, Tint(0xFFFFFF))
            return image
        case .pickup:
            var image = PixelImage(width: 128, height: 128)
            ring(&image, 64, 64, 14 + 44 * t, 14 + 44 * t, 5 * (1.1 - t), Tint(0xFFF0A0).opacity(fade))
            for p in 0..<10 {
                let a = Double(p) / 10 * 2 * Double.pi + t * 0.6, r = 14 + t * 44
                star(&image, 64 + cosine(a) * r, 64 + sine(a) * r, 4, (p % 2 == 0 ? 11 : 7) * (1.15 - t), 2.2, a, Tint(p % 2 == 0 ? 0xFFFFFF : 0xFFD23A).opacity(fade))
            }
            return image
        }
    }

    /// A blow landing: a white-hot star, shards that fly off and, for the big ones, a ring.
    private static func impact(
        size: Int, reach: Double, points: Int, t: Double, fade: Double, seed: UInt64, hot: UInt32, warm: UInt32, flat: Double,
        ringed: Bool = false, dress: ColorSet = .first
    ) -> PixelImage {
        var image = PixelImage(width: size, height: size)
        let c = Double(size) / 2
        var dice = Dice(seed: seed)
        // Bursts open at once, then thins out from the middle.
        let open = 1 - (1 - t) * (1 - t), r = reach * (0.55 + 0.45 * open), hollow = max(0, (t - 0.45) / 0.55)
        if ringed {
            ring(&image, c, c, reach * (0.30 + 0.88 * open), reach * (0.30 + 0.88 * open) * flat, 9 * (1.05 - t), Tint(warm).opacity(0.85 * fade))
            ring(&image, c, c, reach * (0.24 + 0.80 * open), reach * (0.24 + 0.80 * open) * flat, 3, Tint(0xFFFFFF).opacity(0.8 * fade))
        }
        var spikes: [(Double, Double)] = []
        for p in 0..<points {
            let a = (Double(p) + 0.3 * (dice.unit() - 0.5)) / Double(points) * 2 * Double.pi + 0.3
            spikes.append((a, r * (p % 2 == 0 ? 0.92 : 0.60) * (0.86 + 0.28 * dice.unit())))
        }
        if t < 0.8 {
            burstStar(&image, c, c, spikes, r * 0.30, Tint(hot).opacity(fade), hollow: r * 0.55 * hollow)
            burstStar(&image, c, c, spikes.map { ($0.0, $0.1 * 0.80) }, r * 0.24, Tint(warm).opacity(fade), hollow: r * 0.55 * hollow)
            burstStar(&image, c, c, spikes.map { ($0.0, $0.1 * 0.56) }, r * 0.18, Tint(0xFFFFFF).opacity(fade), hollow: r * 0.55 * hollow)
        }
        for k in 0..<(points + 5) {
            let a = dice.unit() * 2 * Double.pi, far = reach * (0.45 + 0.75 * open) * (0.7 + 0.42 * dice.unit())
            shard(&image, c + cosine(a) * far, c + sine(a) * far * flat, a, reach * 0.26 * (1.2 - t), reach * 0.055 * (1.3 - t) + 0.8,
                  Tint(k % 3 == 0 ? 0xFFFFFF : k % 3 == 1 ? warm : hot).opacity(fade))
        }
        guard glitter(dress) != nil else { return image }
        for k in 0..<(ringed ? 16 : 8) {
            let a = dice.unit() * 2 * Double.pi, far = reach * (0.35 + 0.85 * open) * (0.65 + 0.5 * dice.unit())
            let big = reach * (0.10 + 0.07 * dice.unit()) * (1.25 - t), turn = dice.unit() * 6 + t * 2
            crumb(dress, k, on: &image, c + cosine(a) * far, c + sine(a) * far * flat, big, turn, fade)
        }
        return image
    }

    /// The colours of a blow by somebody who wears one of the sets from the shop.
    private static func glitter(_ set: ColorSet) -> (hot: UInt32, warm: UInt32)? {
        switch set {
        case .first, .second: nil
        case .frozen: (0x2E8CF0, 0xBFF0FF)
        case .gold: (0xD98A00, 0xFFE070)
        case .midnight: (0x4A34C8, 0xA99CFF)
        case .ink: (0x120C1C, 0xF2414A)
        case .candy: (0xFF4FA0, 0xFFD8EC)
        case .phosphor: (0x12903A, 0x9CFF9C)
        }
    }

    /// The small things that fly off with it: ice, coins, stars, blots, sprinkles, pixels.
    private static func crumb(
        _ set: ColorSet, _ k: Int, on image: inout PixelImage, _ x: Double, _ y: Double, _ s: Double, _ a: Double, _ fade: Double
    ) {
        switch set {
        case .first, .second: break
        case .frozen:
            for side in 0..<3 {
                let turn = a + Double(side) * Double.pi / 3
                stroke(&image, x - cosine(turn) * s, y - sine(turn) * s, x + cosine(turn) * s, y + sine(turn) * s, 2.2, Tint(0xF2FCFF).opacity(fade))
            }
        case .gold:
            rays(of: 4, &image, x, y, s * 1.5, s * 0.4, a, Tint(k % 2 == 0 ? 0xFFF6C8 : 0xFFC22E).opacity(fade))
        case .midnight:
            rays(of: 5, &image, x, y, s * 1.2, s * 0.5, a, Tint(k % 3 == 0 ? 0xFFFFFF : 0xFFCF5C).opacity(fade))
        case .ink:
            disc(&image, x, y, s * (k % 3 == 0 ? 1.15 : 0.7), Tint(0x0E0A14).opacity(fade))
            disc(&image, x + cosine(a) * s * 1.3, y + sine(a) * s * 1.3, s * 0.4, Tint(k % 4 == 0 ? 0xF2414A : 0x0E0A14).opacity(fade))
        case .candy:
            slab(&image, x, y, s * 1.05, s * 0.42, a, Tint([0xFF5AA8, 0x7CE8FF, 0xFFE24A, 0xA8F07C, 0xFFFFFF][k % 5]).opacity(fade))
        case .phosphor:
            let side = max(2, Int(s * 1.3)), px = Int(x) / 4 * 4, py = Int(y) / 4 * 4
            image.fill(x: px, y: py, width: side, height: side, Tint(k % 2 == 0 ? 0xD8FFD0 : 0x3CF06A).opacity(fade))
        }
    }

    // MARK: Drama

    public static let rayFrames = 3

    /// Lines that rush in from all sides towards someone gathering their strength.
    public static func rays(_ tint: Tint, frame: Int) -> PixelImage {
        let width = 640, height = 360, cx = Double(width) / 2, cy = Double(height) / 2
        var image = PixelImage(width: width, height: height)
        var dice = Dice(seed: UInt64(40 + frame))
        var wedges: [(at: Double, wide: Double, from: Double, white: Bool)] = []
        for _ in 0..<64 {
            wedges.append((dice.unit() * 2 * Double.pi, 0.006 + 0.026 * dice.unit(), 0.42 + 0.36 * dice.unit(), dice.unit() < 0.4))
        }
        for wedge in wedges {
            // Each line is a thin triangle that points at the middle.
            let ax = cosine(wedge.at), ay = sine(wedge.at)
            let far = 420.0, half = far * wedge.wide, tip = (x: cx + ax * 190 * wedge.from * 1.7, y: cy + ay * 190 * wedge.from)
            triangle(&image, tip, (cx + ax * far - ay * half, cy + ay * far + ax * half), (cx + ax * far + ay * half, cy + ay * far - ax * half),
                     (wedge.white ? Tint(0xFFFFFF) : tint).opacity(0.85))
        }
        return image
    }

    public static let bandFrames = 3

    /// The band a surge puts across the screen: the winner's colour, lines that rush by and the
    /// marks of a clock face along both edges. It rises to the right.
    public static func band(_ tint: Tint, width: Int, frame: Int) -> PixelImage {
        let height = 196, rise = 22.0, wide = Double(max(1, width))
        var image = PixelImage(width: max(1, width), height: height)
        let deep = tint.mixed(with: Tint(0x120828), 0.72), dark = tint.mixed(with: Tint(0x120828), 0.45)
        let light = tint.mixed(with: Tint(0xFFFFFF), 0.45), night = Tint(0x120828), shine = Tint(0xFFFFFF)
        var dice = Dice(seed: UInt64(700 + frame))
        // For every row of the band, seen level: how dark it is, and one line rushing along it.
        let rows = (0..<160).map { _ in (from: dice.unit() * wide, long: dice.range(0.10...0.42) * wide, kind: dice.unit()) }
        for x in 0..<image.width {
            let up = rise * Double(x) / wide, top = Int(18 + rise - up), low = Int(178 - up)
            for y in top..<low {
                let near = min(y - top, low - 1 - y)
                if near < 3 { image[x, y] = night; continue }
                if near < 8 { image[x, y] = shine; continue }
                if near < 11 { image[x, y] = night; continue }
                let row = rows[(y - top) / 2 % rows.count], middle = abs(Double(y - top) / Double(low - top) - 0.5) * 2
                var color = middle < 0.34 ? dark.mixed(with: tint, 0.4) : middle < 0.7 ? dark : deep
                let along = (Double(x) - row.from + wide).truncatingRemainder(dividingBy: wide)
                if along < row.long { color = row.kind < 0.16 ? light : row.kind < 0.42 ? tint : row.kind < 0.6 ? deep : color }
                image[x, y] = color
            }
        }
        // Five minutes from one long mark to the next.
        for (index, x) in stride(from: 10 - frame * 6, to: image.width, by: 18).enumerated() {
            let up = rise * Double(x) / wide, long = index % 5 == 0 ? 15 : 8, broad = index % 5 == 0 ? 5 : 3
            image.fill(x: x, y: Int(18 + rise - up) + 11, width: broad, height: long, light)
            image.fill(x: x, y: Int(178 - up) - 11 - long, width: broad, height: long, light)
        }
        return image
    }

    /// Big words with a thick rim. `size` as in `PixelFont`.
    static func shout(_ words: [String], size: Int, tint: Tint) -> PixelImage {
        PixelFont.fine(words, size: size, color: Tint(0xFFFDF4), shadow: tint, outline: Tint(0x120828), alignment: .center)
    }

    // MARK: Echoes

    /// An echo is the same drawing seen through a bad screen. It has to stand out against
    /// snow as well as against the night, so there is always a bright line round the edges.
    /// `phase` counts up while the echo is moving.
    public static func ghost(of image: PixelImage, style: EchoStyle, phase: Int = 0) -> PixelImage {
        var result = PixelImage(width: image.width, height: image.height)
        let tint = style.tint, deep = tint.mixed(with: Tint(0x1A1060), 0.72)
        let white = Tint(0xFFFFFF)
        for y in 0..<image.height {
            let faint = (y + phase) % 4 == 0
            // How far down the figure, for what burns or shines from one end to the other.
            let down = Double(y) / Double(max(1, image.height - 1))
            let slip = style == .static ? tear(y, phase) : 0
            for x in 0..<image.width where image.isOpaque(x - slip, y) {
                let source = image[x - slip, y]
                let light = (Double(source.r) * 0.3 + Double(source.g) * 0.55 + Double(source.b) * 0.15) / 255
                let edge = !image.isOpaque(x - slip - 1, y) || !image.isOpaque(x - slip + 1, y)
                    || !image.isOpaque(x - slip, y - 1) || !image.isOpaque(x - slip, y + 1)
                var color: Tint
                switch style {
                case .tide, .clockwork, .meadow, .rose:
                    // Shades of one colour, every fourth line fainter.
                    color = edge ? tint.mixed(with: white, 0.7)
                        : light < 0.5 ? deep.mixed(with: tint, light * 2) : tint.mixed(with: white, (light - 0.5) * 1.5)
                    color.a = edge ? 240 : faint ? 70 : 168
                case .ember:
                    // Flames that lick upwards.
                    let lick = Double(speck(x / 3, y / 5 + phase, 7)) / 255 * 0.34 - 0.17
                    let heat = min(1, max(0, down * 0.62 + light * 0.52 - 0.06 + lick * 0.8))
                    color = heat < 0.45 ? Tint(0xB0200E).mixed(with: Tint(0xFF6A14), heat / 0.45)
                        : Tint(0xFF6A14).mixed(with: Tint(0xFFE678), (heat - 0.45) / 0.55)
                    if edge { color = color.mixed(with: Tint(0xFFF3B0), 0.7) }
                    color.a = edge ? 245 : 196
                case .prism:
                    // All the colours there are, sliding down.
                    color = rainbow(down * 1.1 + Double(x) * 0.0025 - Double(phase) * 0.125)
                    color = edge ? color.mixed(with: white, 0.72)
                        : light < 0.5 ? color.mixed(with: Tint(0x20104A), 0.62 - light * 1.2) : color.mixed(with: white, (light - 0.5) * 1.1)
                    color.a = edge ? 245 : faint ? 120 : 186
                case .static:
                    // A channel nobody broadcasts on.
                    let noise = speck(x / 2, y, phase)
                    let grey = UInt8(min(255, Double(noise) * 0.55 + light * 130 + 20))
                    color = edge ? white : Tint(grey, grey, UInt8(min(255, Int(grey) + 12)))
                    color.a = edge ? 235 : 176
                case .void:
                    // A hole in the shape of somebody, with a few stars in it.
                    let star = speck(x, y, 3) > 252
                    let twinkle = speck(x, y, phase) > 90
                    color = edge ? tint.mixed(with: white, 0.35)
                        : star && twinkle ? Tint(0xF4ECFF) : Tint(0x0A0418).mixed(with: Tint(0x3A1A78), light * 0.8)
                    color.a = edge ? 255 : 226
                case .aurora:
                    // Curtains of light that sway: green below, violet above.
                    let sway = sine(Double(y) * 0.055 + Double(phase) * Double.pi / 4) * 5
                    let fold = 0.5 + 0.5 * sine((Double(x) + sway) * 0.42)
                    let high = min(1, max(0, 1 - down * 1.15 + 0.22 * sine(Double(x) * 0.09 + Double(phase) * Double.pi / 4)))
                    color = high < 0.5 ? Tint(0x3CF09A).mixed(with: Tint(0x3CC8F0), high * 2) : Tint(0x3CC8F0).mixed(with: Tint(0xB05CFF), high * 2 - 1)
                    color = edge ? color.mixed(with: white, 0.68) : color.mixed(with: Tint(0x0C1440), max(0, 0.62 - fold * 0.5 - light * 0.35))
                    color.a = edge ? 245 : UInt8(130 + 90 * fold)
                }
                result[x, y] = color
            }
        }
        return result
    }

    /// A number from 0 to 255 that is always the same for the same place.
    private static func speck(_ x: Int, _ y: Int, _ seed: Int) -> Int {
        var h = UInt32(truncatingIfNeeded: x &* 374_761_393 &+ y &* 668_265_263 &+ seed &* 1_274_126_177)
        h = (h ^ h >> 13) &* 1_274_126_177
        return Int((h ^ h >> 16) & 255)
    }

    /// How far a line of a bad picture has slipped sideways.
    private static func tear(_ y: Int, _ phase: Int) -> Int {
        let band = speck(y / 7, phase, 11)
        return band > 226 ? 5 : band > 196 ? -4 : band > 150 ? 1 : 0
    }

    /// The colour at a place on the wheel, once round being 1.
    static func rainbow(_ place: Double) -> Tint {
        let turn = place - place.rounded(.down)
        func part(_ offset: Double) -> UInt8 { UInt8(150 + 105 * cosine((turn + offset) * 2 * Double.pi)) }
        return Tint(part(0), part(-1.0 / 3), part(1.0 / 3))
    }

    // MARK: Drawing helpers

    static func disc(_ image: inout PixelImage, _ cx: Double, _ cy: Double, _ r: Double, _ tint: Tint) {
        guard r > 0 else { return }
        let lowY = max(0, Int(cy - r)), highY = min(image.height - 1, Int(cy + r + 1))
        guard lowY <= highY else { return }
        for y in lowY...highY {
            let dy = Double(y) + 0.5 - cy, rest = r * r - dy * dy
            guard rest > 0 else { continue }
            let half = rest.squareRoot()
            let from = max(0, Int((cx - half).rounded())), to = min(image.width, Int((cx + half).rounded()))
            for x in from..<max(from, to) { image.blend(x, y, tint) }
        }
    }

    static func ring(
        _ image: inout PixelImage, _ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ thick: Double, _ tint: Tint
    ) {
        guard rx > thick, ry > thick, thick > 0 else { return }
        let lowX = max(0, Int(cx - rx)), highX = min(image.width - 1, Int(cx + rx + 1))
        let lowY = max(0, Int(cy - ry)), highY = min(image.height - 1, Int(cy + ry + 1))
        guard lowX <= highX, lowY <= highY else { return }
        for y in lowY...highY {
            for x in lowX...highX {
                let dx = Double(x) + 0.5 - cx, dy = Double(y) + 0.5 - cy
                let outer = (dx / rx) * (dx / rx) + (dy / ry) * (dy / ry)
                let ix = rx - thick, iy = ry - thick
                if outer <= 1, (dx / ix) * (dx / ix) + (dy / iy) * (dy / iy) > 1 { image.blend(x, y, tint) }
            }
        }
    }

    static func triangle(
        _ image: inout PixelImage, _ a: (x: Double, y: Double), _ b: (x: Double, y: Double), _ c: (x: Double, y: Double), _ tint: Tint
    ) {
        let lowY = max(0, Int(min(a.y, b.y, c.y))), highY = min(image.height - 1, Int(max(a.y, b.y, c.y)))
        guard lowY <= highY else { return }
        for y in lowY...highY {
            // Where this row's middle crosses the three sides.
            let row = Double(y) + 0.5
            var low = Double.infinity, high = -Double.infinity
            for (p, q) in [(a, b), (b, c), (c, a)] where (p.y <= row) != (q.y <= row) {
                let x = p.x + (row - p.y) / (q.y - p.y) * (q.x - p.x)
                low = min(low, x)
                high = max(high, x)
            }
            guard low <= high else { continue }
            let from = max(0, Int(low.rounded())), to = min(image.width, Int(high.rounded()))
            for x in from..<max(from, to) { image.blend(x, y, tint) }
        }
    }

    /// A star of triangles, one for each spike, around a middle that may be left open.
    private static func burstStar(
        _ image: inout PixelImage, _ cx: Double, _ cy: Double, _ spikes: [(angle: Double, length: Double)], _ inner: Double, _ tint: Tint,
        hollow: Double = 0
    ) {
        for (a, long) in spikes {
            let ax = cosine(a), ay = sine(a), base = max(0, hollow), wide = inner * (hollow > 0 ? 0.55 : 0.82)
            guard long > base else { continue }
            triangle(&image, (cx + ax * long, cy + ay * long), (cx + ax * base - ay * wide, cy + ay * base + ax * wide),
                     (cx + ax * base + ay * wide, cy + ay * base - ax * wide), tint)
        }
        if hollow <= 0 { disc(&image, cx, cy, inner, tint) }
    }

    private static func star(
        _ image: inout PixelImage, _ cx: Double, _ cy: Double, _ points: Int, _ long: Double, _ wide: Double, _ turn: Double, _ tint: Tint
    ) {
        guard long > 0.5 else { return }
        for p in 0..<points {
            let a = turn + Double(p) / Double(points) * 2 * Double.pi, ax = cosine(a), ay = sine(a)
            triangle(&image, (cx + ax * long, cy + ay * long), (cx - ay * wide, cy + ax * wide), (cx + ay * wide, cy - ax * wide), tint)
        }
    }

    /// A sliver of light flying outwards.
    private static func shard(
        _ image: inout PixelImage, _ x: Double, _ y: Double, _ angle: Double, _ long: Double, _ wide: Double, _ tint: Tint
    ) {
        guard long > 0.5 else { return }
        let ax = cosine(angle), ay = sine(angle)
        triangle(&image, (x + ax * long, y + ay * long), (x - ay * wide, y + ax * wide), (x + ay * wide, y - ax * wide), tint)
        triangle(&image, (x - ax * long * 1.6, y - ay * long * 1.6), (x - ay * wide, y + ax * wide), (x + ay * wide, y - ax * wide), tint)
    }

    static func stroke(
        _ image: inout PixelImage, _ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ wide: Double, _ tint: Tint
    ) {
        let dx = x1 - x0, dy = y1 - y0, long = max(0.001, (dx * dx + dy * dy).squareRoot())
        let nx = -dy / long * wide / 2, ny = dx / long * wide / 2
        triangle(&image, (x0 + nx, y0 + ny), (x0 - nx, y0 - ny), (x1 + nx, y1 + ny), tint)
        triangle(&image, (x0 - nx, y0 - ny), (x1 - nx, y1 - ny), (x1 + nx, y1 + ny), tint)
    }
}

extension EchoStyle {
    /// The colour of its bar, its button and the light when it starts.
    public var tint: Tint {
        switch self {
        case .tide: Tint(0x7FE8FF)
        case .clockwork: Tint(0xFFD65C)
        case .meadow: Tint(0xA2F07C)
        case .ember: Tint(0xFF8A3A)
        case .prism: Tint(0xD9B4FF)
        case .static: Tint(0xDDE4F0)
        case .void: Tint(0xA070FF)
        case .aurora: Tint(0x6CF4C0)
        case .rose: Tint(0xFF8AD8)
        }
    }

    /// How many pictures it goes through while it moves.
    public var phases: Int { self == .prism || self == .aurora ? 8 : 4 }
}

// MARK: Drawing props

extension EffectArt {
    /// What a prop shows, unless it is a plain drawing of a fighter. `drawing` supplies those.
    public static func image(
        for picture: Prop.Picture, drawing: (FighterID, PoseKey, ColorSet) -> PixelImage
    ) -> PixelImage {
        func haunted(_ image: PixelImage, _ echo: EchoStyle?) -> PixelImage {
            echo.map { ghost(of: image, style: $0) } ?? image
        }
        switch picture {
        case .sprite(let id, let key, let colors): return drawing(id, key, colors)
        case .flash(let id, let key, let colors): return drawing(id, key, colors).silhouette(Tint(0xFFFAF0))
        case .trace(let id, let key, let colors):
            return drawing(id, key, colors).silhouette(Tint(FighterArt.accent(id, colors: colors)))
        case .ghost(let id, let key, let colors, let style, let phase):
            return ghost(of: drawing(id, key, colors), style: style, phase: phase)
        case .projectile(let visual, let frame, let echo): return haunted(projectile(visual, frame: frame), echo)
        case .beam(let visual, let length, let frame, let echo): return haunted(beam(visual, length: length, frame: frame), echo)
        case .burst(let visual, let radius, let frame, let echo): return haunted(burst(visual, radius: radius, frame: frame), echo)
        case .spark(let kind, let frame, let dress): return spark(kind, frame: frame, dress: dress)
        case .flourish(let id, let big, let frame): return flourish(id, big: big, frame: frame)
        case .dizzy(let frame): return dizzy(frame: frame)
        case .cut(let id, let colors): return FighterArt.cutIn(id, colors: colors)
        case .band(let tint, let width, let frame): return band(tint, width: width, frame: frame)
        case .shout(let words, let size, let tint): return shout(words, size: size, tint: tint)
        case .pickup(let kind, let frame): return pickup(kind, frame: frame)
        case .shadow(let width): return shadow(width: max(8, width))
        // Its place changes along with its shape, so whoever shows it calls `cast` instead.
        case .cast: return PixelImage(width: 1, height: 1)
        case .mote(let weather, let shape): return mote(weather, shape: shape)
        }
    }

    /// The long shadow somebody throws on the floor behind them: their outline, pressed flat and
    /// leaning away from the light, which comes from the left on every stage. Measured from the
    /// feet, like the drawing it is made from.
    public static func cast(
        _ drawn: (image: PixelImage, left: Int, top: Int), mirrored: Bool
    ) -> (image: PixelImage, left: Int, top: Int) {
        let source = drawn.image, tall = -drawn.top
        guard tall > 8 else { return (PixelImage(width: 1, height: 1), 0, 0) }
        let left = mirrored ? -drawn.left - source.width : drawn.left
        let rows = max(2, Int(Double(tall) * castFlat)), lean = Int((Double(tall) * castLean).rounded(.up))
        var image = PixelImage(width: source.width + lean, height: rows)
        for row in 0..<rows {
            // How far above the feet the light had to pass to end up here.
            let up = (Double(row) + 0.5) / castFlat, from = tall - 1 - Int(up), shift = Int((up * castLean).rounded())
            guard from >= 0, from < source.height else { continue }
            // The further away it falls, the paler it is.
            let tint = Tint(0x120824, alpha: UInt8(104 - 66 * up / Double(tall)))
            for x in 0..<source.width {
                let value = source.pixels[from * source.width + (mirrored ? source.width - 1 - x : x)]
                if value >> 24 > 127 { image[x + shift, rows - 1 - row] = tint }
            }
        }
        return (image, left, -rows)
    }

    /// How much of somebody's height is left of it on the floor, and how far it leans over.
    static let castFlat = 0.24, castLean = 0.62

    public static func shadow(width: Int) -> PixelImage {
        let height = max(4, width / 5)
        var image = PixelImage(width: width, height: height)
        for y in 0..<height {
            for x in 0..<width {
                let dx = (Double(x) + 0.5) / Double(width) * 2 - 1, dy = (Double(y) + 0.5) / Double(height) * 2 - 1
                let d = dx * dx + dy * dy
                if d <= 1 { image[x, y] = Tint(0x120824, alpha: d < 0.62 ? 128 : 74) }
            }
        }
        return image
    }

    /// Something small that the air carries. Leaves and petals have four views each.
    static func mote(_ weather: StageArt.Weather, shape: Int) -> PixelImage {
        var image = PixelImage(width: 13, height: 13)
        switch weather {
        case .snow:
            let r = [1.2, 1.9, 2.8][min(2, max(0, shape))]
            disc(&image, 6.5, 6.5, r, Tint(0xFFFFFF, alpha: shape == 0 ? 190 : 240))
        case .sparks:
            disc(&image, 6.5, 6.5, shape == 0 ? 1.0 : 1.8, Tint(0xFFB02E, alpha: 235))
            if shape > 0 { disc(&image, 6.5, 6.5, 0.9, Tint(0xFFF6C0)) }
        case .leaves, .petals:
            let colors: [UInt32] = weather == .leaves ? [0xF04A2A, 0xF59A28, 0xFFC83A] : [0xFFFFFF, 0xFFB8D0]
            let tint = Tint(colors[min(colors.count - 1, shape / 4)]), view = shape % 4
            let dark = tint.mixed(with: Tint(0x3A1420), 0.35)
            let long = weather == .leaves ? 5.2 : 3.6
            let a = [0.5, 1.3, 2.2, 2.9][view], squeeze = [0.62, 0.30, 0.55, 0.18][view]
            for y in 0..<13 {
                for x in 0..<13 {
                    let dx = Double(x) - 6, dy = Double(y) - 6
                    let u = dx * cosine(a) + dy * sine(a), v = (-dx * sine(a) + dy * cosine(a)) / squeeze
                    if u * u + v * v <= long * long * 0.62 || (abs(v) < 1.2 && abs(u) < long) { image[x, y] = v > 0.4 ? dark : tint }
                }
            }
        case .clear: break
        }
        return image
    }
}
