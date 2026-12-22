import AfterblowEngine

/// Things that fly, fall and flash. Every picture is centred on the thing it shows and
/// faces right.
public enum EffectArt {
    public enum Spark: Sendable, Hashable, CaseIterable {
        case hit, heavy, block, counter, clash, dust, heal, warp, echo, pickup

        public var frames: Int {
            switch self {
            case .dust, .warp, .heal: 5
            default: 4
            }
        }
    }

    public static let projectileFrames = 4

    // MARK: Projectiles

    /// `width` and `height` are the size of the thing's hit box; walls and patches fill it,
    /// everything else has a size of its own.
    public static func projectile(_ visual: Visual, frame: Int, width: Int, height: Int) -> PixelImage {
        let f = ((frame % projectileFrames) + projectileFrames) % projectileFrames
        switch visual {
        case .gas: return cloud(width: width + 8, height: height + 6, frame: f)
        case .wire: return tripwire(width: width + 10, height: max(height, 16), frame: f)
        case .thorns: return thorns(width: width + 6, height: max(height, 16), frame: f)
        case .vines: return vines(width: width + 8, height: height, frame: f)
        case .wave: return wave(width: width + 14, height: height, frame: f)
        case .blast: return blastWall(width: width, height: height, frame: f)
        case .spark: return lightning(size: max(18, min(height, 26)), frame: f)
        case .water: return splash(height: max(24, height), frame: f)
        case .flame: return fireball(size: 24, frame: f)
        case .none: return PixelImage(width: 1, height: 1)
        default: return object(visual, frame: f)
        }
    }

    private static func canvas(_ size: Int) -> Sculpt {
        Sculpt(width: size, height: size, scale: 1, origin: V(Double(size) / 2, Double(size) / 2))
    }

    private static func turned(_ x: Double, _ y: Double, _ angle: Double) -> V {
        let c = cosine(angle), s = sine(angle)
        return V(x * c - y * s, x * s + y * c)
    }

