import AfterblowEngine

/// One fight a day, the same for everybody: the date decides the pairing, the stage and
/// the seed, so two players who press the same buttons get the same fight.
public struct DailyBout: Sendable, Equatable {
    /// `YYYY-MM-DD` in the player's own calendar.
    public let day: String
    public let player: FighterID
    public let opponent: FighterID
    public let stage: StageID
    public let skill: Skill
    public let seed: UInt64

    public init(day: String) {
        self.day = day
        // FNV-1a: the same on every device and every launch, unlike `hashValue`.
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in day.utf8 {
            hash = (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01b3
        }
        seed = hash
        var dice = Dice(seed: hash)
        // The keeper stays out: he has to be earned in the story.
        let roster = FighterID.allCases.filter { $0 != .warden }
        player = dice.pick(roster)
        opponent = dice.pick(roster.filter { [player] in $0 != player })
        stage = dice.pick(StageID.allCases)
        skill = dice.chance(0.5) ? .normal : .hard
    }

    public var setup: MatchSetup {
        MatchSetup(first: player, second: opponent, roundsToWin: 1, roundSeconds: 60, powerUps: true, seed: seed)
    }

    /// Winning is worth most; after that, health kept, time left and style.
    public static func score(
        won: Bool, healthShare: Double, secondsLeft: Int, echoHits: Int, bestCombo: Int
    ) -> Int {
        let style = echoHits * 25 + bestCombo * 20
        guard won else { return min(style, 400) }
        return 1000 + Int((max(0, min(1, healthShare)) * 1000).rounded()) + max(0, secondsLeft) * 10 + style
    }
}
