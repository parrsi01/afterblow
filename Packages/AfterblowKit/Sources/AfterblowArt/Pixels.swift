/// A colour with 8 bits per channel and straight (not premultiplied) alpha.
public struct Tint: Sendable, Equatable, Hashable {
    public var r: UInt8
    public var g: UInt8
    public var b: UInt8
    public var a: UInt8

    public init(_ r: UInt8, _ g: UInt8, _ b: UInt8, _ a: UInt8 = 255) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    public init(_ hex: UInt32, alpha: UInt8 = 255) {
        self.init(UInt8(hex >> 16 & 255), UInt8(hex >> 8 & 255), UInt8(hex & 255), alpha)
    }

    public static let clear = Tint(0, 0, 0, 0)

    /// Bytes in memory order R, G, B, A.
    var packed: UInt32 { UInt32(r) | UInt32(g) << 8 | UInt32(b) << 16 | UInt32(a) << 24 }

    init(packed: UInt32) {
        self.init(
            UInt8(truncatingIfNeeded: packed), UInt8(truncatingIfNeeded: packed >> 8),
            UInt8(truncatingIfNeeded: packed >> 16), UInt8(truncatingIfNeeded: packed >> 24))
    }

    public func mixed(with other: Tint, _ amount: Double) -> Tint {
        func blend(_ x: UInt8, _ y: UInt8) -> UInt8 {
            UInt8((Double(x) + (Double(y) - Double(x)) * amount).rounded())
        }
        return Tint(blend(r, other.r), blend(g, other.g), blend(b, other.b), blend(a, other.a))
    }

    public func opacity(_ value: Double) -> Tint {
        Tint(r, g, b, UInt8(max(0, min(255, value * 255))))
    }
}

/// A small picture, top row first.
public struct PixelImage: Sendable, Equatable {
    public let width: Int
    public let height: Int
    public private(set) var pixels: [UInt32]

    public init(width: Int, height: Int, fill: Tint = .clear) {
        self.width = width
        self.height = height
        pixels = Array(repeating: fill.packed, count: width * height)
    }

    /// `pixels` are R, G, B, A in memory order, not premultiplied.
    init(width: Int, height: Int, pixels: [UInt32]) {
        precondition(pixels.count == width * height)
        self.width = width
        self.height = height
        self.pixels = pixels
    }

    static func premultiplied(_ value: UInt32) -> UInt32 {
        let alpha = value >> 24
        guard alpha < 255 else { return value }
        func part(_ shift: UInt32) -> UInt32 { (((value >> shift & 255) * alpha + 127) / 255) << shift }
        return part(0) | part(8) | part(16) | alpha << 24
    }

    @inline(__always)
    public func contains(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < width && y < height }

    public subscript(x: Int, y: Int) -> Tint {
        get { contains(x, y) ? Tint(packed: pixels[y * width + x]) : .clear }
        set { if contains(x, y) { pixels[y * width + x] = newValue.packed } }
    }

    public func isOpaque(_ x: Int, _ y: Int) -> Bool {
        contains(x, y) && pixels[y * width + x] >> 24 > 0
    }

    /// All four neighbours are visible too.
    func isSurrounded(_ x: Int, _ y: Int) -> Bool {
        isOpaque(x - 1, y) && isOpaque(x + 1, y) && isOpaque(x, y - 1) && isOpaque(x, y + 1)
    }

    /// Paints over what is there, honouring alpha.
    public mutating func blend(_ x: Int, _ y: Int, _ tint: Tint) {
        guard contains(x, y), tint.a > 0 else { return }
        let index = y * width + x
        if tint.a == 255 || pixels[index] >> 24 == 0 {
            pixels[index] = tint.packed
            return
        }
        let under = Tint(packed: pixels[index])
        let alpha = Double(tint.a) / 255
        let below = Double(under.a) / 255
        let total = alpha + below * (1 - alpha)
        func channel(_ top: UInt8, _ bottom: UInt8) -> UInt8 {
            UInt8(((Double(top) * alpha + Double(bottom) * below * (1 - alpha)) / total).rounded())
        }
        pixels[index] = Tint(
            channel(tint.r, under.r), channel(tint.g, under.g), channel(tint.b, under.b),
            UInt8((total * 255).rounded())).packed
    }

    public mutating func fill(x: Int, y: Int, width w: Int, height h: Int, _ tint: Tint) {
        guard w > 0, h > 0 else { return }
        for py in max(0, y)..<max(max(0, y), min(height, y + h)) {
            for px in max(0, x)..<max(max(0, x), min(width, x + w)) { blend(px, py, tint) }
        }
    }