    private static func object(_ visual: Visual, frame f: Int) -> PixelImage {
        var art = canvas(34)
        let spin = Double(f) / Double(projectileFrames) * 2 * Double.pi
        func p(_ x: Double, _ y: Double, _ a: Double) -> V { turned(x, y, a) }
        switch visual {
        case .parcel:
            let a = -spin / 4
            let card = art.paint(0xC08A52), tape = art.paint(0xE9D7A6), twine = art.paint(0x6E4A30)
            art.polygon([p(-8, -7, a), p(8, -7, a), p(8, 7, a), p(-8, 7, a)], card, 0, round: 0.25)
            art.polygon([p(-2, -7, a), p(2, -7, a), p(2, 7, a), p(-2, 7, a)], tape, 2, round: 0.2)
            art.seam(p(-8, 0, a), p(8, 0, a), twine, 2)
        case .dough:
            let dough = art.paint(0xF1D9A8), flour = art.paint(0xFFF6E0, flat: true)
            art.ellipse(V(0, 0), 8, 7, dough, 0)
            for i in 0..<3 {
                let a = spin + Double(i) * 2.1
                art.ellipse(p(5, 0, a), 4, 4, dough, 0)
            }
            for i in 0..<4 {
                let q = art.project(p(6.5, 1.5, spin * 1.4 + Double(i) * 1.6))
                art.dot(Int(q.x), Int(q.y), flour, 1)
            }
        case .flask:
            let a = -spin
            let glass = art.paint(0x6FE3B0, glows: true), neck = art.paint(0xBFEFE0), cork = art.paint(0x8A5A34)
            art.ellipse(p(0, -3, a), 6.5, 6.5, glass, 0)
            art.capsule(p(0, 1, a), p(0, 7, a), 2.4, 2.2, neck, 2)
            art.capsule(p(0, 8, a), p(0, 10, a), 2.0, 2.0, cork, 4)
            art.ellipse(p(-2, -1, a), 1.4, 1.4, art.paint(0xFFFFFF, flat: true), 4)
        case .gear:
            let brass = art.paint(0xD9A441), hole = art.paint(0x4A3420, flat: true)
            for i in 0..<8 {
                let a = spin / 8 * 2 + Double(i) / 8 * 2 * Double.pi
                art.capsule(p(6, 0, a), p(10.5, 0, a), 2.4, 1.8, brass, 0)
            }
            art.ellipse(V(0, 0), 7.6, 7.6, brass, 2)
            art.ellipse(V(0, 0), 2.8, 2.8, hole, 4)
            for i in 0..<3 {
                art.ellipse(p(4.8, 0, spin / 4 + Double(i) * 2.09), 1.2, 1.2, hole, 4)
            }
        case .card:
            let a = spin
            let face = art.paint(0xF4F1FF), pip = art.paint(0xC9364F, flat: true), back = art.paint(0x8E2F9E)
            art.polygon([p(-5, -7, a), p(5, -7, a), p(5, 7, a), p(-5, 7, a)], back, 0, round: 0.2)
            art.polygon([p(-3.6, -5.6, a), p(3.6, -5.6, a), p(3.6, 5.6, a), p(-3.6, 5.6, a)], face, 2, round: 0.1)
            art.polygon([p(0, -3, a), p(2.4, 0, a), p(0, 3, a), p(-2.4, 0, a)], pip, 3, round: 0)
        case .meteor:
            let rock = art.paint(0x8A5A4A), fire = art.paint(0xFF9F3A, glows: true), core = art.paint(0xFFE58A, glows: true)
            let flick = Double(f % 2) * 1.5
            art.capsule(V(0, 3), V(0, 15 + flick), 6.0, 1.0, fire, 0)
            art.capsule(V(-4, 4), V(-6, 11 - flick), 2.6, 0.8, fire, 0)
            art.capsule(V(4, 4), V(6, 9 + flick), 2.6, 0.8, fire, 0)
            art.capsule(V(0, 2), V(0, 10), 3.6, 1.0, core, 2)
            art.ellipse(V(0, -3), 8, 8, rock, 4)
            art.ellipse(p(3.4, 0, spin) + V(0, -3), 2.2, 2.2, art.paint(0x5A3830, flat: true), 6)
        case .satellite:
            let body = art.paint(0xC9CFE0), panel = art.paint(0x3B5FD0)
            for side in [-1.0, 1.0] {
                art.polygon([p(side * 4, -3, spin / 4), p(side * 12, -3, spin / 4), p(side * 12, 3, spin / 4), p(side * 4, 3, spin / 4)],
                            panel, 0, round: 0.2)
            }
            art.ellipse(V(0, 0), 4.6, 4.6, body, 2)
        case .soundRing:
            let ring = art.paint(0xFF7CC6, glows: true), inner = art.paint(0x9FF0FF, glows: true)
            let grow = Double(f) * 0.9
            for (r, m) in [(10.0 + grow * 0.4, ring), (6.0 + grow * 0.3, inner)] {
                for i in 0..<9 {
                    let a = -1.25 + Double(i) * 0.3125, b = a + 0.3125
                    art.capsule(V(cosine(a) * r - 3, sine(a) * r), V(cosine(b) * r - 3, sine(b) * r), 1.2, 1.2, m, 0)
                }
            }
            art.ellipse(V(-4, 0), 1.8, 1.8, inner, 2)
        case .piston:
            let steel = art.paint(0x8E9AB5), band = art.paint(0xF07418), fire = art.paint(0xFFB347, glows: true)
            let flick = Double(f % 2) * 2.5
            art.capsule(V(-7, 0), V(-13 - flick, 0), 3.6, 0.8, fire, 0)
            art.capsule(V(-8, 0), V(-4, 0), 4.6, 4.6, band, 2)
            art.ellipse(V(1, 0), 6.8, 6.4, steel, 4)
            for y in [-3.0, 0.0, 3.0] { art.capsule(V(4, y), V(8, y), 1.8, 1.8, steel, 6) }
        case .kite:
            var figure = Figure(look: Look(), pose: Pose(), art: art)
            figure.kite(at: V(0, 0), size: 1.0, z: 0)
            art = figure.art
            let ribbon = art.paint(0xF4C542)
            let wob = Double(f % 2) * 3 - 1.5
            art.capsule(V(-8, 0), V(-14, wob), 1.0, 0.6, ribbon, 0)
        case .lantern:
            var figure = Figure(look: Look(), pose: Pose(), art: art)
            let frameMetal = figure.art.paint(0x4A3A32)
            figure.lantern(at: V(0, Double(f % 2)), frame: frameMetal, z: 2)
            let halo = figure.art.paint(0xFFE9A8, glows: true)
            for i in 0..<6 {
                let q = figure.art.project(turned(9, 0, spin / 4 + Double(i) * 1.047))
                figure.art.dot(Int(q.x), Int(q.y), halo, 0)
            }
            art = figure.art
        case .coin:
            let gold = art.paint(0xF2C14E), mark = art.paint(0x9A6A1E, flat: true)
            let squeeze = [1.0, 0.6, 0.2, 0.6][f]
            art.ellipse(V(0, 0), max(1.4, 7 * squeeze), 7, gold, 0)
            if squeeze > 0.4 { art.seam(V(0, -3.5), V(0, 3.5), mark, 0) }
        case .spring:
            let steel = art.paint(0xC9CFE0)
            for i in 0..<5 {
                let y = -9 + Double(i) * 4.5 * (f % 2 == 0 ? 1 : 0.8)
                art.capsule(V(-6, y), V(6, y + 2), 1.4, 1.4, steel, i)
            }
        case .net:
            let rope = art.paint(0xC9B68C)
            let r = 10.0 + Double(f % 2)
            for i in 0..<4 {
                let t = -r + Double(i) * (2 * r / 3)
                art.capsule(p(t, -r, spin / 8), p(t * 0.6, r, spin / 8), 0.8, 0.8, rope, 0)
                art.capsule(p(-r, t, spin / 8), p(r, t * 0.6, spin / 8), 0.8, 0.8, rope, 0)
            }
            for i in 0..<4 {
                art.ellipse(p(r, 0, spin / 8 + Double(i) * Double.pi / 2), 2.0, 2.0, art.paint(0x5C6480), 2)
            }
        case .hook:
            let steel = art.paint(0xD5DBEA)
            art.capsule(V(-9, 2), V(2, 2), 1.1, 1.1, steel, 0)
            art.capsule(V(2, 2), V(8, 0), 1.2, 1.2, steel, 0)
            art.capsule(V(8, 0), V(6, -6), 1.2, 1.2, steel, 0)
            art.capsule(V(6, -6), V(1, -5), 1.2, 0.8, steel, 0)
            art.capsule(V(1, -5), V(3, -2), 0.8, 0.5, steel, 0)
            art.ellipse(V(-10, 2), 2.0, 2.0, art.paint(0xE8483F), 2)
        case .chain:
            let iron = art.paint(0xA9B0C8), claw = art.paint(0xD5DBEA)
            for i in 0..<3 {
                let x = -13 + Double(i) * 6.5
                let tall = (i + f) % 2 == 0
                art.ellipse(V(x, 0), tall ? 2.6 : 4.0, tall ? 4.0 : 2.0, iron, i)
                art.ellipse(V(x, 0), tall ? 1.0 : 2.0, tall ? 2.0 : 0.8, art.paint(0x242038, flat: true), i + 2)
            }
            art.capsule(V(5, 0), V(12, 5), 2.0, 0.8, claw, 6)
            art.capsule(V(5, 0), V(12, -5), 2.0, 0.8, claw, 6)
        case .anchor:
            var figure = Figure(look: Look(), pose: Pose(), art: art)
            figure.anchor(at: V(0, 0), size: 1.3, z: 0)
            art = figure.art
        case .clockHand:
            let gold = art.paint(0xF2C14E), hub = art.paint(0x4A4560)
            let a = -spin
            art.capsule(p(0, 0, a), p(0, 14, a), 2.4, 0.8, gold, 0)
            art.capsule(p(0, 0, a), p(0, -9, a), 2.4, 2.0, gold, 0)
            art.ellipse(p(0, -11, a), 3.4, 3.4, gold, 0)
            art.ellipse(p(0, -11, a), 1.4, 1.4, hub, 2)
            art.ellipse(V(0, 0), 2.8, 2.8, hub, 4)
        case .leaf:
            let leaf = art.paint(0x8FC27A), vein = art.paint(0x3F6E3A, flat: true)
            for i in 0..<3 {
                let a = spin + Double(i) * 2.09
                let c = p(7, 0, a)
                art.ellipse(c, 4.6, 2.4, leaf, i, angle: a + 0.9)
                art.seam(c + p(-3, 0, a + 0.9), c + p(3, 0, a + 0.9), vein, i)
            }
        case .lightBeam, .goldBeam, .cyanBeam:
            let color: UInt32 = visual == .lightBeam ? 0xFFF3C0 : (visual == .goldBeam ? 0xF2C14E : 0x62E6FF)
            let glow = art.paint(color, glows: true)
            art.ellipse(V(0, 0), 7 + Double(f % 2), 7 + Double(f % 2), glow, 0)
            art.ellipse(V(0, 0), 3.5, 3.5, art.paint(0xFFFFFF, flat: true), 2)
        default:
            break
        }
        return art.render()
    }

