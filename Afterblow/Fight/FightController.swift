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
    /// The buttons of both sides. The second one is only used by two people on one screen.
    let inputs = [FightInput(), FightInput()]
    var input: FightInput { inputs[0] }
    /// The picture for the second player. The first one's keeps the time for both.
    weak var follower: FightScene?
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
    var isDuel: Bool { plan.kind == .duel }
    /// The player's buttons belong to the fight, not to a menu on top of it.
    var isRunning: Bool { !isPaused && outcome == nil }

    /// One sixtieth of a second. Returns what happened, for the scene to show.
    func tick() -> [FightEvent] {
        guard !isPaused else { return [] }
        let events = session.advance(inputs[0].take(), inputs[1].take())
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
        model.sound.play(result.won || isWatching || isDuel ? .victory : .defeat)
        if result.won || isDuel { model.haptics.play(.success) }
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
        inputs.forEach { $0.reset() }
        isPaused = true
    }

    func resume() {
        inputs.forEach { $0.reset() }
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
        guard let model else { return }
        for event in events {
            // Pressing in vain is the player's own business.
            if case .denied(let side) = event, isWatching || (side != 0 && !isDuel) { continue }
            if let cue = event.cue(in: session.match) { model.sound.play(cue.effect, volume: cue.volume) }
            guard !isWatching else { continue }
            switch event {
            case .surge, .cinema, .knockedOut, .echo(side: 0): model.haptics.play(.heavy)
            case .hit(let victim, _, _, _, _, _, _): model.haptics.play(victim == 0 && !isDuel ? .hurt : .landed)
            default: break
            }
        }
    }
}


func trylog(_ text: String) {
    let line = String(format: "%.2f ", ProcessInfo.processInfo.systemUptime) + text + "\n"
    let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("try.txt")
    if let handle = try? FileHandle(forWritingTo: url) { handle.seekToEndOfFile(); handle.write(Data(line.utf8)); try? handle.close() }
    else { try? Data(line.utf8).write(to: url) }
}
