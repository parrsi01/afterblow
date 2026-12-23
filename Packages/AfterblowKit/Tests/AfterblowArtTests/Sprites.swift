import Testing
import AfterblowEngine
@testable import AfterblowArt

/// Every drawing the game may ask for is in the file, and stands on the floor.
@Test(arguments: FighterID.allCases)
func everyFighterHasEveryDrawing(_ id: FighterID) throws {
    let sheet = try FighterSheet(id)
    for key in PoseKey.all(for: id.spec) {
        let (image, left, top) = sheet.image(key)
        // Only somebody in the middle of vanishing may be nowhere to be seen.
        let vanishing = key.action.slot.map { id.spec.move(for: $0).kind == .warp } ?? false && key.frame == 3
        #expect(image.bounds != nil || vanishing, "\(id.rawValue) \(key.action) \(key.frame) is empty")
        #expect(top + image.height <= 9, "\(id.rawValue) \(key.action) \(key.frame) hangs through the floor")
        #expect(left > -FighterArt.anchorX && left + image.width < FighterArt.width - FighterArt.anchorX, "\(id.rawValue) \(key.action) \(key.frame) is cut off")
    }
    for key in [PoseKey(.idle, 2), PoseKey(.walk, 2), PoseKey(.crouch, 2), PoseKey(.victory, 7), PoseKey(.down, 2)] {
        let (image, _, top) = sheet.image(key)
        #expect(top + image.height >= -4, "\(id.rawValue) floats in \(key.action)")
    }
}

@Test(arguments: FighterID.allCases)
func portraitsShowEveryMood(_ id: FighterID) {
    let calm = FighterArt.portrait(id)
    for mood in FaceExpression.allCases {
        let face = FighterArt.portrait(id, expression: mood)
        #expect(face.width == FighterArt.portraitSize && face.bounds != nil)
        #expect(mood == .neutral || face != calm, "\(id.rawValue) \(mood)")
    }
    #expect(Set(ColorSet.allCases.map { FighterArt.portrait(id, colors: $0).pixels }).count == ColorSet.allCases.count)
}

/// A new set is something to see on everybody, and only the clothes change where it says so.
@Test(arguments: FighterID.allCases)
func everyColourSetShowsOnEveryFighter(_ id: FighterID) throws {
    let sheet = try FighterSheet(id), own = sheet.image(PoseKey(.idle)).image
    let solid = own.pixels.filter { $0 >> 24 == 255 }.count
    func changed(_ set: ColorSet) -> Int {
        let other = sheet.image(PoseKey(.idle), colors: set).image
        #expect(own.bounds?.width == other.bounds?.width && own.bounds?.height == other.bounds?.height)
        return zip(own.pixels, other.pixels).filter { pair in
            let a = Tint(packed: pair.0), b = Tint(packed: pair.1)
            return abs(Int(a.r) - Int(b.r)) + abs(Int(a.g) - Int(b.g)) + abs(Int(a.b) - Int(b.b)) > 40
        }.count
    }
    for set in ColorSet.allCases where set != .first {
        #expect(changed(set) * 100 > solid * 24, "\(id.rawValue) looks the same in \(set.rawValue)")
    }
    // Skin, hair, metal and wood keep their colours in these.
    for set in [ColorSet.second, .candy] {
        #expect(changed(set) * 100 < solid * 92, "\(id.rawValue) loses their face in \(set.rawValue)")
    }
}

@Test func echoesOfEveryStyleStandOut() throws {
    let drawn = try FighterSheet(.bram).image(PoseKey(.heavy, 5)).image
    var seen: Set<[UInt32]> = []
    for style in EchoStyle.allCases {
        let ghost = EffectArt.ghost(of: drawn, style: style)
        seen.insert(ghost.pixels)
        // The line round the edges is brighter than what it surrounds.
        var edge = (sum: 0, count: 0), body = (sum: 0, count: 0)
        for y in 0..<ghost.height {
            for x in 0..<ghost.width where ghost.isOpaque(x, y) {
                let tint = ghost[x, y], light = Int(tint.r) + Int(tint.g) + Int(tint.b)
                let isEdge = !ghost.isOpaque(x - 1, y) || !ghost.isOpaque(x + 1, y) || !ghost.isOpaque(x, y - 1) || !ghost.isOpaque(x, y + 1)
                if isEdge { edge = (edge.sum + light, edge.count + 1) } else { body = (body.sum + light, body.count + 1) }
            }
        }
        #expect(edge.count > 0 && body.count > 0 && edge.sum / edge.count > body.sum / body.count + 40, "\(style.rawValue)")
        #expect(EffectArt.ghost(of: drawn, style: style, phase: 1) != ghost, "\(style.rawValue) does not move")
    }
    #expect(seen.count == EchoStyle.allCases.count)
    #expect(!EchoStyle.wearable.contains(.rose))
}

