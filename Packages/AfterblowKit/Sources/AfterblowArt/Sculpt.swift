/// A point or a direction. In rig space x points forward and y points up.
public struct V: Sendable, Equatable {
    public var x: Double
    public var y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    public static func + (a: V, b: V) -> V { V(a.x + b.x, a.y + b.y) }
    public static func - (a: V, b: V) -> V { V(a.x - b.x, a.y - b.y) }
    public static func * (a: V, s: Double) -> V { V(a.x * s, a.y * s) }
    public var length: Double { (x * x + y * y).squareRoot() }
    public var unit: V { length > 0 ? self * (1 / length) : V(0, 1) }
    public func dot(_ other: V) -> Double { x * other.x + y * other.y }
    /// Turned a quarter to the right: for an upright direction, this is "forward".
    public var right: V { V(y, -x) }
    public func mixed(_ other: V, _ t: Double) -> V { V(x + (other.x - x) * t, y + (other.y - y) * t) }
}

/// Builds a shaded sprite from solid shapes.
///
/// Shapes are written into a buffer that remembers material, surface direction and
/// depth for every pixel. Turning that into colour afterwards gives consistent light,
/// clean outlines and lines where one part passes in front of another.
struct Sculpt {
    struct Paint {
        var ramp: Ramp
        /// Always the base shade: for lettering, eyes and other marks.
        var flat = false
        /// Lit from within: bright, and without an outline.
        var glows = false
    }

    let width: Int
    let height: Int
    let scale: Double
    /// Where rig (0, 0) lands in the picture.
    let origin: V

    private var paints: [Paint] = []
    private var material: [Int16]
    private var layer: [Int16]
    private var nx: [Float]
    private var ny: [Float]
    private var shift: [Int8]
    /// 0 is a fighter's own colours, 1 the second set.
    var variant = 0
    /// Colours that are the same in both sets: skin, hair and eyes.
    var kept: Set<UInt32> = []
    /// Second-set colours chosen by hand, where the usual rule changes too little.
    var swaps: [UInt32: UInt32] = [:]

    init(width: Int, height: Int, scale: Double = 1, origin: V) {
        self.width = width
        self.height = height
        self.scale = scale
        self.origin = origin
        material = Array(repeating: -1, count: width * height)
        layer = Array(repeating: -1, count: width * height)
        nx = Array(repeating: 0, count: width * height)
        ny = Array(repeating: 0, count: width * height)
        shift = Array(repeating: 0, count: width * height)
    }

    mutating func paint(_ hex: UInt32, flat: Bool = false, glows: Bool = false) -> Int {
        let ramp = Ramp(variant == 0 ? hex : swaps[hex] ?? (kept.contains(hex) ? hex : Ramp.alternate(hex)))


        if let found = paints.firstIndex(where: { $0.ramp == ramp && $0.flat == flat && $0.glows == glows }) {
            return found
        }
        paints.append(Paint(ramp: ramp, flat: flat, glows: glows))
        return paints.count - 1
    }

    /// Rig space to picture space.
    func project(_ p: V) -> V { V(origin.x + p.x * scale, origin.y - p.y * scale) }

    @inline(__always)
    private mutating func put(_ x: Int, _ y: Int, _ m: Int, _ z: Int, _ normalX: Double, _ normalY: Double, _ tone: Int) {
        guard x >= 0, y >= 0, x < width, y < height else { return }
        let index = y * width + x
        let old = Int(layer[index])
        if z < old { return }
        // Within one part, keep whichever surface faces the viewer more: joints stay smooth.
        if z == old, Int(material[index]) == m {
            let before = Double(nx[index] * nx[index] + ny[index] * ny[index])
            if normalX * normalX + normalY * normalY > before { return }
        }
        material[index] = Int16(m)
        layer[index] = Int16(z)
        nx[index] = Float(normalX)
        ny[index] = Float(normalY)
        shift[index] = Int8(tone)
    }

