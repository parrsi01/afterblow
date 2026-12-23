/// Everyone who can fight. The order is the order of the selection screen.
public enum FighterID: String, CaseIterable, Sendable, Hashable, Codable {
    case juno, bram, sable, rook, mika, ines, tobias, vesper, kato, nova
    case wen, dex, ysolde, bolt, odile, pim, ash, silas, lumen, warden

    public var spec: FighterSpec { Roster.all[Self.allCases.firstIndex(of: self)!] }
}

/// A fighter's numbers and words. The looks are in the art module.
public struct FighterSpec: Sendable, Equatable {
    public let id: FighterID
    public let name: String
    public let short: String
    public let title: String
    /// Who they are.
    public let bio: String
    /// The three seconds they would change.
    public let regret: String
    public let health: Double
    public let walk: Double
    public let jump: Double
    /// Size of the body that can be hit while standing.
    public let width: Double
    public let height: Double
    public let special: Move
    public let downSpecial: Move
    public let superMove: Move
}

public enum Roster {
    public static let all: [FighterSpec] = [
        FighterSpec(
            id: .juno, name: "Juno Vale", short: "Juno", title: "Courier",
            bio: "Knows every rooftop in Tollhaven. Has never once delivered late, except the one time.",
            regret: "A letter she held for three seconds too long.",
            health: 1040, walk: 2.1, jump: 7.4, width: 24, height: 76,
            special: .lob("Parcel Toss", .parcel, damage: 92),
            downSpecial: .dash("Shortcut", damage: 94, speed: 5.4),
            superMove: .flurry("Last Delivery", damage: 46, count: 7, reach: 30, speed: 2.4, invulnerable: 14)),
        FighterSpec(
            id: .bram, name: "Bram Okafor", short: "Bram", title: "Baker",
            bio: "Up at three every morning. Hugs like a closing oven and means it kindly.",
            regret: "The alarm he slept through.",
            health: 1110, walk: 1.6, jump: 6.8, width: 34, height: 82,
            special: .lob("Dough Toss", .dough, damage: 88, speed: 2.2),
            downSpecial: .grab("Bear Hug", damage: 164),
            superMove: .burst("Oven Door", .flame, damage: 290, radius: 56, startup: 10, invulnerable: 16)),
        FighterSpec(
            id: .sable, name: "Sable Quinn", short: "Sable", title: "Clockmender",
            bio: "The only person allowed to touch the great clock. She will not say what she did to it.",
            regret: "One gear she did not check.",
            health: 920, walk: 1.9, jump: 7.3, width: 22, height: 78,
            special: .boomerang("Gear Throw", .gear, damage: 40),
            downSpecial: .trap("Tripwire", .wire, damage: 84, offset: 48),
            superMove: .beam("Midnight Strike", .goldBeam, damage: 48, count: 6, length: 240, startup: 14, invulnerable: 16)),
        FighterSpec(
            id: .rook, name: "Rook Halloran", short: "Rook", title: "Night Guard",
            bio: "Twenty-two years on the tower door. He has read every paperback in the city.",
            regret: "He looked at his book instead of the stairs.",
            health: 1130, walk: 1.8, jump: 7.0, width: 30, height: 84,
            special: .beam("Flashlight", .lightBeam, damage: 40, count: 3, length: 112, startup: 16),
            downSpecial: .counter("Stand Watch", damage: 155),
            superMove: .wave("Lockdown", .blast, damage: 280, speed: 4.2, both: true, height: 56, startup: 14, invulnerable: 16)),
        FighterSpec(
            id: .mika, name: "Mika Tanabe", short: "Mika", title: "Skater",
            bio: "Fastest thing on the harbor steps. Allergic to standing still.",
            regret: "A trick her little brother copied.",
            health: 1060, walk: 2.45, jump: 7.9, width: 22, height: 70,
            special: .spin("Kickflip", damage: 47, count: 3, speed: 2.5),
            downSpecial: .dash("Grind Rail", damage: 94, speed: 6, low: 2, high: 40),
            superMove: .dash("Full Send", damage: 280, speed: 7.2, low: 8, high: 70).armed(invulnerable: 18)),
        FighterSpec(
            id: .ines, name: "Ines Marlowe", short: "Ines", title: "Chemist",
            bio: "Mixes remedies behind the night market. Most of them are only slightly explosive.",
            regret: "A label she wrote in a hurry.",
            health: 990, walk: 1.85, jump: 7.2, width: 24, height: 74,
            special: .lob("Flask Lob", .flask, damage: 92),
            downSpecial: .trap("Fizz Cloud", .gas, damage: 82, offset: 56).standingTall(44),
            superMove: .rain("Chain Reaction", .flask, damage: 46, count: 7, startup: 14, invulnerable: 16)),
        FighterSpec(
            id: .tobias, name: "Tobias Fen", short: "Tobias", title: "Fisherman",
            bio: "Patient as the tide. Will wait all night for one bite, and one opening.",
            regret: "A rope he let go.",
            health: 1010, walk: 1.7, jump: 7.0, width: 30, height: 82,
            special: .pull("Cast Line", .hook, damage: 46),
            downSpecial: .burst("Net Drop", .net, damage: 102, radius: 42),
            superMove: .wave("King Tide", .wave, damage: 240, speed: 3.6, height: 82, startup: 14, invulnerable: 16).guarded(.mid)),
        FighterSpec(
            id: .vesper, name: "Vesper Lune", short: "Vesper", title: "Stage Magician",
            bio: "Sold out the Orpheum for a decade with one trick nobody has solved.",
            regret: "The assistant who did not reappear.",
            health: 910, walk: 2.0, jump: 7.7, width: 22, height: 80,
            special: .warp("Vanishing Act", damage: 88),
            downSpecial: .shot("Card Fan", .card, damage: 32, speed: 4.6, count: 3),
            superMove: .warp("Grand Illusion", damage: 50, count: 6, startup: 12, invulnerable: 54)),
        FighterSpec(
            id: .kato, name: "Kato Brightwater", short: "Kato", title: "Lineman",
            bio: "Keeps the lamps lit across nine districts. Talks to transformers. They hum back.",
            regret: "The switch he threw before counting heads.",
            health: 1080, walk: 2.15, jump: 7.4, width: 28, height: 80,
            special: .shot("Live Wire", .spark, damage: 74, speed: 4.8),
            downSpecial: .wave("Ground Fault", .spark, damage: 76, speed: 3.4),
            superMove: .beam("Blackout", .cyanBeam, damage: 54, count: 5, length: 224, startup: 14, invulnerable: 16)),
        FighterSpec(
            id: .nova, name: "Nova Ortiz", short: "Nova", title: "Astronomer",
            bio: "Maps the sky from a shed on the hill. Noticed first that the stars had stopped too.",
            regret: "A comet she blinked through.",
            health: 1070, walk: 1.9, jump: 7.6, width: 22, height: 76,
            special: .rain("Meteorite", .meteor, damage: 94, count: 1, startup: 14),
            downSpecial: .spin("Orbit", damage: 46, count: 3, speed: 1.0),
            superMove: .rain("Long Exposure", .meteor, damage: 44, count: 8, startup: 12, invulnerable: 16)),
        FighterSpec(
            id: .wen, name: "Grandmother Wen", short: "Wen", title: "Gardener",
            bio: "Has tended the tower garden longer than the Warden has guarded it.",
            regret: "Words she was too proud to say.",
            health: 1010, walk: 1.55, jump: 6.8, width: 26, height: 66,
            special: .trap("Thorn Bed", .thorns, damage: 92, offset: 52),
            downSpecial: .buff("Second Bloom", heal: 70, .leaf),
            superMove: .wave("Wild Overgrowth", .vines, damage: 250, speed: 3.8, both: true, height: 64, startup: 14, invulnerable: 18).guarded(.mid)),
        FighterSpec(
            id: .dex, name: "Dex Mallory", short: "Dex", title: "Drummer",
            bio: "Plays for coins under the bridge. Counts everything in fours.",
            regret: "The one beat he dropped on stage.",
            health: 1000, walk: 2.15, jump: 7.4, width: 26, height: 78,
            special: .shot("Rimshot", .soundRing, damage: 74, speed: 4),
            downSpecial: .flurry("Drum Roll", damage: 25, count: 5),
            superMove: .burst("Encore", .soundRing, damage: 290, radius: 80, startup: 10, invulnerable: 14)),
        FighterSpec(
            id: .ysolde, name: "Ysolde Karr", short: "Ysolde", title: "Fencer",
            bio: "Teaches the foil to merchants' children. Has not lost a touch in two years.",
            regret: "A parry she threw away on purpose.",
            health: 1050, walk: 2.2, jump: 7.5, width: 22, height: 80,
            special: .dash("Lunge", damage: 104, speed: 6.4, low: 40, high: 62),
            downSpecial: .counter("Riposte", damage: 150),
            superMove: .flurry("Thousand Points", damage: 27, count: 12, reach: 38, speed: 1.3, invulnerable: 16)),
        FighterSpec(
            id: .bolt, name: "Bolt", short: "Bolt", title: "Delivery Robot",
            bio: "Postal unit 77. Its last parcel has no address. It has started to wonder about that.",
            regret: "A door it rolled past.",
            health: 1080, walk: 1.7, jump: 7.0, width: 32, height: 78,
            special: .shot("Rocket Fist", .piston, damage: 76, speed: 4),
            downSpecial: .dive("Stomp", damage: 96),
            superMove: .dash("Overclock", damage: 245, speed: 6.6, low: 10, high: 74).armed(invulnerable: 22)),
        FighterSpec(
            id: .odile, name: "Captain Odile", short: "Odile", title: "Ferry Captain",
            bio: "Crosses the harbor twelve times a day and has opinions about every passenger.",
            regret: "She cast off a moment early.",
            health: 1090, walk: 1.8, jump: 7.0, width: 30, height: 84,
            special: .spin("Anchor Swing", damage: 70, count: 2, speed: 1.3, startup: 14),
            downSpecial: .pull("Grapple Hook", .chain, damage: 54),
            superMove: .rain("Storm Warning", .water, damage: 40, count: 8, startup: 12, invulnerable: 16)),
        FighterSpec(
            id: .pim, name: "Pim Sorrel", short: "Pim", title: "Kite Maker",
            bio: "Builds kites that stay up without wind. Nobody has asked how.",
            regret: "A string cut in anger.",
            health: 910, walk: 2.2, jump: 8.2, width: 22, height: 70,
            special: .boomerang("Kite Blade", .kite, damage: 52, speed: 4.2),
            downSpecial: .rising("Updraft", damage: 104),
            superMove: .rain("Monsoon", .water, damage: 34, count: 10, startup: 12, invulnerable: 16)),
        FighterSpec(
            id: .ash, name: "Ash Delacroix", short: "Ash", title: "Firefighter",
            bio: "Runs toward it. Always has. Would like one evening where nothing is on fire.",
            regret: "The floor she did not search.",
            health: 1150, walk: 1.9, jump: 7.2, width: 30, height: 84,
            special: .beam("Hose Burst", .water, damage: 32, count: 3, length: 132, startup: 15),
            downSpecial: .rising("Ladder Leap", damage: 110, launch: 7.2),
            superMove: .burst("Five Alarm", .flame, damage: 300, radius: 70, startup: 10, invulnerable: 16)),
        FighterSpec(
            id: .silas, name: "Silas Crane", short: "Silas", title: "Debt Collector",
            bio: "Every debt in Tollhaven is in his ledger, including one he owes.",
            regret: "A door he knocked on.",
            health: 910, walk: 1.8, jump: 7.2, width: 24, height: 88,
            special: .pull("Ledger Chains", .chain, damage: 50),
            downSpecial: .shot("Interest", .coin, damage: 34, speed: 4, count: 3),
            superMove: .grab("Foreclosure", damage: 310).reaching(50, invulnerable: 12)),
        FighterSpec(
            id: .lumen, name: "Lumen", short: "Lumen", title: "Lamplighter",
            bio: "Lights the old quarter by hand. Some say Lumen was never born, only struck.",
            regret: "A lamp left dark on the stairs.",
            health: 970, walk: 2.0, jump: 7.6, width: 24, height: 82,
            special: .shot("Lantern", .lantern, damage: 76, speed: 2.7),
            downSpecial: .warp("Flare Step", damage: 82, startup: 14),
            superMove: .burst("Dawn", .goldBeam, damage: 270, radius: 90, startup: 12, invulnerable: 18)),
        FighterSpec(
            id: .warden, name: "The Warden", short: "Warden", title: "Keeper of the Clock",
            bio: "Stopped the clock at 11:59:57 and has stood between it and everyone since.",
            regret: "The last three seconds of someone he loved.",
            health: 1010, walk: 1.9, jump: 7.2, width: 32, height: 90,
            special: .boomerang("Pendulum", .clockHand, damage: 56, speed: 4.6),
            downSpecial: .burst("Stop the Hands", .blast, damage: 100, radius: 50),
            superMove: .beam("Full Stop", .goldBeam, damage: 46, count: 6, length: 260, startup: 14, invulnerable: 20)),
    ]
}

extension Move {
    /// The same move that also cannot be interrupted while it starts.
    func armed(invulnerable: Int) -> Move {
        var move = self
        move.invulnerable = invulnerable
        return move
    }

    /// A trap that rises higher than the floor.
    func standingTall(_ height: Double) -> Move {
        var move = self
        move.high = height
        move.guardType = .mid
        return move
    }

    func guarded(_ type: Guard) -> Move {
        var move = self
        move.guardType = type
        return move
    }

    func reaching(_ reach: Double, invulnerable: Int) -> Move {
        var move = self
        move.reach = reach
        move.invulnerable = invulnerable
        return move
    }
}