    public mutating func draw(_ image: PixelImage, x: Int, y: Int, mirrored: Bool = false) {
        guard mirrored else { return draw(image, rows: 0..<image.height, x: x, y: y) }
        for row in 0..<image.height {
            for column in 0..<image.width {
                let value = image.pixels[row * image.width + (mirrored ? image.width - 1 - column : column)]
                if value >> 24 > 0 { blend(x + column, y + row, Tint(packed: value)) }
            }
        }
    }

    /// Copies some rows of a picture whose top left corner is at (x, y), leaving out what is
    /// see-through.
    mutating func draw(_ image: PixelImage, rows: Range<Int>, x: Int, y: Int) {
        let first = max(0, -x), last = min(image.width, width - x)
        guard first < last else { return }
        for row in rows where y + row >= 0 && y + row < height {
            let from = row * image.width, to = (y + row) * width + x
            for column in first..<last {
                let value = image.pixels[from + column]
                if value >> 24 == 255 { pixels[to + column] = value } else if value >> 24 > 0 {
                    blend(x + column, y + row, Tint(packed: value))
                }
            }
        }
    }

    public func mirrored() -> PixelImage {
        var result = PixelImage(width: width, height: height)
        for y in 0..<height {
            for x in 0..<width { result.pixels[y * width + x] = pixels[y * width + width - 1 - x] }
        }
        return result
    }

    /// Every visible pixel in one colour, for flashes, silhouettes and ghosts.
    public func silhouette(_ tint: Tint) -> PixelImage {
        var result = self
        for index in result.pixels.indices where result.pixels[index] >> 24 > 0 {
            result.pixels[index] = tint.packed
        }
        return result
    }

    /// Makes everything from `row` downwards transparent.
    public mutating func clear(rowsFrom row: Int) {
        guard row < height else { return }
        for index in (max(0, row) * width)..<pixels.count { pixels[index] = 0 }
    }

