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
            let room = proxy.size.width - 28 - (tile * 4 + 12) - 12 - 20
            ZStack {
                Backdrop(stage: .frost, dim: 0.7)
                VStack(alignment: .leading, spacing: 8) {
                    MenuBar(title: "Fighters", back: { model.go(.title, .back) })
                    HStack(alignment: .top, spacing: 12) {
                        grid(tile: tile)
                        detail(width: room)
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
    private func detail(width: CGFloat) -> some View {
        if model.availableFighters.contains(selected) {
            ScrollViewReader { scroll in
                ScrollView(.vertical, showsIndicators: false) {
                    profile(width: width) { slot in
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

    private func profile(width: CGFloat, show: @escaping (MoveSlot) -> Void) -> some View {
        let spec = selected.spec
        let owned = model.hasSecondColors(selected)
        let variant = secondColors && owned ? 1 : 0
        return VStack(alignment: .leading, spacing: 7) {
            portrait(width: width, variant: variant)
                .id("fighter")
            PixelText(spec.bio, scale: 1.5, width: width)
            PixelText("Would change: \(spec.regret)", scale: 1.5, color: Theme.cyan, width: width)
            MoveList(fighter: selected, width: width, show: show)
            if owned {
                ChoiceRow(label: "Colors", choices: [(false, "First"), (true, "Second")], selection: secondColors,
                          labelWidth: 62) { value in
                    model.click()
                    secondColors = value
                }
            } else {
                PixelText("Win \(Unlocks.winsForSecondColors) fights as \(spec.short) for second colors.",
                          scale: 1.5, color: Theme.muted, width: width)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelPanel(opacity: 0.85)
    }

    /// At home, going through every move or the one that was asked for.
    private func portrait(width: CGFloat, variant: Int) -> some View {
        let spec = selected.spec
        let record = model.profile.record(of: selected)
        let words: CGFloat = 158
        let routine = shown.map { Routine(selected, [.stand(6), .move($0.slot), .stand(50)]) } ?? .everything(selected)
        return StageWindow(stage: Story.home(of: selected), size: CGSize(width: width, height: 196), scale: 1.5) {
            StandingFighter(
                routine: routine, variant: variant, scale: 1.5, start: shown?.since ?? Date(timeIntervalSinceReferenceDate: 0)
            )
            .offset(x: -(words + 6) / 2)
        }
        .overlay(alignment: .trailing) {
            VStack(alignment: .leading, spacing: 5) {
                PixelText(spec.name, scale: 2, width: words - 16)
                PixelText(spec.title, scale: 1.5, color: Tint(FighterArt.accent(selected, variant: variant)), width: words - 16)
                Spacer(minLength: 0)
                StatBar(label: "Health", value: spec.health, low: 910, high: 1180)
                StatBar(label: "Speed", value: spec.walk, low: 1.4, high: 2.5)
                StatBar(label: "Jump", value: spec.jump, low: 6.4, high: 8.0)
                PixelText("\(record.wins) won of \(record.matches)", scale: 1.5, color: Theme.muted)
            }
            .padding(8)
            .frame(width: words, height: 184, alignment: .topLeading)
            .pixelPanel(Theme.night, opacity: 0.72)
            .padding(.trailing, 6)
        }
    }
}
