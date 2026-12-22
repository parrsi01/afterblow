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

/// Builds a shaded picture from solid shapes, the way pre-rendered sprites of the late
/// nineties were made. Shapes are drawn three times larger than the finished picture,
/// remembering material, surface direction and depth for every sample. They are then lit
/// smoothly, brought down to size, and coloured from seven shades with ordered dithering,
/// with a dark line around the outside.
struct Sculpt {
    struct Paint {
        var ramp: Ramp
        /// Always the base shade: for lettering, eyes and other marks.
        var flat = false
        /// Lit from within: bright, and without an outline.
        var glows = false
    }

    /// Samples per finished pixel, each way.
    static let samples = 3

    /// The size of the finished picture.
    let width: Int
    let height: Int
    /// Finished pixels per rig unit.
    let scale: Double
    /// Where rig (0, 0) lands in the finished picture.
    let origin: V

    private let wide: Int
    private let tall: Int
    private var paints: [Paint] = []
    private var material: [Int16]
    private var layer: [Int16]
    private var nx: [Float]
    private var ny: [Float]
    private var shift: [Int8]
    /// The part of the sample buffer that holds anything.
    private var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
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
        wide = width * Self.samples
        tall = height * Self.samples
        material = Array(repeating: -1, count: wide * tall)
        layer = Array(repeating: -1, count: wide * tall)
        nx = Array(repeating: 0, count: wide * tall)
        ny = Array(repeating: 0, count: wide * tall)
        shift = Array(repeating: 0, count: wide * tall)
    }

    mutating func paint(_ hex: UInt32, flat: Bool = false, glows: Bool = false) -> Int {
        let ramp = Ramp(variant == 0 ? hex : swaps[hex] ?? (kept.contains(hex) ? hex : Ramp.alternate(hex)))
        if let found = paints.firstIndex(where: { $0.ramp == ramp && $0.flat == flat && $0.glows == glows }) {
            return found
        }
        paints.append(Paint(ramp: ramp, flat: flat, glows: glows))
        return paints.count - 1
    }

    /// Rig space to finished picture space.
    func project(_ p: V) -> V { V(origin.x + p.x * scale, origin.y - p.y * scale) }

    /// Rig space to the sample buffer.
    private func sample(_ p: V) -> V { project(p) * Double(Self.samples) }

    /// Rig units to samples.
    private var zoom: Double { scale * Double(Self.samples) }

    @inline(__always)
    private mutating func put(_ x: Int, _ y: Int, _ m: Int, _ z: Int, _ normalX: Double, _ normalY: Double, _ tone: Int) {
        guard x >= 0, y >= 0, x < wide, y < tall else { return }
        let index = y * wide + x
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
        if x < minX { minX = x }
        if x > maxX { maxX = x }
        if y < minY { minY = y }
        if y > maxY { maxY = y }
    }

    /// A limb: a round bar from `a` to `b` whose thickness goes from `ra` to `rb`.
    mutating func capsule(_ a: V, _ b: V, _ ra: Double, _ rb: Double, _ m: Int, _ z: Int, tone: Int = 0) {
        let p = sample(a), q = sample(b)
        let r0 = ra * zoom, r1 = rb * zoom
        let least = 0.62 * Double(Self.samples)
        let reach = max(r0, r1, least) + 1
        let left = max(0, Int((min(p.x, q.x) - reach).rounded(.down)))
        let right = min(wide - 1, Int((max(p.x, q.x) + reach).rounded(.up)))
        let top = max(0, Int((min(p.y, q.y) - reach).rounded(.down)))
        let bottom = min(tall - 1, Int((max(p.y, q.y) + reach).rounded(.up)))
        guard left <= right, top <= bottom else { return }
        let dx = q.x - p.x, dy = q.y - p.y
        let span = dx * dx + dy * dy
        for y in top...bottom {
            for x in left...right {
                let px = Double(x) + 0.5 - p.x, py = Double(y) + 0.5 - p.y
                let t = span > 0 ? max(0, min(1, (px * dx + py * dy) / span)) : 0
                let ox = px - dx * t, oy = py - dy * t
                let r = max(least, r0 + (r1 - r0) * t)
                if ox * ox + oy * oy <= r * r {
                    put(x, y, m, z, ox / r, -oy / r, tone)
                }
            }
        }
    }

    /// A round mass. `angle` is in radians, counterclockwise in rig space.
    mutating func ellipse(_ c: V, _ rx: Double, _ ry: Double, _ m: Int, _ z: Int, angle: Double = 0, tone: Int = 0) {
        let p = sample(c)
        let least = 0.65 * Double(Self.samples)
        let a = max(least, rx * zoom), b = max(least, ry * zoom)
        let reach = max(a, b) + 1
        let co = cosine(angle), si = sine(angle)
        let left = max(0, Int(p.x - reach)), right = min(wide - 1, Int(p.x + reach) + 1)
        let top = max(0, Int(p.y - reach)), bottom = min(tall - 1, Int(p.y + reach) + 1)
        guard left <= right, top <= bottom else { return }
        for y in top...bottom {
            for x in left...right {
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
        let projected = points.map { sample($0) }
        let minPX = projected.map(\.x).min()!, maxPX = projected.map(\.x).max()!
        let minPY = projected.map(\.y).min()!, maxPY = projected.map(\.y).max()!
        let span = max(1, maxPX - minPX)
        let top = max(0, Int(minPY)), bottom = min(tall - 1, Int(maxPY) + 1)
        guard top <= bottom else { return }
        for y in top...bottom {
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
                        let across = ((Double(x) + 0.5 - minPX) / span) * 2 - 1
                        put(x, y, m, z, max(-0.95, min(0.95, facing.x + across * round)), facing.y, tone)
                    }
                }
                i += 2
            }
        }
    }

    /// Single finished pixels: eyes, buttons, stitches.
    mutating func dot(_ x: Int, _ y: Int, _ m: Int, _ z: Int, tone: Int = 0) {
        let s = Self.samples
        for dy in 0..<s {
            for dx in 0..<s { put(x * s + dx, y * s + dy, m, z, 0, 0, tone) }
        }
    }

    /// A one pixel line drawn only across what is already there, at or below layer `z`.
    mutating func seam(_ a: V, _ b: V, _ m: Int, _ z: Int, tone: Int = 0) {
        let p = project(a), q = project(b)
        let steps = max(1, Int(max(abs(q.x - p.x), abs(q.y - p.y)).rounded(.up)))
        let s = Self.samples
        for i in 0...steps {
            let t = Double(i) / Double(steps)
            let x = Int((p.x + (q.x - p.x) * t).rounded(.down)), y = Int((p.y + (q.y - p.y) * t).rounded(.down))
            guard x >= 0, y >= 0, x < width, y < height else { continue }
            for dy in 0..<s {
                for dx in 0..<s {
                    let index = (y * s + dy) * wide + x * s + dx
                    guard material[index] >= 0, Int(layer[index]) <= z else { continue }
                    material[index] = Int16(m)
                    shift[index] = Int8(tone)
                }
            }
        }
    }

    // MARK: Colour

    /// Light comes from above and from the side the figure faces.
    private static let light = (x: 0.46, y: 0.70, z: 0.55)
    private static let bayer: [Double] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map { ($0 + 0.5) / 16 }

    func render(rim: Tint? = Tint(0x9CC4FF), outline: Bool = true) -> PixelImage {
        var image = PixelImage(width: width, height: height)
        guard maxX >= 0 else { return image }
        let s = Self.samples
        let count = width * height
        /// The material and layer chosen for each finished pixel.
        var chosen = [Int16](repeating: -1, count: count)
        var depth = [Int16](repeating: -1, count: count)
        /// How many samples of each finished pixel are covered.
        var covered = [UInt8](repeating: 0, count: count)
        var light = [Float](repeating: 0, count: count)
        var side = [Float](repeating: 0, count: count)
        var tone = [Int8](repeating: 0, count: count)

        let firstX = minX / s, lastX = maxX / s, firstY = minY / s, lastY = maxY / s
        var found = [Int](repeating: -1, count: s * s)
        var tally = [Int](repeating: 0, count: s * s)
        for y in firstY...lastY {
            for x in firstX...lastX {
                var kinds = 0, total = 0
                for dy in 0..<s {
                    for dx in 0..<s {
                        let m = Int(material[(y * s + dy) * wide + x * s + dx])
                        guard m >= 0 else { continue }
                        total += 1
                        var k = 0
                        while k < kinds, found[k] != m { k += 1 }
                        if k == kinds {
                            found[k] = m
                            tally[k] = 0
                            kinds += 1
                        }
                        tally[k] += 1
                    }
                }
                let at = y * width + x
                covered[at] = UInt8(total)
                guard total * 2 >= s * s else { continue }
                // The nearest material that fills a good part of the pixel, so straps and
                // blades survive; otherwise whatever fills most of it.
                var best = -1, bestLayer = -1, most = 0, mostKind = 0
                for k in 0..<kinds {
                    if tally[k] > most { most = tally[k]; mostKind = k }
                    guard tally[k] * 3 >= s * s else { continue }
                    var z = -1
                    for dy in 0..<s {
                        for dx in 0..<s {
                            let index = (y * s + dy) * wide + x * s + dx
                            if Int(material[index]) == found[k] { z = max(z, Int(layer[index])) }
                        }
                    }
                    if z > bestLayer { bestLayer = z; best = k }
                }
                if best < 0 { best = mostKind }
                let m = found[best]

                var sum = 0.0, lean = 0.0, z = -1, n = 0, shade = 0
                for dy in 0..<s {
                    for dx in 0..<s {
                        let index = (y * s + dy) * wide + x * s + dx
                        guard Int(material[index]) == m else { continue }
                        let normalX = Double(nx[index]), normalY = Double(ny[index])
                        let normalZ = max(0, 1 - normalX * normalX - normalY * normalY).squareRoot()
                        sum += normalX * Self.light.x + normalY * Self.light.y + normalZ * Self.light.z
                        lean += normalX
                        z = max(z, Int(layer[index]))
                        shade = Int(shift[index])
                        n += 1
                    }
                }
                chosen[at] = Int16(m)
                depth[at] = Int16(z)
                light[at] = Float(sum / Double(max(1, n)))
                side[at] = Float(lean / Double(max(1, n)))
                tone[at] = Int8(shade)
            }
        }

        for y in firstY...lastY {
            for x in firstX...lastX {
                let at = y * width + x
                let m = Int(chosen[at])
                guard m >= 0 else { continue }
                let paint = paints[m]
                let z = Int(depth[at])
                let lit = Double(light[at])
                var level = 3
                if paint.glows {
                    level = lit > 0.62 ? 6 : 4
                } else if !paint.flat {
                    let position = max(0, min(1, (lit + 0.28) / 1.22)) * 5
                    let low = Int(position)
                    // Flat bands of colour, dithered only where one turns into the next.
                    let part = max(0, min(1, (position - Double(low) - 0.3) / 0.4))
                    level = low + (part > Self.bayer[(y & 3) * 4 + (x & 3)] ? 1 : 0)
                    if lit > 0.985 { level = 6 }
                }
                level = max(0, min(6, level + Int(tone[at])))
                var color = paint.ramp.tones[level]

                // A line along the edge of anything passing in front of this pixel.
                if !paint.glows {
                    for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
                        let ox = x + dx, oy = y + dy
                        guard ox >= 0, oy >= 0, ox < width, oy < height else { continue }
                        let other = oy * width + ox
                        if chosen[other] >= 0, Int(depth[other]) >= z + 2, !paints[Int(chosen[other])].glows {
                            color = paint.ramp.line.mixed(with: paint.ramp.tones[1], 0.4)
                            break
                        }
                    }
                }
                // A thin cool light down the back.
                if let rim, !paint.glows, !paint.flat, side[at] < -0.55, x > 0, chosen[at - 1] < 0 {
                    color = color.mixed(with: rim, 0.5)
                }
                image[x, y] = color
            }
        }
        if outline { addOutline(to: &image, chosen: chosen, depth: depth, covered: covered) }
        return image
    }

    /// The dark line round the outside, softened where it turns a corner.
    private func addOutline(to image: inout PixelImage, chosen: [Int16], depth: [Int16], covered: [UInt8]) {
        var lines: [(Int, Int, Tint)] = []
        let sides = [(-1, 0), (1, 0), (0, -1), (0, 1)]
        let corners = [(-1, -1), (1, -1), (-1, 1), (1, 1)]
        for y in 0..<height {
            for x in 0..<width where chosen[y * width + x] < 0 {
                var best = -1
                var color = Tint.clear
                func look(_ offsets: [(Int, Int)]) {
                    for (dx, dy) in offsets {
                        let ox = x + dx, oy = y + dy
                        guard ox >= 0, oy >= 0, ox < width, oy < height else { continue }
                        let other = oy * width + ox
                        let m = Int(chosen[other])
                        guard m >= 0, !paints[m].glows, Int(depth[other]) > best else { continue }
                        best = Int(depth[other])
                        color = paints[m].ramp.line
                    }
                }
                look(sides)
                if best >= 0 {
                    lines.append((x, y, color))
                } else if covered[y * width + x] > 0 {
                    look(corners)
                    if best >= 0 { lines.append((x, y, color.opacity(0.55))) }
                }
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
