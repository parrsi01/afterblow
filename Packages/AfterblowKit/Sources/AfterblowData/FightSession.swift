import AfterblowEngine

/// What kind of fight is being set up.
public enum FightKind: Sendable, Equatable {
    case story(chapter: Int)
    case freestyle
    /// No clock and nobody falls.
    case training
    /// Both sides played by the computer.
    case watch
    /// Both sides played by people, on the same device.
    case duel
    case daily(day: String)
    /// The bout after this many wins in a row.
    case night(wins: Int)
}

public struct FightPlan: Sendable, Equatable {
    public var kind: FightKind
    public var setup: MatchSetup
    public var skill: Skill
    public var stage: StageID
    /// What the two sides wear. It changes nothing about the fight.
    public private(set) var looks: [Look]
    /// A star next to the player's name.
    public var hasStar = false

    public init(kind: FightKind, setup: MatchSetup, skill: Skill, stage: StageID) {
        self.kind = kind
        self.setup = setup
        self.skill = skill
        self.stage = stage
        looks = [Look(), .rival(of: Look(), isTwin: setup.first == setup.second)]
    }

    /// The same fight with the player's side dressed like this.
    public func wearing(_ look: Look) -> FightPlan {
        var plan = self
        plan.looks = [look, .rival(of: look, isTwin: setup.first == setup.second)]
        return plan
    }

    /// Whether the player's perks and lunch box come along. Not where everybody is meant to have the
    /// same chances, and not where the player does not fight.
    public var takesGear: Bool {
        switch kind {
        case .story, .freestyle, .training, .night: true
        case .watch, .duel, .daily: false
        }
    }

    /// The same fight with what the player carries.
    public func carrying(_ perks: [Perk], lunch: PickupKind?) -> FightPlan {
        guard takesGear else { return self }
        var plan = self
        plan.setup.firstPerks = Set(perks)
        plan.setup.firstLunch = plan.setup.training ? nil : lunch
        return plan
    }

    /// `losses` is how often in a row the player has lost this chapter: see `StoryDifficulty.vigor`.
    public static func story(_ chapter: Chapter, difficulty: StoryDifficulty, losses: Int = 0, seed: UInt64) -> FightPlan {
        var setup = MatchSetup(
            first: chapter.player, second: chapter.opponent, roundsToWin: chapter.roundsToWin,
            roundSeconds: 60, powerUps: !chapter.isTutorial, seed: seed)
        let vigor = difficulty.vigor(chapter.vigor, losses: losses)
        // The keeper is a little more than the others.
        setup.secondHealth = vigor * (chapter.opponent == .warden ? 1.15 : 1)
        setup.secondPower = vigor * (chapter.opponent == .warden ? 1.05 : 1)
        return FightPlan(
            kind: .story(chapter: chapter.id), setup: setup,
            skill: difficulty.adjusted(chapter.skill), stage: chapter.stage)
    }

    /// Fills in the choices left to chance.
    public static func freestyle(_ choice: Freestyle, unlocked: [FighterID], seed: UInt64) -> FightPlan {
        var dice = Dice(seed: seed)
        let opponent = choice.opponent ?? dice.pick(unlocked.filter { $0 != choice.player })
        let stage = choice.stage ?? dice.pick(StageID.allCases)
        let training = choice.mode == .training
        var setup = MatchSetup(
            first: choice.player, second: opponent, roundsToWin: choice.roundsToWin,
            roundSeconds: training ? 0 : choice.seconds, powerUps: choice.powerUps && !training,
            training: training, seed: dice.next())
        if choice.mode == .duel { setup.span = duelSpan }
        let kind: FightKind = switch choice.mode {
        case .fight: .freestyle
        case .duel: .duel
        case .watch: .watch
        case .training: .training
        }
        return FightPlan(kind: kind, setup: setup, skill: choice.skill, stage: stage)
    }

    /// Two people share the screen, so each of them sees less of the stage.
    public static let duelSpan = 250.0

    public static func night(_ night: LongNight) -> FightPlan {
        FightPlan(kind: .night(wins: night.wins), setup: night.setup, skill: night.skill, stage: night.stage)
    }

    public static func daily(_ bout: DailyBout) -> FightPlan {
        FightPlan(kind: .daily(day: bout.day), setup: bout.setup, skill: bout.skill, stage: bout.stage)
    }

    public var isTutorial: Bool {
        if case .story(let chapter) = kind { return Story.chapter(chapter)?.isTutorial == true }
        return false
    }
}

