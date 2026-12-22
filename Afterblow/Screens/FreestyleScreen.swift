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
            let tile = min(64, max(46, ((proxy.size.height - 96) / 4).rounded(.down)))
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
                        ScrollView(.vertical, showsIndicators: false) { options }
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

    private var options: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .bottom, spacing: 10) {
                FighterSpriteView(fighter: choice.player, actions: [.idle, .jab, .cross, .heavy], scale: 1)
                VStack(alignment: .leading, spacing: 3) {
                    PixelText(choice.player.spec.name, scale: 2)
                    PixelText(choice.player.spec.title, scale: 1.5, color: Theme.muted)
                    PixelText(choice.player.spec.special.name, scale: 1.5, color: Theme.gold)
                    PixelText(choice.player.spec.superMove.name, scale: 1.5, color: Theme.rose)
                }
            }
            ChoiceRow(label: "Mode", choices: Freestyle.Mode.allCases.map { ($0, $0.title) },
                      selection: choice.mode, labelWidth: 62) { set(\.mode, $0) }
            ChoiceRow(label: "Skill", choices: Skill.allCases.map { ($0, $0.title) },
                      selection: choice.skill, labelWidth: 62) { set(\.skill, $0) }
            ChoiceRow(label: "Rounds", choices: [(1, "1"), (2, "3"), (3, "5")],
                      selection: choice.roundsToWin, labelWidth: 62) { set(\.roundsToWin, $0) }
            ChoiceRow(label: "Clock", choices: [(30, "30"), (60, "60"), (99, "99"), (0, "Off")],
                      selection: choice.seconds, labelWidth: 62) { set(\.seconds, $0) }
            ChoiceRow(label: "Power-ups", choices: [(true, "On"), (false, "Off")],
                      selection: choice.powerUps, labelWidth: 62) { set(\.powerUps, $0) }
            stageRow
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelPanel(opacity: 0.85)
    }

    private var stageRow: some View {
        let stages: [StageID?] = [nil] + StageID.allCases
        return HStack(spacing: 6) {
            PixelText("Stage", scale: 1.5, color: Theme.muted).frame(width: 62, alignment: .leading)
            Button {
                model.click()
                let index = stages.firstIndex(of: choice.stage) ?? 0
                choice.stage = stages[(index + 1) % stages.count]
            } label: {
                PixelText("\(choice.stage?.title ?? "Random") ▶", scale: 1.5)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel("Stage: \(choice.stage?.title ?? "Random")")
        }
    }

    private func set<Value>(_ path: WritableKeyPath<Freestyle, Value>, _ value: Value) {
        model.click()
        choice[keyPath: path] = value
    }
}
