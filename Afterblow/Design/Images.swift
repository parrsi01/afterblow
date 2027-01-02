import AfterblowArt
import AfterblowEngine
import SpriteKit
import UIKit

private func bitmap(_ bytes: [UInt8], width: Int, height: Int) -> CGImage {
    CGImage(
        width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
        provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
}

/// A texture that stays sharp when enlarged.
private func sharpTexture(_ image: CGImage) -> SKTexture {
    let texture = SKTexture(cgImage: image)
    texture.filteringMode = .nearest
    return texture
}

extension PixelImage {
    var cgImage: CGImage { bitmap(premultipliedBytes, width: width, height: height) }
    var uiImage: UIImage { UIImage(cgImage: cgImage, scale: 1, orientation: .up) }
    var texture: SKTexture { sharpTexture(cgImage) }
}

extension ArtFile.Page {
    var texture: SKTexture { sharpTexture(bitmap(bytes, width: width, height: height)) }
}

extension Tint {
    var uiColor: UIColor {
        UIColor(red: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: CGFloat(a) / 255)
    }
}

/// Pictures the menus show, made once and kept.
@MainActor
enum Pictures {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 72 << 20
        return cache
    }()

    private static func keep(_ image: UIImage, _ key: String) {
        cache.setObject(image, forKey: key as NSString, cost: Int(image.size.width * image.size.height) * 4)
    }

    private static func cached(_ key: String, _ make: () -> PixelImage) -> UIImage {
        if let found = cache.object(forKey: key as NSString) { return found }
        let image = make().uiImage
        keep(image, key)
        return image
    }

    /// Letters with `size` pixels for each of the font's own.
    static func text(
        _ lines: [String], size: Int, color: Tint, shadow: Tint?, outline: Tint?, alignment: PixelFont.Alignment
    ) -> UIImage {
        let key = "t|\(lines.joined(separator: "\n"))|\(size)|\(color.hashValue)|\(shadow?.hashValue ?? 0)|\(outline?.hashValue ?? 0)|\(alignment)"
        return cached(key) {
            PixelFont.fine(lines, size: size, color: color, shadow: shadow, outline: outline, alignment: alignment)
        }
    }

    // MARK: Fighters

    private static var faces: [String: PixelImage] = [:]

    static func face(_ id: FighterID, _ expression: FaceExpression, colors: ColorSet = .first) -> PixelImage {
        let key = "\(id.rawValue)|\(expression)|\(colors)"
        if let found = faces[key] { return found }
        let face = FighterArt.portrait(id, expression: expression, colors: colors)
        // The shop shows everybody in everything. Unpacking a face again takes a moment, keeping
        // hundreds of them takes megabytes.
        if faces.count > 48 { faces.removeAll() }
        faces[key] = face
        return face
    }

    /// A face `size` pixels across.
    static func portrait(_ id: FighterID, size: Int, expression: FaceExpression = .neutral, colors: ColorSet = .first) -> UIImage {
        cached("p|\(id.rawValue)|\(size)|\(expression)|\(colors)") { face(id, expression, colors: colors).shrunk(to: size) }
    }

    /// The same face as an echo of that kind.
    static func portrait(_ id: FighterID, size: Int, colors: ColorSet, echo: EchoStyle?) -> UIImage {
        guard let echo else { return portrait(id, size: size, colors: colors) }
        return cached("pe|\(id.rawValue)|\(size)|\(colors)|\(echo)") {
            EffectArt.ghost(of: face(id, .neutral, colors: colors).shrunk(to: size), style: echo)
        }
    }

    /// The last few fighters whose drawings a menu has shown.
    private static var sheets: [FighterSheet] = []

    private static func sheet(_ id: FighterID) -> FighterSheet {
        if let found = sheets.first(where: { $0.id == id }) { return found }
        let sheet = FighterArt.sheet(id)
        sheets = Array(([sheet] + sheets).prefix(4))
        return sheet
    }

    /// One drawing, and where its top left corner is from the point between the feet.
    struct Figure {
        let image: UIImage
        let left: Int
        let top: Int
    }

    /// `echo` turns the fighter into an echo of that kind, at this step of its shimmer.
    static func figure(
        _ id: FighterID, _ key: PoseKey, colors: ColorSet = .first, echo: EchoStyle? = nil, phase: Int = 0
    ) -> Figure {
        let sheet = sheet(id), place = sheet.place(key)
        let image = cached("s|\(id.rawValue)|\(key.action)|\(key.frame)|\(colors)|\(echo?.rawValue ?? "")|\(phase)") {
            let drawn = sheet.image(key, colors: colors).image
            return echo.map { EffectArt.ghost(of: drawn, style: $0, phase: phase) } ?? drawn
        }
        return Figure(image: image, left: place.left, top: place.top)
    }

    /// Perks, things from the shop and power-ups.
    enum Thing: Hashable {
        case perk(Perk), extra(Extra), pickup(PickupKind)
    }

    /// One of them on a square canvas, at most `size` pixels across.
    static func thing(_ thing: Thing, size: Int) -> UIImage {
        cached("g|\(thing)|\(size)") {
            switch thing {
            case .perk(let perk): return EffectArt.good(perk).shrunk(to: size)
            case .extra(let extra): return EffectArt.good(extra).shrunk(to: size)
            case .pickup(let kind):
                let drawn = EffectArt.pickup(kind), side = max(drawn.width, drawn.height)
                var canvas = PixelImage(width: side, height: side)
                canvas.draw(drawn, x: (side - drawn.width) / 2, y: (side - drawn.height) / 2)
                return canvas.shrunk(to: size)
            }
        }
    }

    /// What lies under somebody's feet.
    static func shadow(width: Int) -> UIImage { cached("shadow|\(width)") { EffectArt.shadow(width: width) } }

    // MARK: Stages

    /// A stage as one picture, for the menus and conversations.
    static func backdrop(_ stage: StageID) -> UIImage {
        cached(backdropKey(stage)) { backdropImage(stage) }
    }

    /// Only the part that is painted all the way across.
    nonisolated static let backdropSize = CGSize(width: StageArt.width, height: StageArt.bottomRow - 72)

    private nonisolated static func backdropImage(_ stage: StageID) -> PixelImage {
        StageArt.scene(stage).still().cropped(
            x: 0, y: 72, width: Int(backdropSize.width), height: Int(backdropSize.height))
    }

    private static func backdropKey(_ stage: StageID) -> String { "b|\(stage.rawValue)" }

    /// Puts the backdrops together away from the main thread, so that no screen waits for one.
    static func warmBackdrops() async {
        for stage in StageID.allCases where cache.object(forKey: backdropKey(stage) as NSString) == nil {
            let image = await Task.detached(priority: .utility) { backdropImage(stage) }.value
            keep(image.uiImage, backdropKey(stage))
        }
    }
}
