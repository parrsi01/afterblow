import Foundation
import Testing
import AfterblowEngine
@testable import AfterblowArt

// Films of fights, for the README, the App Store and social media. `Tools/film.py` runs
// these, adds sound and lettering and makes a video of it.

/// Two fighters with their director. Each side is played by the computer, by a list of
/// buttons, or stands still.
struct Fight {
    var match: Match
    var director: Director
    private var pilots: [Pilot]
    private var keys: Keys?

    init(_ first: FighterID, _ second: FighterID, seed: UInt64, weather: StageArt.Weather, start: MatchSetup.Start? = nil, keys: Keys? = nil) {
        var setup = MatchSetup(first: first, second: second, seed: seed)
        if let start { setup.firstStart = start }
        if keys != nil { setup.powerUps = false }
        match = Match(setup: setup)
        director = Director(looks: looks(first, second), weather: weather)
        pilots = [Pilot(skill: .hard, seed: seed), Pilot(skill: .hard, seed: seed &+ 99)]
        self.keys = keys
    }

    mutating func step(view: (width: Int, height: Int) = (852, 393)) {
        let inputs = [0, 1].map { side in
            keys?.buttons(side, at: match.tick) ?? pilots[side].input(side: side, match: match)
        }
        match.step(inputs)
        director.advance(match, view: view)
    }
}

/// Buttons to press, one stretch to a line: `side from ticks buttons`, as in `0 95 3 down+special`.
/// `1 still` makes a side stand there. A side that is not mentioned is played by the computer.
struct Keys {
    private var stretches: [(side: Int, from: Int, to: Int, buttons: Buttons)] = []
    private var sides: Set<Int> = []

    init(_ text: String) {
        let names: [Substring: Buttons] = [
            "left": .left, "right": .right, "up": .up, "down": .down, "light": .light, "heavy": .heavy,
            "special": .special, "surge": .surge, "guard": .block, "echo": .echo,
        ]
        for line in text.split(separator: "\n") where !line.hasPrefix("#") {
            let words = line.split(separator: " ")
            guard let side = words.first.flatMap({ Int($0) }) else { continue }
            sides.insert(side)
            guard words.count == 4, let from = Int(words[1]), let ticks = Int(words[2]) else { continue }
            let buttons = words[3].split(separator: "+").reduce(into: Buttons()) { $0.formUnion(names[$1] ?? []) }
            stretches.append((side, from, from + ticks, buttons))
        }
    }

    func buttons(_ side: Int, at tick: Int) -> Buttons? {
        guard sides.contains(side) else { return nil }
        return stretches.reduce(into: Buttons()) { all, stretch in
            if stretch.side == side, tick >= stretch.from, tick < stretch.to { all.formUnion(stretch.buttons) }
        }
    }
}

private func number(_ name: String, _ fallback: Int) -> Int { settings[name].flatMap(Int.init) ?? fallback }

/// A stretch of one fight as raw RGB frames, for `ffmpeg -f rawvideo`.
///
/// | Setting | Is |
/// |---|---|
/// | `AFTERBLOW_FILM` | the file or pipe for the pictures |
/// | `WHO`, `WHERE`, `SEED`, `LOOKS` | the fight |
/// | `FROM`, `TICKS`, `EVERY` | the stretch, in sixtieths of a second |
/// | `VIEW` | the size of the picture, `852x394` if missing; `BARS=0` leaves out the bars |
/// | `KEYS` | a file of buttons to press, see `Keys` |
/// | `CHARGE`, `SURGE` | how full the first fighter's bars are at the start |
/// | `LOG` | a file for what happened: one line a picture |
@Test(.enabled(if: settings["AFTERBLOW_FILM"] != nil))
func filmAFight() throws {
    let who: [FighterID] = chosen("WHO", [.juno, .bram]), stages: [StageID] = chosen("WHERE", [.mill])
    let size = settings["VIEW"]?.split(separator: "x").compactMap { Int($0) } ?? [852, 394], view = (width: size[0], height: size[1])
    var painter = Painter(stage: stages[0], width: view.width, height: view.height)
    let keys = try settings["KEYS"].map { Keys(try String(contentsOf: URL(fileURLWithPath: $0), encoding: .utf8)) }
    let start = settings["CHARGE"] == nil && settings["SURGE"] == nil ? nil
        : MatchSetup.Start(health: 1, surge: Double(number("SURGE", 0)), charge: Double(number("CHARGE", 0)))
    var fight = Fight(who[0], who[1], seed: UInt64(number("SEED", 3)), weather: painter.weather, start: start, keys: keys)
    let from = number("FROM", 0), every = number("EVERY", 1)
    let film = try FileHandle(forWritingTo: URL(fileURLWithPath: settings["AFTERBLOW_FILM"]!))
    var log = ""
    for tick in 0..<(from + number("TICKS", 600)) {
        fight.step(view: view)
        if tick >= from { log += line(tick - from, fight) }
        guard tick >= from, (tick - from) % every == 0 else { continue }
        let frame = painter.paint(fight.director, fight.match, bars: settings["BARS"] != "0")
        var bytes = [UInt8](repeating: 0, count: frame.pixels.count * 3)
        for (index, value) in frame.pixels.enumerated() {
            bytes[index * 3] = UInt8(truncatingIfNeeded: value)
            bytes[index * 3 + 1] = UInt8(truncatingIfNeeded: value >> 8)
            bytes[index * 3 + 2] = UInt8(truncatingIfNeeded: value >> 16)
        }
        film.write(Data(bytes))
    }
    try film.close()
    if let path = settings["LOG"] { try log.write(toFile: path, atomically: true, encoding: .utf8) }
}

