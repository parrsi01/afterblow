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

    @inline(__always)
    public func contains(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < width && y < height }

    public subscript(x: Int, y: Int) -> Tint {
        get { contains(x, y) ? Tint(packed: pixels[y * width + x]) : .clear }
        set { if contains(x, y) { pixels[y * width + x] = newValue.packed } }
    }

    public func isOpaque(_ x: Int, _ y: Int) -> Bool {
        contains(x, y) && pixels[y * width + x] >> 24 > 0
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
        for row in 0..<image.height {
            for column in 0..<image.width {
                let value = image.pixels[row * image.width + (mirrored ? image.width - 1 - column : column)]
                if value >> 24 > 0 { blend(x + column, y + row, Tint(packed: value)) }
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

    /// Premultiplied RGBA bytes, the form image libraries want.

    public var premultipliedBytes: [UInt8] {
        var bytes = [UInt8](repeating: 0, count: pixels.count * 4)
        for (index, value) in pixels.enumerated() {
            let tint = Tint(packed: value)
            let alpha = Int(tint.a)
            bytes[index * 4] = UInt8((Int(tint.r) * alpha + 127) / 255)
            bytes[index * 4 + 1] = UInt8((Int(tint.g) * alpha + 127) / 255)
            bytes[index * 4 + 2] = UInt8((Int(tint.b) * alpha + 127) / 255)
            bytes[index * 4 + 3] = tint.a
        }
        return bytes
    }
}