    /// A limb: a round bar from `a` to `b` whose thickness goes from `ra` to `rb`.
    mutating func capsule(_ a: V, _ b: V, _ ra: Double, _ rb: Double, _ m: Int, _ z: Int, tone: Int = 0) {
        let p = project(a), q = project(b)
        let r0 = ra * scale, r1 = rb * scale
        let reach = max(r0, r1) + 1
        let minX = Int((min(p.x, q.x) - reach).rounded(.down)), maxX = Int((max(p.x, q.x) + reach).rounded(.up))
        let minY = Int((min(p.y, q.y) - reach).rounded(.down)), maxY = Int((max(p.y, q.y) + reach).rounded(.up))
        let dx = q.x - p.x, dy = q.y - p.y
        let span = dx * dx + dy * dy
        for y in max(0, minY)...max(max(0, minY), min(height - 1, maxY)) {
            for x in max(0, minX)...max(max(0, minX), min(width - 1, maxX)) {
                let px = Double(x) + 0.5 - p.x, py = Double(y) + 0.5 - p.y
                let t = span > 0 ? max(0, min(1, (px * dx + py * dy) / span)) : 0
                let ox = px - dx * t, oy = py - dy * t
                let r = max(0.55, r0 + (r1 - r0) * t)
                if ox * ox + oy * oy <= r * r {
                    put(x, y, m, z, ox / r, -oy / r, tone)
                }
            }
        }
    }

    /// A round mass. `angle` is in radians, counterclockwise in rig space.
    mutating func ellipse(_ c: V, _ rx: Double, _ ry: Double, _ m: Int, _ z: Int, angle: Double = 0, tone: Int = 0) {
        let p = project(c)
        let a = max(0.6, rx * scale), b = max(0.6, ry * scale)
        let reach = max(a, b) + 1
        let co = cosine(angle), si = sine(angle)
        for y in max(0, Int(p.y - reach))...max(max(0, Int(p.y - reach)), min(height - 1, Int(p.y + reach) + 1)) {
            for x in max(0, Int(p.x - reach))...max(max(0, Int(p.x - reach)), min(width - 1, Int(p.x + reach) + 1)) {
                let px = Double(x) + 0.5 - p.x, py = -(Double(y) + 0.5 - p.y)
                let u = (px * co + py * si) / a, v = (-px * si + py * co) / b
                let q = u * u + v * v
                if q <= 1 {
                    put(x, y, m, z, u * co - v * si, u * si + v * co, tone)
                }
            }
        }
    }

    /// A flat panel such as cloth. `round` bends the shading across its width, `facing`
    /// tilts the whole panel.
    mutating func polygon(_ points: [V], _ m: Int, _ z: Int, facing: V = V(0, 0), round: Double = 0.55, tone: Int = 0) {
        guard points.count > 2 else { return }
        let projected = points.map { project($0) }
        let minX = projected.map(\.x).min()!, maxX = projected.map(\.x).max()!
        let minY = projected.map(\.y).min()!, maxY = projected.map(\.y).max()!
        let span = max(1, maxX - minX)
        for y in max(0, Int(minY))...max(max(0, Int(minY)), min(height - 1, Int(maxY) + 1)) {
            let cy = Double(y) + 0.5
            var crossings: [Double] = []
            for i in projected.indices {
                let a = projected[i], b = projected[(i + 1) % projected.count]
                if (a.y <= cy && b.y > cy) || (b.y <= cy && a.y > cy) {
                    crossings.append(a.x + (cy - a.y) / (b.y - a.y) * (b.x - a.x))
                }
            }
            crossings.sort()
            var i = 0
            while i + 1 < crossings.count {
                let from = Int((crossings[i] - 0.5).rounded(.up)), to = Int((crossings[i + 1] - 0.5).rounded(.down))
                if to >= from {
                    for x in from...to {
                        let across = ((Double(x) + 0.5 - minX) / span) * 2 - 1
                        put(x, y, m, z, max(-0.95, min(0.95, facing.x + across * round)), facing.y, tone)
                    }
                }
                i += 2
            }
        }
    }

    /// Single pixels, placed in picture space: eyes, buttons, stitches.
    mutating func dot(_ x: Int, _ y: Int, _ m: Int, _ z: Int, tone: Int = 0) {
        put(x, y, m, z, 0, 0, tone)
    }

