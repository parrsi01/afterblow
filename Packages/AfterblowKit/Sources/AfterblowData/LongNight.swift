import AfterblowEngine

/// One fighter against all of Tollhaven, one after the other, with a single bar of health.
///
/// After every win the player picks one of three gifts. The seed decides who comes, where,
/// and which gifts are offered, so a night can be saved between two bouts and goes on the
/// same way.
public struct LongNight: Codable, Sendable, Equatable {
    /// Something to take along into the rest of the night.
    public enum Gift: String, Codable, Sendable, CaseIterable {
        case breath, hide, fists, memory, fuse, bandage

        public var title: String {
            switch self {
            case .breath: "Second Wind"
            case .hide: "Thick Coat"
            case .fists: "Heavy Hands"
            case .memory: "Long Memory"
            case .fuse: "Short Fuse"
            case .bandage: "Clean Bandage"
            }
        }

        public var note: String {
            switch self {
            case .breath: "Half of your health back, now."
            case .hide: "A tenth more health for the rest of the night."
            case .fists: "Your blows do 8% more damage."
            case .memory: "Start every bout with your afterblow ready."
            case .fuse: "Start every bout with half a surge."
            case .bandage: "Recover twice as much after each win."
            }
        }

        /// How often it can be of use.
        var limit: Int {
            switch self {
            case .breath: .max
            case .hide, .fists: 6
            case .fuse: 2
            case .memory, .bandage: 1
            }
        }
    }

    public let player: FighterID
    public let seed: UInt64
    public private(set) var wins = 0
    /// What is left of the bar, as a share.
    public private(set) var health = 1.0
    public private(set) var gifts: [Gift] = []
    /// Won the last bout, and has not picked anything for it yet.
    public private(set) var isChoosing = false
    /// The Night Kit from the shop: a gift to start with, and one more to choose from every time.
    public var hasKit: Bool

    public init(player: FighterID, seed: UInt64, hasKit: Bool = false) {
        self.player = player
        self.seed = seed
        self.hasKit = hasKit
        isChoosing = hasKit
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        player = try values.decode(FighterID.self, forKey: .player)
        seed = try values.decode(UInt64.self, forKey: .seed)
        wins = values.value(.wins, or: 0)
        health = values.value(.health, or: 1)
        gifts = values.value(.gifts, or: [])
        isChoosing = values.value(.isChoosing, or: false)
        hasKit = values.value(.hasKit, or: false)
    }

    private func count(_ gift: Gift) -> Int { gifts.reduce(0) { $0 + ($1 == gift ? 1 : 0) } }

    /// Dice that always fall the same way for the same moment of the night.
    private func dice(_ purpose: UInt64) -> Dice { Dice(seed: seed &+ UInt64(wins) &* 0x9E37_79B9 &+ purpose &* 0xC2B2_AE3D_27D4_EB4F) }

    // MARK: The next bout

    /// The keeper of the clock comes himself for every tenth.
    public var isKeepersTurn: Bool { wins % 10 == 9 && player != .warden }

    /// Nobody comes twice before everybody has been there.
    public var opponent: FighterID {
        if isKeepersTurn { return .warden }
        let others = FighterID.allCases.filter { $0 != player && $0 != .warden }
        // Those already met; the keeper's visits do not count.
        let met = wins - (player == .warden ? 0 : (wins + 1) / 10)
        var order = Dice(seed: seed ^ UInt64(met / others.count) &* 0xA24B_AED4_963E_E407)
        var line = others
        for index in stride(from: line.count - 1, to: 0, by: -1) { line.swapAt(index, order.int(0...index)) }
        return line[met % line.count]
    }

    public var stage: StageID {
        if isKeepersTurn { return .clock }
        var dice = dice(1)
        return dice.pick(StageID.allCases)
    }

    public var skill: Skill {
        switch wins {
        case 0...2: .easy
        case 3...6: .normal
        case 7...12: .hard
        default: .master
        }
    }

    /// How much of their usual self the rivals are. The first ones are barely awake, and past
    /// the tenth they are more than themselves.
    private var vigor: (health: Double, power: Double) {
        let night = Double(wins)
        return (min(1, 0.5 + 0.05 * night) + max(0, night - 10) * 0.04, min(1, 0.6 + 0.04 * night) + max(0, night - 10) * 0.03)
    }

    public var setup: MatchSetup {
        var dice = dice(2)
        var setup = MatchSetup(first: player, second: opponent, roundsToWin: 1, roundSeconds: 60, powerUps: true, seed: dice.next())
        setup.firstHealth = 1 + 0.1 * Double(count(.hide))
        setup.firstPower = 1 + 0.08 * Double(count(.fists))
        setup.secondHealth = vigor.health
        setup.secondPower = vigor.power
        setup.firstStart = .init(health: health, surge: 50 * Double(count(.fuse)))
        if count(.memory) > 0 { setup.firstStart.charge = 100 }
        return setup
    }

    // MARK: What came of it

    /// `healthLeft` is the share of the bar at the end of the bout.
    public mutating func win(healthLeft: Double) {
        wins += 1
        health = min(1, max(0.01, healthLeft) + (count(.bandage) > 0 ? 0.4 : 0.2))
        // Very late, whoever is still in good health may have everything there is.
        isChoosing = !offer.isEmpty
    }

    /// Whoever leaves in the middle of a bout meets the same rival again, rested, with no more
    /// health than they left with. So leaving is allowed, and never worth it.
    public mutating func leave(healthLeft: Double) { health = min(health, max(0.01, healthLeft)) }

    /// Three or four to choose from, never two alike and nothing that would be wasted.
    public var offer: [Gift] {
        var dice = dice(3)
        var left = Gift.allCases.filter { count($0) < $0.limit && !($0 == .breath && health > 0.95) }
        var offer: [Gift] = []
        while offer.count < (hasKit ? 4 : 3), !left.isEmpty { offer.append(left.remove(at: dice.int(0...left.count - 1))) }
        return offer
    }

    public mutating func take(_ gift: Gift) {
        guard isChoosing, offer.contains(gift) else { return }
        gifts.append(gift)
        if gift == .breath { health = min(1, health + 0.5) }
        isChoosing = false
    }
}