/// A match with the computer at its controls, the lessons, and a tally of what happened.
///
/// The screen calls `advance` sixty times a second with the buttons the player is holding.
public struct FightSession: Sendable {
    public let plan: FightPlan
    public private(set) var match: Match
    public private(set) var lessons: LessonTracker?
    /// Ticks since the last lesson was finished; the fight begins after a short pause.
    private var lessonsDone = 0
    /// The fight has just taken the place of the lessons, and no tick has reported its start.
    private var isOpening = false
    private var pilots: [Pilot?]
    /// In training, whether the other side fights back.
    public var dummyFightsBack = false

    public private(set) var echoHits = 0
    public private(set) var surges = 0
    public private(set) var knockouts = 0
    public private(set) var bestCombo = 0
    /// What stood out on the player's side, for a word of advice.
    public private(set) var notes = FightNotes()

    public init(plan: FightPlan, teaching: Bool = false) {
        self.plan = plan
        let second = plan.kind == .duel ? nil : Pilot(skill: plan.skill, seed: plan.setup.seed ^ 0x5EED)
        let first = plan.kind == .watch ? Pilot(skill: plan.skill, seed: plan.setup.seed ^ 0xF1A5) : nil
        pilots = [first, second]
        if teaching {
            var lesson = plan.setup
            lesson.training = true
            lesson.roundSeconds = 0
            lesson.powerUps = false
            match = Match(setup: lesson)
            lessons = LessonTracker()
        } else {
            match = Match(setup: plan.setup)
        }
    }

    public var isTeaching: Bool { lessons != nil }
    public var lesson: Lesson? { lessons?.lesson }
    /// What the player reads: another hint once the first one has not helped.
    public var hint: String? { lessons?.hint }

    /// Ends the lessons at once and starts the real fight.
    public mutating func skipLessons() {
        guard lessons != nil else { return }
        lessons = nil
        match = Match(setup: plan.setup)
        isOpening = true
    }

    /// One tick. `buttons` is what the player holds, including anything tapped since the
    /// last tick, and `others` the same for a second player.
    @discardableResult
    public mutating func advance(_ buttons: Buttons, _ others: Buttons = []) -> [FightEvent] {
        if isOpening {
            isOpening = false
            return match.events
        }
        var inputs: [Buttons] = [buttons, plan.kind == .duel ? others : []]
        for side in 0..<2 {
            guard var pilot = pilots[side] else { continue }
            let passive = side == 1 && (isTeaching || (plan.setup.training && !dummyFightsBack))
            if !passive {
                inputs[side] = pilot.input(side: side, match: match)
                pilots[side] = pilot
            }
        }
        match.step(inputs)
        tally(match.events)
        if !isTeaching { notes.watch(match, buttons: inputs[0]) }

        guard var tracker = lessons else { return match.events }
        if match.phase == .fighting {
            _ = tracker.observe(x: match.fighters[0].x, buttons: buttons, events: match.events)

        }
        lessons = tracker
        if tracker.isFinished {
            lessonsDone += 1
            if lessonsDone > 90 {
                lessons = nil
                let last = match.events
                match = Match(setup: plan.setup)
                return last + match.events
            }
        }
        return match.events
    }

    private mutating func tally(_ events: [FightEvent]) {
        if isTeaching { return }
        for event in events {
            switch event {
            case .hit(let victim, _, _, _, _, let fromEcho, _) where victim == 1:
                if fromEcho { echoHits += 1 }
            case .surge(let side, _) where side == 0:
                surges += 1
            case .knockedOut(let side) where side == 1:
                knockouts += 1
            default:
                break
            }
        }
        // The other side's count of hits taken in a row is this side's combo.
        bestCombo = max(bestCombo, match.fighters[1].comboHits)
    }

    public var isOver: Bool { match.phase == .matchOver }
    /// Somebody has all the rounds they need. What is left is falling over and cheering.
    public var isDecided: Bool { isOver || match.wins.contains { $0 >= plan.setup.roundsToWin } }
    /// Did the player's side take the match?
    public var won: Bool { match.winner == 0 }

    public var record: MatchRecord {
        var chapter: Int?
        if case .story(let id) = plan.kind { chapter = id }
        return MatchRecord(
            fighter: plan.setup.first, won: won, knockouts: knockouts, echoHits: echoHits,
            surges: surges, bestCombo: bestCombo, chapter: chapter)
    }

    /// What the player has left, from 0 to 1.
    public var healthShare: Double { match.fighters[0].health / match.fighters[0].maxHealth }

    /// For the daily bout.
    public var score: Int {
        DailyBout.score(
            won: won, healthShare: healthShare, secondsLeft: match.secondsLeft ?? 0,
            echoHits: echoHits, bestCombo: bestCombo)
    }

    /// Fights that count towards records.
    public var countsForRecords: Bool {
        switch plan.kind {
        case .story, .freestyle, .daily, .night: true
        case .training, .watch, .duel: false
        }
    }
}