    // MARK: Patches and walls

    private static func cloud(width: Int, height: Int, frame: Int) -> PixelImage {
        var image = PixelImage(width: width, height: height)
        var dice = Dice(seed: 71)
        let dark = Tint(0x3E7A4A, alpha: 150), mid = Tint(0x74C266, alpha: 170), light = Tint(0xC8F28E, alpha: 200)
        for i in 0..<14 {
            let cx = 6 + Double(dice.below(max(1, width - 12)))
            let cy = Double(height) - 6 - Double(dice.below(max(1, height - 10)))
            let r = 4.0 + Double(dice.below(6))
            let drift = sine(Double(frame) / 4 * 2 * Double.pi + Double(i)) * 1.6
            disc(&image, cx + drift, cy, r, dark)
            disc(&image, cx + drift - 1, cy - 1, r * 0.66, mid)
            disc(&image, cx + drift - 2, cy - 2, r * 0.28, light)
        }
        return image
    }

    private static func tripwire(width: Int, height: Int, frame: Int) -> PixelImage {
        var image = PixelImage(width: width, height: height)
        let brass = Ramp(0xD9A441)
        for x in [3, width - 6] {
            image.fill(x: x, y: height - 11, width: 3, height: 11, brass.line)
            image.fill(x: x + 1, y: height - 10, width: 1, height: 9, brass[3])
            image.fill(x: x - 1, y: height - 13, width: 5, height: 3, brass[2])
        }
        for x in 6..<(width - 6) {
            let y = height - 8 + Int(sine(Double(x) * 0.25) * 1.2)
            image.blend(x, y, Tint(0xD5DBEA))
            if (x + frame * 5) % 19 < 3 { image.blend(x, y, Tint(0xFFFFFF)); image.blend(x, y - 1, Tint(0xFFFFFF, alpha: 160)) }
        }
        return image
    }

