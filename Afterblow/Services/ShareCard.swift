import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI
import UIKit

/// The picture a player can send round after a daily bout, drawn in the game's own style.
enum ShareCard {
    static func make(day: String, outcome: Outcome) -> UIImage {
        let width = 320, height = 180
        let stage = StageArt.scene(DailyBout(day: day).stage)
        var card = PixelImage(width: width, height: height, fill: Theme.night)
        // The middle of the stage, with the floor near the bottom of the card.
        let left = (StageArt.width - width) / 2, top = StageArt.floorRow + 16 - height
        for layer in stage.layers { card.draw(layer.image.cropped(x: left, y: top, width: width, height: height), x: 0, y: 0) }
        card.fill(x: 0, y: 0, width: width, height: 62, Theme.night.opacity(0.75))

        let setup = DailyBout(day: day).setup
        let floor = height - 16
        for (side, id) in [setup.first, setup.second].enumerated() {
            let won = outcome.winnerSide == side
            let key = PoseKey(won ? .victory : .defeat, won ? 1 : 0)
            var sprite = FighterArt.sprite(id, key, variant: side == 1 && setup.first == setup.second ? 1 : 0)
            var x = side == 0 ? 84 - FighterArt.anchorX : 236 - (FighterArt.width - 1 - FighterArt.anchorX)
            if side == 1 { sprite = sprite.mirrored() }
            if !won { x += side == 0 ? -10 : 10 }
            card.draw(sprite, x: x, y: floor - FighterArt.anchorY)
        }

        func write(_ text: String, y: Int, color: Tint, scale: Int = 1) {
            let image = PixelFont.render(text, color: color, shadow: Theme.shadow).scaled(by: scale)
            card.draw(image, x: (width - image.width) / 2, y: y)
        }
        write("AFTERBLOW", y: 6, color: Theme.ink, scale: 3)
        write("Daily Bout · \(day)", y: 40, color: Theme.muted)
        write(outcome.won ? "Won · \(outcome.score ?? 0) points" : "Lost · \(outcome.score ?? 0) points",
              y: 51, color: outcome.won ? Theme.gold : Theme.rose)
        write("\(setup.first.spec.short) vs \(setup.second.spec.short)", y: height - 12, color: Theme.ink)
        return card.scaled(by: 4).uiImage
    }
}

/// The system share sheet.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
