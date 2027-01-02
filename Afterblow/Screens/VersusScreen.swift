import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI

/// The pairing, while the fight's drawings are made ready.
struct VersusScreen: View {
    let plan: FightPlan
    @EnvironmentObject private var model: AppModel
    @State private var arrived = false
    @State private var isReady = false
    @State private var hasStarted = false

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 350
            ZStack {
                Backdrop(stage: plan.stage, dim: 0.55)
                VStack(spacing: compact ? 6 : 12) {
                    PixelText(heading, scale: 2, color: Theme.gold, outline: Theme.night)
                    HStack(alignment: .top, spacing: 14) {
                        card(side: 0, compact: compact)
                            .offset(x: arrived ? 0 : -proxy.size.width / 2)
                        VStack(spacing: 6) {
                            PixelText("VS", scale: compact ? 4 : 5, color: Theme.ember, outline: Theme.night)
                            PixelText(plan.stage.title, scale: 1.5, outline: Theme.night, width: 140, alignment: .center)
                            PixelText("\(plan.skill.title) rival", scale: 1.5, outline: Theme.night, width: 140,
                                      alignment: .center)
                                .opacity(plan.kind == .watch || plan.kind == .duel ? 0 : 1)
                        }
                        .padding(.top, compact ? 34 : 56)
                        .frame(maxWidth: 150)
                        card(side: 1, compact: compact)
                            .offset(x: arrived ? 0 : proxy.size.width / 2)
                    }
                    if plan.kind == .duel {
                        PixelText("Put the phone flat between you: \(plan.setup.first.spec.short) on the left, \(plan.setup.second.spec.short) on the right",
                                  scale: 1.5, outline: Theme.night)
                    }
                    PixelText(isReady ? "Tap to fight" : "Getting ready…", scale: 1.5, color: Theme.cyan, outline: Theme.night)
                }
                .padding(.vertical, 8)
            }
            .contentShape(Rectangle())
            .onTapGesture { if isReady { start() } }
        }
        .onAppear {
            withAnimation(.easeOut(duration: model.settings.reducedMotion ? 0 : 0.35)) { arrived = true }
        }
        .task {
            await model.textures.prepare(plan)
            isReady = true
            // Long enough to read the names and moves, and to put down the phone.
            await Task.pause(plan.kind == .duel ? 6 : 3.2)
            if !Task.isCancelled { start() }
        }
        .onPad(.confirm) { if isReady { start() } }
        .accessibilityAction(named: "Fight") { if isReady { start() } }
    }

    private var heading: String {
        switch plan.kind {
        case .story(let id): Story.chapter(id).map { "Chapter \($0.id) · \($0.title)" } ?? "Story"
        case .freestyle: plan.setup.roundsToWin == 1 ? "Exhibition · One round" : "Exhibition · First to \(plan.setup.roundsToWin)"
        case .training: "Training"
        case .watch: "Watch"
        case .duel: plan.setup.roundsToWin == 1 ? "Two players · One round" : "Two players · First to \(plan.setup.roundsToWin)"
        case .daily(let day): "Daily Bout · \(day)"
        case .night(let wins): "The Long Night · Bout \(wins + 1)"
        }
    }

    private func card(side: Int, compact: Bool) -> some View {
        let id = side == 0 ? plan.setup.first : plan.setup.second
        let spec = id.spec
        let colors = plan.looks[side].colors
        return VStack(spacing: 4) {
            PortraitFrame(fighter: id, scale: compact ? 2 : 2.5, colors: colors, expression: .fierce)
                .scaleEffect(x: side == 0 ? 1 : -1, y: 1)
            PixelText(spec.name, scale: 2, outline: Theme.night)
            PixelText(spec.title, scale: 1.5, color: Tint(FighterArt.accent(id, colors: colors)), outline: Theme.night)
            VStack(spacing: 1) {
                PixelText(spec.special.name, scale: 1.5, outline: Theme.night)
                PixelText(spec.downSpecial.name, scale: 1.5, outline: Theme.night)
                PixelText(spec.superMove.name, scale: 1.5, color: Theme.gold, outline: Theme.night)
            }
            if side == 0 { gear }
        }
        .frame(width: 180)
        .accessibilityElement(children: .combine)
    }

    /// What the player has with them.
    @ViewBuilder
    private var gear: some View {
        let perks = Perk.allCases.filter(plan.setup.firstPerks.contains)
        if !perks.isEmpty || plan.setup.firstLunch != nil {
            HStack(spacing: 4) {
                ForEach(perks, id: \.self) { ThingPicture(thing: .perk($0), size: 26).accessibilityLabel($0.title) }
                if let lunch = plan.setup.firstLunch { ThingPicture(thing: .pickup(lunch), size: 26).accessibilityLabel(lunch.title) }
            }
        }
    }

    private func start() {
        guard !hasStarted else { return }
        hasStarted = true
        model.click(.confirm)
        model.begin(plan)
    }
}