    /// A one pixel line drawn only across what is already there, at or below layer `z`.
    mutating func seam(_ a: V, _ b: V, _ m: Int, _ z: Int, tone: Int = 0) {
        let p = project(a), q = project(b)
        let steps = max(1, Int(max(abs(q.x - p.x), abs(q.y - p.y)).rounded(.up)))
        for i in 0...steps {
            let t = Double(i) / Double(steps)
            let x = Int((p.x + (q.x - p.x) * t).rounded(.down)), y = Int((p.y + (q.y - p.y) * t).rounded(.down))
            guard x >= 0, y >= 0, x < width, y < height else { continue }
            let index = y * width + x
            guard material[index] >= 0, Int(layer[index]) <= z else { continue }
            material[index] = Int16(m)
            shift[index] = Int8(tone)
        }
    }

    // MARK: Colour

    /// Light comes from above and from the side the figure faces.
    private static let light = (x: 0.50, y: 0.68, z: 0.54)

    func render(rim: Tint? = Tint(0x8FB4FF), outline: Bool = true) -> PixelImage {
        var image = PixelImage(width: width, height: height)
        for y in 0..<height {
            for x in 0..<width {
                let index = y * width + x
                let m = Int(material[index])
                guard m >= 0 else { continue }
                let paint = paints[m]
                let z = Int(layer[index])
                let normalX = Double(nx[index]), normalY = Double(ny[index])
                var level = 2
                if paint.glows {
                    level = normalX * normalX + normalY * normalY < 0.35 ? 4 : 3
                } else if !paint.flat {
                    let normalZ = max(0, 1 - normalX * normalX - normalY * normalY).squareRoot()
                    let lit = normalX * Self.light.x + normalY * Self.light.y + normalZ * Self.light.z
                    level = lit < -0.08 ? 0 : (lit < 0.28 ? 1 : (lit < 0.80 ? 2 : (lit < 0.95 ? 3 : 4)))
                }
                level = max(0, min(4, level + Int(shift[index])))
                var color = paint.ramp[level]

                // A line along the edge of anything passing in front of this pixel.
                if !paint.glows {
                    for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
                        let ox = x + dx, oy = y + dy
                        guard ox >= 0, oy >= 0, ox < width, oy < height else { continue }
                        let other = oy * width + ox
                        if material[other] >= 0, Int(layer[other]) >= z + 2, !paints[Int(material[other])].glows {
                            color = paint.ramp.line.mixed(with: paint.ramp[0], 0.45)
                            break
                        }
                    }
                }
                // A thin cool light down the back.
                if let rim, !paint.glows, !paint.flat, normalX < -0.62, x > 0, material[index - 1] < 0 {
                    color = color.mixed(with: rim, 0.42)
                }
                image[x, y] = color
            }
        }
        if outline { addOutline(to: &image) }
        return image
    }

    private func addOutline(to image: inout PixelImage) {
        var lines: [(Int, Int, Tint)] = []
        for y in 0..<height {
            for x in 0..<width where material[y * width + x] < 0 {
                var best = -1
                var color = Tint.clear
                for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
                    let ox = x + dx, oy = y + dy
                    guard ox >= 0, oy >= 0, ox < width, oy < height else { continue }
                    let other = oy * width + ox
                    let m = Int(material[other])
                    guard m >= 0, !paints[m].glows, Int(layer[other]) > best else { continue }
                    best = Int(layer[other])
                    color = paints[m].ramp.line
                }
                if best >= 0 { lines.append((x, y, color)) }
            }
        }
        for (x, y, color) in lines { image[x, y] = color }
    }
}

// The package has no Foundation dependency, so sine and cosine come from a short series
// that is plenty precise for drawing.
func sine(_ angle: Double) -> Double {
    var a = angle.truncatingRemainder(dividingBy: 2 * Double.pi)
    if a > Double.pi { a -= 2 * Double.pi }
    if a < -Double.pi { a += 2 * Double.pi }
    if a > Double.pi / 2 { a = Double.pi - a }
    if a < -Double.pi / 2 { a = -Double.pi - a }
    let s = a * a
    return a * (1 - s / 6 * (1 - s / 20 * (1 - s / 42 * (1 - s / 72))))
}

func cosine(_ angle: Double) -> Double { sine(angle + Double.pi / 2) }
