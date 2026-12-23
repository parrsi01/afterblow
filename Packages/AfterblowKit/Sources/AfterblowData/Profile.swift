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
    public var seenPrologue = false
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
    /// The night that is still going on.
    public var night: LongNight?
    /// The most wins of any night, and of each fighter's.
    public var bestNights: [String: Int] = [:]

    public init() {}

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        // The version is the one field every save has; without it this is not a save.
        version = try values.decode(Int.self, forKey: .version)
        settings = values.value(.settings, or: GameSettings())
        freestyle = values.value(.freestyle, or: Freestyle())
        completedChapters = values.value(.completedChapters, or: [])
        seenPrologue = values.value(.seenPrologue, or: false)
        records = values.value(.records, or: [:])
        matches = values.value(.matches, or: 0)
        wins = values.value(.wins, or: 0)
        knockouts = values.value(.knockouts, or: 0)
        echoHits = values.value(.echoHits, or: 0)
        surges = values.value(.surges, or: 0)
        bestCombo = values.value(.bestCombo, or: 0)
        daily = values.value(.daily, or: [:])
        wardrobe = values.value(.wardrobe, or: Wardrobe())
        night = values.value(.night, or: nil)
        bestNights = values.value(.bestNights, or: [:])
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
        if result.won, let chapter = result.chapter { completedChapters.insert(chapter) }
    }

    /// Keeps the best of the day. Returns true when it is a new best.
    public mutating func record(daily day: String, score: Int) -> Bool {
        guard score > (daily[day] ?? -1) else { return false }
        daily[day] = score
        // A year of days is plenty to keep.
        while daily.count > 366, let oldest = daily.keys.min() { daily[oldest] = nil }
        return true
    }

    public var bestDaily: Int { daily.values.max() ?? 0 }

    // MARK: The Long Night

    public var bestNight: Int { bestNights.values.max() ?? 0 }

    public func bestNight(of fighter: FighterID) -> Int { bestNights[fighter.rawValue] ?? 0 }

    /// A bout of the night is over. Returns true if that makes it the longest one so far.
    public mutating func nightBout(won: Bool, healthLeft: Double) -> Bool {
        guard var night else { return false }
        guard won else {
            self.night = nil
            return false
        }
        night.win(healthLeft: healthLeft)
        self.night = night
        let isRecord = night.wins > bestNight
        bestNights[night.player.rawValue] = max(bestNight(of: night.player), night.wins)
        return isRecord
    }

    /// Progress goes; settings stay, and so does what was picked to wear: bought things are
    /// still there, and earned ones come back once they are earned again.
    public mutating func resetProgress() {
        let kept = (settings, wardrobe)
        self = PlayerProfile()
        (settings, wardrobe) = kept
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