    private static func thorns(width: Int, height: Int, frame: Int) -> PixelImage {
        var art = Sculpt(width: width, height: height + 6, scale: 1, origin: V(Double(width) / 2, Double(height + 4)))
        let vine = art.paint(0x4E7A45), tip = art.paint(0xC9364F)
        let half = Double(width) / 2 - 4
        var dice = Dice(seed: 29)
        var x = -half
        var index = 0
        while x <= half {
            let h = Double(height) * (0.55 + Double(dice.below(45)) / 100) + Double((frame + index) % 2)
            let bend = Double(dice.below(9)) - 4
            art.capsule(V(x, 0), V(x + bend, h * 0.6), 2.4, 1.6, vine, index % 3)
            art.capsule(V(x + bend, h * 0.6), V(x + bend * 1.6, h), 1.6, 0.4, vine, index % 3)
            art.capsule(V(x + bend, h * 0.55), V(x + bend - 4, h * 0.72), 1.2, 0.3, tip, 4)
            x += 7
            index += 1
        }
        return art.render()
    }

    private static func vines(width: Int, height: Int, frame: Int) -> PixelImage {
        var art = Sculpt(width: width, height: height + 8, scale: 1, origin: V(Double(width) / 2, Double(height + 4)))
        let vine = art.paint(0x3F6E3A), leaf = art.paint(0x8FC27A), flower = art.paint(0xF27AA8)
        let h = Double(height)
        for strand in 0..<3 {
            var last = V(Double(strand - 1) * 8, 0)
            for i in 1...6 {
                let t = Double(i) / 6
                let sway = sine(t * 5 + Double(strand) * 2 + Double(frame) / 4 * 2 * Double.pi) * 7 * t
                let next = V(Double(strand - 1) * 8 + sway, h * t * (1 - Double(strand) * 0.1))
                art.capsule(last, next, 3.4 - t * 2.2, 3.0 - t * 2.2, vine, strand * 2)
                if (i + strand) % 2 == 0 { art.ellipse(next + V(5, 1), 4.2, 2.2, leaf, strand * 2 + 1, angle: 0.5) }
                if i == 5 && strand == 1 { art.ellipse(next + V(-3, 2), 3.0, 3.0, flower, 8) }
                last = next
            }
        }
        return art.render()
    }

    private static func wave(width: Int, height: Int, frame: Int) -> PixelImage {
        var image = PixelImage(width: width, height: height)
        let deep = Tint(0x1C4E8A), mid = Tint(0x2F86C4), light = Tint(0x7CD4E8), foam = Tint(0xF2FBFF)
        for x in 0..<width {
            let t = Double(x) / Double(max(1, width - 1))
            // A crest that rears up towards the front.
            let crest = 0.35 + 0.65 * sine(min(1, t * 1.25) * Double.pi * 0.62)
            let ripple = sine(t * 14 + Double(frame) * 1.57) * 2.5
            let top = max(0, height - Int(Double(height) * crest + ripple))
            for y in top..<height {
                let depth = Double(y - top) / Double(max(1, height - top))
                var color = depth < 0.18 ? light : (depth < 0.55 ? mid : deep)
                if y - top < 3 { color = foam }
                if (x * 3 + y * 5 + frame * 7) % 31 == 0 { color = foam }
                image.blend(x, y, color.opacity(t < 0.15 ? 0.55 : 0.95))
            }
        }
        return image
    }

