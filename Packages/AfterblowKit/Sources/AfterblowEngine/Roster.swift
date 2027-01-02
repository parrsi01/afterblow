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
    /// What they say when their surge gets through.
    public let shout: String
    public internal(set) var health: Double
    public let walk: Double
    public let jump: Double
    /// Size of the body that can be hit while standing.
    public let width: Double
    public let height: Double
    public internal(set) var special: Move
    public internal(set) var downSpecial: Move
    public internal(set) var superMove: Move
    /// The blow with the tool of their trade.
    public internal(set) var signature: Move
    /// SPECIAL in the air. Those whose special dives have no other.
    public let airSpecial: Move
    /// How hard their punches, kicks and signature land. Those with a long reach hit softer.
    public internal(set) var strength = 1.0
    /// Punches, kicks and the throw as this fighter does them, in the order of `MoveSlot`.
    var blows: [Move] = []
}

public enum Roster {
    public static let all: [FighterSpec] = plain.map { $0.fitted() }

    private static let plain: [FighterSpec] = [
        FighterSpec(
            id: .juno, name: "Juno Vale", short: "Juno", title: "Courier",
            bio: "Delivers letters, mostly over the rooftops. One in her bag is a week late.",
            regret: "A letter she held for three seconds too long.", shout: "Sign here!",
            health: 1010, walk: 2.1, jump: 7.4, width: 24, height: 76,
            special: .lob("Parcel Toss", .parcel, damage: 92),
            downSpecial: .dash("Shortcut", damage: 94, speed: 5.4),
            superMove: .flurry("Last Delivery", damage: 46, count: 7, reach: 30, speed: 2.4, invulnerable: 14),
            signature: .signature("Mailbag", .up),
            airSpecial: .airShot("Air Mail", .parcel, damage: 64), strength: 0.9),
        FighterSpec(
            id: .bram, name: "Bram Okafor", short: "Bram", title: "Baker",
            bio: "Runs the bakery up on the hill. Gets up at three and hugs everybody.",
            regret: "The alarm he slept through.", shout: "Mind the oven!",
            health: 1100, walk: 1.6, jump: 6.8, width: 34, height: 82,
            special: .lob("Dough Toss", .dough, damage: 88, speed: 2.2),
            downSpecial: .grab("Bear Hug", damage: 164),
            superMove: .burst("Oven Door", .flame, damage: 290, radius: 56, startup: 10, invulnerable: 16),
            signature: .signature("Rolling Pin", .down),
            airSpecial: .slam("Belly Flop", damage: 92), strength: 1.03),
        FighterSpec(
            id: .sable, name: "Sable Quinn", short: "Sable", title: "Clockmender",
            bio: "Looks after the tower clock. It stopped on her shift and she won't say why.",
            regret: "One gear she did not check.", shout: "Twelve o'clock.",
            health: 940, walk: 1.9, jump: 7.3, width: 22, height: 78,
            special: .boomerang("Gear Throw", .gear, damage: 40),
            downSpecial: .trap("Tripwire", .wire, damage: 84, offset: 48),
            superMove: .beam("Midnight Strike", .goldBeam, damage: 48, count: 6, length: 240, startup: 14, invulnerable: 16),
            signature: .signature("Second Hand", .away),
            airSpecial: .airShot("Spare Gear", .gear), strength: 1.08),
        FighterSpec(
            id: .rook, name: "Rook Halloran", short: "Rook", title: "Night Guard",
            bio: "Night guard at the tower for 22 years. Always has a paperback with him.",
            regret: "He looked at his book instead of the stairs.", shout: "We're closed.",
            health: 1175, walk: 1.8, jump: 7.0, width: 30, height: 84,
            special: .beam("Flashlight", .lightBeam, damage: 40, count: 3, length: 112, startup: 16),
            downSpecial: .counter("Stand Watch", damage: 155),
            superMove: .wave("Lockdown", .blast, damage: 280, speed: 4.2, both: true, height: 56, startup: 14, invulnerable: 16),
            signature: .signature("Paperback", .down),
            airSpecial: .slam("Heavy Boots"), strength: 1.19),
        FighterSpec(
            id: .mika, name: "Mika Tanabe", short: "Mika", title: "Skater",
            bio: "Skates the harbor steps all day. Nobody in town is faster.",
            regret: "A trick her little brother copied.", shout: "Watch this!",
            health: 1185, walk: 2.45, jump: 7.9, width: 22, height: 70,
            special: .spin("Kickflip", damage: 47, count: 3, speed: 2.5),
            downSpecial: .dash("Grind Rail", damage: 94, speed: 6, low: 2, high: 40),
            superMove: .dash("Full Send", damage: 280, speed: 7.2, low: 8, high: 70).armed(invulnerable: 18),
            signature: .signature("Board Flip", .up),
            airSpecial: .plunge("Drop In", speed: 3.8), strength: 1.02),
        FighterSpec(
            id: .ines, name: "Ines Marlowe", short: "Ines", title: "Chemist",
            bio: "Sells her own medicine behind the night market. Some of it explodes.",
            regret: "A label she wrote in a hurry.", shout: "Don't shake it!",
            health: 960, walk: 1.85, jump: 7.2, width: 24, height: 74,
            special: .lob("Flask Lob", .flask, damage: 92),
            downSpecial: .trap("Fizz Cloud", .gas, damage: 82, offset: 56).standingTall(44),
            superMove: .rain("Chain Reaction", .flask, damage: 46, count: 7, startup: 14, invulnerable: 16),
            signature: .signature("Big Flask", .away),
            airSpecial: .airShot("Spill", .flask), strength: 0.98),
        FighterSpec(
            id: .tobias, name: "Tobias Fen", short: "Tobias", title: "Fisherman",
            bio: "Fishes off the pier, usually at night. Very hard to annoy.",
            regret: "A rope he let go.", shout: "Tide's in.",
            health: 935, walk: 1.7, jump: 7.0, width: 30, height: 82,
            special: .pull("Cast Line", .hook, damage: 46),
            downSpecial: .burst("Net Drop", .net, damage: 102, radius: 42),
            superMove: .wave("King Tide", .wave, damage: 240, speed: 3.6, height: 82, startup: 14, invulnerable: 16).guarded(.mid),
            signature: .signature("Fresh Catch", .dizzy),
            airSpecial: .slam("Man Overboard"), strength: 0.99),
        FighterSpec(
            id: .vesper, name: "Vesper Lune", short: "Vesper", title: "Stage Magician",
            bio: "Ten years at the Orpheum with the same trick, and it still sells out.",
            regret: "The assistant who did not reappear.", shout: "Pick a card.",
            health: 950, walk: 2.0, jump: 7.7, width: 22, height: 80,
            special: .warp("Vanishing Act", damage: 88),
            downSpecial: .shot("Card Fan", .card, damage: 32, speed: 4.6, count: 3),
            superMove: .warp("Grand Illusion", damage: 50, count: 6, startup: 12, invulnerable: 54),
            signature: .signature("Endless Scarf", .dizzy, damage: 78, pulls: true),
            airSpecial: .plunge("Trapdoor"), strength: 1.03),
        FighterSpec(
            id: .kato, name: "Kato Brightwater", short: "Kato", title: "Lineman",
            bio: "Fixes the power lines in all nine districts. Talks to the transformers.",
            regret: "The switch he threw before counting heads.", shout: "Lights out!",
            health: 1105, walk: 2.15, jump: 7.4, width: 28, height: 80,
            special: .shot("Live Wire", .spark, damage: 74, speed: 4.8),
            downSpecial: .wave("Ground Fault", .spark, damage: 76, speed: 3.4),
            superMove: .beam("Blackout", .cyanBeam, damage: 54, count: 5, length: 224, startup: 14, invulnerable: 16),
            signature: .signature("Hot Stick", .away),
            airSpecial: .airShot("Loose Wire", .spark, speed: 4.6), strength: 0.97),
        FighterSpec(
            id: .nova, name: "Nova Ortiz", short: "Nova", title: "Astronomer",
            bio: "Has a telescope in a shed on the hill. First to notice that the stars stopped.",
            regret: "A comet she blinked through.", shout: "Look up!",
            health: 1095, walk: 1.9, jump: 7.6, width: 22, height: 76,
            special: .rain("Meteorite", .meteor, damage: 94, count: 1, startup: 14),
            downSpecial: .spin("Orbit", damage: 46, count: 3, speed: 1.0),
            superMove: .rain("Long Exposure", .meteor, damage: 44, count: 8, startup: 12, invulnerable: 16),
            signature: .signature("Telescope", .up),
            airSpecial: .plunge("Shooting Star", speed: 3.8), strength: 0.95),
        FighterSpec(
            id: .wen, name: "Grandmother Wen", short: "Wen", title: "Gardener",
            bio: "Has looked after the tower garden for longer than most people can remember.",
            regret: "Words she was too proud to say.", shout: "Off my lawn!",
            health: 1140, walk: 1.55, jump: 6.8, width: 26, height: 66,
            special: .trap("Thorn Bed", .thorns, damage: 92, offset: 52),
            downSpecial: .buff("Second Bloom", heal: 70, .leaf),
            superMove: .wave("Wild Overgrowth", .vines, damage: 250, speed: 3.8, both: true, height: 64, startup: 14, invulnerable: 18).guarded(.mid),
            signature: .signature("Watering Can", .up),
            airSpecial: .slam("Cane First", damage: 82), strength: 1.18),
        FighterSpec(
            id: .dex, name: "Dex Mallory", short: "Dex", title: "Drummer",
            bio: "Plays for coins under the bridge. Drums on anything, all day long.",
            regret: "The one beat he dropped on stage.", shout: "One more time!",
            health: 1075, walk: 2.15, jump: 7.4, width: 26, height: 78,
            special: .shot("Rimshot", .soundRing, damage: 74, speed: 4),
            downSpecial: .flurry("Drum Roll", damage: 25, count: 5),
            superMove: .burst("Encore", .soundRing, damage: 290, radius: 80, startup: 10, invulnerable: 14),
            signature: .signature("Cymbals", .dizzy),
            airSpecial: .plunge("Downbeat"), strength: 1.01),
        FighterSpec(
            id: .ysolde, name: "Ysolde Karr", short: "Ysolde", title: "Fencer",
            bio: "Teaches fencing to merchants' kids. Hasn't lost a bout in two years.",
            regret: "A parry she threw away on purpose.", shout: "En garde!",
            health: 880, walk: 2.2, jump: 7.5, width: 22, height: 80,
            special: .dash("Lunge", damage: 92, speed: 6.4, low: 40, high: 62).brief(9),
            downSpecial: .counter("Riposte", damage: 150),
            superMove: .flurry("Thousand Points", damage: 27, count: 12, reach: 38, speed: 1.3, invulnerable: 16),
            signature: .signature("Balestra", .away),
            airSpecial: .plunge("Fleche", speed: 4.2), strength: 0.64),
        FighterSpec(
            id: .bolt, name: "Bolt", short: "Bolt", title: "Delivery Robot",
            bio: "Postal robot, unit 77. One parcel left, and there's no address on it.",
            regret: "A door it rolled past.", shout: "Second attempt.",
            health: 1175, walk: 1.7, jump: 7.0, width: 32, height: 78,
            special: .shot("Rocket Fist", .piston, damage: 76, speed: 4),
            downSpecial: .dive("Stomp", damage: 96),
            superMove: .dash("Overclock", damage: 245, speed: 6.6, low: 10, high: 74).armed(invulnerable: 22),
            signature: .signature("Rubber Stamp", .down),
            airSpecial: .dive("Stomp", damage: 96), strength: 1.27),
        FighterSpec(
            id: .odile, name: "Captain Odile", short: "Odile", title: "Ferry Captain",
            bio: "Runs the harbor ferry, twelve trips a day. Doesn't wait for latecomers.",
            regret: "She cast off a moment early.", shout: "All aboard!",
            health: 1125, walk: 1.8, jump: 7.0, width: 30, height: 84,
            special: .spin("Anchor Swing", damage: 70, count: 2, speed: 1.3, startup: 14),
            downSpecial: .pull("Grapple Hook", .chain, damage: 54),
            superMove: .rain("Storm Warning", .water, damage: 40, count: 8, startup: 12, invulnerable: 16),
            signature: .signature("Oar", .away),
            airSpecial: .slam("Drop Anchor", damage: 92), strength: 0.98),
        FighterSpec(
            id: .pim, name: "Pim Sorrel", short: "Pim", title: "Kite Maker",
            bio: "Builds kites. They fly without any wind and nobody has asked how.",
            regret: "A string cut in anger.", shout: "Wind's up!",
            health: 925, walk: 2.2, jump: 8.2, width: 22, height: 70,
            special: .boomerang("Kite Blade", .kite, damage: 52, speed: 4.2),
            downSpecial: .rising("Updraft", damage: 104),
            superMove: .rain("Monsoon", .water, damage: 34, count: 10, startup: 12, invulnerable: 16),
            signature: .signature("Spool", .up),
            airSpecial: .plunge("Nosedive", speed: 4), strength: 1.1),
        FighterSpec(
            id: .ash, name: "Ash Delacroix", short: "Ash", title: "Firefighter",
            bio: "Firefighter in the old quarter. Could really use a night off.",
            regret: "The floor he did not search.", shout: "Stand back!",
            health: 1185, walk: 1.9, jump: 7.2, width: 30, height: 84,
            special: .beam("Hose Burst", .water, damage: 32, count: 3, length: 132, startup: 15),
            downSpecial: .rising("Ladder Leap", damage: 110, launch: 7.2),
            superMove: .burst("Five Alarm", .flame, damage: 300, radius: 70, startup: 10, invulnerable: 16),
            signature: .signature("Extinguisher", .away),
            airSpecial: .slam("Pole Slide"), strength: 1.01),
        FighterSpec(
            id: .silas, name: "Silas Crane", short: "Silas", title: "Debt Collector",
            bio: "Collects debts and writes all of them in his ledger. He owes one himself.",
            regret: "A door he knocked on.", shout: "Payment's due.",
            health: 880, walk: 1.8, jump: 7.2, width: 24, height: 88,
            special: .pull("Ledger Chains", .chain, damage: 50),
            downSpecial: .shot("Interest", .coin, damage: 34, speed: 4, count: 3),
            superMove: .grab("Foreclosure", damage: 310).reaching(50, invulnerable: 12),
            signature: .signature("Briefcase", .away),
            airSpecial: .airShot("Loose Change", .coin), strength: 0.94),
        FighterSpec(
            id: .lumen, name: "Lumen", short: "Lumen", title: "Lamplighter",
            bio: "Lights the street lamps in the old quarter every evening, all by hand.",
            regret: "A lamp left dark on the stairs.", shout: "Good morning.",
            health: 970, walk: 2.0, jump: 7.6, width: 24, height: 82,
            special: .shot("Lantern", .lantern, damage: 76, speed: 2.7),
            downSpecial: .warp("Flare Step", damage: 82, startup: 14),
            superMove: .burst("Dawn", .goldBeam, damage: 270, radius: 90, startup: 12, invulnerable: 18),
            signature: .signature("Lamp Post", .down),
            airSpecial: .airShot("Falling Light", .lantern), strength: 0.97),
        FighterSpec(
            id: .warden, name: "The Warden", short: "Warden", title: "Keeper of the Clock",
            bio: "Keeper of the tower. He stopped the clock and won't let anybody near it.",
            regret: "The last three seconds of someone he loved.", shout: "Time's up.",
            health: 970, walk: 1.9, jump: 7.2, width: 32, height: 90,
            special: .boomerang("Pendulum", .clockHand, damage: 56, speed: 4.6),
            downSpecial: .burst("Stop the Hands", .blast, damage: 100, radius: 50),
            superMove: .beam("Full Stop", .goldBeam, damage: 46, count: 6, length: 260, startup: 14, invulnerable: 20),
            signature: .signature("Hand Bell", .dizzy),
            airSpecial: .slam("Heavy Crown"), strength: 0.96),
    ]
}

