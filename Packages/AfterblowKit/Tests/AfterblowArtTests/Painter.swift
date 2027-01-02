import AfterblowEngine
@testable import AfterblowArt

/// Paints the frames the app would show, bars included, so that fights can be looked at
/// without a phone. Keep the order of things in step with `FightScene`.
struct Painter {
    let width: Int, height: Int
    let floor: Int
    private let scene: StageArt.Scene
    private var sheets: [FighterID: FighterSheet] = [:]
    private var kept: [Prop.Picture: (image: PixelImage, left: Int, top: Int)] = [:]
    private var faces: [PixelImage] = []

    init(stage: StageID, width: Int = 852, height: Int = 393) {
        scene = StageArt.scene(stage)
        self.width = width
        self.height = height
        floor = min(Int((Double(height) * 0.17).rounded()), StageArt.bottomRow - StageArt.floorRow)
    }

    var weather: StageArt.Weather { scene.plan.weather }
    var sun: Double { scene.sun }

    private mutating func sheet(_ id: FighterID) -> FighterSheet {
        if let found = sheets[id] { return found }
        let sheet = FighterArt.sheet(id)
        sheets[id] = sheet
        return sheet
    }

    private mutating func picture(_ picture: Prop.Picture) -> (image: PixelImage, left: Int, top: Int) {
        if let found = kept[picture] { return found }
        var made: (image: PixelImage, left: Int, top: Int)
        switch picture {
        case .sprite(let id, let key, let colors), .flash(let id, let key, let colors), .trace(let id, let key, let colors),
             .ghost(let id, let key, let colors, _, _):
            made = sheet(id).image(key, colors: colors)
            let drawn = made.image
            made.image = EffectArt.image(for: picture) { _, _, _ in drawn }
        case .cast(let id, let key, let mirrored):
            made = EffectArt.cast(sheet(id).image(key, colors: .first), mirrored: mirrored)
        default:
            let image = EffectArt.image(for: picture) { _, _, _ in PixelImage(width: 1, height: 1) }
            let isBeam = if case .beam = picture { true } else { false }
            made = (image, isBeam ? 0 : -image.width / 2, Prop.isCut(picture) ? -image.height : -image.height / 2)
        }
        kept[picture] = made
        return made
    }

    mutating func paint(_ director: Director, _ match: Match, bars: Bool = true) -> PixelImage {
        let floor = self.floor - Int(director.lift.rounded()), top = StageArt.floorRow - (height - floor), left = (StageArt.width - width) / 2
        let shake = director.shake
        func stage(_ part: StageArt.Scene.Part) -> PixelImage {
            scene.still(camera: director.camera, tick: director.stageTick, cheering: director.isCheering, part: part)
                .cropped(x: left - shake.x, y: top + shake.y, width: width, height: height)
        }
        var frame = stage(.behind)
        frame.fill(x: 0, y: 0, width: width, height: height, Tint(0x0A0319).opacity(director.dusk * 0.72))

        let middle = width / 2 - ArtScale.pixels(director.camera) + shake.x, ground = height - floor - shake.y
        if let rays = director.rays {
            let fighter = match.fighters[rays.side]
            let image = EffectArt.rays(Tint(FighterArt.accent(fighter.spec.id, colors: director.looks[rays.side].colors)), frame: rays.frame).scaled(by: 2)
            draw(image, on: &frame, x: middle + ArtScale.pixels(fighter.x) - image.width / 2,
                 y: ground - ArtScale.pixels(fighter.y + 48) - image.height / 2, alpha: 0.8)
        }

        let props = director.props(match, marker: nil).sorted { $0.z < $1.z }
        for prop in props where !prop.onScreen { place(prop, on: &frame, middle: middle, ground: ground) }
        frame.draw(stage(.front), x: 0, y: 0)
        if director.zoom > 1 {
            let spot = (x: Double(width) / 2 + director.focus.x - director.camera * ArtScale.density,
                        y: Double(height - floor) - director.focus.y)
            let whole = frame
            frame = PixelImage(width: width, height: height)
            for y in 0..<height {
                let from = Int((spot.y + (Double(y) - spot.y) / director.zoom).rounded())
                for x in 0..<width { frame[x, y] = whole[Int((spot.x + (Double(x) - spot.x) / director.zoom).rounded()), from] }
            }
        }
        for prop in props where prop.onScreen { place(prop, on: &frame, middle: 0, ground: height) }
        if director.glare.alpha > 0 {
            frame.fill(x: 0, y: 0, width: width, height: height, director.glare.tint.opacity(director.glare.alpha))
        }
        if bars, !director.isCurtainUp { drawBars(&frame, match, director.looks) }
        return frame
    }

