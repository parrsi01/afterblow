import AfterblowEngine

/// A sound that belongs to a moment of a fight, and how loud it is.
public struct Cue: Sendable, Equatable {
    public let effect: SoundEffect
    public let volume: Float
}

extension FightEvent {
    /// What this sounds like. Most of a fight is heard before it is understood, so nearly
    /// everything that happens has a sound of its own.
    public var cue: Cue? {
        switch self {
        case .roundStart, .timeUp: Cue(effect: .bell, volume: 1)
        case .fight: Cue(effect: .fight, volume: 1)
        case .attack(_, let slot):
            slot.isNormal || slot == .airLight || slot == .airHeavy ? Cue(effect: .swing, volume: 0.7) : nil
        case .special: Cue(effect: .special, volume: 1)
        case .surge: Cue(effect: .surge, volume: 1)
        case .cinema: Cue(effect: .curtain, volume: 1)
        case .step: Cue(effect: .step, volume: 0.8)
        case .lunchBox: Cue(effect: .confirm, volume: 1)
        case .jump: Cue(effect: .jump, volume: 0.7)
        case .land: Cue(effect: .land, volume: 0.7)
        // Often it is the blow that ends the round too, and the two have to fit together.
        case .hit(_, _, _, _, true, _, .superMove): Cue(effect: .finale, volume: 0.8)
        case .hit(_, _, _, _, let heavy, _, _): Cue(effect: heavy ? .heavy : .light, volume: 1)
        case .blocked: Cue(effect: .block, volume: 1)
        case .countered: Cue(effect: .counter, volume: 1)
        case .knockdown: Cue(effect: .knockdown, volume: 1)
        case .launch(.cat, _): Cue(effect: .meow, volume: 1)
        case .launch: Cue(effect: .launch, volume: 0.8)
        case .clash: Cue(effect: .clash, volume: 1)
        case .warp: Cue(effect: .warp, volume: 1)
        case .heal: Cue(effect: .heal, volume: 1)
        case .echo: Cue(effect: .echo, volume: 1)
        case .denied: Cue(effect: .denied, volume: 1)
        case .pickupAppeared: Cue(effect: .select, volume: 0.6)
        case .pickup(_, .slowHour): Cue(effect: .slow, volume: 1)
        case .pickup: Cue(effect: .pickup, volume: 1)
        case .stung: Cue(effect: .sting, volume: 1)
        case .knockedOut: Cue(effect: .knockout, volume: 1)
        case .echoEnded, .roundEnd, .matchEnd, .cinemaEnded: nil
        }
    }

    /// The same, for somebody who knows who is fighting: every tool of the trade has its own sound.
    public func cue(in match: Match) -> Cue? {
        guard case .hit(let victim, _, _, _, _, _, .signature) = self else { return cue }
        return Cue(effect: match.fighters[1 - victim].spec.id.tool, volume: 1)
    }
}

extension FighterID {
    /// What their signature blow sounds like when it lands.
    var tool: SoundEffect {
        switch self {
        case .juno, .silas, .bolt: .thud
        case .bram, .mika, .odile, .pim: .knock
        case .sable, .nova, .lumen: .clang
        case .ines, .wen: .splash
        case .rook, .tobias: .slap
        case .vesper, .ysolde: .whip
        case .kato: .zap
        case .dex: .crash
        case .ash: .puff
        case .warden: .toll
        }
    }
}

/// How the sounds of a fight share the loudest a phone can do. Whatever goes beyond that is
/// cut off and crackles.
public enum Mix {
    public static let effects: Float = 0.64
    public static let music: Float = 0.36
    /// Seconds until the same sound may start again. Six blows of a surge in three ticks are
    /// not six times as loud: the ear hears one, and the speaker chokes on the rest.
    public static let gap = 0.05
    /// How many effects can be heard at once. After that the oldest gives way.
    public static let voices = 12
}
