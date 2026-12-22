import Foundation
import Testing
import AfterblowEngine
@testable import AfterblowArt

/// Writes sheets of sprites to look at. Run with `AFTERBLOW_PREVIEW=<folder>`.
@Test(.enabled(if: ProcessInfo.processInfo.environment["AFTERBLOW_PREVIEW"] != nil))
func previewSheets() throws {
    let env = ProcessInfo.processInfo.environment
    let folder = URL(fileURLWithPath: env["AFTERBLOW_PREVIEW"]!, isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    func save(_ image: PixelImage, _ name: String) throws {
        var data = Data("\(image.width) \(image.height)\n".utf8)
        data.append(contentsOf: image.premultipliedBytes)
        try data.write(to: folder.appendingPathComponent(name + ".rgba"))
    }

    // Everyone standing.
    var lineup = PixelImage(width: 10 * 76, height: 2 * 118, fill: Tint(0x3A3550))
    for (index, id) in FighterID.allCases.enumerated() {
        let sprite = FighterArt.sprite(id, PoseKey(.idle))
        let x = (index % 10) * 76 + 36 - FighterArt.anchorX
        let y = (index / 10) * 118 + 112 - FighterArt.anchorY
        lineup.draw(sprite, x: x, y: y)
    }
    try save(lineup, "lineup")

    var faces = PixelImage(width: 10 * 66, height: 2 * 66, fill: Tint(0x2B2740))
    for (index, id) in FighterID.allCases.enumerated() {
        faces.draw(FighterArt.portrait(id), x: (index % 10) * 66 + 1, y: (index / 10) * 66 + 1)
    }
    try save(faces, "portraits")

    var seconds = PixelImage(width: 10 * 76, height: 2 * 118, fill: Tint(0x3A3550))
    for (index, id) in FighterID.allCases.enumerated() {
        let sprite = FighterArt.sprite(id, PoseKey(.idle), variant: 1)
        seconds.draw(sprite, x: (index % 10) * 76 + 36 - FighterArt.anchorX,
                     y: (index / 10) * 118 + 112 - FighterArt.anchorY)
    }
    try save(seconds, "seconds")


    let who = (env["WHO"] ?? "juno").split(separator: ",").compactMap { FighterID(rawValue: String($0)) }
    for id in who {
        let keys = PoseKey.all
        let columns = 10
        var sheet = PixelImage(width: columns * 112, height: ((keys.count + columns - 1) / columns) * 124, fill: Tint(0x3A3550))
        for (index, key) in keys.enumerated() {
            let sprite = FighterArt.sprite(id, key)
            sheet.draw(sprite, x: (index % columns) * 112 + 48 - FighterArt.anchorX,
                       y: (index / columns) * 124 + 118 - FighterArt.anchorY)
        }
        try save(sheet, "sheet-\(id.rawValue)")
    }
}

@Test(.enabled(if: ProcessInfo.processInfo.environment["AFTERBLOW_PREVIEW"] != nil))
func previewEffects() throws {
    let env = ProcessInfo.processInfo.environment
    let folder = URL(fileURLWithPath: env["AFTERBLOW_PREVIEW"]!, isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var sheet = PixelImage(width: 620, height: 1000, fill: Tint(0x3A3550))
    var x = 4, y = 4, row = 0
    func place(_ image: PixelImage) {
        if x + image.width > sheet.width - 4 { x = 4; y += row + 6; row = 0 }
        sheet.draw(image, x: x, y: y)
        x += image.width + 6
        row = max(row, image.height)
    }
    let sizes: [Visual: (Int, Int)] = [.gas: (28, 44), .wire: (28, 16), .thorns: (28, 16), .vines: (24, 64), .wave: (24, 82),
                                       .blast: (24, 56), .spark: (24, 20), .water: (26, 30), .flame: (20, 20)]
    for visual in Visual.allCases where visual != .none {
        let size = sizes[visual] ?? (20, 20)
        for frame in [0, 1] { place(EffectArt.projectile(visual, frame: frame, width: size.0, height: size.1)) }
    }
    for kind in PickupKind.allCases { place(EffectArt.pickup(kind)) }
    for spark in EffectArt.Spark.allCases {
        for frame in 0..<spark.frames { place(EffectArt.spark(spark, frame: frame)) }
    }
    for visual in [Visual.goldBeam, .cyanBeam, .lightBeam, .water] {
        place(EffectArt.beam(visual, length: 150, frame: 0))
    }
    for visual in [Visual.flame, .net, .soundRing, .blast, .goldBeam] {
        for frame in [1, 3] { place(EffectArt.burst(visual, radius: 50, frame: frame)) }
    }
    let sprite = FighterArt.sprite(.juno, PoseKey(.cross, 1))
    place(EffectArt.ghost(of: sprite, tint: Tint(0x62E6FF)))
    place(EffectArt.ghost(of: sprite, tint: Tint(0xFF6FAE)))
    var data = Data("\(sheet.width) \(sheet.height)\n".utf8)
    data.append(contentsOf: sheet.premultipliedBytes)
    try data.write(to: folder.appendingPathComponent("effects.rgba"))
}

@Test(.enabled(if: ProcessInfo.processInfo.environment["AFTERBLOW_PREVIEW"] != nil))
func previewStages() throws {
    let env = ProcessInfo.processInfo.environment
    let folder = URL(fileURLWithPath: env["AFTERBLOW_PREVIEW"]!, isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    // What a phone would see in the middle of the arena, with two fighters standing.
    let view = (width: 480, height: 222)
    var sheet = PixelImage(width: view.width * 2 + 4, height: view.height * 3 + 8, fill: Tint(0x000000))
    for (index, id) in StageID.allCases.enumerated() {
        let scene = StageArt.scene(id)
        var frame = PixelImage(width: view.width, height: view.height)
        let left = (StageArt.width - view.width) / 2, top = StageArt.floorRow + 34 - view.height
        for layer in scene.layers { frame.draw(layer.image, x: -left, y: -top) }
        let floor = StageArt.floorRow - top
        let a = FighterArt.sprite(.juno, PoseKey(.idle)), b = FighterArt.sprite(.bram, PoseKey(.idle))
        frame.draw(a, x: 170 - FighterArt.anchorX, y: floor - FighterArt.anchorY)
        frame.draw(b, x: 310 - (b.width - FighterArt.anchorX), y: floor - FighterArt.anchorY, mirrored: true)
        sheet.draw(frame, x: (index % 2) * (view.width + 4), y: (index / 2) * (view.height + 4))
    }
    var data = Data("\(sheet.width) \(sheet.height)\n".utf8)
    data.append(contentsOf: sheet.premultipliedBytes)
    try data.write(to: folder.appendingPathComponent("stages.rgba"))
}

@Test(.enabled(if: ProcessInfo.processInfo.environment["AFTERBLOW_PREVIEW"] != nil))
func previewFont() throws {
    let env = ProcessInfo.processInfo.environment
    let folder = URL(fileURLWithPath: env["AFTERBLOW_PREVIEW"]!, isDirectory: true)
    var sheet = PixelImage(width: 300, height: 100, fill: Tint(0x3A3550))
    let lines = ["ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz", "0123456789 .,!?:;'\"-—+/()%…★◀▶",
                 "The quick brown fox jumps over the lazy dog.", "Juno: \"Three seconds. That's all?\""]
    sheet.draw(PixelFont.render(lines, color: Tint(0xF4F1FF), shadow: Tint(0x141019)), x: 4, y: 4)
    sheet.draw(PixelFont.render("ROUND 1 · FIGHT!", color: Tint(0xFFE58A), outline: Tint(0x2A1C30)), x: 4, y: 70)
    var data = Data("\(sheet.width) \(sheet.height)\n".utf8)
    data.append(contentsOf: sheet.premultipliedBytes)
    try data.write(to: folder.appendingPathComponent("font.rgba"))
}

/// Four moments of real fights as the screen arranges them, without the buttons and bars.
/// Keep the order and the offsets in step with `FightScene.render` in the app.
@Test(.enabled(if: ProcessInfo.processInfo.environment["AFTERBLOW_PREVIEW"] != nil))
func previewFight() throws {
    let env = ProcessInfo.processInfo.environment
    let folder = URL(fileURLWithPath: env["AFTERBLOW_PREVIEW"]!, isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

    // A 6.1 inch iPhone held sideways, in game pixels.
    let width = 511, height = 236, floor = 40
    let bouts: [(FighterID, FighterID, StageID, UInt64)] = [
        (.juno, .bram, .market, 3), (.sable, .vesper, .rooftop, 11),
        (.wen, .bolt, .harbor, 5), (.lumen, .rook, .station, 8),
    ]
    var sheet = PixelImage(width: width * 2 + 4, height: height * 2 + 4, fill: Tint(0x000000))
    for (number, (first, second, stageID, seed)) in bouts.enumerated() {
        let stage = StageArt.scene(stageID)
        var match = Match(setup: MatchSetup(first: first, second: second, seed: seed))
        var pilots = [Pilot(skill: .hard, seed: seed), Pilot(skill: .hard, seed: seed &+ 99)]
        var best: (score: Int, frame: PixelImage)?
        var flash = [0, 0]
        var sparks: [(kind: EffectArt.Spark, x: Double, y: Double, age: Int)] = []

        for _ in 0..<5400 where match.phase != .matchOver {
            let inputs = [pilots[0].input(side: 0, match: match), pilots[1].input(side: 1, match: match)]
            match.step(inputs)
            flash = flash.map { max(0, $0 - 1) }
            sparks = sparks.map { ($0.kind, $0.x, $0.y, $0.age + 1) }.filter { $0.age / 3 < $0.kind.frames }
            for event in match.events {
                switch event {
                case .hit(let victim, let x, let y, _, let heavy, _, _):
                    flash[victim] = heavy ? 5 : 3
                    sparks.append((heavy ? .heavy : .hit, x, y, 0))
                case .blocked(_, let x, let y): sparks.append((.block, x, y, 0))
                case .echo(let side):
                    sparks.append((.echo, match.fighters[side].x, match.fighters[side].y + 46, 0))
                default: break
                }
            }
            // Keep the liveliest moment: an echo out, things in the air, a hit landing.
            let apart = abs(match.fighters[0].x - match.fighters[1].x)
            let score = (match.echoes.isEmpty ? 0 : 40) + min(2, match.projectiles.count) * 14
                + min(3, sparks.count) * 6 + (match.pickups.isEmpty ? 0 : 5)
                + (match.fighters.contains { $0.stance == .attacking } ? 8 : 0)
                + (apart > 60 && apart < 190 ? 25 : 0)
            // A white hit flash lasts a blink on screen but looks like a mistake in a still.
            guard match.phase == .fighting, flash.allSatisfy({ $0 <= 2 }), score > (best?.score ?? 0) else { continue }

            var frame = PixelImage(width: width, height: height, fill: Tint(0x0E0A1C))
            let limit = max(0, Double(StageArt.width) / 2 - Double(width) / 2)
            let camera = min(max(((match.fighters[0].x + match.fighters[1].x) / 2).rounded(), -limit), limit)
            func column(_ x: Double) -> Int { Int((Double(width) / 2 + x - camera).rounded()) }
            func row(_ y: Double) -> Int { height - Int((Double(floor) + y).rounded()) }
            func stand(_ image: PixelImage, x: Double, y: Double, facing: Double) {
                if facing < 0 {
                    frame.draw(image.mirrored(), x: column(x) - (FighterArt.width - FighterArt.anchorX),
                               y: row(y) - FighterArt.anchorY)
                } else {
                    frame.draw(image, x: column(x) - FighterArt.anchorX, y: row(y) - FighterArt.anchorY)
                }
            }
            func centre(_ image: PixelImage, x: Int, y: Int, mirrored: Bool = false) {
                frame.draw(image, x: x - image.width / 2, y: y - image.height / 2, mirrored: mirrored)
            }

            let stageTop = height - (floor - (StageArt.height - StageArt.floorRow)) - StageArt.height
            for (index, layer) in stage.layers.enumerated() {
                let left = Int((Double(width) / 2 - camera * layer.depth).rounded()) - StageArt.width / 2
                frame.draw(layer.image, x: left, y: stageTop)
                for light in stage.lights where light.layer == index {
                    // Added on top, as the screen does.
                    for dy in -light.radius...light.radius {
                        for dx in -light.radius...light.radius {
                            let px = left + light.x + dx, py = stageTop + light.y + dy
                            let near = 1 - Double(dx * dx + dy * dy).squareRoot() / Double(max(1, light.radius))
                            guard near > 0, frame.contains(px, py) else { continue }
                            let step = (near * 5).rounded(.up) / 5
                            let strength = step * step * 120 / 255 * 0.85
                            var under = frame[px, py]
                            under.r = UInt8(min(255, Double(under.r) + Double(light.color.r) * strength))
                            under.g = UInt8(min(255, Double(under.g) + Double(light.color.g) * strength))
                            under.b = UInt8(min(255, Double(under.b) + Double(light.color.b) * strength))
                            frame[px, py] = under
                        }
                    }
                }
            }

            for fighter in match.fighters {
                let shrink = max(0.45, 1 - fighter.y / 160) * fighter.spec.width / 24
                let across = Int(18 * shrink)
                for dy in -3...3 {
                    for dx in -across...across {
                        let ex = Double(dx) / Double(max(1, across)), ey = Double(dy) / 3.5
                        if ex * ex + ey * ey <= 1 {
                            frame.blend(column(fighter.x) + dx, height - (floor - 1) + dy, Tint(0x0A0614, alpha: 110))
                        }
                    }
                }
            }
            let cyan = Tint(0x7FE8FF), pink = Tint(0xFF8AD8)
            for echo in match.echoes {
                let snapshot = echo.pose
                let spec = match.fighters[echo.owner].spec
                let pose = PoseKey.of(
                    spec: spec, stance: snapshot.stance, time: snapshot.time, slot: snapshot.slot,
                    crouched: snapshot.crouched, walking: snapshot.walking, rising: false)
                stand(EffectArt.ghost(of: FighterArt.sprite(spec.id, pose), tint: echo.owner == 0 ? cyan : pink,
                                      phase: match.tick / 4 % 3), x: snapshot.x, y: snapshot.y, facing: snapshot.facing)
            }
            for pickup in match.pickups {
                centre(EffectArt.pickup(pickup.kind), x: column(pickup.x), y: row(pickup.y + 12))
            }
            for (side, fighter) in match.fighters.enumerated() {
                let pose = PoseKey.of(
                    spec: fighter.spec, stance: fighter.stance, time: fighter.time, slot: fighter.slot,
                    crouched: fighter.crouched, walking: fighter.walking, rising: fighter.vy > 0)
                let sprite = FighterArt.sprite(fighter.spec.id, pose)
                stand(flash[side] > 2 ? sprite.silhouette(Tint(0xFFF8E8)) : sprite,
                      x: fighter.x, y: fighter.y, facing: fighter.facing)
            }
            for shot in match.projectiles where !(shot.flight == .drop && shot.age == 0 && shot.y > 150) {
                var image = EffectArt.projectile(
                    shot.visual, frame: shot.age / 5 % EffectArt.projectileFrames, width: Int(shot.width),
                    height: Int(shot.height))
                if shot.fromEcho { image = EffectArt.ghost(of: image, tint: shot.owner == 0 ? cyan : pink) }
                let base: Int? = switch shot.visual {
                case .thorns: -2
                case .vines: -4
                case .gas: -3
                case .wire, .wave, .blast: 0
                default: nil
                }
                if let base {
                    frame.draw(image, x: column(shot.x) - image.width / 2,
                               y: row(shot.y) - base - image.height, mirrored: shot.vx < 0)
                } else {
                    centre(image, x: column(shot.x), y: row(shot.y + shot.height / 2), mirrored: shot.vx < 0)
                }
            }
            func lasting(_ move: Move, time: Int, x: Double, y: Double, facing: Double, width bodyWidth: Double) {
                guard move.kind == .beam || move.kind == .burst, move.isActive(at: time) else { return }
                if move.kind == .beam {
                    let image = EffectArt.beam(move.visual, length: Int(move.reach), frame: time / 3 % 4)
                    let start = column(x + facing * bodyWidth / 2)
                    frame.draw(image, x: facing < 0 ? start - image.width : start,
                               y: row(y + 51) - image.height / 2, mirrored: facing < 0)
                } else {
                    let stageOfBurst = min(EffectArt.burstFrames - 1,
                                           max(0, (time - move.startup) * EffectArt.burstFrames / max(1, move.active)))
                    centre(EffectArt.burst(move.visual, radius: Int(move.reach), frame: stageOfBurst),
                           x: column(x), y: row(y + 46))
                }
            }
            for fighter in match.fighters where fighter.stance == .attacking {
                if let slot = fighter.slot {
                    lasting(fighter.spec.move(for: slot), time: fighter.time, x: fighter.x, y: fighter.y,
                            facing: fighter.facing, width: fighter.spec.width)
                }
            }
            for spark in sparks {
                centre(EffectArt.spark(spark.kind, frame: spark.age / 3), x: column(spark.x), y: row(spark.y))
            }
            best = (score, frame)
        }
        let picture = try #require(best).frame
        sheet.draw(picture, x: (number % 2) * (width + 4), y: (number / 2) * (height + 4))
    }
    var data = Data("\(sheet.width) \(sheet.height)\n".utf8)
    data.append(contentsOf: sheet.premultipliedBytes)
    try data.write(to: folder.appendingPathComponent("fight.rgba"))
}
