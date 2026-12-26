import AfterblowArt
import AfterblowEngine
import SwiftUI

/// A wide button with a title and a small note.
struct MenuButton: View {
    let title: String
    var detail: String?
    var primary = false
    /// For a button that stands alone.
    var centered = false
    var width: CGFloat = 210
    var height: CGFloat = 38
    var scale: CGFloat = 2
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if centered { Spacer(minLength: 0) }
                PixelText(title, scale: scale, color: primary ? Theme.night : Theme.ink, shadow: primary ? nil : Theme.shadow)
                Spacer(minLength: centered ? 0 : 4)
                if let detail {
                    PixelText(detail, scale: 1.5, color: primary ? Theme.night : Theme.muted, shadow: nil)
                }
            }
            .padding(.horizontal, 14)
            .frame(width: width, height: height)
        }
        .buttonStyle(PixelButtonStyle(fill: primary ? Theme.gold : Theme.raised))
        .onPad(.confirm, if: primary, action)
        .accessibilityLabel(detail.map { "\(title), \($0)" } ?? title)
        .accessibilityIdentifier(title)
    }
}

/// What a fighter can do, in the controls they are done with.
struct MoveList: View {
    let fighter: FighterID
    var width: CGFloat = 320
    /// Called with a move somebody taps to see it; without it the list is only text.
    var show: ((MoveSlot) -> Void)?

    private struct Row {
        let input: String
        let effect: String
        var slot: MoveSlot?
    }

    private var moves: [Row] {
        let spec = fighter.spec
        return [
            Row(input: "Light ×3", effect: "Three quick ones", slot: .light3),
            Row(input: "Heavy", effect: "Hard blow. Down + Heavy sweeps", slot: .heavy),
            Row(input: "Toward + Heavy", effect: "\(spec.signature.name)\(spec.signature.outcome)", slot: .signature),
            Row(input: "Guard + Light", effect: "Throw", slot: .toss),
            Row(input: "Special", effect: spec.special.name, slot: .special),
            Row(input: "Down + Special", effect: spec.downSpecial.name, slot: .downSpecial),
            Row(input: "Jump, Special", effect: spec.airSpecial.name),
            Row(input: "Surge", effect: "\(spec.superMove.name) (full red bar)", slot: .superMove),
            Row(input: "Again", effect: "A copy repeats your last 3 seconds"),
            Row(input: "Toward ×2", effect: "Quick step. Away ×2 hops back"),
        ]
    }

    /// What goes over into what, as long as the blow before has landed.
    private var combos: [Row] {
        let own = fighter.spec.signature
        return [
            Row(input: "Light ×3, Heavy", effect: "Ends with the \(own.name)"),
            Row(input: "Heavy, Heavy", effect: "Kick, then the \(own.name)"),
            Row(input: "Down + Light", effect: "Then Light, or Heavy for the legs"),
            Row(input: "In the air", effect: "Light, Heavy, Special"),
        ] + (own.isLauncher ? [Row(input: "\(own.name), Up", effect: "Jump after them and keep hitting")] : []) + [
            Row(input: "Any hit, Special", effect: "And out of a special: Surge"),
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: show == nil ? 3 : 5) {
            ForEach(moves, id: \.input) { row in
                if let show, let slot = row.slot {
                    Button { show(slot) } label: {
                        line(row).padding(.vertical, 2).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Shows the move")
                    .accessibilityIdentifier(row.input)
                } else {
                    line(row)
                }
            }
            PixelText("Combos", scale: 1.5, color: Theme.cyan).padding(.top, 4)
            ForEach(combos, id: \.input) { line($0) }
        }
        .frame(width: width, alignment: .leading)
    }

    private func line(_ row: Row) -> some View {
        HStack(alignment: .top, spacing: 8) {
            PixelText(row.input, scale: 1.5, color: Theme.gold, width: 136)
                .frame(width: 136, alignment: .leading)
            PixelText(row.effect, scale: 1.5, width: width - (show == nil ? 144 : 162))
            if show != nil, row.slot != nil {
                Spacer(minLength: 0)
                PixelText("▶", scale: 1.5, color: Theme.cyan)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private extension Move {
    /// What a signature blow does to them, in a word.
    var outcome: String {
        isLauncher ? ", up they go" : staggers ? ", leaves them dizzy" : guardType == .high ? ", from above" : ", far away"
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
