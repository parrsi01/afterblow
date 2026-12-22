import Foundation
import Testing
@testable import AfterblowEngine

/// Not a check: prints how the roster fares. Run with `AFTERBLOW_REPORT=1`.
@Test(.enabled(if: ProcessInfo.processInfo.environment["AFTERBLOW_REPORT"] != nil))
func balanceReport() {
    let env = ProcessInfo.processInfo.environment
    let seeds = Int(env["SEEDS"] ?? "") ?? 1
    let skill = Skill(rawValue: Int(env["SKILL"] ?? "") ?? 2)!
    var wins = [FighterID: Double]()
    var games = [FighterID: Int]()
    var tally = Tally()
    var matches = 0
    var unfinished = 0
    for first in FighterID.allCases {
        for second in FighterID.allCases where first != second {
            for seed in 0..<seeds {
                let setup = MatchSetup(first: first, second: second, seed: UInt64(seed * 7919 + matches + 1))
                let match = autoplay(setup, skill, skill, tally: &tally)
                matches += 1
                games[first, default: 0] += 1
                games[second, default: 0] += 1
                if let winner = match.winner {
                    wins[winner == 0 ? first : second, default: 0] += 1
                } else {
                    unfinished += 1
                }
            }
        }
    }
    let per = { (value: Int) in String(format: "%.1f", Double(value) / Double(tally.rounds)) }
    print("matches \(matches) unfinished \(unfinished) rounds \(tally.rounds)")
    print("per round: seconds \(String(format: "%.1f", Double(tally.ticks) / Double(tally.rounds) / 60))"
        + " hits \(per(tally.hits)) blocks \(per(tally.blocks)) specials \(per(tally.specials))"
        + " supers \(per(tally.supers)) echoes \(per(tally.echoes)) echoHits \(per(tally.echoHits))"
        + " pickups \(per(tally.pickups)) throws \(per(tally.throwsMade)) counters \(per(tally.counters))"
        + " timeouts \(tally.timeouts)")
    for id in FighterID.allCases.sorted(by: { wins[$0, default: 0] > wins[$1, default: 0] }) {
        let rate = wins[id, default: 0] / Double(games[id, default: 1])
        var line = "\(id.rawValue.padding(toLength: 8, withPad: " ", startingAt: 0)) \(String(format: "%3.0f", rate * 100))%"
        let dealt = tally.dealt[id] ?? [:]
        let used = tally.used[id] ?? [:]
        let count = Double(games[id, default: 1])
        for slot in ["special", "downSpecial", "superMove"] {
            let uses = used[slot] ?? 0
            line += "  \(slot.prefix(5)) \(String(format: "%3d x %3.0f", Int(Double(uses) / count), dealt[slot, default: 0] / Double(max(uses, 1))))"
        }
        line += "  normals \(Int(dealt["normals", default: 0] / count)) echo \(Int(dealt["echo", default: 0] / count))"
        print(line)
    }
}