    /// The smallest rectangle holding every visible pixel.
    public var bounds: (x: Int, y: Int, width: Int, height: Int)? {
        var minX = width, minY = height, maxX = -1, maxY = -1
        for y in 0..<height {
            for x in 0..<width where pixels[y * width + x] >> 24 > 0 {
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        return maxX < 0 ? nil : (minX, minY, maxX - minX + 1, maxY - minY + 1)
    }

    public func cropped(x: Int, y: Int, width w: Int, height h: Int) -> PixelImage {
        var result = PixelImage(width: w, height: h)
        for row in 0..<h {
            for column in 0..<w { result[column, row] = self[x + column, y + row] }
        }
        return result
    }

    /// A square picture made smaller, each pixel the average of what it covers.
    public func shrunk(to size: Int) -> PixelImage {
        guard size < width, size > 0 else { return self }
        var result = PixelImage(width: size, height: size)
        let step = Double(width) / Double(size)
        for y in 0..<size {
            for x in 0..<size {
                var r = 0.0, g = 0.0, b = 0.0, a = 0.0, area = 0.0
                let x0 = Double(x) * step, x1 = x0 + step, y0 = Double(y) * step, y1 = y0 + step
                for row in Int(y0)..<min(height, Int(y1.rounded(.up))) {
                    let tall = min(y1, Double(row + 1)) - max(y0, Double(row))
                    for column in Int(x0)..<min(width, Int(x1.rounded(.up))) {
                        let part = (min(x1, Double(column + 1)) - max(x0, Double(column))) * tall
                        let tint = self[column, row], solid = part * Double(tint.a)
                        r += Double(tint.r) * solid
                        g += Double(tint.g) * solid
                        b += Double(tint.b) * solid
                        a += solid
                        area += part
                    }
                }
                guard a > 0, area > 0 else { continue }
                result[x, y] = Tint(UInt8(r / a), UInt8(g / a), UInt8(b / a), UInt8(min(255, a / area)))
            }
        }
        return result
    }

    /// Every pixel repeated `factor` times each way, for pictures that leave the game.
    public func scaled(by factor: Int) -> PixelImage {
        guard factor > 1 else { return self }
        var result = PixelImage(width: width * factor, height: height * factor)
        for y in 0..<result.height {
            for x in 0..<result.width {
                result.pixels[y * result.width + x] = pixels[(y / factor) * width + x / factor]
            }
        }
        return result
    }

    /// Twice the size with diagonal steps smoothed over: each pixel becomes four, and a
    /// corner takes its neighbours' colour where those two agree (the Scale2x rule).
    public func smoothed(keepingCorners: Bool = false) -> PixelImage {
        var result = PixelImage(width: width * 2, height: height * 2)
        for y in 0..<height {
            for x in 0..<width {
                let near = Neighbours(self, x, y, keepingCorners: keepingCorners)
                let to = y * 2 * result.width + x * 2
                result.pixels[to] = near.turns(.upLeft) ? near.left : near.own
                result.pixels[to + 1] = near.turns(.upRight) ? near.right : near.own
                result.pixels[to + result.width] = near.turns(.downLeft) ? near.left : near.own
                result.pixels[to + result.width + 1] = near.turns(.downRight) ? near.right : near.own
            }
        }
        return result
    }

    /// Three times the size by the same idea (the Scale3x rule).
    public func smoothedThreefold(keepingCorners: Bool = false) -> PixelImage {
        var result = PixelImage(width: width * 3, height: height * 3)
        for y in 0..<height {
            for x in 0..<width {
                let near = Neighbours(self, x, y, keepingCorners: keepingCorners), own = near.own
                var nine = [UInt32](repeating: own, count: 9)
                let a = near.turns(.upLeft), c = near.turns(.upRight), g = near.turns(.downLeft), i = near.turns(.downRight)
                if a { nine[0] = near.left }
                if (a && own != near.upRight) || (c && own != near.upLeft) { nine[1] = near.up }
                if c { nine[2] = near.right }
                if (a && own != near.downLeft) || (g && own != near.upLeft) { nine[3] = near.left }
                if (c && own != near.downRight) || (i && own != near.upRight) { nine[5] = near.right }
                if g { nine[6] = near.left }
                if (g && own != near.downRight) || (i && own != near.downLeft) { nine[7] = near.down }
                if i { nine[8] = near.right }
                for row in 0..<3 {
                    let to = (y * 3 + row) * result.width + x * 3
                    for column in 0..<3 { result.pixels[to + column] = nine[row * 3 + column] }
                }
            }
        }
        return result
    }

    /// A pixel and the eight around it.
    private struct Neighbours {
        enum Corner { case upLeft, upRight, downLeft, downRight }

        let own, up, down, left, right, upLeft, upRight, downLeft, downRight: UInt32
        let keepingCorners: Bool

        init(_ image: PixelImage, _ x: Int, _ y: Int, keepingCorners: Bool) {
            func at(_ x: Int, _ y: Int) -> UInt32 { image.contains(x, y) ? image.pixels[y * image.width + x] : 0 }
            own = at(x, y)
            up = at(x, y - 1)
            down = at(x, y + 1)
            left = at(x - 1, y)
            right = at(x + 1, y)
            upLeft = at(x - 1, y - 1)
            upRight = at(x + 1, y - 1)
            downLeft = at(x - 1, y + 1)
            downRight = at(x + 1, y + 1)
            self.keepingCorners = keepingCorners
        }

        /// Whether a corner of the pixel takes the colour that two of its neighbours share.
        func turns(_ corner: Corner) -> Bool {
            guard up != down, left != right else { return false }
            let (side, end, beyond) = switch corner {
            case .upLeft: (left, up, upLeft)
            case .upRight: (right, up, upRight)
            case .downLeft: (left, down, downLeft)
            case .downRight: (right, down, downRight)
            }
            guard side == end else { return false }
            guard own != 0 else { return true }
            // Lines that touch corner to corner stay joined.
            if beyond == own { return false }
            // The square corner of a D is what tells it from an O.
            return !(keepingCorners && (side == left ? right : left) == own && (end == up ? down : up) == own)
        }
    }

    /// `factor` times the size with rounded corners, for factors made of twos and threes.
    func rounded(_ factor: Int) -> PixelImage {
        var image = self, left = factor
        while left % 2 == 0 {
            image = image.smoothed(keepingCorners: left == factor)
            left /= 2
        }
        while left % 3 == 0 {
            image = image.smoothedThreefold(keepingCorners: left == factor)
            left /= 3
        }
        return image
    }

    /// Premultiplied RGBA bytes, the form image libraries want.
    public var premultipliedBytes: [UInt8] {
        [UInt8](unsafeUninitializedCapacity: pixels.count * 4) { output, count in
            count = pixels.count * 4
            for (index, value) in pixels.enumerated() {
                let packed = Self.premultiplied(value)
                output[index * 4] = UInt8(truncatingIfNeeded: packed)
                output[index * 4 + 1] = UInt8(truncatingIfNeeded: packed >> 8)
                output[index * 4 + 2] = UInt8(truncatingIfNeeded: packed >> 16)
                output[index * 4 + 3] = UInt8(truncatingIfNeeded: packed >> 24)
            }
        }
    }
}
