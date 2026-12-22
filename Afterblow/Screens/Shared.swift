import AfterblowArt
import AfterblowEngine
import SwiftUI

/// A wide button with a title and a small note.
struct MenuButton: View {
    let title: String
    var detail: String?
    var primary = false
    var width: CGFloat = 210
    var height: CGFloat = 38
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                PixelText(title, scale: 2, color: primary ? Theme.night : Theme.ink, shadow: primary ? nil : Theme.shadow)
                Spacer(minLength: 4)
                if let detail {
                    PixelText(detail, scale: 1, color: primary ? Theme.night : Theme.muted, shadow: nil)
                }
            }
            .padding(.horizontal, 14)
            .frame(width: width, height: height)
        }
        .buttonStyle(PixelButtonStyle(fill: primary ? Theme.gold : Theme.raised))
        .accessibilityLabel(detail.map { "\(title), \($0)" } ?? title)
    }
}

/// What a fighter can do, in the controls they are done with.
struct MoveList: View {
    let fighter: FighterID
    var width: CGFloat = 320

    private var rows: [(String, String)] {
        let spec = fighter.spec
        return [
            ("Light ×3", "Combo"),
            ("Heavy", "Hard blow. Down + Heavy sweeps"),
            ("Guard + Light", "Throw"),
            ("Special", spec.special.name),
            ("Down + Special", spec.downSpecial.name),
            ("Surge", "\(spec.superMove.name) (full red bar)"),
            ("Echo", "Your last three seconds strike again"),
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(rows, id: \.0) { input, effect in
                HStack(alignment: .top, spacing: 8) {
                    PixelText(input, scale: 1.5, color: Theme.gold)
                        .frame(width: 118, alignment: .leading)
                    PixelText(effect, scale: 1.5, width: width - 126)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(width: width, alignment: .leading)
    }
}

/// A labelled bar for comparing fighters.
struct StatBar: View {
    let label: String
    let value: Double
    let low: Double
    let high: Double

    var body: some View {
        HStack(spacing: 6) {
            PixelText(label, scale: 1.5, color: Theme.muted)
                .frame(width: 52, alignment: .leading)
            HStack(spacing: 2) {
                ForEach(0..<8, id: \.self) { step in
                    Rectangle()
                        .fill((step < filled ? Theme.gold : Theme.raised).color)
                        .frame(width: 8, height: 8)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(filled) of 8")
    }

    private var filled: Int {
        1 + Int((min(1, max(0, (value - low) / (high - low))) * 7).rounded())
    }
}