    private static func blastWall(width: Int, height: Int, frame: Int) -> PixelImage {
        let w = width + 10
        var image = PixelImage(width: w, height: height)
        let outer = Tint(0x7A4ACF, alpha: 150), mid = Tint(0xF2C14E, alpha: 215), core = Tint(0xFFF6D8)
        for y in 0..<height {
            let t = Double(y) / Double(max(1, height - 1))
            let jag = Double((y / 4 + frame) % 3) * 2.0
            let bulge = sine(t * Double.pi) * Double(w) * 0.42
            let cx = Double(w) * 0.5 + sine(t * 9 + Double(frame) * 1.6) * 2
            let half = max(1, bulge * 0.8 + jag)
            for x in Int(cx - half)...Int(cx + half) where x >= 0 && x < w {
                let d = abs(Double(x) - cx) / half
                image.blend(x, y, d < 0.3 ? core : (d < 0.65 ? mid : outer))
            }
        }
        return image
    }

    private static func lightning(size: Int, frame: Int) -> PixelImage {
        var image = PixelImage(width: size + 8, height: size + 8)
        let c = Double(size + 8) / 2
        disc(&image, c, c, Double(size) * 0.40, Tint(0x2F9CD9, alpha: 140))
        disc(&image, c, c, Double(size) * 0.26, Tint(0x9FF0FF, alpha: 220))
        disc(&image, c, c, Double(size) * 0.12, Tint(0xFFFFFF))
        var dice = Dice(seed: UInt64(11 + frame * 97))
        for i in 0..<5 {
            var x = c, y = c
            let a = Double(i) / 5 * 2 * Double.pi + Double(frame) * 0.5
            for step in 1...3 {
                let r = Double(size) * 0.2 * Double(step)
                let nx = c + cosine(a) * r + Double(dice.below(7)) - 3
                let ny = c + sine(a) * r + Double(dice.below(7)) - 3
                line(&image, x, y, nx, ny, step == 3 ? Tint(0x9FF0FF) : Tint(0xFFFFFF))
                x = nx
                y = ny
            }
        }
        return image
    }

    private static func splash(height: Int, frame: Int) -> PixelImage {
        var art = Sculpt(width: 24, height: height + 6, scale: 1, origin: V(12, Double(height + 3)))
        let water = art.paint(0x4FA8E0, glows: true), light = art.paint(0xC6EEFF, glows: true)
        let h = Double(height)
        for (x, offset, r) in [(-5.0, 0.0, 3.2), (3.0, 9.0, 3.8), (0.0, 17.0, 2.6)] {
            let y = 4 + (offset + Double(frame) * 3).truncatingRemainder(dividingBy: h - 6)
            art.ellipse(V(x, y), r, r, water, 0)
            art.capsule(V(x, y + 1), V(x, y + 9), r * 0.75, 0.3, water, 0)
            art.ellipse(V(x - 1, y - 0.5), r * 0.35, r * 0.45, light, 2)
        }
        return art.render()
    }

    private static func fireball(size: Int, frame: Int) -> PixelImage {
        var image = PixelImage(width: size + 8, height: size + 12)
        let cx = Double(size + 8) / 2, cy = Double(size + 12) - Double(size) / 2 - 3
        var dice = Dice(seed: UInt64(5 + frame * 41))
        for i in 0..<9 {
            let x = cx + Double(dice.below(size)) - Double(size) / 2
            let lift = Double(dice.below(size))
            let r = 3.0 + Double(dice.below(4))
            disc(&image, x, cy - lift * 0.6 + Double(i % 2) * 2, r, Tint(0xD93A24, alpha: 210))
        }
        disc(&image, cx, cy, Double(size) * 0.42, Tint(0xF0661E))
        disc(&image, cx, cy + 1, Double(size) * 0.30, Tint(0xFFB02E))
        disc(&image, cx, cy + 2, Double(size) * 0.16, Tint(0xFFF2B0))
        return image
    }

    // MARK: Beams and bursts