/// The page for the graphics chip holds the same pixels as the single drawings.
@Test func aPageHoldsEveryDrawing() throws {
    let sheet = try FighterSheet(.dex)
    let (page, cels) = sheet.page(colors: .first)
    #expect(page.width <= 2048 && page.height <= 4096)
    for key in [PoseKey(.idle, 3), PoseKey(.heavy, 6), PoseKey(.launched, 4), PoseKey(.superMove, 5)] {
        let cel = try #require(cels[key]), single = sheet.image(key).image
        #expect(cel.width == single.width && cel.height == single.height)
        let bytes = single.premultipliedBytes
        for row in stride(from: 0, to: cel.height, by: 7) {
            let from = ((cel.y + row) * page.width + cel.x) * 4
            #expect(page.bytes[from..<(from + cel.width * 4)].elementsEqual(bytes[(row * cel.width * 4)..<((row + 1) * cel.width * 4)]))
        }
    }
}

// MARK: Animation

/// On the menus two fighters take turns: nobody strikes while the other one does.
@Test func fightersOnTheMenusTakeTurns() {
    for (first, second) in [(FighterID.juno, .bram), (.warden, .pim), (.mika, .mika)] as [(FighterID, FighterID)] {
        let turns = Routine.turns(first, second)
        #expect(turns.first.length == turns.second.length)
        var struck = [false, false]
        for tick in 0..<(turns.first.length * 2) {
            let busy = [
                turns.first.pose(at: tick + turns.first.length).action != .idle,
                turns.second.pose(at: tick + turns.first.length - turns.delay).action != .idle,
            ]
            #expect(!(busy[0] && busy[1]), "\(first.rawValue) and \(second.rawValue) strike together at \(tick)")
            for side in 0..<2 where busy[side] { struck[side] = true }
        }
        #expect(struck == [true, true])
    }
}

private let slots = MoveSlot.allCases

@Test func everyMoveOfEveryFighterHasADrawingForEveryTick() {
    for id in FighterID.allCases {
        let spec = id.spec
        for slot in slots {
            let total = spec.move(for: slot).total
            for time in 0..<max(total, 30) {
                for (landed, riposte) in [(false, false), (true, false), (true, true)] {
                    let key = PoseKey.attack(spec, slot, time: time, landed: landed, riposte: riposte)
                    #expect(key.frame >= 0 && key.frame < PoseKey.count(key.action, for: spec), "\(id.rawValue) \(slot) at \(time)")
                }
            }
        }
    }
}

/// The fist is out on the very tick that hurts, and not before the body has wound up.
@Test(arguments: FighterID.allCases)
func blowsLandOnTheirStrongestDrawing(_ id: FighterID) {
    for slot in [MoveSlot.light1, .light2, .light3, .heavy, .crouchLight, .sweep, .airLight, .airHeavy] {
        let move = id.spec.move(for: slot), parts = PoseKey.parts(slot, move.kind)
        let struck = PoseKey.attack(id.spec, slot, time: move.startup, landed: false, riposte: false)
        #expect(struck.frame == parts.wind + parts.strike - 1, "\(slot)")
        #expect(PoseKey.attack(id.spec, slot, time: 0, landed: false, riposte: false).frame == 0)
        #expect(PoseKey.attack(id.spec, slot, time: move.total - 1, landed: false, riposte: false).frame == parts.total - 1)
    }
}

@Test func drawingsOfABlowNeverGoBackwards() {
    for id in FighterID.allCases {
        for slot in [MoveSlot.light1, .light2, .light3, .heavy, .crouchLight, .sweep, .airLight, .airHeavy] {
            let frames = (0..<id.spec.move(for: slot).total).map { PoseKey.attack(id.spec, slot, time: $0, landed: false, riposte: false).frame }
            #expect(zip(frames, frames.dropFirst()).allSatisfy { $0 <= $1 }, "\(id.rawValue) \(slot)")
        }
    }
}