    private mutating func place(_ prop: Prop, on frame: inout PixelImage, middle: Int, ground: Int) {
        let drawn = picture(prop.picture)
        var light: Tint?
        if case .sprite = prop.picture { light = Tint(scene.plan.tint) }
        draw(drawn.image, on: &frame,
             x: middle + prop.x + (prop.mirrored ? -drawn.left - drawn.image.width : drawn.left), y: ground - prop.y + drawn.top,
             mirrored: prop.mirrored, alpha: prop.alpha, light: light, amount: scene.plan.tintAmount)
    }

    private func draw(
        _ image: PixelImage, on frame: inout PixelImage, x: Int, y: Int, mirrored: Bool = false, alpha: Double = 1,
        light: Tint? = nil, amount: Double = 0
    ) {
        if alpha == 1, light == nil { return frame.draw(image, x: x, y: y, mirrored: mirrored) }
        // The stage's light, as the graphics chip mixes it in.
        let tint = light ?? Tint(0xFFFFFF), a = UInt32(alpha * 256)
        func share(_ part: UInt8) -> UInt32 { UInt32(256 * (1 - amount) + amount * Double(part)) }
        func shaded(_ part: UInt32, _ by: UInt32) -> UInt8 { UInt8(min(255, (part & 255) * by / 256)) }
        let r = share(tint.r), g = share(tint.g), b = share(tint.b)
        for row in max(0, -y)..<max(max(0, -y), min(image.height, height - y)) {
            for column in max(0, -x)..<max(max(0, -x), min(image.width, width - x)) {
                let value = image.pixels[row * image.width + (mirrored ? image.width - 1 - column : column)]
                guard value >> 24 > 0 else { continue }
                frame.blend(x + column, y + row, Tint(
                    shaded(value, r), shaded(value >> 8, g), shaded(value >> 16, b), shaded(value >> 24, a)))
            }
        }
    }

    // MARK: Bars

    private mutating func drawBars(_ frame: inout PixelImage, _ match: Match, _ looks: [Look]) {
        let edge = Tint(0x6C619C), night = Tint(0x160E2C)
        for (side, fighter) in match.fighters.enumerated() {
            let id = fighter.spec.id, look = looks[side]
            if faces.count <= side { faces.append(FighterArt.portrait(id, colors: look.colors).shrunk(to: 60)) }
            func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ tint: Tint) {
                let from = side == 0 ? x : width - x - w
                frame.fill(x: from, y: y, width: w, height: h, tint)
            }
            box(46, 10, 68, 68, Tint(FighterArt.accent(id, colors: look.colors)))
            box(49, 13, 62, 62, night)
            frame.draw(faces[side], x: side == 0 ? 50 : width - 110, y: 14, mirrored: side == 1)
            let long = 252, share = max(0, fighter.health / fighter.maxHealth)
            box(118, 13, long + 6, 22, edge)
            box(121, 16, long, 16, night)
            box(121, 16, Int(Double(long) * share), 16, share < 0.25 ? Tint(0xFF5A76) : share < 0.5 ? Tint(0xF2C14E) : Tint(0x7CE38B))
            box(118, 39, 146, 14, edge)
            box(121, 42, 140, 8, night)
            box(121, 42, Int(1.4 * fighter.surge), 8, Tint(0xFF5A76))
            box(270, 39, 86, 14, edge)
            box(273, 42, 80, 8, night)
            box(273, 42, Int(0.8 * min(100, fighter.charge)), 8, look.echo.tint)
            let name = PixelFont.fine(fighter.spec.short, color: Tint(0xF4F1FF), shadow: Tint(0x0A0814))
            frame.draw(name, x: side == 0 ? 120 : width - 120 - name.width, y: 56)
        }
        let clock = PixelFont.fine("\(match.secondsLeft ?? 0)", size: 4, color: Tint(0xF4F1FF), shadow: Tint(0x0A0814), outline: Tint(0x0E0B1C))
        frame.draw(clock, x: (width - clock.width) / 2, y: 8)
    }
}