    /// A beam leaving the hands. The picture's left edge is where it starts.
    public static func beam(_ visual: Visual, length: Int, frame: Int) -> PixelImage {
        let height = 34
        var image = PixelImage(width: max(1, length), height: height)
        let mid = Double(height) / 2
        let palette: (UInt32, UInt32, UInt32) = switch visual {
        case .water: (0x2F6FC0, 0x63B8EA, 0xE6F8FF)
        case .cyanBeam: (0x1C7FA8, 0x62E6FF, 0xF0FFFF)
        case .lightBeam: (0xE8C45A, 0xFFF0B0, 0xFFFFF2)
        default: (0x8A5CD0, 0xF2C14E, 0xFFF8DE)
        }
        for x in 0..<image.width {
            let t = Double(x) / Double(image.width)
            var half: Double
            if visual == .lightBeam {
                // A torch beam widens and fades.
                half = 3 + t * 12
            } else {
                half = 8 + sine(Double(x) * 0.22 - Double(frame) * 1.9) * 2.4
                if x < 8 { half *= 0.45 + Double(x) / 14 }
                if image.width - x < 10 { half *= Double(image.width - x) / 10 }
            }
            for y in 0..<height {
                let d = abs(Double(y) + 0.5 - mid) / max(0.5, half)
                guard d <= 1 else { continue }
                let color = d < 0.34 ? palette.2 : (d < 0.66 ? palette.1 : palette.0)
                var alpha = d < 0.66 ? 0.95 : 0.6
                if visual == .lightBeam { alpha *= (1 - t * 0.75) * 0.75 }
                image.blend(x, y, Tint(color).opacity(alpha))
            }
            if visual == .water, (x + frame * 6) % 13 == 0 {
                image.fill(x: x, y: Int(mid - half) - 1, width: 2, height: 2, Tint(0xE6F8FF))
                image.fill(x: x + 4, y: Int(mid + half), width: 2, height: 2, Tint(0xE6F8FF))
            }
        }
        return image
    }

    public static let burstFrames = 5

    /// An eruption around the attacker, centred on the middle of its box.
    public static func burst(_ visual: Visual, radius: Int, frame: Int) -> PixelImage {
        let size = radius * 2 + 40
        var image = PixelImage(width: size, height: size)
        let c = Double(size) / 2
        let t = Double(min(burstFrames - 1, max(0, frame)) + 1) / Double(burstFrames)
        let r = Double(radius + 14) * (0.35 + 0.65 * t)
        let fade = t < 0.7 ? 1.0 : 1.0 - (t - 0.7) * 2.2
        switch visual {
        case .flame:
            var dice = Dice(seed: 83)
            for _ in 0..<60 {
                let a = Double(dice.below(628)) / 100
                let d = r * (0.3 + Double(dice.below(70)) / 100)
                let s = 3.0 + Double(dice.below(6)) * (1.2 - t)
                let x = c + cosine(a) * d, y = c + sine(a) * d - t * 6
                disc(&image, x, y, s, Tint(0xD93A24).opacity(0.85 * fade))
                disc(&image, x, y + 1, s * 0.62, Tint(0xFF9F2E).opacity(0.95 * fade))
                disc(&image, x, y + 2, s * 0.28, Tint(0xFFF2B0).opacity(fade))
            }
        case .net:
            let rope = Tint(0xC9B68C).opacity(fade)
            for i in 0..<12 {
                let a = Double(i) / 12 * 2 * Double.pi
                line(&image, c, c, c + cosine(a) * r, c + sine(a) * r * 0.8, rope)
            }
            for k in [0.45, 0.72, 1.0] { ring(&image, c, c, r * k, r * k * 0.8, 1.2, rope) }
        case .soundRing:
            for (k, color) in [(1.0, 0xFF57B0), (0.76, 0x9FF0FF), (0.52, 0xF2E36B)] as [(Double, UInt32)] {
                ring(&image, c, c, r * k, r * k, 2.6, Tint(color).opacity(0.95 * fade))
            }
        case .blast:
            ring(&image, c, c, r, r, 4, Tint(0x7A4ACF).opacity(0.85 * fade))
            ring(&image, c, c, r * 0.86, r * 0.86, 2, Tint(0xF2C14E).opacity(fade))
            for i in 0..<12 {
                let a = Double(i) / 12 * 2 * Double.pi
                line(&image, c + cosine(a) * r * 0.62, c + sine(a) * r * 0.62,
                     c + cosine(a) * r * 0.84, c + sine(a) * r * 0.84, Tint(0xFFF6D8).opacity(fade))
            }
            line(&image, c, c, c, c - r * 0.55, Tint(0xFFF6D8).opacity(fade))
            line(&image, c, c, c - r * 0.34, c - r * 0.4, Tint(0xFFF6D8).opacity(fade))
        default:
            // Daybreak.
            disc(&image, c, c, r * 0.62, Tint(0xFFD873).opacity(0.45 * fade))
            disc(&image, c, c, r * 0.36, Tint(0xFFF6D8).opacity(0.85 * fade))
            for i in 0..<16 {
                let a = Double(i) / 16 * 2 * Double.pi + t * 0.4
                let long = i % 2 == 0 ? 1.0 : 0.72
                for w in [-0.035, 0.0, 0.035] {
                    line(&image, c + cosine(a + w) * r * 0.4, c + sine(a + w) * r * 0.4,
                         c + cosine(a) * r * long, c + sine(a) * r * long, Tint(0xFFE9A0).opacity(0.9 * fade))
                }
            }
        }
        return image
    }

    // MARK: Sparks

