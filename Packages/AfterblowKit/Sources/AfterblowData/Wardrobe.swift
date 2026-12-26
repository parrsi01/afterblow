import AfterblowEngine

/// What the player picked to wear: colours for each fighter, one kind of echo for all.
public struct Wardrobe: Codable, Sendable, Equatable {
    /// By name, so that a save from a newer version with things this one does not know still loads.
    private var colors: [String: String] = [:]
    private var echo = EchoStyle.tide.rawValue

    public init() {}

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        colors = values.value(.colors, or: [:])
        echo = values.value(.echo, or: EchoStyle.tide.rawValue)
    }

    /// Picked, but not checked against what the player owns: see `Unlocks.look`.
    public subscript(fighter: FighterID) -> ColorSet {
        get { colors[fighter.rawValue].flatMap(ColorSet.init) ?? .first }
        set { colors[fighter.rawValue] = newValue == .first ? nil : newValue.rawValue }
    }

    public var echoStyle: EchoStyle {
        get { EchoStyle(rawValue: echo).flatMap { EchoStyle.wearable.contains($0) ? $0 : nil } ?? .tide }
        set { echo = newValue.rawValue }
    }
}

/// What the player takes along into fights against the computer.
public struct Locker: Codable, Sendable, Equatable {
    /// By name, like the wardrobe. The one that was put in last comes first.
    private var bag: [String] = []
    private var box = PickupKind.mend.rawValue

    public init() {}

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        bag = values.value(.bag, or: [])
        box = values.value(.box, or: PickupKind.mend.rawValue)
    }

    /// Picked, but not checked against what the player owns: see `Unlocks.bag`.
    public var perks: [Perk] { bag.compactMap(Perk.init) }

    /// Into the bag. If it is full, whatever has been in it longest makes room.
    public mutating func pack(_ perk: Perk, room: Int) {
        unpack(perk)
        bag = Array(([perk.rawValue] + bag).prefix(max(1, room)))
    }

    public mutating func unpack(_ perk: Perk) { bag.removeAll { $0 == perk.rawValue } }

    /// What is in the lunch box.
    public var lunch: PickupKind {
        get { PickupKind(rawValue: box) ?? .mend }
        set { box = newValue.rawValue }
    }
}

/// Something new, and what of it can be used at once.
public struct Arrival: Sendable, Hashable {
    public var text: String
    public var colors: ColorSet?
    public var echo: EchoStyle?
    public var perk: Perk?

    public init(_ text: String, colors: ColorSet? = nil, echo: EchoStyle? = nil, perk: Perk? = nil) {
        self.text = text
        self.colors = colors
        self.echo = echo
        self.perk = perk
    }

    public var isWearable: Bool { colors != nil || echo != nil }

    /// Whether this look has it on already.
    public func isWorn(in look: Look) -> Bool { (colors ?? look.colors) == look.colors && (echo ?? look.echo) == look.echo }
}

/// Where something comes from.
public enum Origin: Sendable, Equatable {
    case always
    /// Matches won as the fighter who is to wear it.
    case wins(Int)
    /// Finishing the story.
    case story
    /// Blows landed by echoes, whoever they belonged to.
    case echoHits(Int)
    /// Different days on which a Daily Bout was played.
    case dailyBouts(Int)
    /// Matches won, rivals knocked out and surges set off, with anybody.
    case victories(Int), knockouts(Int), surges(Int)
    /// The most hits in a row.
    case combo(Int)
    /// Only from the shop.
    case sold
}

extension ColorSet {
    public var origin: Origin {
        switch self {
        case .first: .always
        case .second: .wins(3)
        case .frozen: .story
        case .gold: .wins(25)
        case .midnight, .ink, .candy, .phosphor: .sold
        }
    }
}

extension EchoStyle {
    public var origin: Origin {
        switch self {
        case .tide, .rose: .always
        case .clockwork: .echoHits(100)
        case .meadow: .dailyBouts(7)
        case .ember, .prism, .static, .void, .aurora: .sold
        }
    }
}

extension Perk {
    /// All of them can be earned. The gym bag only saves the way there.
    public var origin: Origin {
        switch self {
        case .mouthguard: .victories(5)
        case .tape: .knockouts(25)
        case .laces: .combo(8)
        case .stopwatch: .echoHits(40)
        case .sauce: .surges(15)
        case .pockets: .dailyBouts(3)
        }
    }
}

