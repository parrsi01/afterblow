import Foundation
import Testing
import AfterblowData
import AfterblowEngine
import AfterblowSound
@testable import AfterblowArt

// Films of fights, for the README, the App Store and social media. `Tools/film.py` runs
// these, adds sound and lettering and makes a video of it.

/// Two fighters with their director. Each side is played by the computer, by a list of
/// buttons, or stands still.
struct Fight {
    var match: Match
    var director: Director
    private(set) var pressed: [Buttons] = [[], []]
    private var pilots: [Pilot]
    private var keys: Keys?

    init(
        _ first: FighterID, _ second: FighterID, seed: UInt64, weather: StageArt.Weather, sun: Double = 1, start: MatchSetup.Start? = nil,
        keys: Keys? = nil
    ) {
        var setup = MatchSetup(first: first, second: second, seed: seed)
        if let start { setup.firstStart = start }
        if keys != nil { setup.powerUps = false }
        match = Match(setup: setup)
        director = Director(looks: looks(first, second), weather: weather, sun: sun)
        pilots = [Pilot(skill: .hard, seed: seed), Pilot(skill: .hard, seed: seed &+ 99)]
        self.keys = keys
    }

    mutating func step(view: (width: Int, height: Int) = (852, 393)) {
        pressed = [0, 1].map { side in
            keys?.buttons(side, at: match.tick) ?? pilots[side].input(side: side, match: match)
        }
        match.step(pressed)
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

/// Raw RGB pictures one after the other, for `ffmpeg -f rawvideo`, with a line of text for each.
private struct Reel {
    let view: (width: Int, height: Int)
    private let file: FileHandle
    private var log = ""

    init() throws {
        let size = settings["VIEW"]?.split(separator: "x").compactMap { Int($0) } ?? [852, 394]
        view = (size[0], size[1])
        file = try FileHandle(forWritingTo: URL(fileURLWithPath: settings["AFTERBLOW_FILM"]!))
    }

    func add(_ frame: PixelImage) {
        var bytes = [UInt8](repeating: 0, count: frame.pixels.count * 3)
        for (index, value) in frame.pixels.enumerated() {
            bytes[index * 3] = UInt8(truncatingIfNeeded: value)
            bytes[index * 3 + 1] = UInt8(truncatingIfNeeded: value >> 8)
            bytes[index * 3 + 2] = UInt8(truncatingIfNeeded: value >> 16)
        }
        file.write(Data(bytes))
    }

    mutating func note(_ line: String) { log += line }

    func close() throws {
        try file.close()
        if let path = settings["LOG"] { try log.write(toFile: path, atomically: true, encoding: .utf8) }
    }
}

/// Which film `AFTERBLOW_FILM` gets.
private func films(_ kind: String) -> Bool { settings["AFTERBLOW_FILM"] != nil && settings["OF", default: "fight"] == kind }

/// A stretch of one fight.
///
/// | Setting | Is |
/// |---|---|
/// | `AFTERBLOW_FILM` | the file or pipe for the pictures |
/// | `WHO`, `WHERE`, `SEED`, `LOOKS` | the fight |
/// | `FROM`, `TICKS`, `EVERY` | the stretch, in sixtieths of a second |
/// | `VIEW` | the size of the picture, `852x394` if missing; `BARS=0` leaves out the bars |
/// | `KEYS` | a file of buttons to press, see `Keys` |
/// | `CHARGE`, `SURGE` | how full the first fighter's bars are at the start |
/// | `LOG` | a file for what happened: one line a tick |
@Test(.enabled(if: films("fight")))
func filmAFight() throws {
    let who: [FighterID] = chosen("WHO", [.juno, .bram]), stages: [StageID] = chosen("WHERE", [.mill])
    var reel = try Reel()
    var painter = Painter(stage: stages[0], width: reel.view.width, height: reel.view.height)
    let keys = try settings["KEYS"].map { Keys(try String(contentsOf: URL(fileURLWithPath: $0), encoding: .utf8)) }
    let start = settings["CHARGE"] == nil && settings["SURGE"] == nil ? nil
        : MatchSetup.Start(health: 1, surge: Double(number("SURGE", 0)), charge: Double(number("CHARGE", 0)))
    var fight = Fight(who[0], who[1], seed: UInt64(number("SEED", 3)), weather: painter.weather, sun: painter.sun, start: start,
        keys: keys)
    let from = number("FROM", 0), every = number("EVERY", 1)
    for tick in 0..<(from + number("TICKS", 600)) {
        fight.step(view: reel.view)
        guard tick >= from else { continue }
        reel.note(line(tick - from, fight.match, fight.director, pressed: fight.pressed))
        if (tick - from) % every == 0 { reel.add(painter.paint(fight.director, fight.match, bars: settings["BARS"] != "0")) }
    }
    try reel.close()
}

/// A stage with nobody fighting on it: the camera goes from `PAN=-60` to `TO=60` units.
@Test(.enabled(if: films("stage")))
func filmAStage() throws {
    let stages: [StageID] = chosen("WHERE", [.mill]), reel = try Reel(), ticks = number("TICKS", 180)
    let scene = StageArt.scene(stages[0]), floor = min(Int((Double(reel.view.height) * 0.17).rounded()), StageArt.bottomRow - StageArt.floorRow)
    for tick in stride(from: 0, to: ticks, by: number("EVERY", 1)) {
        let share = Double(tick) / Double(ticks), camera = Double(number("PAN", -40)) * (1 - share) + Double(number("TO", 40)) * share
        func part(_ part: StageArt.Scene.Part) -> PixelImage {
            scene.still(camera: camera, tick: tick, cheering: false, part: part).cropped(
                x: (StageArt.width - reel.view.width) / 2, y: StageArt.floorRow - reel.view.height + floor,
                width: reel.view.width, height: reel.view.height)
        }
        var frame = part(.behind)
        frame.draw(part(.front), x: 0, y: 0)
        reel.add(frame)
    }
    try reel.close()
}

/// Every drawing of one fighter, one after the other, on the plain color `GROUND`.
@Test(.enabled(if: films("drawings")))
func filmTheDrawings() throws {
    let who: [FighterID] = chosen("WHO", [.juno]), sheet = FighterArt.sheet(who[0]), reel = try Reel()
    let ground = Tint(settings["GROUND"].flatMap { UInt32($0, radix: 16) } ?? 0x3A3550)
    for key in PoseKey.all(for: who[0].spec) {
        var frame = PixelImage(width: reel.view.width, height: reel.view.height, fill: ground)
        let drawn = sheet.image(key, colors: looks(who[0], .bram)[0].colors)
        frame.draw(drawn.image, x: reel.view.width / 2 + drawn.left, y: reel.view.height - 78 + drawn.top)
        reel.add(frame)
    }
    try reel.close()
}

/// The end of every bout of one Long Night, played by the computer: `WHO` goes through it,
/// `SEED` decides who comes. `BEFORE` and `AFTER` say how much of each knockout to show.
@Test(.enabled(if: films("night")))
func filmANight() throws {
    let who: [FighterID] = chosen("WHO", [.juno]), before = number("BEFORE", 80), after = number("AFTER", 50)
    var reel = try Reel(), night = LongNight(player: who[0], seed: UInt64(number("SEED", 7)))
    while night.wins < 40 {
        func pilots() -> [Pilot] { [Pilot(skill: .hard, seed: night.seed), Pilot(skill: night.skill, seed: night.seed &+ 500)] }
        var match = Match(setup: night.setup), players = pilots(), ticks = 0
        while match.phase != .matchOver {
            match.step([players[0].input(side: 0, match: match), players[1].input(side: 1, match: match)])
            if match.phase == .fighting { ticks = match.tick }
        }
        var painter = Painter(stage: night.stage, width: reel.view.width, height: reel.view.height)
        var director = Director(looks: [Look(), Look(echo: .rose)], weather: painter.weather, sun: painter.sun), again = Match(setup: night.setup)
        players = pilots()
        while again.tick < ticks + after {
            again.step([players[0].input(side: 0, match: again), players[1].input(side: 1, match: again)])
            director.advance(again, view: reel.view)
            guard again.tick > ticks - before else { continue }
            reel.note(line(night.wins, again, director))
            reel.add(painter.paint(director, again, bars: settings["BARS"] != "0"))
        }
        print("bout \(night.wins + 1): \(night.opponent) at \(night.stage), won \(match.winner == 0), health \(match.fighters[0].health / match.fighters[0].maxHealth)")
        guard match.winner == 0 else { break }
        night.win(healthLeft: match.fighters[0].health / match.fighters[0].maxHealth)
        if night.isChoosing { night.take(night.offer[0]) }
    }
    try reel.close()
}

/// Where everybody is, in pixels right of the middle of the picture and above the floor, what
/// is left of their health and in their bars, what happened and which buttons are down (the raw
/// values of `Buttons`): separated by tabs.
private func line(_ tick: Int, _ match: Match, _ director: Director, pressed: [Buttons] = []) -> String {
    func column(_ x: Double) -> Int { ArtScale.pixels(x) - ArtScale.pixels(director.camera) }
    var parts = ["\(tick)", "\(match.phase)", "\(match.secondsLeft ?? 0)"]
    for fighter in match.fighters {
        parts += ["\(column(fighter.x))", "\(ArtScale.pixels(fighter.y))", "\(max(0, fighter.health))",
                  "\(fighter.surge)", "\(min(100, fighter.charge))"]
    }
    let ghosts = match.echoes.map { "\($0.owner):\(column($0.pose.x)):\(ArtScale.pixels($0.pose.y))" }
    parts += [ghosts.joined(separator: " "), match.events.map { "\($0)" }.joined(separator: ";")]
    parts.append(pressed.map { "\($0.rawValue)" }.joined(separator: " "))
    parts.append(match.events.compactMap { $0.cue(in: match) }.map { "\($0.effect.rawValue) \($0.volume)" }.joined(separator: ";"))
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

/// First rounds that stay open until the end: how long, who wins, what is left, and how often
/// the lead changes. `AFTERBLOW_ROUNDS` is the number of fights to look through.
@Test(.enabled(if: settings["AFTERBLOW_ROUNDS"] != nil))
func scoutRounds() {
    let who: [FighterID] = chosen("WHO", [.wen, .bolt])
    for seed in 1...UInt64(settings["AFTERBLOW_ROUNDS"]!)! {
        var fight = Fight(who[0], who[1], seed: seed, weather: .clear), leader = 0, changes = 0, apart = 0.0
        while fight.match.round == 1, fight.match.phase != .roundOver {
            fight.step()
            let shares = fight.match.fighters.map { $0.health / $0.maxHealth }, now = shares[0] > shares[1] + 0.04 ? 1 : shares[1] > shares[0] + 0.04 ? 2 : leader
            if now != leader, leader != 0 { changes += 1 }
            leader = now
            apart = max(apart, abs(fight.match.fighters[0].x - fight.match.fighters[1].x))
        }
        let left = fight.match.fighters.map { Int(100 * max(0, $0.health) / $0.maxHealth) }
        print("\(changes)\tseed \(seed)\tends \(fight.match.tick)\tleft \(left)\tapart \(Int(apart))")
    }
}

/// Rounds won with next to nothing left. `AFTERBLOW_NARROW` is the number of fights for each
/// pair, `WHO` limits it to pairs of these fighters. Prints for how many seconds the winner
/// held out on the last points of health, how many there were, and the tick of the knockout.
@Test(.enabled(if: settings["AFTERBLOW_NARROW"] != nil))
func scoutNarrowWins() {
    let all = FighterID.allCases, wanted: [FighterID] = chosen("WHO", all)
    for (index, first) in all.enumerated() {
        for second in all[(index + 1)...] where wanted.contains(first) && wanted.contains(second) {
            for seed in 1...UInt64(settings["AFTERBLOW_NARROW"]!)! {
                var fight = Fight(first, second, seed: seed, weather: .clear), hurt = [0, 0], tick = 0
                while fight.match.phase != .matchOver, tick < 12000 {
                    let before = fight.match.fighters.map(\.health)
                    fight.step()
                    tick += 1
                    for side in 0...1 where fight.match.fighters[side].health != before[side] { hurt[side] = tick }
                    for case .knockedOut(let side) in fight.match.events {
                        let left = fight.match.fighters[1 - side].health
                        guard left > 0, left < fight.match.fighters[1 - side].maxHealth * 0.05 else { continue }
                        let seconds = (Double(tick - hurt[1 - side]) / 6).rounded() / 10
                        print("\(seconds) s\t\(first.rawValue),\(second.rawValue)\tseed \(seed)\tKO \(tick)\tleft \(Int(left.rounded(.up))) of side \(1 - side)")
                    }
                }
            }
        }
    }
}

/// Surges that hit from close by. `AFTERBLOW_SURGES` is the number of fights for each pair.
@Test(.enabled(if: settings["AFTERBLOW_SURGES"] != nil))
func scoutSurges() {
    let who: [FighterID] = chosen("WHO", FighterID.allCases)
    for first in who {
        for second in FighterID.allCases where second != first {
            for seed in 1...UInt64(settings["AFTERBLOW_SURGES"]!)! {
                var fight = Fight(first, second, seed: seed, weather: .clear), since = -1, damage = 0.0, apart = 0.0, ends = false, start = 0
                while fight.match.phase != .matchOver, fight.match.tick < 12000 {
                    fight.step()
                    if since >= 0 {
                        since += 1
                        apart = max(apart, abs(fight.match.fighters[0].x - fight.match.fighters[1].x))
                        if since == 130 {
                            if damage > 150, apart < 175 { print("\(Int(damage))\t\(first.rawValue),\(second.rawValue)\tseed \(seed)\ttick \(start)\tapart \(Int(apart))\t\(ends ? "KO" : "-")") }
                            since = -1
                        }
                    }
                    for event in fight.match.events {
                        switch event {
                        case .surge(0, _): (since, damage, apart, ends, start) = (0, 0, 0, false, fight.match.tick)
                        case .hit(1, _, _, let points, _, false, .superMove): damage += points
                        case .knockedOut(1): ends = true
                        default: break
                        }
                    }
                }
            }
        }
    }
}

/// Power-ups that change a round. `AFTERBLOW_POWERUPS` is the number of fights for each pair,
/// `WHAT=millCat` limits it to one kind and `WHO` to pairs of these fighters. Prints who takes it
/// and when, what the two do to each other in the four seconds after that, how many blows of
/// the thing itself land, and whether the round ends with it.
@Test(.enabled(if: settings["AFTERBLOW_POWERUPS"] != nil))
func scoutPowerUps() {
    struct Moment { var tick: Int, side: Int, kind: PickupKind, dealt = [0.0, 0.0], cats = 0, apart = 0.0, ends = "-" }
    let all = FighterID.allCases, wanted: [FighterID] = chosen("WHO", all), what = settings["WHAT"]
    for (index, first) in all.enumerated() {
        for second in all[(index + 1)...] where wanted.contains(first) && wanted.contains(second) {
            for seed in 1...UInt64(settings["AFTERBLOW_POWERUPS"]!)! {
                var fight = Fight(first, second, seed: seed, weather: .clear), open: [Moment] = []
                while fight.match.phase != .matchOver, fight.match.tick < 12000 {
                    let cat = fight.match.projectiles.contains { $0.visual == .cat }
                    fight.step()
                    for index in open.indices {
                        open[index].apart = max(open[index].apart, abs(fight.match.fighters[0].x - fight.match.fighters[1].x))
                    }
                    for event in fight.match.events {
                        switch event {
                        case .hit(let victim, _, _, let damage, _, _, _):
                            for index in open.indices {
                                open[index].dealt[1 - victim] += damage
                                if cat, open[index].kind == .millCat, victim != open[index].side, damage > 40, damage < 62 { open[index].cats += 1 }
                            }
                        case .knockedOut(let side):
                            for index in open.indices { open[index].ends = side == open[index].side ? "loses" : "wins" }
                        case .pickup(let side, let kind) where what == nil || what == "\(kind)":
                            open.append(Moment(tick: fight.match.tick, side: side, kind: kind))
                        default: break
                        }
                    }
                    for moment in open where fight.match.tick == moment.tick + 240 {
                        let score = Int(moment.dealt[moment.side] - moment.dealt[1 - moment.side])
                        print("\(score)\t\(moment.kind)\t\(first.rawValue),\(second.rawValue)\tseed \(seed)\ttick \(moment.tick)\tside \(moment.side)\tcats \(moment.cats)\tapart \(Int(moment.apart))\t\(moment.ends)")
                    }
                    open.removeAll { fight.match.tick >= $0.tick + 240 }
                }
            }
        }
    }
}

/// Looks through many fights for short stretches worth filming in portrait: everybody stays
/// close together and a lot lands. `AFTERBLOW_HIGHLIGHTS` is the number of fights for each pair,
/// `WHO` limits it to pairs of these fighters, `WITH` to pairs with this one.
@Test(.enabled(if: settings["AFTERBLOW_HIGHLIGHTS"] != nil))
func scoutHighlights() {
    struct Beat { var apart = 0.0, damage = [0.0, 0.0], ghost = [0.0, 0.0], event = "" }
    let all = FighterID.allCases, wanted: [FighterID] = chosen("WHO", all), star = settings["WITH"]
    for (index, first) in all.enumerated() {
        for second in all[(index + 1)...] where wanted.contains(first) && wanted.contains(second) {
            if let star, first.rawValue != star, second.rawValue != star { continue }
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
