import Foundation
import Testing
import AfterblowEngine
@testable import AfterblowArt

// Pictures to look at. Each runs only when `AFTERBLOW_PREVIEW=<folder>` is set and writes raw
// pixels there, which `Tools/topng.py` turns into PNG files.

let settings = ProcessInfo.processInfo.environment
let folder = settings["AFTERBLOW_PREVIEW"].map { URL(fileURLWithPath: $0, isDirectory: true) }

func save(_ image: PixelImage, _ name: String) throws {
    let folder = try #require(folder)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var data = Data("\(image.width) \(image.height)\n".utf8)
    data.append(contentsOf: image.premultipliedBytes)
    try data.write(to: folder.appendingPathComponent(name + ".rgba"))
}

/// `WHO=juno,bram` picks fighters, `WHERE=mill,fair` stages.
func chosen<Value: RawRepresentable & CaseIterable>(_ name: String, _ fallback: [Value]) -> [Value] where Value.RawValue == String {
    settings[name].map { $0.split(separator: ",").compactMap { Value(rawValue: String($0)) } } ?? fallback
}

/// `LOOKS=ink:ember,second:rose` dresses both sides.
func looks(_ first: FighterID, _ second: FighterID) -> [Look] {
    let own = settings["LOOKS"]?.split(separator: ",").map { word in
        let parts = word.split(separator: ":").map(String.init)
        return Look(colors: ColorSet(rawValue: parts[0]) ?? .first, echo: parts.count > 1 ? EchoStyle(rawValue: parts[1]) ?? .tide : .tide)
    }
    if let own, own.count == 2 { return own }
    return [Look(), .rival(of: Look(), isTwin: first == second)]
}

@Test(.enabled(if: folder != nil))
func previewLineup() throws {
    let sets: [ColorSet] = chosen("COLORS", Array(ColorSet.allCases))
    var lineup = PixelImage(width: 20 * 124, height: sets.count * 200, fill: Tint(0x3A3550))
    var faces = PixelImage(width: 20 * 100, height: sets.count * 100, fill: Tint(0x2B2740))
    for (column, id) in FighterID.allCases.enumerated() {
        let sheet = FighterArt.sheet(id)
        for (row, set) in sets.enumerated() {
            let drawn = sheet.image(PoseKey(.idle), colors: set)
            lineup.draw(drawn.image, x: column * 124 + 60 + drawn.left, y: row * 200 + 190 + drawn.top)
            faces.draw(FighterArt.portrait(id, colors: set).shrunk(to: 96), x: column * 100 + 2, y: row * 100 + 2)
        }
    }
    try save(lineup, "lineup")
    try save(faces, "portraits")
}

/// Echoes of every style, in a few of their pictures.
@Test(.enabled(if: folder != nil))
func previewEchoes() throws {
    let who: [FighterID] = chosen("WHO", [.juno, .ash]), sheets = who.map(FighterArt.sheet)
    var sheet = PixelImage(width: 8 * 190, height: EchoStyle.allCases.count * 190, fill: Tint(0x5A6A8A))
    for (row, style) in EchoStyle.allCases.enumerated() {
        for column in 0..<8 {
            let key = [PoseKey(.idle), PoseKey(.jab, 3), PoseKey(.heavy, 5), PoseKey(.special, 3)][column % 4]
            let drawn = sheets[column / 4 % sheets.count].image(key)
            sheet.draw(EffectArt.ghost(of: drawn.image, style: style, phase: column % 4), x: column * 190 + 90 + drawn.left, y: row * 190 + 182 + drawn.top)
        }
    }
    try save(sheet, "echoes")
}

@Test(.enabled(if: folder != nil))
func previewStages() throws {
    let stages: [StageID] = chosen("WHERE", Array(StageID.allCases))
    var sheet = PixelImage(width: 852 * 2 + 4, height: (stages.count + 1) / 2 * 397, fill: Tint(0x000000))
    for (index, id) in stages.enumerated() {
        var painter = Painter(stage: id)
        var match = Match(setup: MatchSetup(first: .juno, second: .bram, seed: 3))
        var director = Director(looks: looks(.juno, .bram), weather: painter.weather, sun: painter.sun)
        for _ in 0..<160 {
            match.step([[], []])
            director.advance(match, view: (852, 393))
        }
        sheet.draw(painter.paint(director, match), x: index % 2 * 856, y: index / 2 * 397)
    }
    try save(sheet, "stages")
}