    public static func spark(_ kind: Spark, frame: Int) -> PixelImage {
        var image = PixelImage(width: 56, height: 56)
        let c = 28.0
        let count = kind.frames
        let i = min(count - 1, max(0, frame))
        let t = Double(i + 1) / Double(count)
        let fade = t < 0.6 ? 1.0 : max(0.15, 1 - (t - 0.6) * 1.9)
        switch kind {
        case .hit, .heavy, .counter, .clash:
            let big = kind != .hit
            let hot: UInt32 = kind == .counter ? 0xFF4D5A : (kind == .clash ? 0x9FD8FF : 0xFFB02E)
            let r = (big ? 24.0 : 16.0) * (0.45 + 0.55 * t)
            if i < 2 { disc(&image, c, c, big ? 9 - Double(i) * 2 : 6 - Double(i), Tint(0xFFFFFF)) }
            let points = big ? 10 : 8
            for p in 0..<points {
                let a = Double(p) / Double(points) * 2 * Double.pi + (kind == .counter ? 0.79 : 0.2)
                let long = p % 2 == 0 ? 1.0 : 0.6
                let x0 = c + cosine(a) * r * 0.35, y0 = c + sine(a) * r * 0.35
                let x1 = c + cosine(a) * r * long, y1 = c + sine(a) * r * long
                line(&image, x0, y0, x1, y1, Tint(hot).opacity(fade))
                line(&image, x0 + 1, y0, x1, y1, Tint(0xFFF6D8).opacity(fade))
                if big { line(&image, x0, y0 + 1, x1, y1, Tint(hot).opacity(fade)) }
                disc(&image, x1, y1, 1.2, Tint(0xFFF6D8).opacity(fade))
            }
            if big { ring(&image, c, c, r * 0.8, r * 0.8, 1.4, Tint(hot).opacity(0.7 * fade)) }
        case .block:
            let r = 9.0 + t * 9
            for k in 0..<22 {
                let a = -1.15 + Double(k) / 21 * 2.3
                disc(&image, c - 8 + cosine(a) * r, c + sine(a) * r, 2.0 - t, Tint(0x8FC6FF).opacity(fade))
                disc(&image, c - 8 + cosine(a) * (r - 3), c + sine(a) * (r - 3), 1.0, Tint(0xFFFFFF).opacity(fade))
            }
        case .dust:
            for (dx, dy, s) in [(-10.0, 0.0, 5.0), (-3.0, -2.0, 6.0), (6.0, -1.0, 5.0), (12.0, 1.0, 3.6)] {
                let spread = 0.5 + t
                disc(&image, c + dx * spread, c + 20 + dy - t * 5, s * (1.1 - t * 0.6), Tint(0xC9C4DA).opacity(0.75 * fade))
            }
        case .heal:
            for (k, spot) in [(-10.0, 8.0), (8.0, 14.0), (0.0, -2.0), (12.0, -6.0), (-8.0, -10.0)].enumerated() {
                let y = c + spot.1 - t * 18 - Double(k)
                let color = Tint(k % 2 == 0 ? 0x8CF29A : 0xD8FFD0).opacity(fade)
                image.fill(x: Int(c + spot.0) - 1, y: Int(y) - 3, width: 2, height: 7, color)
                image.fill(x: Int(c + spot.0) - 3, y: Int(y) - 1, width: 6, height: 2, color)
            }
        case .warp:
            var dice = Dice(seed: 19)
            for _ in 0..<12 {
                let x = c + Double(dice.below(22)) - 11, y = c + Double(dice.below(40)) - 20
                let s = 6.0 * (1 - t * 0.7)
                disc(&image, x + (x - c) * t, y, s, Tint(0x5B3A8C).opacity(0.85 * fade))
                disc(&image, x + (x - c) * t - 1, y - 1, s * 0.5, Tint(0xC9A0FF).opacity(fade))
            }
        case .echo:
            for k in [1.0, 0.66] {
                ring(&image, c, c, 26 * t * k, 27 * t * k, 1.6, Tint(0x9FF0FF).opacity(fade * k))
            }
        case .pickup:
            for p in 0..<8 {
                let a = Double(p) / 8 * 2 * Double.pi
                let r = 6 + t * 18
                disc(&image, c + cosine(a) * r, c + sine(a) * r, 2.4 * (1.1 - t), Tint(0xFFE58A).opacity(fade))
            }
        }
        return image
    }

    // MARK: Pickups

