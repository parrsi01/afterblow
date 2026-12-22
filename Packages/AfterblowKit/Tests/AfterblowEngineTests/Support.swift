@testable import AfterblowEngine

struct Tally {
    var ticks = 0, hits = 0, blocks = 0, echoes = 0, echoHits = 0, supers = 0, specials = 0
    var pickups = 0, timeouts = 0, rounds = 0, throwsMade = 0, counters = 0
    var damage = [0.0, 0.0]
    var dealt: [FighterID: [String: Double]] = [:]
    var used: [FighterID: [String: Int]] = [:]
}

/// Two computer players fight a whole match.
func autoplay(_ setup: MatchSetup, _ first: Skill, _ second: Skill, tally: inout Tally) -> Match {
    var match = Match(setup: setup)
    var a = Pilot(skill: first, seed: setup.seed &+ 11)
    var b = Pilot(skill: second, seed: setup.seed &+ 977)
    var ticks = 0
    while match.phase != .matchOver, ticks < 60 * 60 * 12 {
        let inputs = [a.input(side: 0, match: match), b.input(side: 1, match: match)]
        match.step(inputs)
        ticks += 1
        for event in match.events {
            switch event {
            case .hit(let victim, _, _, let damage, _, let fromEcho, let slot):
                tally.hits += 1
                tally.damage[1 - victim] += damage
                if fromEcho { tally.echoHits += 1 }
                let attacker = victim == 0 ? setup.second : setup.first
                tally.dealt[attacker, default: [:]][fromEcho ? "echo" : (slot.isNormal ? "normals" : slot.rawValue), default: 0] += damage
            case .blocked: tally.blocks += 1
            case .echo: tally.echoes += 1
            case .surge: tally.supers += 1
            case .special: tally.specials += 1
            case .pickup: tally.pickups += 1
            case .timeUp: tally.timeouts += 1
            case .roundEnd: tally.rounds += 1
            case .countered: tally.counters += 1
            case .attack(let side, let slot):
                if slot == .toss { tally.throwsMade += 1 }
                tally.used[side == 0 ? setup.first : setup.second, default: [:]][slot.rawValue, default: 0] += 1
            default: break
            }
        }
    }
    tally.ticks += ticks
    return match
}
