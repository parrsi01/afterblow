import Testing
import AfterblowEngine
@testable import AfterblowArt

/// Every drawing of every fighter has something in it and none of it runs off the canvas.
@Test(arguments: FighterID.allCases)
func noSpriteIsEmptyOrClipped(_ id: FighterID) {
    for key in PoseKey.all {
        let image = FighterArt.sprite(id, key)
        let box = image.bounds
        #expect(box != nil, "\(id.rawValue) \(key)")
        guard let box else { continue }
        #expect(box.x > 0 && box.y > 0 && box.x + box.width < image.width && box.y + box.height < image.height,
                "\(id.rawValue) \(key.action) \(key.frame) touches the edge: \(box)")
    }
}

@Test func drawingIsRepeatable() {
    #expect(FighterArt.sprite(.juno, PoseKey(.idle)) == FighterArt.sprite(.juno, PoseKey(.idle)))
    #expect(FighterArt.sprite(.juno, PoseKey(.idle)) != FighterArt.sprite(.bram, PoseKey(.idle)))
    #expect(FighterArt.portrait(.wen) != FighterArt.portrait(.wen, expression: .hurt))
}

@Test func everyMoveOfEveryFighterHasADrawingForEveryTick() {
    let slots: [MoveSlot] = [.light1, .light2, .light3, .heavy, .crouchLight, .sweep, .airLight, .airHeavy, .toss,
                             .special, .downSpecial, .superMove]
    for id in FighterID.allCases {
        let spec = id.spec
        for slot in slots {
            let move = spec.move(for: slot)
            for time in 0..<move.total {
                let key = PoseKey.of(spec: spec, stance: .attacking, time: time, slot: slot, crouched: false,
                                     walking: 0, rising: false)
                #expect(key.frame >= 0 && key.frame < PoseKey.count(key.action), "\(id.rawValue) \(slot) at \(time)")
            }
        }
    }
}

@Test func theFontWrapsAtSpacesAndNeverLosesWords() {
    let text = "The great clock stopped three seconds before midnight, and nobody in Tollhaven has slept since."
    let lines = PixelFont.wrap(text, width: 120)
    #expect(lines.count > 2)
    #expect(lines.allSatisfy { PixelFont.width(of: $0) <= 120 })
    #expect(lines.joined(separator: " ") == text)
}

@Test func theFontHasEveryPrintableCharacterTheGameUses() {
    let sample = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 .,!?:;'\"-—+/()%&#*<>=…·×★◀▶’“”–"
    for character in sample { #expect(PixelFont.supports(character), "\(character)") }
}