@Test func aThrowCarriesItsVictimOverhead() {
    for id in FighterID.allCases {
        for slot in slots where id.spec.move(for: slot).kind == .grab {
            var highest = 0.0
            for step in 0...20 {
                let held = PoseKey.holding(id.spec, slot, progress: Double(step) / 20)
                #expect(held.thrower.frame < PoseKey.count(held.thrower.action, for: id.spec))
                #expect(held.victim.frame < PoseKey.count(held.victim.action, for: id.spec))
                highest = max(highest, held.up)
            }
            #expect(highest > 40)
        }
    }
}

// MARK: Stages, effects and files

@Test(arguments: StageID.allCases)
func stagesFillTheScreen(_ id: StageID) {
    let scene = StageArt.scene(id)
    #expect(!scene.plan.actors.isEmpty)
    // With the camera at either end of its travel nothing may be left unpainted.
    for camera in [-84.0, 0, 84] {
        let still = scene.still(camera: camera, tick: 500, cheering: true)
        let left = StageArt.width / 2 - 426, blank = Tint(0x0E0A1C)
        var gaps = 0
        for y in stride(from: 130, to: StageArt.bottomRow, by: 3) {
            for x in stride(from: left, to: left + 852, by: 5) where still[x, y] == blank { gaps += 1 }
        }
        #expect(gaps == 0, "\(id.rawValue) at \(camera)")
    }
}

@Test func everyVisualAndPowerUpHasAPicture() {
    for visual in Visual.allCases where !EffectArt.withoutPicture.contains(visual) {
        #expect(EffectArt.hasPicture(visual.rawValue), "\(visual)")
    }
    for kind in PickupKind.allCases { #expect(EffectArt.hasPicture("pickup." + kind.rawValue), "\(kind)") }
    for spark in EffectArt.Spark.allCases { #expect(EffectArt.spark(spark, frame: 1).bounds != nil, "\(spark)") }
}

@Test func damagedFilesAreNoticed() {
    #expect(throws: ArtFile.Problem.self) { try ArtFile([]) }
    #expect(throws: ArtFile.Problem.self) { try ArtFile([UInt8]("AFB1".utf8) + [255, 0, 0, 0, 1, 2, 3, 4]) }
    #expect(throws: ArtFile.Problem.missing("nobody")) { try ArtFile(named: "nobody") }
}

@Test func theFontWrapsAtSpacesAndNeverLosesWords() {
    let text = "The great clock stopped three seconds before midnight, and nobody in Tollhaven has slept since."
    let lines = PixelFont.wrap(text, width: 120)
    #expect(lines.count > 2)
    #expect(lines.allSatisfy { PixelFont.width(of: $0) <= 120 })
    #expect(lines.joined(separator: " ") == text)
}

@Test func fineLetteringComesInEverySizeItPromises() {
    let plain = PixelFont.render("Echo", color: Tint(0xFFFFFF))
    for size in PixelFont.sizes {
        let fine = PixelFont.fine("Echo", size: size, color: Tint(0xFFFFFF))
        #expect(fine.width == plain.width * size && fine.height == plain.height * size)
    }
    #expect(PixelFont.size(near: 5) == 4 && PixelFont.size(near: 15) == 16 && PixelFont.size(near: 0) == 2)
}

@Test func theFontHasEveryPrintableCharacterTheGameUses() {
    let sample = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 .,!?:;'\"-—+/()%&#*<>=…·×★◀▶’“”–"
    for character in sample { #expect(PixelFont.supports(character), "\(character)") }
    // Prices the way different App Stores write them. Anything else is set in the system's type.
    for price in ["$4.99", "4,99 €", "CHF\u{00A0}5.00", "£4.99", "¥800", "₩6,600", "24,99\u{00A0}zł", "129,00\u{202F}Kč", "59,00 kr"] {
        #expect(price.allSatisfy(PixelFont.supports), "\(price)")
    }
    #expect(!PixelFont.supports("₹") && PixelFont.supports(PixelFont.lock))
}
