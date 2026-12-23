import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI
import UIKit

/// The picture a player can send round after a daily bout, drawn in the game's own style.
enum ShareCard {
    static func make(day: String, outcome: Outcome) -> UIImage {
        let width = 640, height = 360
        let bout = DailyBout(day: day), setup = bout.setup
        let scene = StageArt.scene(bout.stage)
        var card = PixelImage(width: width, height: height, fill: Theme.night)
        // The middle of the stage, with the floor near the bottom of the card.
        let floor = height - 44
        card.draw(scene.still(cheering: true), x: (width - StageArt.width) / 2, y: floor - StageArt.floorRow)
        for y in 0..<150 {
            card.fill(x: 0, y: y, width: width, height: 1, Theme.night.opacity(0.86 * (1 - Double(y) / 150)))
        }

        for (side, id) in [setup.first, setup.second].enumerated() {
            let won = outcome.winnerSide == side
            let drawn = FighterArt.sheet(id).image(
                PoseKey(won ? .victory : .defeat, won ? 6 : 2), variant: side == 1 && setup.first == setup.second ? 1 : 0)
            let feet = side == 0 ? 190 : width - 190
            let left = side == 0 ? drawn.left : -drawn.left - drawn.image.width
            card.draw(drawn.image, x: feet + left, y: floor + drawn.top, mirrored: side == 1)
        }

        func write(_ text: String, size: Int, y: Int, color: Tint) {
            let image = PixelFont.fine(text, size: size, color: color, shadow: Theme.shadow, outline: Theme.night)
            card.draw(image, x: (width - image.width) / 2, y: y)
        }
        write("AFTERBLOW", size: 6, y: 10, color: Theme.ink)
        write("Daily Bout · \(day)", size: 2, y: 76, color: Theme.muted)
        write(outcome.won ? "Won · \(outcome.score ?? 0) points" : "Lost · \(outcome.score ?? 0) points", size: 3, y: 100,
              color: outcome.won ? Theme.gold : Theme.rose)
        write("\(setup.first.spec.short) vs \(setup.second.spec.short)", size: 3, y: height - 36, color: Theme.ink)
        return card.scaled(by: 2).uiImage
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
