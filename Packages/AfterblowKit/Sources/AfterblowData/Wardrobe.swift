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

/// Something new, and what of it can be worn at once.
public struct Arrival: Sendable, Hashable {
    public var text: String
    public var colors: ColorSet?
    public var echo: EchoStyle?

    public init(_ text: String, colors: ColorSet? = nil, echo: EchoStyle? = nil) {
        self.text = text
        self.colors = colors
        self.echo = echo
    }

    public var isWearable: Bool { colors != nil || echo != nil }

    /// Whether this look has it on already.
    public func isWorn(in look: Look) -> Bool { (colors ?? look.colors) == look.colors && (echo ?? look.echo) == look.echo }
}

/// Where something to wear comes from.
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
        case .ember, .prism, .static, .void: .sold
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
        case .sold: (0, 1)
        }
    }

    private static func isEarned(_ origin: Origin, as fighter: FighterID, in profile: PlayerProfile) -> Bool {
        if origin == .story { return isStoryFinished(profile) }
        let (now, goal) = progress(origin, as: fighter, in: profile)
        return now >= goal
    }

    /// `bought` is what the shop has given out.
    public static func owns(_ colors: ColorSet, for fighter: FighterID, in profile: PlayerProfile, bought: Costumes) -> Bool {
        bought.colors.contains(colors) || isEarned(colors.origin, as: fighter, in: profile)
    }

    public static func owns(_ echo: EchoStyle, in profile: PlayerProfile, bought: Costumes) -> Bool {
        // Wins with a particular fighter do not count for echoes, so it does not matter whose they are.
        bought.echoes.contains(echo) || isEarned(echo.origin, as: .juno, in: profile)
    }

    /// What a fighter of the player's really wears: what was picked, as long as it is still
    /// theirs. A refund puts everybody back into their first colours.
    public static func look(of fighter: FighterID, in profile: PlayerProfile, bought: Costumes) -> Look {
        let colors = profile.wardrobe[fighter], echo = profile.wardrobe.echoStyle
        return Look(
            colors: owns(colors, for: fighter, in: profile, bought: bought) ? colors : .first,
            echo: owns(echo, in: profile, bought: bought) ? echo : .tide)
    }

    /// What `after` has that `before` did not, to tell the player about it.
    public static func news(for fighter: FighterID, from before: PlayerProfile, to after: PlayerProfile, bought: Costumes) -> [Arrival] {
        let colors = ColorSet.allCases.filter {
            owns($0, for: fighter, in: after, bought: bought) && !owns($0, for: fighter, in: before, bought: bought)
        }
        let echoes = EchoStyle.wearable.filter { owns($0, in: after, bought: bought) && !owns($0, in: before, bought: bought) }
        return colors.map { Arrival("\($0.title) colors for \($0.origin == .story ? "everybody" : fighter.spec.short)", colors: $0) }
            + echoes.map { Arrival("\($0.title) afterblow", echo: $0) }
    }
}