/// Where everybody is, in pixels right of the middle of the picture and above the floor, how
/// they are doing, and what happened: separated by tabs.
private func line(_ tick: Int, _ fight: Fight) -> String {
    let match = fight.match
    func column(_ x: Double) -> Int { ArtScale.pixels(x) - ArtScale.pixels(fight.director.camera) }
    var parts = ["\(tick)", "\(match.phase)", "\(match.secondsLeft ?? 0)"]
    for fighter in match.fighters {
        parts += ["\(column(fighter.x))", "\(ArtScale.pixels(fighter.y))", "\(max(0, fighter.health / fighter.maxHealth))",
                  "\(fighter.surge)", "\(min(100, fighter.charge))"]
    }
    let ghosts = match.echoes.map { "\($0.owner):\(column($0.pose.x)):\(ArtScale.pixels($0.pose.y))" }
    parts += [ghosts.joined(separator: " "), match.events.map { "\($0)" }.joined(separator: ";")]
    return parts.joined(separator: "\t") + "\n"
}

/// Prints when things happen in the fight `filmAFight` would show, to find a good stretch.
@Test(.enabled(if: settings["AFTERBLOW_SCOUT"] != nil))
func scoutAFight() {
    let who: [FighterID] = chosen("WHO", [.juno, .bram])
    for seed in 1...(settings["AFTERBLOW_SCOUT"].flatMap(UInt64.init) ?? 6) {
        var fight = Fight(who[0], who[1], seed: seed, weather: .clear)
        var line = "seed \(seed):", tick = 0
        while fight.match.phase != .matchOver, tick < 12000 {
            fight.step()
            tick += 1
            for event in fight.match.events {
                switch event {
                case .surge(let side, let name): line += " \(tick) surge \(side) \(name)"
                case .echo(let side): line += " \(tick) echo \(side)"
                case .knockedOut(let side): line += " \(tick) KO \(side)"
                default: break
                }
            }
        }
        print(line)
    }
}

/// Looks through many fights for short stretches worth filming in portrait: everybody stays
/// close together and a lot lands. `AFTERBLOW_HIGHLIGHTS` is the number of fights for each pair,
/// `WHO` limits it to the pairs with these fighters.
@Test(.enabled(if: settings["AFTERBLOW_HIGHLIGHTS"] != nil))
func scoutHighlights() {
    struct Beat { var apart = 0.0, damage = [0.0, 0.0], ghost = [0.0, 0.0], event = "" }
    let all = FighterID.allCases, wanted: [FighterID] = chosen("WHO", all)
    for (index, first) in all.enumerated() {
        for second in all[(index + 1)...] where wanted.contains(first) && wanted.contains(second) {
            for seed in 1...UInt64(settings["AFTERBLOW_HIGHLIGHTS"]!)! {
                var fight = Fight(first, second, seed: seed, weather: .clear), beats: [Beat] = []
                while fight.match.phase != .matchOver, beats.count < 12000 {
                    fight.step()
                    var beat = Beat(apart: abs(fight.match.fighters[0].x - fight.match.fighters[1].x))
                    for event in fight.match.events {
                        switch event {
                        case .hit(let victim, _, _, let damage, _, let fromEcho, _):
                            if fromEcho { beat.ghost[1 - victim] += damage } else { beat.damage[1 - victim] += damage }
                        case .echo(let side): beat.event = "echo \(side)"
                        case .surge(let side, _): beat.event = "surge \(side)"
                        case .knockedOut(let side): beat.event = "KO \(side)"
                        default: break
                        }
                    }
                    beats.append(beat)
                }
                for (tick, beat) in beats.enumerated() where beat.event.hasPrefix("echo") && tick > 200 && tick + 200 < beats.count {
                    let side = beat.event.hasSuffix("0") ? 0 : 1, during = beats[tick..<(tick + 190)], around = beats[(tick - 150)..<(tick + 190)]
                    let ghost = during.reduce(0) { $0 + $1.ghost[side] }, own = during.reduce(0) { $0 + $1.damage[side] }
                    let back = around.reduce(0) { $0 + $1.damage[1 - side] + $1.ghost[1 - side] }, before = beats[(tick - 150)..<tick].reduce(0) { $0 + $1.damage[side] }
                    let apart = around.reduce(0) { max($0, $1.apart) }, ends = around.first { $0.event.hasPrefix("KO") }?.event ?? "-"
                    guard ghost > 0, apart < 185 else { continue }
                    let score = Int(ghost * 1.4 + own + before * 0.7 - back * 0.4 + (ends == "KO \(1 - side)" ? 120 : 0))
                    print("\(score)\t\(first.rawValue),\(second.rawValue)\tseed \(seed)\ttick \(tick)\tside \(side)\tghost \(Int(ghost))\town \(Int(own))\tbefore \(Int(before))\tback \(Int(back))\tapart \(Int(apart))\t\(ends)")
                }
            }
        }
    }
}

/// Words in the game's own lettering. `AFTERBLOW_LETTERS` is a file with one picture to a line:
/// `name|size|colour|shadow|outline|words`, where `/` starts a new line and `-` means none.
@Test(.enabled(if: folder != nil && settings["AFTERBLOW_LETTERS"] != nil))
func writeLetters() throws {
    let text = try String(contentsOf: URL(fileURLWithPath: settings["AFTERBLOW_LETTERS"]!), encoding: .utf8)
    func tint(_ word: Substring) -> Tint? { UInt32(word, radix: 16).map { Tint($0) } }
    for line in text.split(separator: "\n") {
        let parts = line.split(separator: "|", maxSplits: 5)
        let words = parts[5].split(separator: "/").map(String.init)
        try save(PixelFont.fine(words, size: Int(parts[1])!, color: tint(parts[2])!, shadow: tint(parts[3]), outline: tint(parts[4]),
                                alignment: .center), String(parts[0]))
    }
}