extension Unlocks {
    /// How far the player is, and how far they have to get. `fighter` matters where wins count.
    public static func progress(_ origin: Origin, as fighter: FighterID, in profile: PlayerProfile) -> (now: Int, goal: Int) {
        switch origin {
        case .always: (1, 1)
        case .wins(let goal): (min(goal, profile.record(of: fighter).wins), goal)
        case .story: (min(finalChapter, profile.completedChapters.count), finalChapter)
        case .echoHits(let goal): (min(goal, profile.echoHits), goal)
        case .dailyBouts(let goal): (min(goal, profile.daily.count), goal)
        case .victories(let goal): (min(goal, profile.wins), goal)
        case .knockouts(let goal): (min(goal, profile.knockouts), goal)
        case .surges(let goal): (min(goal, profile.surges), goal)
        case .combo(let goal): (min(goal, profile.bestCombo), goal)
        case .sold: (0, 1)
        }
    }

    private static func isEarned(_ origin: Origin, as fighter: FighterID, in profile: PlayerProfile) -> Bool {
        if origin == .story { return isStoryFinished(profile) }
        let (now, goal) = progress(origin, as: fighter, in: profile)
        return now >= goal
    }

    /// `bought` is what the shop has given out.
    public static func owns(_ colors: ColorSet, for fighter: FighterID, in profile: PlayerProfile, bought: Goods) -> Bool {
        bought.colors.contains(colors) || isEarned(colors.origin, as: fighter, in: profile)
    }

    public static func owns(_ echo: EchoStyle, in profile: PlayerProfile, bought: Goods) -> Bool {
        // Wins with a particular fighter do not count for echoes, so it does not matter whose they are.
        bought.echoes.contains(echo) || isEarned(echo.origin, as: .juno, in: profile)
    }

    public static func owns(_ perk: Perk, in profile: PlayerProfile, bought: Goods) -> Bool {
        bought.extras.contains(.gymBag) || isEarned(perk.origin, as: .juno, in: profile)
    }

    /// How many perks go into the bag.
    public static func room(bought: Goods) -> Int { bought.extras.contains(.gymBag) ? 2 : 1 }

    /// What the player really takes along: what was picked, as long as it is theirs and fits.
    public static func bag(in profile: PlayerProfile, bought: Goods) -> [Perk] {
        Array(profile.locker.perks.filter { owns($0, in: profile, bought: bought) }.prefix(room(bought: bought)))
    }

    public static func lunch(in profile: PlayerProfile, bought: Goods) -> PickupKind? {
        bought.extras.contains(.lunchBox) ? profile.locker.lunch : nil
    }

    /// What a fighter of the player's really wears: what was picked, as long as it is still
    /// theirs. A refund puts everybody back into their first colours.
    public static func look(of fighter: FighterID, in profile: PlayerProfile, bought: Goods) -> Look {
        let colors = profile.wardrobe[fighter], echo = profile.wardrobe.echoStyle
        return Look(
            colors: owns(colors, for: fighter, in: profile, bought: bought) ? colors : .first,
            echo: owns(echo, in: profile, bought: bought) ? echo : .tide)
    }

    /// What `after` has that `before` did not, to tell the player about it.
    public static func news(for fighter: FighterID, from before: PlayerProfile, to after: PlayerProfile, bought: Goods) -> [Arrival] {
        let colors = ColorSet.allCases.filter {
            owns($0, for: fighter, in: after, bought: bought) && !owns($0, for: fighter, in: before, bought: bought)
        }
        let echoes = EchoStyle.wearable.filter { owns($0, in: after, bought: bought) && !owns($0, in: before, bought: bought) }
        return colors.map { Arrival("\($0.title) colors for \($0.origin == .story ? "everybody" : fighter.spec.short)", colors: $0) }
            + echoes.map { Arrival("\($0.title) afterblow", echo: $0) }
            + Perk.allCases
                .filter { owns($0, in: after, bought: bought) && !owns($0, in: before, bought: bought) }
                .map { Arrival("\($0.title) in your locker", perk: $0) }
    }
}