@Test(.enabled(if: folder != nil))
func previewEffects() throws {
    var sheet = PixelImage(width: 1400, height: 4600, fill: Tint(0x3A3550))
    var x = 4, y = 4, row = 0
    func place(_ image: PixelImage) {
        if x + image.width > sheet.width - 4 { x = 4; y += row + 6; row = 0 }
        sheet.draw(image, x: x, y: y)
        x += image.width + 6
        row = max(row, image.height)
    }
    for visual in Visual.allCases where !EffectArt.withoutPicture.contains(visual) {
        for frame in [0, 3] { place(EffectArt.projectile(visual, frame: frame)) }
    }
    for kind in PickupKind.allCases { place(EffectArt.pickup(kind)) }
    for spark in EffectArt.Spark.allCases {
        for frame in stride(from: 0, to: spark.frames, by: 2) { place(EffectArt.spark(spark, frame: frame)) }
    }
    for set in ColorSet.allCases where set != .second {
        for frame in [1, 4] { place(EffectArt.spark(.heavy, frame: frame, dress: set)) }
    }
    for id in FighterID.allCases { place(EffectArt.flourish(id, big: false, frame: 3)) }
    for frame in [0, 3, 6] { place(EffectArt.dizzy(frame: frame)) }
    for visual in [Visual.goldBeam, .cyanBeam, .lightBeam, .water] { place(EffectArt.beam(visual, length: 270, frame: 0)) }
    for visual in [Visual.flame, .net, .soundRing, .blast, .goldBeam] {
        for frame in [2, 5] { place(EffectArt.burst(visual, radius: 90, frame: frame)) }
    }
    try save(sheet, "effects")
}

@Test(.enabled(if: folder != nil))
func previewFont() throws {
    var sheet = PixelImage(width: 1000, height: 620, fill: Tint(0x3A3550))
    let lines = ["ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz", "0123456789 .,!?:;'\"-—+/()%…★◀▶",
                 "The quick brown fox jumps over the lazy dog."]
    var y = 4
    for size in [2, 3, 4] {
        let image = PixelFont.fine(lines, size: size, color: Tint(0xF4F1FF), shadow: Tint(0x141019))
        sheet.draw(image, x: 4, y: y)
        y += image.height + 6
    }
    for size in [6, 8, 9] {
        let image = PixelFont.fine("FIGHT! 27", size: size, color: Tint(0xFFC83A), outline: Tint(0x2A1C30))
        sheet.draw(image, x: 4, y: y)
        y += image.height + 4
    }
    try save(sheet, "font")
}

/// What a surge does once it has got through, one row for each fighter. `TIMES=2,20,62` picks moments.
@Test(.enabled(if: folder != nil))
func previewCutscenes() throws {
    let who: [FighterID] = chosen("WHO", Array(FighterID.allCases)), stages = StageID.allCases
    let times = settings["TIMES"]?.split(separator: ",").compactMap { Int($0) } ?? [2, 9, 30, 53, 62, 74, 86, 98, 108, 120, 126, 134, 146]
    let length = settings["SHORT"] == nil ? Cinema.Length.full : .short
    for (row, id) in who.enumerated() {
        var painter = Painter(stage: stages[row % stages.count])
        let rival = FighterID.allCases[(row * 7 + 3) % 20]
        guard let (first, before) = surge(of: id, on: rival, length: length, weather: painter.weather, sun: painter.sun) else { continue }
        var match = first, director = before
        var sheet = PixelImage(width: 856 * min(times.count, 5), height: 397 * ((times.count + 4) / 5))
        var shown = 0
        while let scene = match.cinema {
            if times.contains(scene.time) {
                sheet.draw(painter.paint(director, match), x: shown % 5 * 856, y: shown / 5 * 397)
                shown += 1
            }
            match.step([[], []])
            director.advance(match, view: (852, 393))
        }
        try save(sheet, "cut-\(id.rawValue)")
    }
}

