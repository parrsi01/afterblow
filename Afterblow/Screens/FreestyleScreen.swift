import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI

/// Pick two fighters and the rules, and fight.
struct FreestyleScreen: View {
    @EnvironmentObject private var model: AppModel
    @State private var choice = Freestyle()
    /// Whether a tap in the grid picks the opponent rather than the player.
    @State private var pickingOpponent = false

    var body: some View {
        GeometryReader { proxy in
            // As large as the height allows, while leaving room for the rules beside it.
            let tallest = ((proxy.size.height - 96) / 4).rounded(.down)
            let widest = ((proxy.size.width - 28 - 12 - 230) / 5 - 4).rounded(.down)
            let tile = min(64, max(40, min(tallest, widest)))
            let optionsWidth = proxy.size.width - 28 - (tile * 5 + 16) - 12
            ZStack {
                Backdrop(stage: choice.stage ?? .market, dim: 0.68)
                VStack(alignment: .leading, spacing: 8) {
                    MenuBar(title: "Freestyle", back: { model.go(.title, .back) }) {
                        MenuButton(title: "Fight!", primary: true, width: 120, height: 32) {
                            model.fight(freestyle: choice)
                        }
                    }
                    HStack(alignment: .top, spacing: 12) {
                        VStack(spacing: 4) {
                            picker
                            grid(tile: tile)
                        }
                        ScrollView(.vertical, showsIndicators: false) { options(width: optionsWidth - 16) }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
        }
        .onAppear {
            choice = model.profile.freestyle
            // A save from another day may name someone not yet unlocked.
            if !model.availableFighters.contains(choice.player) { choice.player = .juno }
            if let opponent = choice.opponent, !model.availableFighters.contains(opponent) { choice.opponent = nil }
        }
    }

    private var picker: some View {
        HStack(spacing: 6) {
            tab("You: \(choice.player.spec.short)", isOn: !pickingOpponent) { pickingOpponent = false }
            tab("Rival: \(choice.opponent?.spec.short ?? "Random")", isOn: pickingOpponent) { pickingOpponent = true }
        }
    }

    private func tab(_ title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button {
            model.click()
            action()
        } label: {
            PixelText(title, scale: 1.5, color: isOn ? Theme.night : Theme.ink, shadow: isOn ? nil : Theme.shadow)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
        }
        .buttonStyle(PixelButtonStyle(fill: isOn ? Theme.gold : Theme.raised))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func grid(tile: CGFloat) -> some View {
        VStack(spacing: 4) {
            ForEach(0..<4, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(0..<5, id: \.self) { column in
                        cell(FighterID.allCases[row * 5 + column], tile: tile)
                    }
                }
            }
        }
    }

    private func cell(_ id: FighterID, tile: CGFloat) -> some View {
        let locked = !model.availableFighters.contains(id)
        let chosen = pickingOpponent ? choice.opponent == id : choice.player == id
        return Button {
            guard !locked else {
                model.click(.denied)
                return
            }
            model.click()
            if pickingOpponent {
                // A second tap goes back to leaving it to chance.
                choice.opponent = choice.opponent == id ? nil : id
            } else {
                choice.player = id
            }
        } label: {
            PortraitFrame(fighter: id, scale: tile / 64, selected: chosen, locked: locked)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(locked ? "Locked fighter" : "\(id.spec.name), \(id.spec.title)")
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    private func options(width: CGFloat) -> some View {
        let spec = choice.player.spec
        // On a narrow phone the figure gives up its place to the words.
        let showsFigure = width >= 300
        let textWidth = showsFigure ? width - 114 : width
        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .bottom, spacing: 10) {
                if showsFigure {
                    FighterSpriteView(fighter: choice.player, actions: [.idle, .jab, .cross, .heavy], scale: 1)
                }
                VStack(alignment: .leading, spacing: 3) {
                    PixelText(spec.name, scale: 2, width: textWidth)
                    PixelText(spec.title, scale: 1.5, color: Theme.muted, width: textWidth)
                    PixelText(spec.special.name, scale: 1.5, color: Theme.gold, width: textWidth)
                    PixelText(spec.superMove.name, scale: 1.5, color: Theme.rose, width: textWidth)
                }
            }
            CycleRow(label: "Mode", choices: [(.fight, "Fight"), (.watch, "Watch"), (.training, "Training")],
                     selection: choice.mode, labelWidth: 96) { set(\.mode, $0) }
            CycleRow(label: "Skill", choices: Skill.allCases.map { ($0, $0.title) },
                     selection: choice.skill) { set(\.skill, $0) }
            CycleRow(label: "Rounds", choices: [(1, "1"), (2, "Best of 3"), (3, "Best of 5")],
                     selection: choice.roundsToWin) { set(\.roundsToWin, $0) }
            CycleRow(label: "Clock", choices: [(30, "30 s"), (60, "60 s"), (99, "99 s"), (0, "Off")],
                     selection: choice.seconds) { set(\.seconds, $0) }
            CycleRow(label: "Power-ups", choices: [(true, "On"), (false, "Off")],
                     selection: choice.powerUps) { set(\.powerUps, $0) }
            CycleRow(label: "Stage", choices: ([nil] + StageID.allCases).map { ($0, $0?.title ?? "Random") },
                     selection: choice.stage) { set(\.stage, $0) }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelPanel(opacity: 0.85)
    }

    private func set<Value>(_ path: WritableKeyPath<Freestyle, Value>, _ value: Value) {
        model.click()
        choice[keyPath: path] = value
    }
}