    public static func pickup(_ kind: PickupKind) -> PixelImage {
        var art = canvas(26)
        let color: UInt32 = switch kind {
        case .mend: 0x4FBF6A
        case .overdrive: 0xE4572E
        case .quicksilver: 0x3FB8D9
        case .bulwark: 0x4A6FD0
        case .doubleEcho: 0x8E5BD6
        case .surgeSpark: 0xE0A82E
        }
        let orb = art.paint(color), rim = art.paint(0xF4F1FF)
        art.ellipse(V(0, 0), 11, 11, rim, 0)
        art.ellipse(V(0, 0), 9.4, 9.4, orb, 2)
        let ink = art.paint(0xFFFFFF, flat: true)
        switch kind {
        case .mend:
            art.capsule(V(-4.5, 0), V(4.5, 0), 1.5, 1.5, ink, 4)
            art.capsule(V(0, -4.5), V(0, 4.5), 1.5, 1.5, ink, 4)
        case .overdrive:
            art.capsule(V(0, -5), V(0, 4), 1.4, 1.4, ink, 4)
            art.capsule(V(0, 5), V(-4, 1), 1.4, 1.4, ink, 4)
            art.capsule(V(0, 5), V(4, 1), 1.4, 1.4, ink, 4)
        case .quicksilver:
            art.capsule(V(2, 6), V(-3, -0.5), 1.5, 1.3, ink, 4)
            art.capsule(V(-3, -0.5), V(3, 0.5), 1.3, 1.3, ink, 4)
            art.capsule(V(3, 0.5), V(-2, -6), 1.3, 0.8, ink, 4)
        case .bulwark:
            art.polygon([V(-5, 5), V(5, 5), V(5, -1), V(0, -6), V(-5, -1)], ink, 4, round: 0)
        case .doubleEcho:
            for x in [-2.6, 2.6] {
                for i in 0..<12 {
                    let a = Double(i) / 12 * 2 * Double.pi, b = a + 2 * Double.pi / 12
                    art.capsule(V(x + 3.4 * cosine(a), 3.4 * sine(a)), V(x + 3.4 * cosine(b), 3.4 * sine(b)), 0.8, 0.8, ink, 4)
                }
            }
        case .surgeSpark:
            art.capsule(V(0, -7), V(0, 7), 0.6, 0.6, ink, 4)
            art.capsule(V(-7, 0), V(7, 0), 0.6, 0.6, ink, 4)
            art.polygon([V(0, 5), V(1.6, 1.6), V(5, 0), V(1.6, -1.6), V(0, -5), V(-1.6, -1.6), V(-5, 0), V(-1.6, 1.6)],
                        ink, 4, round: 0)
        }
        return art.render()
    }

    // MARK: Echoes

    /// An echo is the same drawing seen through a bad screen: one colour, every third line
    /// missing, brighter round the edges.
    public static func ghost(of image: PixelImage, tint: Tint, phase: Int = 0) -> PixelImage {
        var result = PixelImage(width: image.width, height: image.height)
        for y in 0..<image.height where (y + phase) % 3 != 0 {
            for x in 0..<image.width where image.isOpaque(x, y) {
                let source = image[x, y]
                let light = (Double(source.r) * 0.3 + Double(source.g) * 0.55 + Double(source.b) * 0.15) / 255
                let edge = !image.isOpaque(x - 1, y) || !image.isOpaque(x + 1, y) || !image.isOpaque(x, y - 1)
                var color = tint.mixed(with: Tint(0xFFFFFF), edge ? 0.75 : light * 0.55)
                color.a = edge ? 230 : UInt8(80 + light * 90)
                result[x, y] = color
            }
        }
        return result
    }

    // MARK: Drawing helpers

    static func disc(_ image: inout PixelImage, _ cx: Double, _ cy: Double, _ r: Double, _ tint: Tint) {
        guard r > 0 else { return }
        let lowX = max(0, Int(cx - r)), highX = min(image.width - 1, Int(cx + r + 1))
        let lowY = max(0, Int(cy - r)), highY = min(image.height - 1, Int(cy + r + 1))
        guard lowX <= highX, lowY <= highY else { return }
        for y in lowY...highY {
            for x in lowX...highX {
                let dx = Double(x) + 0.5 - cx, dy = Double(y) + 0.5 - cy
                if dx * dx + dy * dy <= r * r { image.blend(x, y, tint) }
            }
        }
    }

    static func ring(
        _ image: inout PixelImage, _ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ thick: Double, _ tint: Tint
    ) {
        guard rx > thick, ry > thick else { return }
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

    static func line(_ image: inout PixelImage, _ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ tint: Tint) {
        let steps = max(1, Int(max(abs(x1 - x0), abs(y1 - y0))))
        for s in 0...steps {
            let t = Double(s) / Double(steps)
            image.blend(Int((x0 + (x1 - x0) * t).rounded()), Int((y0 + (y1 - y0) * t).rounded()), tint)
        }
    }
}

private extension Dice {
    /// 0 up to but not including `n`.
    mutating func below(_ n: Int) -> Int { int(0...max(0, n - 1)) }
}
