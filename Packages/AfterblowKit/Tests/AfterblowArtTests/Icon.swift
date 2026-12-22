import Foundation
import Testing
import AfterblowEngine
@testable import AfterblowArt
#if canImport(ImageIO)
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
#endif

/// Draws the app icon from the game's own art. Run with `AFTERBLOW_ICON=<file without
/// extension>`; on a Mac it writes a PNG, elsewhere raw pixels for `Tools/topng.py`.
@Test(.enabled(if: ProcessInfo.processInfo.environment["AFTERBLOW_ICON"] != nil))
func makeIcon() throws {
    let path = ProcessInfo.processInfo.environment["AFTERBLOW_ICON"]!
    let image = appIcon()
    #if canImport(ImageIO)
    let large = image.scaled(by: 8)
    var bytes = large.premultipliedBytes
    // The pointer is only good inside the closure, so the picture is made there.
    let picture = bytes.withUnsafeMutableBytes { pixels in
        CGContext(
            data: pixels.baseAddress, width: large.width, height: large.height, bitsPerComponent: 8,
            bytesPerRow: large.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)?.makeImage()
    }
    let cgImage = try #require(picture)
    let url = URL(fileURLWithPath: path + ".png")
    let target = try #require(CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(target, cgImage, nil)
    #expect(CGImageDestinationFinalize(target))
    #else
    var data = Data("\(image.width) \(image.height)\n".utf8)
    data.append(contentsOf: image.premultipliedBytes)
    try data.write(to: URL(fileURLWithPath: path + ".rgba"))
    #endif
}

/// 128 by 128: a fighter in front of the stopped clock, her echo at her shoulder.
func appIcon() -> PixelImage {
    let size = 128
    var icon = PixelImage(width: size, height: size, fill: Tint(0x140F28))

    // Night sky in bands, dithered where they meet.
    let bands: [UInt32] = [0x140F28, 0x1B1334, 0x251841, 0x33204E, 0x472957, 0x61335C]
    for y in 0..<size {
        let position = Double(y) / Double(size) * Double(bands.count - 1)
        let low = Int(position), part = position - Double(low)
        for x in 0..<size {
            let dithered = part > 0.66 || (part > 0.33 && (x + y) % 2 == 0)
            icon[x, y] = Tint(bands[min(bands.count - 1, low + (dithered ? 1 : 0))])
        }
    }

    // The clock face, stopped three seconds before midnight.
    let centre = (x: 66.0, y: 54.0)
    for y in 0..<size {
        for x in 0..<size {
            let distance = ((Double(x) - centre.x) * (Double(x) - centre.x) + (Double(y) - centre.y) * (Double(y) - centre.y)).squareRoot()
            if distance <= 47 { icon[x, y] = Tint(distance > 43 ? 0xC8A45A : distance > 41 ? 0x8A6A3A : 0xF3E9C6) }
        }
    }
    func line(_ degrees: Double, from: Double, to: Double, width: Double, _ tint: Tint) {
        let radians = degrees * Double.pi / 180
        let direction = (x: sine(radians), y: -cosine(radians))
        var step = from
        while step <= to {
            let px = centre.x + direction.x * step, py = centre.y + direction.y * step
            let reach = Int(width.rounded(.up))
            for dy in -reach...reach {
                for dx in -reach...reach {
                    let x = Int(px.rounded()) + dx, y = Int(py.rounded()) + dy
                    let ox = Double(x) - px, oy = Double(y) - py
                    if (ox * ox + oy * oy).squareRoot() <= width, x >= 0, y >= 0, x < size, y < size { icon[x, y] = tint }
                }
            }
            step += 0.5
        }
    }
    for hour in 0..<12 {
        line(Double(hour) * 30, from: 33, to: 38, width: hour % 3 == 0 ? 1.4 : 0.6, Tint(0x6B4E2E))
    }
    line(-2, from: 0, to: 22, width: 1.8, Tint(0x2A1C2E))
    line(-18, from: 0, to: 35, width: 1.1, Tint(0xC4473E))

    // Her last three seconds, two steps behind.
    let face = FighterArt.portrait(.juno, width: 112, height: 112, expression: .fierce)
    var far = EffectArt.ghost(of: face, tint: Tint(0x7FE8FF), phase: 1)
    for y in 0..<far.height {
        for x in 0..<far.width where far.isOpaque(x, y) {
            var tint = far[x, y]
            tint.a = UInt8(Int(tint.a) * 55 / 100)
            far[x, y] = tint
        }
    }

    icon.draw(far, x: -18, y: 18)
    icon.draw(EffectArt.ghost(of: face, tint: Tint(0x7FE8FF)), x: -2, y: 17)

    // A dark rim keeps her clear of the ghosts.
    let rim = face.silhouette(Tint(0x140F28))
    for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (-1, -1), (1, -1)] { icon.draw(rim, x: 20 + dx, y: 16 + dy) }
    icon.draw(face, x: 20, y: 16)
    return icon
}
