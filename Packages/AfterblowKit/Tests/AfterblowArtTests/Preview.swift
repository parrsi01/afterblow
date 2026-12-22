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