/// A fight at the moment a surge gets through.
func surge(
    of id: FighterID, on rival: FighterID, length: Cinema.Length = .full, weather: StageArt.Weather = .clear, sun: Double = 1
) -> (Match, Director)? {
    for gap in [14.0, 60, 100] {
        var setup = MatchSetup(first: id, second: rival, powerUps: false, seed: 5)
        setup.cutscenes = length
        setup.firstStart.surge = 100
        var match = Match(setup: setup)
        var director = Director(looks: looks(id, rival), weather: weather, sun: sun)
        func step(_ buttons: Buttons) {
            match.step([buttons, []])
            director.advance(match, view: (852, 393))
        }
        while match.phase == .intro { step([]) }
        // Up to that distance.
        while match.fighters[1].x - match.fighters[0].x - (id.spec.width + rival.spec.width) / 2 > gap { step(.right) }
        step([])
        step(.surge)
        for _ in 0..<200 where match.cinema == nil { step([]) }
        if match.cinema != nil { return (match, director) }
    }
    return nil
}

/// How long it takes to get things ready. On a phone the unpacking is several times faster.
@Test(.enabled(if: folder != nil))
func timeTheWardrobe() throws {
    let clock = ContinuousClock()
    let file = try ArtFile(named: "ash")
    let dye = clock.measure { for _ in 0..<20 { _ = file.dyed(for: .ash) } }
    let load = try clock.measure { for _ in 0..<3 { _ = try ArtFile(named: "ash") } }
    let sheet = FighterArt.sheet(.ash), drawn = sheet.image(PoseKey(.heavy, 5)).image
    let page = clock.measure { for _ in 0..<3 { _ = sheet.page(colors: .ink) } }
    print("unpack \(load / 3), dye \(dye / 20), page \(page / 3)")
    for style in EchoStyle.allCases {
        let ghost = clock.measure { for phase in 0..<20 { _ = EffectArt.ghost(of: drawn, style: style, phase: phase) } }
        print("\(style) \(ghost / 20) for \(drawn.width)x\(drawn.height)")
    }
}

/// The liveliest moment of a few fights between two computers.
@Test(.enabled(if: folder != nil))
func previewFights() throws {
    let who: [FighterID] = chosen("WHO", [.juno, .bram, .sable, .vesper, .wen, .bolt, .lumen, .rook])
    let stages: [StageID] = chosen("WHERE", Array(StageID.allCases))
    let bouts = who.count / 2
    var sheet = PixelImage(width: 852 * 2 + 4, height: (bouts + 1) / 2 * 397, fill: Tint(0x000000))
    for number in 0..<bouts {
        var painter = Painter(stage: stages[number % stages.count])
        var fight = Fight(who[number * 2], who[number * 2 + 1], seed: UInt64(number * 3 + 3), weather: painter.weather, sun: painter.sun)
        var best = (score: 0, director: fight.director, match: fight.match)
        for _ in 0..<5400 where fight.match.phase != .matchOver {
            fight.step()
            let match = fight.match
            let score = liveliness(fight)
            if match.phase == .fighting, score > best.score { best = (score, fight.director, match) }
        }
        sheet.draw(painter.paint(best.director, best.match), x: number % 2 * 856, y: number / 2 * 397)
    }
    try save(sheet, "fights")
}

private func liveliness(_ fight: Fight) -> Int {
    let apart: Double = abs(fight.match.fighters[0].x - fight.match.fighters[1].x)
    var score = apart > 50 && apart < 190 ? 25 : 0
    for prop in fight.director.props(fight.match) {
        switch prop.picture {
        case .ghost: score += 25
        case .projectile, .beam, .burst: score += 14
        case .spark(let kind, let frame, _): score += kind == .heavy && frame < 4 ? 25 : 5
        case .trace: score += 6
        case .flash: score -= 60
        default: break
        }
    }
    return score
}
