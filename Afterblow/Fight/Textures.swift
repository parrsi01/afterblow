import AfterblowArt
import AfterblowData
import AfterblowEngine
import Foundation
import SpriteKit

/// Every picture one fight needs, made the first time it is asked for and then kept.
///
/// The two fighters and the stage come off large pages, one texture each, so that the
/// graphics chip hardly has to change pictures while it draws.
@MainActor
final class Textures {
    /// A picture ready to show: which point of it goes to its place, and its size in pixels.
    struct Cel {
        let texture: SKTexture
        let anchor: CGPoint
        let size: CGSize
    }

    /// Pieces of the bars and buttons. Lengths are pixels; two of them make one unit of the
    /// layout in `FightHUD` and `TouchControls`.
    enum Piece: Hashable {
        case portrait(FighterID, ColorSet, size: Int, fierce: Bool)
        case text(String, size: Int, color: Tint, outline: Bool)
        case disc(radius: Int, fill: Tint, edge: Tint, level: Int)
        case pad(radius: Int, held: Buttons, light: Tint)
        case icon(ControlArt.Icon, color: Tint, dot: Int)
        case fill(Tint, height: Int)
        case frame(width: Int, height: Int, edge: Tint)
        case glow(radius: Int, color: Tint)
        case rays(Tint, frame: Int)
    }

    /// One fighter in one colour set.
    private struct Cast {
        let sheet: FighterSheet
        let page: SKTexture
        let cels: [PoseKey: Cel]
    }

    private struct Role: Hashable {
        let id: FighterID
        let colors: ColorSet
    }

    /// A stage with a texture for each of its pictures.
    struct Stage {
        let scene: StageArt.Scene
        let pages: [SKTexture]
        /// By the picture's number in the stage's file.
        let cels: [Int: Cel]
    }

    private var cast: [Role: Cast] = [:]
    private var props: [Prop.Picture: Cel] = [:]
    /// The echoes and long shadows among them, oldest first.
    private var ghosts: [Prop.Picture] = []
    private var pieces: [Piece: SKTexture] = [:]
    private var set: Stage?

    // MARK: Looking things up

    subscript(piece: Piece) -> SKTexture {
        if let found = pieces[piece] { return found }
        let texture = Self.draw(piece).texture
        pieces[piece] = texture
        return texture
    }

    subscript(picture: Prop.Picture) -> Cel {
        if case .sprite(let id, let key, let colors) = picture, let cel = role(id, colors).cels[key] { return cel }
        if let found = props[picture] { return found }
        let cel = make(picture)
        props[picture] = cel
        switch picture {
        case .ghost, .cast:
            // An echo that shimmers has several pictures for every drawing, and there is a shadow for
            // each. In a long training session that would add up, so only the latest ones are kept.
            ghosts.append(picture)
            if ghosts.count > 320 {
                for old in ghosts.prefix(80) { props[old] = nil }
                ghosts.removeFirst(80)
            }
        default: break
        }
        return cel
    }

    private func role(_ id: FighterID, _ colors: ColorSet) -> Cast {
        let role = Role(id: id, colors: colors)
        if let found = cast[role] { return found }
        let sheet = FighterArt.sheet(id)
        let made = Self.cast(sheet, sheet.page(colors: colors))
        cast[role] = made
        return made
    }

    private func make(_ picture: Prop.Picture) -> Cel {
        switch picture {
        case .sprite(let id, let key, let colors), .flash(let id, let key, let colors), .trace(let id, let key, let colors),
             .ghost(let id, let key, let colors, _, _):
            // Measured from the feet, like the drawing it is made from.
            let drawn = role(id, colors).sheet.image(key, colors: colors)
            let image = EffectArt.image(for: picture) { _, _, _ in drawn.image }
            return Cel(texture: image.texture, anchor: Self.anchor(drawn.left, drawn.top, image.width, image.height),
                       size: CGSize(width: image.width, height: image.height))
        case .cast(let id, let key, let mirrored):
            let sheet = cast.first { $0.key.id == id }?.value.sheet ?? FighterArt.sheet(id)
            let shade = EffectArt.cast(sheet.image(key, colors: .first), mirrored: mirrored)
            return Cel(texture: shade.image.texture, anchor: Self.anchor(shade.left, shade.top, shade.image.width, shade.image.height),
                       size: CGSize(width: shade.image.width, height: shade.image.height))
        default:
            let image = EffectArt.image(for: picture) { _, _, _ in PixelImage(width: 1, height: 1) }
            let isBeam = if case .beam = picture { true } else { false }
            return Cel(texture: image.texture, anchor: CGPoint(x: isBeam ? 0 : 0.5, y: Prop.isCut(picture) ? 0 : 0.5),
                       size: CGSize(width: image.width, height: image.height))
        }
    }

    /// Where the measuring point lies, as a share of the picture. SpriteKit counts upwards.
    private static func anchor(_ left: Int, _ top: Int, _ width: Int, _ height: Int) -> CGPoint {
        CGPoint(x: -CGFloat(left) / CGFloat(width), y: CGFloat(height + top) / CGFloat(height))
    }

