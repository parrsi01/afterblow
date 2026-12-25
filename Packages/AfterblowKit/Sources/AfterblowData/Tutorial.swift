import AfterblowEngine

/// The lessons at the start of the story. Each one waits for the player to do the thing.
public struct Lesson: Sendable, Equatable {
    public enum Goal: Sendable, Equatable {
        case walk(distance: Double)
        case attack(times: Int)
        case guardUp(ticks: Int)
        case jump
        case special
        /// The echo has to hit somebody: that is the whole idea of the game.
        case echo
        case surge
    }

    public let title: String
    public let hint: String
    /// Takes the place of the hint after a try that came to nothing.
    public var again: String?
    public let goal: Goal

    public static let all: [Lesson] = [
        Lesson(title: "Move", hint: "Slide your left thumb to walk.", goal: .walk(distance: 60)),
        Lesson(title: "Jump", hint: "Push the stick up to jump.", goal: .jump),
        Lesson(title: "Strike", hint: "Tap LIGHT three times for a combo.", goal: .attack(times: 3)),
        Lesson(title: "Guard", hint: "Hold GUARD. Add down to stop low attacks.", goal: .guardUp(ticks: 40)),
        Lesson(title: "Special", hint: "Tap SPECIAL. Holding down changes it.", goal: .special),
        Lesson(title: "Afterblow", hint: "Hit Bram, then tap AGAIN: your last three seconds hit him once more.",
               again: "That one missed. Walk up to Bram, hit him, and tap AGAIN at once.", goal: .echo),
        Lesson(title: "Surge", hint: "Your bar is full. Tap SURGE for your strongest move.", goal: .surge),
    ]
}

/// Watches the fight and ticks a lesson off.
public struct LessonTracker: Sendable, Equatable {
    public private(set) var index = 0
    private var progress = 0.0
    private var lastX: Double?
    /// Echoes that hit nobody. After a few of them the lesson is over anyway.
    private var misses = 0

    public init() {}

    public var lesson: Lesson? { index < Lesson.all.count ? Lesson.all[index] : nil }
    public var isFinished: Bool { lesson == nil }
    public var hint: String? { lesson.map { misses > 0 ? $0.again ?? $0.hint : $0.hint } }

    /// Call once a tick with what the player did. Returns true when a lesson was just completed.
    public mutating func observe(x: Double, buttons: Buttons, events: [FightEvent]) -> Bool {
        guard let lesson else { return false }
        let walked = lastX.map { abs(x - $0) } ?? 0
        lastX = x
        var done = false
        switch lesson.goal {
        case .walk(let distance):
            if buttons.contains(.left) || buttons.contains(.right) { progress += walked }
            done = progress >= distance
        case .jump:
            done = events.contains(.jump(side: 0))
        case .attack(let times):
            for event in events {
                if case .attack(side: 0, _) = event { progress += 1 }
            }
            done = progress >= Double(times)
        case .guardUp(let ticks):
            progress = buttons.contains(.block) ? progress + 1 : 0
            done = progress >= Double(ticks)
        case .special:
            done = events.contains { if case .special(side: 0, _) = $0 { true } else { false } }
        case .echo:
            for event in events {
                if case .hit(victim: 1, _, _, _, _, fromEcho: true, _) = event { done = true }
                if event == .echoEnded(side: 0) { misses += 1 }
            }
            done = done || misses >= 3
        case .surge:
            done = events.contains { if case .surge(side: 0, _) = $0 { true } else { false } }
        }
        if done {
            index += 1
            progress = 0
            misses = 0
        }
        return done
    }
}
