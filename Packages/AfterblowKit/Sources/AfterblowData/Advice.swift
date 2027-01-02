import AfterblowEngine

/// What stood out on the player's side of a fight, watched tick by tick.
public struct FightNotes: Sendable, Equatable {
    /// Blows taken, and how many of them came low under a standing guard or were throws.
    public private(set) var taken = 0, underGuard = 0, thrown = 0
    public private(set) var guarded = 0
    public private(set) var echoes = 0, surges = 0, specials = 0, signatures = 0
    /// Swings on the ground, and how many of them were only a LIGHT.
    public private(set) var swings = 0, jabs = 0
    /// Ticks in which an echo or a surge was ready and nobody asked for it.
    public private(set) var idleEcho = 0, idleSurge = 0
    /// The longest row of blows the player landed.
    public private(set) var combo = 0

    public init() {}

    /// Call after every step, with what the player held during it.
    mutating func watch(_ match: Match, buttons: Buttons) {
        if match.phase == .fighting {
            if match.canEcho(0) { idleEcho += 1 }
            if match.fighters[0].surge >= 100 { idleSurge += 1 }
        }
        combo = max(combo, match.fighters[1].comboHits)
        for event in match.events {
            switch event {
            case .hit(victim: 0, _, _, _, _, fromEcho: _, slot: let slot):
                taken += 1
                switch match.fighters[1].spec.move(for: slot).guardType {
                case .unblockable: thrown += 1
                case .low: underGuard += buttons.contains(.block) && !buttons.contains(.down) ? 1 : 0
                case .mid, .high: break
                }
            case .blocked(victim: 0, _, _): guarded += 1
            case .echo(side: 0): echoes += 1
            case .surge(side: 0, _): surges += 1
            case .special(side: 0, _): specials += 1
            case .attack(side: 0, let slot):
                swings += 1
                if slot == .signature { signatures += 1 }
                if [.light1, .light2, .light3, .crouchLight].contains(slot) { jabs += 1 }
            default: break
            }
        }
    }

    /// The one thing that would have helped most, for whoever has just lost. It says what
    /// happened and what to press, and is only ever about something that did happen.
    public func advice(for fighter: FighterID) -> String {
        if echoes == 0, idleEcho >= 300 {
            return "Your afterblow was ready for \(idleEcho / Arena.ticksPerSecond) seconds. Land a few hits, then tap AGAIN."
        }
        if swings + specials >= 12, jabs * 10 >= (swings + specials) * 9 {
            return "You hit with LIGHT and nothing else, and they noticed. Mix in HEAVY and SPECIAL."
        }
        if thrown >= 3 { return "You were thrown \(thrown) times. Jump away when they step up to your guard." }
        if underGuard >= 2 { return "Low kicks got under your guard. Hold GUARD and press down as well." }
        if surges == 0, idleSurge >= 240 { return "Your surge was full. Tap SURGE when you are close: nothing hits harder." }
        if taken >= 8, guarded * 4 < taken { return "\(taken) hits got through. Hold GUARD as soon as they swing." }
        if idleEcho >= 900 { return "Your afterblow waited \(idleEcho / Arena.ticksPerSecond) seconds in all. Call it as soon as it is ready." }
        if specials == 0 {
            return fighter.spec.special.kind.isRanged
                ? "SPECIAL hits from across the stage. Use it before they reach you."
                : "Try SPECIAL: \(fighter.spec.special.name) hits harder than a punch."
        }
        if combo < 3 { return "Tap LIGHT three times, then HEAVY. Once the first hit lands, the rest cannot be guarded." }
        if signatures == 0 { return "Hold toward them and tap HEAVY: your \(fighter.spec.signature.name) hits harder than any punch." }
        return "Hit them, jump over them, then tap AGAIN: now they are between the two of you."
    }
}