    private static func cut(_ page: SKTexture, _ width: Int, _ height: Int, x: Int, y: Int, w: Int, h: Int) -> SKTexture {
        let texture = SKTexture(
            rect: CGRect(x: CGFloat(x) / CGFloat(width), y: 1 - CGFloat(y + h) / CGFloat(height),
                         width: CGFloat(w) / CGFloat(width), height: CGFloat(h) / CGFloat(height)), in: page)
        texture.filteringMode = .nearest
        return texture
    }

    private static func cast(_ sheet: FighterSheet, _ made: (page: ArtFile.Page, cels: [PoseKey: FighterSheet.Cel])) -> Cast {
        let page = made.page.texture
        return Cast(sheet: sheet, page: page, cels: made.cels.mapValues { cel in
            Cel(texture: cut(page, made.page.width, made.page.height, x: cel.x, y: cel.y, w: cel.width, h: cel.height),
                anchor: anchor(cel.left, cel.top, cel.width, cel.height), size: CGSize(width: cel.width, height: cel.height))
        })
    }

    // MARK: Stages

    /// The stage of a fight, unpacked ahead by `prepare`.
    func stage(_ id: StageID) -> Stage {
        if let set, set.scene.id == id { return set }
        let scene = StageArt.scene(id)
        let made = Self.stage(scene, Self.pages(of: scene))
        set = made
        return made
    }

    private struct StagePage: Sendable {
        let pictures: [Int]
        let page: ArtFile.Page
    }

    /// A page for each layer, and one for all the pictures of each moving thing.
    private nonisolated static func pages(of scene: StageArt.Scene) -> [StagePage] {
        var groups = scene.plan.layers.map { [$0.picture] }
        groups += scene.plan.actors.map { Array(Set($0.frames + $0.cheers)).sorted() }
        return groups.map { pictures in
            let sizes = pictures.map { scene.file.pictures[$0] }
            let area = sizes.reduce(0) { $0 + ($1.width + 1) * ($1.height + 1) }
            let widest = (sizes.map(\.width).max() ?? 1) + 2
            let width = pictures.count == 1 ? widest : min(2048, max(widest, Int((Double(area) * 1.2).squareRoot())))
            return StagePage(pictures: pictures, page: scene.file.page(pictures, width: width))
        }
    }

    private static func stage(_ scene: StageArt.Scene, _ pages: [StagePage]) -> Stage {
        var cels: [Int: Cel] = [:], textures: [SKTexture] = []
        for entry in pages {
            let page = entry.page.texture
            textures.append(page)
            for (slot, index) in entry.pictures.enumerated() {
                let picture = scene.file.pictures[index], place = entry.page.places[slot]
                cels[index] = Cel(
                    texture: cut(page, entry.page.width, entry.page.height, x: place.x, y: place.y, w: picture.width, h: picture.height),
                    anchor: CGPoint(x: 0, y: 1), size: CGSize(width: picture.width, height: picture.height))
            }
        }
        return Stage(scene: scene, pages: textures, cels: cels)
    }

    /// A stage without a fight, for the menus.
    static func loadStage(_ id: StageID) async -> Stage {
        let (scene, pages) = await Task.detached(priority: .utility) { () -> (StageArt.Scene, [StagePage]) in
            let scene = StageArt.scene(id)
            return (scene, Self.pages(of: scene))
        }.value
        let made = stage(scene, pages)
        await load(made.pages)
        return made
    }

    // MARK: Getting ready

    /// Unpacks the stage and the two fighters before the fight starts, away from the main
    /// thread, and lets go of whoever is no longer on screen.
    func prepare(_ plan: FightPlan) async {
        let roles = [Role(id: plan.setup.first, colors: plan.looks[0].colors), Role(id: plan.setup.second, colors: plan.looks[1].colors)]
        cast = cast.filter { roles.contains($0.key) }
        props = props.filter { picture, _ in
            switch picture {
            case .sprite(let id, _, let colors), .flash(let id, _, let colors), .trace(let id, _, let colors),
                 .ghost(let id, _, let colors, _, _), .cut(let id, let colors): roles.contains(Role(id: id, colors: colors))
            case .flourish(let id, _, _), .cast(let id, _, _): roles.contains { $0.id == id }
            case .band, .shout: false
            default: true
            }
        }
        ghosts.removeAll { props[$0] == nil }
        if set?.scene.id != plan.stage { set = nil }

        let place = plan.stage, needsStage = set == nil
        let stageWork = Task.detached(priority: .userInitiated) { () -> (StageArt.Scene, [StagePage])? in
            guard needsStage else { return nil }
            let scene = StageArt.scene(place)
            return (scene, Self.pages(of: scene))
        }
        let castWork = roles.filter { cast[$0] == nil }.map { role in
            (role, Task.detached(priority: .userInitiated) {
                let sheet = FighterArt.sheet(role.id)
                return (sheet, sheet.page(colors: role.colors))
            })
        }
        for (role, work) in castWork {
            let (sheet, made) = await work.value
            cast[role] = Self.cast(sheet, made)
        }
        if let (scene, pages) = await stageWork.value { set = Self.stage(scene, pages) }
        // Over to the graphics chip now, and not in the first second of the fight.
        await Self.load((set?.pages ?? []) + cast.values.map(\.page))
        await drawAhead(plan)
    }

