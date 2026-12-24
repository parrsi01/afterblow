import AfterblowData
import AfterblowEngine
import AfterblowSound
import Combine
import Foundation

/// Drives one fight: feeds the session the player's buttons, turns what happens into
/// sound and touch, and reports the lesson, pause and result to the screen.
@MainActor
final class FightController: ObservableObject {
    @Published private(set) var lesson: Lesson?
    @Published private(set) var lessonNumber = 0
    @Published private(set) var hint: String?
    @Published private(set) var isPaused = false
    /// Somebody has won, and nothing can change that anymore: no pause, no way out.
    @Published private(set) var isDecided = false
    @Published private(set) var outcome: Outcome?
    @Published private(set) var dummyFightsBack = false

    let plan: FightPlan
    let input = FightInput()
    private(set) var session: FightSession
    private weak var model: AppModel?
    /// What came of it. It is on record at once, and shown after the winner has taken a bow.
    private var result: Outcome?
    private var endTicks = 0

    init(plan: FightPlan, teaching: Bool, model: AppModel) {
        self.plan = plan
        self.model = model
        session = FightSession(plan: plan, teaching: teaching)
        lesson = session.lesson
        hint = session.hint
    }

    var isWatching: Bool { plan.kind == .watch }
    var isTraining: Bool { plan.kind == .training }
    /// The player's buttons belong to the fight, not to a menu on top of it.
    var isRunning: Bool { !isPaused && outcome == nil }

    /// One sixtieth of a second. Returns what happened, for the scene to show.
    func tick() -> [FightEvent] {
        guard !isPaused else { return [] }
        let events = session.advance(input.take())
        react(to: events)

        if session.lesson != lesson {
            if lesson != nil { model?.sound.play(.confirm) }
            lesson = session.lesson
            lessonNumber = session.lessons?.index ?? 0
            if lesson == nil { model?.update { $0.seenLessons = true } }
        }
        if session.hint != hint { hint = session.hint }
        if session.isDecided != isDecided { isDecided = session.isDecided }
        if session.isOver, outcome == nil {
            record()
            endTicks += 1
            if endTicks == 100 { show() }
        }
        return events
    }

    private func record() {
        if result == nil { result = model?.finished(session) }
    }

    private func show() {
        guard let model, let result else { return }
        model.pads.wait(0.9)
        model.sound.play(result.won || isWatching ? .victory : .defeat)
        if result.won { model.haptics.play(.success) }
        outcome = result
    }

    /// The game goes to the background, and perhaps it never comes back. A fight waits; one
    /// that has been decided goes on record now.
    func suspend() {
        guard session.isDecided else { return pause() }
        // The rest is falling over and cheering: a few seconds at the most.
        for _ in 0..<1200 where !session.isOver { session.advance([]) }
        if session.isOver { record() }
    }

    /// What no tick reports: the round that is already starting. Call once.
    func open() -> [FightEvent] {
        let events = session.match.events
        react(to: events)
        return events
    }

    func pause() {
        guard !session.isDecided, !isPaused else { return }
        input.reset()
        isPaused = true
    }

    func resume() {
        input.reset()
        isPaused = false
    }

    func skipLessons() {
        session.skipLessons()
        lesson = nil
        hint = nil
        model?.update { $0.seenLessons = true }
    }

    func toggleDummy() {
        session.dummyFightsBack.toggle()
        dummyFightsBack = session.dummyFightsBack
    }

    private func react(to events: [FightEvent]) {
        guard let model, !events.isEmpty else { return }
        let sound = model.sound
        let feels = !isWatching
        func feel(_ pattern: Haptics.Pattern) {
            if feels { model.haptics.play(pattern) }
        }
        for event in events {
            switch event {
            case .roundStart: sound.play(.bell)
            case .fight: sound.play(.fight)
            case .attack(_, let slot):
                if slot.isNormal || slot == .airLight || slot == .airHeavy { sound.play(.swing, volume: 0.7) }
            case .special: sound.play(.special)
            case .surge:
                sound.play(.surge)
                feel(.heavy)
            case .jump: sound.play(.jump, volume: 0.7)
            case .land: sound.play(.land, volume: 0.7)
            case .hit(let victim, _, _, _, let heavy, _, _):
                sound.play(heavy ? .heavy : .light)
                feel(victim == 0 ? .hurt : .landed)
            case .blocked: sound.play(.block)
            case .countered: sound.play(.counter)
            case .knockdown: sound.play(.knockdown)
            case .launch: sound.play(.launch, volume: 0.8)
            case .clash: sound.play(.clash)
            case .warp: sound.play(.warp)
            case .heal: sound.play(.heal)
            case .echo(let side):
                sound.play(.echo)
                if side == 0 { feel(.heavy) }
            case .denied(let side):
                if side == 0, !isWatching { sound.play(.denied) }
            case .pickupAppeared: sound.play(.select, volume: 0.6)
            case .pickup: sound.play(.pickup)
            case .knockedOut:
                sound.play(.knockout)
                feel(.heavy)
            case .timeUp: sound.play(.bell)
            case .echoEnded, .roundEnd, .matchEnd: break
            }
        }
    }
}