extension FighterSpec {
    /// Blows as far and as high as this fighter's drawings show them. A fist that is seen to land
    /// has to count, and nobody should be hit by thin air.
    func fitted() -> FighterSpec {
        let tips = Reach.tips[id] ?? [], rushes = Reach.rushes[id] ?? [:], half = width / 2
        /// `reach` is what is allowed, whatever the drawing says.
        func fit(_ move: Move, _ index: Int, _ reach: ClosedRange<Double>) -> Move {
            guard tips.indices.contains(index) else { return move }
            var move = move
            move.reach = min(max(tips[index].ahead + 4 - half, reach.lowerBound), reach.upperBound)
            move.low = min(move.low, tips[index].up - 16)
            move.high = max(move.high, tips[index].up + 14)
            move.damage = (move.damage * strength).rounded()
            return move
        }
        func fit(_ move: Move, _ slot: MoveSlot) -> Move {
            var move = move
            if let ahead = rushes[slot] { move.reach = max(move.reach, min(ahead + 4 - half, 58)) }
            return move
        }
        var spec = self
        spec.blows = [
            fit(.light1, 0, 28...62), fit(.light2, 1, 28...62), fit(.light3, 2, 28...64), fit(.heavy, 3, 32...72),
            fit(.crouchLight, 4, 30...66), fit(.sweep, 5, 34...60), fit(.airLight, 6, 20...28), fit(.airHeavy, 7, 26...36), .toss,
        ]
        spec.signature = fit(signature, 8, 36...76)
        spec.special = fit(special, .special)
        spec.downSpecial = fit(downSpecial, .downSpecial)
        spec.superMove = fit(superMove, .superMove)
        return spec
    }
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

    /// Over sooner.
    func brief(_ active: Int) -> Move {
        var move = self
        move.active = active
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
