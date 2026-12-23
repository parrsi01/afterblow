import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI

/// Everyone who fights, who they are and what they can do.
struct FightersScreen: View {
    @EnvironmentObject private var model: AppModel
    @State private var selected = FighterID.juno
    @State private var secondColors = false
    /// A move somebody asked to see, and when.
    @State private var shown: (slot: MoveSlot, since: Date)?

    var body: some View {
        GeometryReader { proxy in
            let tile = min(64, max(42, ((proxy.size.height - 92) / 5).rounded(.down)))
            ZStack {
                Backdrop(stage: .frost, dim: 0.7)
                VStack(alignment: .leading, spacing: 8) {
                    MenuBar(title: "Fighters", back: { model.go(.title, .back) })
                    HStack(alignment: .top, spacing: 12) {
                        grid(tile: tile)
                        detail
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
        }
    }

    private func grid(tile: CGFloat) -> some View {
        VStack(spacing: 4) {
            ForEach(0..<5, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(0..<4, id: \.self) { column in
                        cell(FighterID.allCases[row * 4 + column], tile: tile)
                    }
                }
            }
        }
    }

    private func cell(_ id: FighterID, tile: CGFloat) -> some View {
        let locked = !model.availableFighters.contains(id)
        return Button {
            model.click()
            selected = id
            secondColors = false
            shown = nil
        } label: {
            PortraitFrame(fighter: id, scale: tile / 64, selected: selected == id, locked: locked)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(locked ? "Locked fighter" : id.spec.name)
        .accessibilityAddTraits(selected == id ? .isSelected : [])
    }

    @ViewBuilder
    private var detail: some View {
        if model.availableFighters.contains(selected) {
            ScrollViewReader { scroll in
                ScrollView(.vertical, showsIndicators: false) {
                    profile { slot in
                        model.click()
                        shown = (slot, Date())
                        // Up to where the fighter is, in case the list was scrolled down.
                        withAnimation(.easeOut(duration: 0.2)) { scroll.scrollTo("fighter", anchor: .top) }
                    }
                }
            }
        } else {
            VStack(spacing: 10) {
                PixelText("?", scale: 8, color: Theme.muted)
                PixelText("Finish the story to meet them.", scale: 2, color: Theme.muted, width: 260, alignment: .center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .pixelPanel(opacity: 0.85)
        }
    }

    private func profile(show: @escaping (MoveSlot) -> Void) -> some View {
        let spec = selected.spec
        let record = model.profile.record(of: selected)
        let owned = model.hasSecondColors(selected)
        let variant = secondColors && owned ? 1 : 0
        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .bottom, spacing: 12) {
                if let shown {
                    FighterSpriteView(
                        routine: Routine(selected, [.stand(6), .move(shown.slot), .stand(50)]), variant: variant, scale: 1.5,
                        start: shown.since)
                } else {
                    FighterSpriteView(routine: .everything(selected), variant: variant, scale: 1.5)
                }
                VStack(alignment: .leading, spacing: 4) {
                    PixelText(spec.name, scale: 2, width: 140)
                    PixelText(spec.title, scale: 1.5, color: Tint(FighterArt.accent(selected, variant: variant)),
                              width: 140)
                    StatBar(label: "Health", value: spec.health, low: 920, high: 1180)
                    StatBar(label: "Speed", value: spec.walk, low: 1.4, high: 2.5)
                    StatBar(label: "Jump", value: spec.jump, low: 6.4, high: 8.0)
                    PixelText("\(record.wins) won of \(record.matches)", scale: 1.5, color: Theme.muted)
                }
            }
            .id("fighter")
            PixelText(spec.bio, scale: 1.5, width: detailWidth)
            PixelText("Would change: \(spec.regret)", scale: 1.5, color: Theme.cyan, width: detailWidth)
            MoveList(fighter: selected, width: detailWidth, show: show)
            if owned {
                ChoiceRow(label: "Colors", choices: [(false, "First"), (true, "Second")], selection: secondColors,
                          labelWidth: 62) { value in
                    model.click()
                    secondColors = value
                }
            } else {
                PixelText("Win \(Unlocks.winsForSecondColors) fights as \(spec.short) for second colors.",
                          scale: 1.5, color: Theme.muted, width: detailWidth)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelPanel(opacity: 0.85)
    }

    private let detailWidth: CGFloat = 310
}