    /// Sparks and the two fighters' own bursts take a moment to draw. While the names are on
    /// screen nobody notices.
    private func drawAhead(_ plan: FightPlan) async {
        for kind in EffectArt.Spark.allCases {
            for frame in 0..<kind.frames { _ = self[.spark(kind, frame: frame, dress: .first)] }
            await Task.yield()
        }
        for (id, look) in zip([plan.setup.first, plan.setup.second], plan.looks) {
            if look.colors != .first, look.colors != .second {
                for kind in [EffectArt.Spark.hit, .heavy] {
                    for frame in 0..<kind.frames { _ = self[.spark(kind, frame: frame, dress: look.colors)] }
                    await Task.yield()
                }
            }
            for frame in 0..<EffectArt.flourishFrames {
                _ = self[.flourish(id, big: false, frame: frame)]
                _ = self[.flourish(id, big: true, frame: frame)]
                await Task.yield()
            }
            // Only their picture has to be unpacked. It waits in the drawer until a surge lands.
            if plan.setup.cutscenes == .full {
                let picture = await Task.detached(priority: .userInitiated) { FighterArt.cutIn(id, colors: look.colors) }.value
                props[.cut(id, look.colors)] = Cel(
                    texture: picture.texture, anchor: CGPoint(x: 0.5, y: 0), size: CGSize(width: picture.width, height: picture.height))
            }
        }
        for id in [plan.setup.first, plan.setup.second] {
            for slot in [MoveSlot.special, .downSpecial, .superMove] {
                let move = id.spec.move(for: slot)
                guard move.kind == .burst else { continue }
                for frame in 0..<EffectArt.burstFrames {
                    _ = self[.burst(move.visual, radius: ArtScale.pixels(move.reach), frame: frame, echo: nil)]
                    await Task.yield()
                }
            }
        }
    }

    private static func load(_ pages: [SKTexture]) async {
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            SKTexture.preload(pages) { done.resume() }
        }
    }

    // MARK: Bars and buttons

    private static func draw(_ piece: Piece) -> PixelImage {
        switch piece {
        case .portrait(let id, let colors, let size, let fierce):
            return Pictures.face(id, fierce ? .fierce : .neutral, colors: colors).shrunk(to: size)
        case .text(let string, let size, let color, let outline):
            return PixelFont.fine(string, size: size, color: color, shadow: Theme.shadow, outline: outline ? Theme.night : nil)
        case .disc(let radius, let fill, let edge, let level):
            return ControlArt.disc(radius: radius, fill: fill, edge: edge, level: level)
        case .pad(let radius, let held, let light):
            return ControlArt.pad(radius: radius, held: held, light: light)
        case .icon(let icon, let color, let dot):
            return ControlArt.icon(icon, color: color, dot: dot)
        case .fill(let tint, let height):
            var image = PixelImage(width: 4, height: height)
            for y in 0..<height {
                let place = Double(y) / Double(max(1, height - 1))
                let color = place < 0.18 ? tint.mixed(with: Tint(0xFFFFFF), 0.62)
                    : place < 0.52 ? tint.mixed(with: Tint(0xFFFFFF), 0.20 * (0.52 - place) / 0.34) : tint.mixed(with: Tint(0x1A0A30), 0.42 * (place - 0.52) / 0.48)
                for x in 0..<4 { image[x, y] = color }
            }
            return image
        case .frame(let width, let height, let edge):
            return frame(width: width, height: height, edge: edge)
        case .glow(let radius, let color):
            return glow(radius: radius, color: color)
        case .rays(let tint, let frame):
            return EffectArt.rays(tint, frame: frame)
        }
    }

    /// A dark box with a rounded, bevelled rim.
    private static func frame(width: Int, height: Int, edge: Tint) -> PixelImage {
        var image = PixelImage(width: width, height: height)
        for y in 0..<height {
            for x in 0..<width {
                let near = min(x, width - 1 - x), high = min(y, height - 1 - y)
                if near + high < 2 { continue }
                let rim = min(near, high)
                if rim == 0 || near + high == 2 { image[x, y] = Tint(0x0A0618) } else if rim < 3 || near + high < 6 {
                    image[x, y] = y < height / 2 ? edge.mixed(with: Tint(0xFFFFFF), 0.35) : edge.mixed(with: Tint(0x140A28), 0.35)
                } else { image[x, y] = Tint(0x160E2C, alpha: 235) }
            }
        }
        return image
    }

    private static func glow(radius: Int, color: Tint) -> PixelImage {
        let size = radius * 2 + 1
        var image = PixelImage(width: size, height: size)
        for y in 0..<size {
            for x in 0..<size {
                let dx = Double(x - radius), dy = Double(y - radius)
                let near = 1 - (dx * dx + dy * dy).squareRoot() / Double(max(1, radius))
                guard near > 0 else { continue }
                image[x, y] = Tint(color.r, color.g, color.b, UInt8(near * near * 92))
            }
        }
        return image
    }
}
