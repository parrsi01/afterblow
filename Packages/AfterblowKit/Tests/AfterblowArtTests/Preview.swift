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
