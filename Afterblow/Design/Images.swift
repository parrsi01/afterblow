import AfterblowArt
import AfterblowEngine
import SpriteKit
import UIKit

extension PixelImage {
    var cgImage: CGImage {
        let data = Data(premultipliedBytes) as CFData
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: CGDataProvider(data: data)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }

    var uiImage: UIImage { UIImage(cgImage: cgImage, scale: 1, orientation: .up) }

    /// A texture that stays sharp when enlarged.
    var texture: SKTexture {
        let texture = SKTexture(cgImage: cgImage)
        texture.filteringMode = .nearest
        return texture
    }
}

extension SKSpriteNode {
    /// Shows a texture at one game pixel for each of its own, keeping any mirroring or
    /// enlargement the node already has.
    func show(_ texture: SKTexture) {
        let scale = (x: xScale, y: yScale)
        xScale = 1
        yScale = 1
        self.texture = texture
        size = texture.size()
        xScale = scale.x
        yScale = scale.y
    }
}

extension Tint {
    var uiColor: UIColor {
        UIColor(red: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: CGFloat(a) / 255)
    }
}

/// Pictures the menus show, drawn once and kept.
@MainActor
enum Pictures {
    private static let cache = NSCache<NSString, UIImage>()

    private static func cached(_ key: String, _ make: () -> PixelImage) -> UIImage {
        if let found = cache.object(forKey: key as NSString) { return found }
        let image = make().uiImage
        cache.setObject(image, forKey: key as NSString)
        return image
    }

    static func text(
        _ lines: [String], color: Tint, shadow: Tint?, outline: Tint?, alignment: PixelFont.Alignment
    ) -> UIImage {
        let key = "t|\(lines.joined(separator: "\n"))|\(color.hashValue)|\(shadow?.hashValue ?? 0)|\(outline?.hashValue ?? 0)|\(alignment)"
        return cached(key) {
            PixelFont.render(lines, color: color, shadow: shadow, outline: outline, alignment: alignment)
        }
    }

    static func portrait(_ id: FighterID, expression: FaceExpression = .neutral, variant: Int = 0) -> UIImage {
        cached("p|\(id.rawValue)|\(expression)|\(variant)") {
            FighterArt.portrait(id, expression: expression, variant: variant)
        }
    }

    /// The part of a sprite's canvas that a standing fighter occupies.
    static let spriteCrop = (x: FighterArt.anchorX - 46, y: FighterArt.anchorY - 112, width: 104, height: 116)

    static func sprite(_ id: FighterID, _ key: PoseKey, variant: Int = 0, ghost: Tint? = nil) -> UIImage {
        cached("s|\(id.rawValue)|\(key.action)|\(key.frame)|\(variant)|\(ghost?.hashValue ?? 0)") {
            var image = FighterArt.sprite(id, key, variant: variant)
            if let ghost { image = EffectArt.ghost(of: image, tint: ghost) }
            let crop = spriteCrop
            return image.cropped(x: crop.x, y: crop.y, width: crop.width, height: crop.height)
        }
    }

    /// A stage as one picture, for the menus and conversations.
    static func backdrop(_ stage: StageID) -> UIImage {
        cached(backdropKey(stage)) { StageArt.scene(stage).still() }
    }

    private static func backdropKey(_ stage: StageID) -> String { "b|\(stage.rawValue)" }

    /// Draws the backdrops away from the main thread, so that no screen waits for one.
    static func warmBackdrops() async {
        for stage in StageID.allCases where cache.object(forKey: backdropKey(stage) as NSString) == nil {
            let image = await Task.detached(priority: .utility) { StageArt.scene(stage).still() }.value
            cache.setObject(image.uiImage, forKey: backdropKey(stage) as NSString)
        }
    }
}
