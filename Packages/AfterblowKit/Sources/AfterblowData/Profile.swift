import AfterblowEngine

public struct FighterRecord: Codable, Sendable, Equatable {
    public var matches = 0
    public var wins = 0

    public init(matches: Int = 0, wins: Int = 0) {
        self.matches = matches
        self.wins = wins
    }
}

/// What happened in one finished match, from the player's side.
public struct MatchRecord: Sendable, Equatable {
    public var fighter: FighterID
    public var won: Bool
    public var knockouts = 0
    public var echoHits = 0
    public var surges = 0
    public var bestCombo = 0
    /// Story chapter, when this was a story fight.
    public var chapter: Int?

    public init(fighter: FighterID, won: Bool, knockouts: Int = 0, echoHits: Int = 0, surges: Int = 0,
                bestCombo: Int = 0, chapter: Int? = nil) {
        self.fighter = fighter
        self.won = won
        self.knockouts = knockouts
        self.echoHits = echoHits
        self.surges = surges
        self.bestCombo = bestCombo
        self.chapter = chapter
    }
}

/// Everything that is remembered between launches.
public struct PlayerProfile: Codable, Sendable, Equatable {
    public var version = 1
    public var settings = GameSettings()
    public var freestyle = Freestyle()
    public var completedChapters: Set<Int> = []
    /// Defeats in a row in a chapter. Its rival gets tired: see `StoryDifficulty.vigor`.
    public private(set) var chapterLosses: [Int: Int] = [:]
    public var seenPrologue = false
    /// Did the lessons, or skipped them. Whoever loses the first fight is not taught again.
    public var seenLessons = false
    public var records: [String: FighterRecord] = [:]
    public var matches = 0
    public var wins = 0
    public var knockouts = 0
    public var echoHits = 0
    public var surges = 0
    public var bestCombo = 0
    /// Best score of each daily bout played, by day.
    public var daily: [String: Int] = [:]
    public var wardrobe = Wardrobe()
    public var locker = Locker()
    /// The night that is still going on.
    public var night: LongNight?
    /// The night as it was before the bout that ended it, while that bout can be fought again.
    public private(set) var fallenNight: LongNight?
    /// Each night has one second try.
    private var hasTriedAgain = false
    /// The most wins of any night, and of each fighter's.
    public var bestNights: [String: Int] = [:]
    /// What is borrowed from the shop, and for which day.
    public private(set) var dayPass: DayPass?

