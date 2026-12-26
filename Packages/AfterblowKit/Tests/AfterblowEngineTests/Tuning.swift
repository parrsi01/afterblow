import Foundation
import Testing
@testable import AfterblowEngine

/// Not a check: looks for the health and the strength at which everybody wins about as often as
/// they lose, and prints them for `Roster.swift`. `AFTERBLOW_TUNE=8` goes round eight times.
@Test(.enabled(if: ProcessInfo.processInfo.environment["AFTERBLOW_TUNE"] != nil))
func tuneRoster() async {
    let env = ProcessInfo.processInfo.environment
    let rounds = Int(env["AFTERBLOW_TUNE"] ?? "") ?? 6, seeds = Int(env["SEEDS"] ?? "") ?? 3
    let ids = FighterID.allCases
    var specs = Dictionary(uniqueKeysWithValues: ids.map { ($0, $0.spec) })
    var best: (spread: Double, specs: [FighterID: FighterSpec]) = (1, specs)

    for round in 0..<rounds {
        let now = specs
        let wins: [FighterID: Double] = await withTaskGroup(of: [FighterID: Double].self) { group in
            for (index, first) in ids.enumerated() {
                group.addTask {
                    var wins: [FighterID: Double] = [:]
                    for second in ids where second != first {
                        for seed in 0..<seeds {
                            var number: Int = round * 104_729 + seed * 7919
                            number += index * 400 + ids.firstIndex(of: second)! + 1
                            let skill: Skill = seed % 2 == 0 ? .hard : .normal
                            let winner = duel(now[first]!, now[second]!, seed: UInt64(number), skill: skill)
                            if let winner { wins[winner == 0 ? first : second, default: 0] += 1 }
                        }
                    }
                    return wins
                }
            }
            var all: [FighterID: Double] = [:]
            for await part in group { for (id, count) in part { all[id, default: 0] += count } }
            return all
        }
        let games = Double(2 * (ids.count - 1) * seeds)
        let rates = wins.mapValues { $0 / games }
        var sum = 0.0, line = ""
        for id in ids {
            let rate = rates[id] ?? 0
            sum += (rate - 0.5) * (rate - 0.5)
            line += " \(id.rawValue) \(Int((rate * 100).rounded()))"
        }
        let spread = sqrt(sum / Double(ids.count))
        print("TUNE \(round) spread \(String(format: "%.3f", spread))\(line)")
        if spread < best.spread { best = (spread, specs) }
        // Smaller steps towards the end, so that chance does not push anybody about.
        let step = 0.34 / (1 + Double(round) * 0.35)
        for id in ids {
            let off = (rates[id] ?? 0) - 0.5
            var spec = specs[id]!
            let health = min(1180, max(880, spec.health * (1 - off * step)))
            let strength = min(1.25, max(0.62, spec.strength * (1 - off * step * 1.3)))
            for index in spec.blows.indices where index != spec.blows.count - 1 { spec.blows[index].damage *= strength / spec.strength }
            spec.signature.damage *= strength / spec.strength
            (spec.health, spec.strength) = (health, strength)
            specs[id] = spec
        }
    }
    print("TUNE best \(String(format: "%.3f", best.spread))")
    for id in ids {
        let spec = best.specs[id]!
        print("SPEC \(id.rawValue) \(Int((spec.health / 5).rounded()) * 5) \(String(format: "%.2f", spec.strength))")
    }
}

private func duel(_ first: FighterSpec, _ second: FighterSpec, seed: UInt64, skill: Skill) -> Int? {
    var match = Match(setup: MatchSetup(first: first.id, second: second.id, seed: seed))
    match.fighters = [Fighter(spec: first), Fighter(spec: second)]
    var a = Pilot(skill: skill, seed: seed &+ 11), b = Pilot(skill: skill, seed: seed &+ 977)
    var ticks = 0
    while match.phase != .matchOver, ticks < 60 * 60 * 12 {
        match.step([a.input(side: 0, match: match), b.input(side: 1, match: match)])
        ticks += 1
    }
    return match.winner
}
