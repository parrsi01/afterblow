import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI

/// A fight, with whatever has to sit on top of it: lessons, the pause menu and the result.
struct FightScreen: View {
    let plan: FightPlan
    @EnvironmentObject private var model: AppModel
    @StateObject private var controller: FightController
    @State private var shareImage: UIImage?
    /// The buttons below a result wait for a moment: thumbs still hammer LIGHT when a fight
    /// ends, and with two players MENU would lie right under one of them.
    @State private var takesAnswers = false

    init(plan: FightPlan, model: AppModel) {
        self.plan = plan
        let teaching = plan.isTutorial && !model.profile.seenLessons && !model.profile.completedChapters.contains(1)
        _controller = StateObject(wrappedValue: FightController(plan: plan, teaching: teaching, model: model))
    }

    var body: some View {
        ZStack {
            pictures
                .ignoresSafeArea()
                // Whatever lies on top of the fight has the word.
                .accessibilityHidden(controller.isPaused || controller.outcome != nil)
            if let lesson = controller.lesson, controller.outcome == nil, !controller.isPaused {
                lessonPanel(lesson)
            }
            if controller.isPaused {
                pauseMenu
            }
            if let outcome = controller.outcome {
                Group {
                    if plan.kind == .duel { duel(outcome) } else { results(outcome) }
                }
                .task {
                    await Task.pause(1)
                    withAnimation(.easeOut(duration: model.settings.reducedMotion ? 0 : 0.2)) { takesAnswers = true }
                }
            }
        }
        .onAppear {
            model.sound.music(plan.stage == .clock ? .midnight : .afterblow)
            model.keepAwake(true, for: controller)
            model.pads.play(controller)
            // The names were still on screen when somebody opened the Control Center.
            if UIApplication.shared.applicationState != .active { controller.pause() }
        }
        .onDisappear {
            model.keepAwake(false, for: controller)
            model.pads.leave(controller)
        }
        .onChange(of: controller.isRunning) { model.keepAwake($0, for: controller) }
        // Not the scene's phase: a phone with its hands full may report only where that ended up, and
        // then a quick look at a message would cost a fight.
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in controller.pause() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in controller.suspend() }
        .sheet(isPresented: Binding(get: { shareImage != nil }, set: { if !$0 { shareImage = nil } })) {
            if let shareImage { ShareSheet(items: [shareImage]) }
        }
    }

    /// The whole screen for one player, or one half turned towards each of two.
    @ViewBuilder
    private var pictures: some View {
        if plan.kind == .duel {
            HStack(spacing: 0) {
                half(0)
                Theme.night.color.frame(width: 3)
                half(1)
            }
        } else {
            FightView(controller: controller, textures: model.textures, settings: model.settings, isBare: model.pads.isInUse) {
                model.pads.putDown()
            }
        }
    }

    /// A game controller plays for the first of the two.
    private func half(_ side: Int) -> some View {
        FightView(
            controller: controller, textures: model.textures, settings: model.settings, seat: .end(side),
            isBare: side == 0 && model.pads.isInUse
        ) {
            if side == 0 { model.pads.putDown() }
        }
    }

    // MARK: Lessons

    private func lessonPanel(_ lesson: Lesson) -> some View {
        VStack {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    PixelText("Lesson \(controller.lessonNumber + 1) of \(Lesson.all.count) · \(lesson.title)",
                              scale: 1.5, color: Theme.gold)
                    PixelText(controller.hint ?? lesson.hint, scale: 2, width: 330)
                    #if targetEnvironment(macCatalyst)
                    PixelText("Keys: A D walk · W jump · J light · H guard · L special · U again · I surge",
                              scale: 1, color: Theme.muted)
                    #else
                    if model.pads.isInUse {
                        PixelText(model.pads.legend, scale: 1.5, color: Theme.cyan, width: 330)
                    }
                    #endif
                }
                Button {
                    model.click(.back)
                    controller.skipLessons()
                } label: {
                    PixelText("Skip ▶", scale: 1.5).padding(.horizontal, 8).padding(.vertical, 5)
                }
                .buttonStyle(PixelButtonStyle())
                .accessibilityLabel("Skip the lessons")
            }
            .padding(9)
            .pixelPanel(Theme.night, border: Theme.gold, opacity: 0.88)
            // Below the clock and the pause button.
            .padding(.top, 92)
            Spacer()
        }
        .allowsHitTesting(true)
    }

    // MARK: Pause

    private var pauseMenu: some View {
        ZStack {
            Theme.night.color.opacity(0.8).ignoresSafeArea()
            HStack(alignment: .center, spacing: 22) {
                VStack(spacing: 7) {
                    PixelText("Paused", scale: 4, color: Theme.gold)
                    MenuButton(title: "Resume", primary: true, width: 200) {
                        model.click()
                        controller.resume()
                    }
                    if !isNight {
                        // In a night every bout counts.
                        MenuButton(title: "Restart", width: 200) { model.rematch(plan) }
                    }
                    if controller.isTraining {
                        MenuButton(title: "Rival", detail: controller.dummyFightsBack ? "Fights back" : "Stands still", width: 200) {
                            model.click()
                            controller.toggleDummy()
                        }
                    }
                    MenuButton(title: "Quit", width: 200) { model.leave(controller.session) }
                    if isNight {
                        PixelText("Your health stays as it is.", scale: 1.5, color: Theme.muted, width: 210, alignment: .center)
                    }
                    if plan.kind == .duel {
                        PixelText("Put the phone flat between you. Each player has one end.", scale: 1.5, color: Theme.muted, width: 210,
                                  alignment: .center)
                    }
                    HStack(spacing: 7) {
                        smallToggle("Sound", model.profile.settings.sound) { model.update { $0.settings.sound.toggle() } }
                        smallToggle("Music", model.profile.settings.music) { model.update { $0.settings.music.toggle() } }
                    }
                }
                if !controller.isWatching, plan.kind != .duel {
                    VStack(alignment: .leading, spacing: 6) {
                        PixelText(plan.setup.first.spec.name, scale: 2)
                        ScrollView(.vertical, showsIndicators: false) { MoveList(fighter: plan.setup.first, width: 300) }
                    }
                    .frame(width: 300, alignment: .leading)
                    .frame(maxHeight: 330)
                    .padding(10)
                    .pixelPanel()
                }
            }
            .padding(12)
        }
        .accessibilityAddTraits(.isModal)
    }

    private func smallToggle(_ title: String, _ isOn: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
            model.click()
        } label: {
            PixelText("\(title) \(isOn ? "on" : "off")", scale: 1.5, color: isOn ? Theme.ink : Theme.muted)
                .frame(width: 96, height: 28)
        }
        .buttonStyle(PixelButtonStyle())
    }

    private var isNight: Bool { if case .night = plan.kind { true } else { false } }

    // MARK: Result

    /// For two players: everybody reads their own half.
    private func duel(_ outcome: Outcome) -> some View {
        HStack(spacing: 0) {
            ForEach(0..<2, id: \.self) { side in
                Turned(seat: .end(side)) { verdict(on: side, outcome) }
            }
        }
        .background(Theme.night.color.opacity(0.72))
        .ignoresSafeArea()
        .accessibilityAddTraits(.isModal)
    }

    private func verdict(on side: Int, _ outcome: Outcome) -> some View {
        let won = outcome.winnerSide == side
        return VStack(spacing: 12) {
            PixelText(won ? "YOU WIN" : "YOU LOSE", scale: 4, color: won ? Theme.gold : Theme.rose, outline: Theme.night)
            PortraitFrame(fighter: won ? outcome.winner : outcome.loser, scale: 1.75, colors: plan.looks[side].colors,
                          expression: won ? .happy : .hurt)
                .saturation(won ? 1 : 0.4)
            PixelText("\(model.duels[side]) : \(model.duels[1 - side])", scale: 3, outline: Theme.night)
                .accessibilityIdentifier("Score")
            action("Rematch", primary: true, onPad: side == 0) { model.rematch(plan) }
            HStack(spacing: 8) {
                action("Fighters") { model.go(.freestyle, .back) }
                action("Menu") { model.go(.title, .back) }
            }
        }
    }

    private func results(_ outcome: Outcome) -> some View {
        GeometryReader { proxy in
            results(outcome, in: proxy.size)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }

    private func results(_ outcome: Outcome, in size: CGSize) -> some View {
        let narrow = size.width < 700
        let portrait: CGFloat = narrow ? 1.25 : 2
        // Between the two faces.
        let room = min(430, size.width - portrait * 128 - (narrow ? 48 : 64))
        return ZStack {
            Theme.night.color.opacity(0.72).ignoresSafeArea()
            HStack(spacing: narrow ? 12 : 20) {
                PortraitFrame(fighter: outcome.winner, scale: portrait, colors: colors(of: outcome.winnerSide), expression: .happy)
                VStack(spacing: 8) {
                    PixelText(headline(outcome), scale: 4, color: outcome.won || plan.kind == .watch ? Theme.gold : Theme.rose,
                              outline: Theme.night)
                    PixelText("\(outcome.winner.spec.name) beats \(outcome.loser.spec.short)", scale: 1.5, color: Theme.muted)
                    if let advice = outcome.advice {
                        PixelText(advice, scale: 1.5, width: room - 24, alignment: .center)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .pixelPanel(Theme.night, border: Theme.gold, opacity: 0.88)
                            .accessibilityIdentifier("Advice")
                    } else if plan.kind != .watch {
                        PixelText("Best combo \(outcome.record.bestCombo) · Afterblow hits \(outcome.record.echoHits) · Surges \(outcome.record.surges)",
                                  scale: 1.5, width: room, alignment: .center)
                    }
                    if let relief = outcome.relief {
                        PixelText(relief, scale: 1.5, color: Theme.leaf, width: room, alignment: .center)
                    }
                    if let score = outcome.score {
                        PixelText("\(score) points\(outcome.isNewBest ? " · New best" : "")", scale: 2, color: Theme.cyan)
                    }
                    if case .night(let wins) = plan.kind {
                        PixelText(night(wins + (outcome.won ? 1 : 0), outcome), scale: 2, color: Theme.cyan)
                    }
                    // Three at once are rare, and there is no room for more.
                    ForEach(outcome.unlocked.prefix(3), id: \.self) { arrival($0) }
                    actions(outcome)
                        .padding(.top, 4)
                }
                PortraitFrame(fighter: outcome.loser, scale: portrait, colors: colors(of: 1 - outcome.winnerSide), expression: .hurt)
                    .saturation(0.4)
            }
            .padding(12)
        }
        .accessibilityAddTraits(.isModal)
    }

    /// The player's fighter changes as soon as something new is put on.
    private func colors(of side: Int) -> ColorSet { side == 0 ? model.look(of: plan.setup.first).colors : plan.looks[side].colors }

    /// Something earned with this fight, and the way to put it on without looking for it.
    private func arrival(_ news: Arrival) -> some View {
        let fighter = plan.setup.first
        let isWorn = news.isWorn(in: model.look(of: fighter))
        return HStack(spacing: 10) {
            PixelText("★ \(news.text)", scale: 1.5, color: Theme.gold)
            if let perk = news.perk {
                let isPacked = model.bag.contains(perk)
                MenuButton(title: isPacked ? "Packed" : "Take it along", centered: true, width: 128, height: 28, scale: 1.5) {
                    if !isPacked { model.toggle(perk) }
                }
                .disabled(isPacked)
                .held(back: !takesAnswers)
            }
            if news.isWearable {
                MenuButton(title: isWorn ? "Wearing it" : "Wear it", centered: true, width: 104, height: 28, scale: 1.5) {
                    guard !isWorn else { return }
                    model.click(.confirm)
                    if let colors = news.colors { model.wear(colors, on: [fighter]) }
                    if let echo = news.echo { model.wear(echo) }
                }
                .disabled(isWorn)
                .held(back: !takesAnswers)
            }
        }
    }

    private func night(_ wins: Int, _ outcome: Outcome) -> String {
        if outcome.won { return "\(wins) in a row\(outcome.isNewBest ? " · New best" : "")" }
        return wins == 0 ? "Out in the first bout" : "The night ends after \(wins) \(wins == 1 ? "win" : "wins")"
    }

    private func headline(_ outcome: Outcome) -> String {
        if plan.kind == .watch { return "\(outcome.winner.spec.short.uppercased()) WINS" }
        return outcome.won ? "VICTORY" : "DEFEAT"
    }

    @ViewBuilder
    private func actions(_ outcome: Outcome) -> some View {
        HStack(spacing: 8) {
            switch plan.kind {
            case .story(let chapter):
                if outcome.won {
                    action("Continue", primary: true) { model.continueStory(after: chapter) }
                    action("Replay") { model.rematch(plan) }
                } else {
                    action("Try again", primary: true) { model.rematch(plan) }
                    action("Chapters") { model.go(.story, .back) }
                }
            case .freestyle:
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        action("Rematch", primary: true) { model.rematch(plan) }
                        // A rival who is no match for the player, or the other way round.
                        if let skill = outcome.won ? plan.skill.harder : plan.skill.easier {
                            action("Try \(skill.title)") { model.rematch(plan, skill: skill) }
                        }
                    }
                    HStack(spacing: 8) {
                        action("Fighters") { model.go(.freestyle, .back) }
                        action("Menu") { model.go(.title, .back) }
                    }
                }
            case .training, .watch, .duel:
                action("Rematch", primary: true) { model.rematch(plan) }
                action("Fighters") { model.go(.freestyle, .back) }
                action("Menu") { model.go(.title, .back) }
            case .night:
                if outcome.won {
                    action("Next fight", primary: true) { model.go(.night, .confirm) }
                } else {
                    VStack(spacing: 8) {
                        // Offered once a night, and only by name: nobody starts an ad by accident,
                        // least of all by hammering a controller.
                        if model.canTryNightAgain {
                            action(model.has(.nightKit) ? "Once more" : "Watch an ad: once more", primary: true, onPad: false) {
                                Task { await model.tryNightAgain() }
                            }
                        }
                        HStack(spacing: 8) {
                            action("New night", primary: !model.canTryNightAgain) { model.startNight(as: plan.setup.first) }
                            action("Fighters") { model.go(.night, .back) }
                            action("Menu") { model.go(.title, .back) }
                        }
                    }
                }
            case .daily(let day):
                action("Share", primary: true) {
                    model.click()
                    shareImage = ShareCard.make(day: day, outcome: outcome)
                }
                action("Again") { model.rematch(plan) }
                action("Menu") { model.go(.title, .back) }
            }
        }
    }

    private func action(_ title: String, primary: Bool = false, onPad: Bool = true, run: @escaping () -> Void) -> some View {
        Button(action: run) {
            PixelText(title, scale: 2, color: primary ? Theme.night : Theme.ink, shadow: primary ? nil : Theme.shadow)
                .padding(.horizontal, 14)
                .frame(minWidth: 96, minHeight: 36)
                // Three in a row would squeeze each other instead of keeping their margins.
                .fixedSize()
        }
        .buttonStyle(PixelButtonStyle(fill: primary ? Theme.gold : Theme.raised))
        .onPad(.confirm, if: primary && onPad && takesAnswers, run)
        .accessibilityLabel(title)
        .accessibilityIdentifier(title)
        .held(back: !takesAnswers)
    }
}

private extension View {
    /// Keeps its place, but is not there yet: for eyes, fingers and VoiceOver.
    func held(back isHeld: Bool) -> some View { opacity(isHeld ? 0 : 1).disabled(isHeld).accessibilityHidden(isHeld) }
}

/// Stands upright in front of somebody at one end of a phone that lies flat.
private struct Turned<Content: View>: View {
    let seat: Seat
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { proxy in
            content
                .frame(width: proxy.size.height, height: proxy.size.width)
                .rotationEffect(.radians(Double(seat.turn)))
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
    }
}