    public init() {}

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        // The version is the one field every save has; without it this is not a save.
        version = try values.decode(Int.self, forKey: .version)
        settings = values.value(.settings, or: GameSettings())
        freestyle = values.value(.freestyle, or: Freestyle())
        completedChapters = values.value(.completedChapters, or: [])
        chapterLosses = values.value(.chapterLosses, or: [:])
        seenPrologue = values.value(.seenPrologue, or: false)
        seenLessons = values.value(.seenLessons, or: false)
        records = values.value(.records, or: [:])
        matches = values.value(.matches, or: 0)
        wins = values.value(.wins, or: 0)
        knockouts = values.value(.knockouts, or: 0)
        echoHits = values.value(.echoHits, or: 0)
        surges = values.value(.surges, or: 0)
        bestCombo = values.value(.bestCombo, or: 0)
        daily = values.value(.daily, or: [:])
        wardrobe = values.value(.wardrobe, or: Wardrobe())
        locker = values.value(.locker, or: Locker())
        night = values.value(.night, or: nil)
        fallenNight = values.value(.fallenNight, or: nil)
        hasTriedAgain = values.value(.hasTriedAgain, or: false)
        bestNights = values.value(.bestNights, or: [:])
        dayPass = values.value(.dayPass, or: nil)
    }

    public func record(of fighter: FighterID) -> FighterRecord {
        records[fighter.rawValue] ?? FighterRecord()
    }

    public mutating func add(_ result: MatchRecord) {
        matches += 1
        wins += result.won ? 1 : 0
        knockouts += result.knockouts
        echoHits += result.echoHits
        surges += result.surges
        bestCombo = max(bestCombo, result.bestCombo)
        var record = record(of: result.fighter)
        record.matches += 1
        record.wins += result.won ? 1 : 0
        records[result.fighter.rawValue] = record
        guard let chapter = result.chapter else { return }
        if result.won {
            completedChapters.insert(chapter)
            chapterLosses[chapter] = nil
        } else {
            chapterLosses[chapter, default: 0] += 1
        }
    }

    /// Keeps the best of the day, which counts as played even without a point. Returns true when it
    /// is a best to be proud of.
    public mutating func record(daily day: String, score: Int) -> Bool {
        guard score > (daily[day] ?? -1) else { return false }
        daily[day] = score
        // A year of days is plenty to keep, and the best one of all.
        let best = bestDaily
        while daily.count > 366, let oldest = daily.filter({ $0.value < best }).keys.min() ?? daily.keys.min() { daily[oldest] = nil }
        return score > 0
    }

    public var bestDaily: Int { daily.values.max() ?? 0 }

    // MARK: The Long Night

    public var bestNight: Int { bestNights.values.max() ?? 0 }

    public func bestNight(of fighter: FighterID) -> Int { bestNights[fighter.rawValue] ?? 0 }

    /// A new night begins, and the one before it is over for good.
    public mutating func startNight(as fighter: FighterID, seed: UInt64, hasKit: Bool = false) {
        night = LongNight(player: fighter, seed: seed, hasKit: hasKit)
        fallenNight = nil
        hasTriedAgain = false
    }

    /// A bout of the night is over. Returns true if that makes it the longest one so far.
    public mutating func nightBout(won: Bool, healthLeft: Double) -> Bool {
        guard var night else { return false }
        guard won else {
            fallenNight = hasTriedAgain ? nil : night
            self.night = nil
            return false
        }
        night.win(healthLeft: healthLeft)
        self.night = night
        let isRecord = night.wins > bestNight
        bestNights[night.player.rawValue] = max(bestNight(of: night.player), night.wins)
        return isRecord
    }

    /// The player walks out of a bout before it is decided.
    public mutating func leaveNightBout(healthLeft: Double) { night?.leave(healthLeft: healthLeft) }

    /// Whether the bout that ended the last night can be fought once more.
    public var canTryNightAgain: Bool { night == nil && fallenNight != nil }

    /// Back to the moment before that bout: the same rival, the same health, the same dice.
    public mutating func tryNightAgain() {
        guard canTryNightAgain else { return }
        night = fallenNight
        fallenNight = nil
        hasTriedAgain = true
    }

    // MARK: Borrowed for a day

    /// `day` is today, as in `DailyBout`. The next day it is no longer theirs.
    public mutating func borrow(_ goods: Goods, on day: String) { dayPass = DayPass(goods, on: day) }

    /// What is borrowed on this day, if anything is.
    public func borrowed(on day: String) -> Goods? { dayPass.flatMap { $0.day == day ? $0.goods : nil } }

    /// Progress goes; settings stay, and so does what was picked to wear and to carry: bought
    /// things are still there, and earned ones come back once they are earned again.
    public mutating func resetProgress() {
        let kept = (settings, wardrobe, locker, dayPass)
        self = PlayerProfile()
        (settings, wardrobe, locker, dayPass) = kept
    }
}

/// What has to be earned.
public enum Unlocks {
    public static var finalChapter: Int { Story.chapters.count }

    public static func isStoryFinished(_ profile: PlayerProfile) -> Bool {
        profile.completedChapters.contains(finalChapter)
    }

    /// The keeper of the clock joins the roster once the story is over.
    public static func isAvailable(_ fighter: FighterID, in profile: PlayerProfile) -> Bool {
        fighter != .warden || isStoryFinished(profile)
    }

    public static func isOpen(chapter: Int, in profile: PlayerProfile) -> Bool {
        chapter == 1 || profile.completedChapters.contains(chapter - 1)
    }

    /// The chapter the story button leads to.
    public static func nextChapter(in profile: PlayerProfile) -> Int {
        Story.chapters.first { !profile.completedChapters.contains($0.id) }?.id ?? finalChapter
    }
}
