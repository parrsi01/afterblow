import AfterblowEngine

/// The places fights happen in: layers that slide at different speeds, a floor seen in
/// depth, and the people and machines on them that move.
public enum StageArt {
    public struct Layer: Sendable {
        public let image: PixelImage
        /// 0 stays put behind everything, 1 moves with the fighters, more is nearer than they are.
        public let depth: Double
        /// The stage row of the picture's top edge. Its middle is always the stage's middle.
        public let top: Int
    }

    /// Something that moves: an onlooker, a bird, a gear.
    public struct Actor: Sendable {
        public let frames: [PixelImage]
        /// Shown instead while the crowd cheers. Empty for things that do not care.
        public let cheers: [PixelImage]
        /// Top left corner in stage coordinates.
        public let x: Int
        public let y: Int
        public let depth: Double
        /// Drawn just above this layer.
        public let after: Int
        /// Ticks each picture lasts.
        public let pace: Int
        public let phase: Int
        /// Pixels per tick sideways, coming back round at the far side.
        public let drift: Double

        /// Which picture to show after `tick` sixtieths of a second.
        public func picture(tick: Int, cheering: Bool) -> (cheering: Bool, index: Int) {
            if cheering, !cheers.isEmpty {
                return (true, (tick + phase) / max(6, pace / 2) % cheers.count)
            }
            return (false, (tick + phase) / max(1, pace) % frames.count)
        }

        /// The left edge after `tick` sixtieths of a second.
        public func left(tick: Int) -> Double {
            guard drift != 0 else { return Double(x) }
            let wide = Double(frames[0].width)
            let span = Double(StageArt.width) + wide
            var position = (Double(x) + wide + drift * Double(tick)).truncatingRemainder(dividingBy: span)
            if position < 0 { position += span }
            return position - wide
        }
    }

    public struct Scene: Sendable {
        public let layers: [Layer]
        public let actors: [Actor]
        /// Flickering lamps and the like, in the layer they belong to.
        public let lights: [Light]
        public let weather: Weather

        /// The whole stage as one picture, for menus, share cards and previews. `camera`
        /// is how far the view has moved from the middle.
        public func still(camera: Double = 0, tick: Int = 0, cheering: Bool = false) -> PixelImage {
            var image = PixelImage(width: StageArt.width, height: StageArt.height, fill: Tint(0x0E0A1C))
            for (index, layer) in layers.enumerated() {
                let left = (Double(StageArt.width - layer.image.width) / 2 - camera * layer.depth).rounded()
                image.draw(layer.image, x: Int(left), y: layer.top)
                for light in lights where light.layer == index {
                    image.glow(x: light.x - Int((camera * layer.depth).rounded()), y: light.y,
                               radius: light.radius, color: light.color)
                }
                for actor in actors where actor.after == index {
                    let shown = actor.picture(tick: tick, cheering: cheering)
                    image.draw((shown.cheering ? actor.cheers : actor.frames)[shown.index],
                               x: Int((actor.left(tick: tick) - camera * actor.depth).rounded()), y: actor.y)
                }
            }
            return image
        }
    }

    public struct Light: Sendable {
        public let x: Int
        public let y: Int
        public let radius: Int
        public let color: Tint
        public let layer: Int
    }

    public enum Weather: Sendable, Equatable {
        case clear, snow, embers, motes, rain
    }

    public static let width = 640
    public static let height = 320
    /// The row of the floor that fighters stand on.
    public static let floorRow = 272
    /// Where the floor's lines would meet, far off.
    static let horizon = 150
    /// The back edge of the floor, and where its front face begins.
    static let floorTop = 236, frontTop = 296

    /// How fast the floor at a stage row moves against the fighters.
    static func depth(row: Int) -> Double { Double(row - horizon) / Double(floorRow - horizon) }

    public static func scene(_ id: StageID) -> Scene {
        switch id {
        case .rooftop: rooftop()
        case .market: market()
        case .harbor: harbor()
        case .bridge: bridge()
        case .station: station()
        case .clockworks: clockworks()
        }
    }

    // MARK: Putting a stage together

    /// Layers 0 to 3 are sky, distance, middle and back wall; the floor's strips follow and
    /// the front face comes last.
    private struct Builder {
        var layers: [Layer] = []
        var actors: [Actor] = []
        var lights: [Light] = []

        /// Actors given this layer stand on top of the floor.
        static let onFloor = 33

        mutating func add(_ image: PixelImage, depth: Double, top: Int = 0) {
            layers.append(Layer(image: image, depth: depth, top: top))
        }

        mutating func light(_ x: Int, _ y: Int, _ radius: Int, _ color: UInt32, strength: UInt8 = 44, layer: Int) {
            lights.append(Light(x: x, y: y, radius: radius, color: Tint(color, alpha: strength), layer: layer))
        }

        mutating func actor(
            _ frames: [PixelImage], cheers: [PixelImage] = [], x: Int, y: Int, depth: Double, after: Int,
            pace: Int = 12, phase: Int = 0, drift: Double = 0
        ) {
            actors.append(Actor(frames: frames, cheers: cheers, x: x, y: y, depth: depth, after: after,
                                pace: pace, phase: phase, drift: drift))
        }

        /// Puffy clouds that drift across the sky.
        mutating func clouds(color: UInt32, seed: UInt64, spots: [(x: Int, y: Int, width: Int)], drift: Double) {
            for (index, spot) in spots.enumerated() {
                let cloud = Scenery.cloud(width: spot.width, color: color, seed: seed &+ UInt64(index))
                actor([cloud], x: spot.x, y: spot.y, depth: 0.06, after: 0,
                      drift: drift * (1 + Double(index % 3) * 0.35))
            }
        }

        /// Onlookers. `feet` is the stage row they stand on.
        mutating func crowd(_ spots: [(x: Int, feet: Int)], seed: UInt64, air: UInt32, toys: Bool = false) {
            for (index, spot) in spots.enumerated() {
                let person = seed &* 31 &+ UInt64(index)
                let poses = (0..<Scenery.spectatorPoses).map { pose in
                    (toys ? Scenery.toy(seed: person, pose: pose) : Scenery.spectator(seed: person, pose: pose))
                        .fogged(Tint(air), 0.22)
                }
                let middle = toys ? 18 : Scenery.spectatorMiddle
                let feet = toys ? 47 : Scenery.spectatorFeet
                let loop = index % 3 == 0 ? [poses[0], poses[1], poses[0], poses[1]] : [poses[0], poses[0], poses[1]]
                actor(loop, cheers: [poses[2], poses[3]], x: spot.x - middle, y: spot.feet - feet,
                      depth: StageArt.depth(row: spot.feet), after: Self.onFloor, pace: 14 + index % 5 * 3,
                      phase: index * 23)
            }
        }

        /// The floor in perspective. `cell` says which tile covers a point of the ground,
        /// with its colour and shade; `x` runs across and `z` away from the viewer.
        mutating func ground(
            _ ramps: [Ramp], air: UInt32, haze: Double, _ cell: (_ x: Double, _ z: Double) -> (id: Int, ramp: Int, tone: Int)
        ) {
            let width = 720, rows = StageArt.frontTop - StageArt.floorTop
            let span = width + 1
            var ids = [Int](repeating: 0, count: span * (rows + 2))
            var looks = [(ramp: Int, tone: Int)](repeating: (0, 3), count: span * (rows + 2))
            for gy in 0..<(rows + 2) {
                let distance = Double(StageArt.floorTop + gy - 1) + 0.5 - Double(StageArt.horizon)
                let spread = Double(StageArt.floorRow - StageArt.horizon) / distance
                let z: Double = 42500 / distance
                for gx in 0..<span {
                    let x = (Double(gx) + 0.5 - Double(width) / 2) * spread
                    let found = cell(x, z)
                    ids[gy * span + gx] = found.id
                    looks[gy * span + gx] = (found.ramp, found.tone)
                }
            }
            var floor = PixelImage(width: width, height: rows)
            let fog = Tint(air)
            for y in 0..<rows {
                let far = max(0, Double(StageArt.floorRow - StageArt.floorTop - y)) / Double(StageArt.floorRow - StageArt.floorTop)
                for x in 0..<width {
                    let index = (y + 1) * span + x
                    let here = ids[index]
                    var tone = looks[index].tone
                    if ids[index + 1] != here || ids[index + span] != here {
                        tone -= 2
                    } else if ids[index - span] != here {
                        tone += 1
                    }
                    if y == 0 { tone = 5 }
                    let color = ramps[looks[index].ramp].tones[max(0, min(6, tone))]
                    floor[x, y] = color.mixed(with: fog, far * haze)
                }
            }
            for y in stride(from: 0, to: rows, by: 2) {
                add(floor.cropped(x: 0, y: y, width: width, height: 2), depth: StageArt.depth(row: StageArt.floorTop + y + 1),
                    top: StageArt.floorTop + y)
            }
        }

        /// The face of the floor nearest the viewer, 720 by 24.
        mutating func front(_ image: PixelImage) {
            add(image, depth: StageArt.depth(row: StageArt.frontTop + 1), top: StageArt.frontTop)
        }

        func scene(_ weather: Weather) -> Scene {
            Scene(layers: layers, actors: actors, lights: lights, weather: weather)
        }
    }

    private static func picture() -> PixelImage { PixelImage(width: width, height: height) }

    private static func blocks(_ color: UInt32, lip: UInt32, block: Int, seed: UInt64) -> PixelImage {
        var dice = Dice(seed: seed)
        var face = PixelImage(width: 720, height: 24)
        face.masonry(x: 0, y: 4, width: 720, height: 20, Ramp(color), block: block, course: 20, dice: &dice)
        face.bevel(x: 0, y: 0, width: 720, height: 5, Ramp(lip))
        return face
    }

    /// A number that looks random but is the same every time.
    private static func scatter(_ a: Int, _ b: Int, _ choices: Int) -> Int {
        let mixed = (a &* 73_856_093) ^ (b &* 19_349_663)
        return ((mixed >> 3) % choices + choices) % choices
    }

    // MARK: Clocktower rooftop

    private static func rooftop() -> Scene {
        var b = Builder()
        var dice = Dice(seed: 11)

        var sky = picture()
        sky.fade(rows: 0..<240, [0x140E40, 0x26206C, 0x47329E, 0x7C48AE, 0xC4649C, 0xFF9C88])
        sky.stars(130, below: 150, dice: &dice)
        sky.draw(Scenery.moon(radius: 24), x: 366, y: 98)
        b.add(sky, depth: 0)
        b.light(391, 123, 62, 0xFFF0C8, strength: 34, layer: 0)
        b.clouds(color: 0x9A80CC, seed: 5, spots: [(40, 118, 92), (250, 148, 70), (420, 160, 110), (560, 104, 60)],
                 drift: 0.05)

        var far = picture()
        for (x, w, h, color) in [(-70, 250, 96, 0x5A48A6), (150, 220, 68, 0x4C3C94), (320, 270, 110, 0x5A48A6), (540, 200, 76, 0x4C3C94)] {
            far.draw(Scenery.hill(width: w, height: h, color: UInt32(color)), x: x, y: 236 - h)
        }
        far.town(base: 240, heights: 22...54, walls: [0x3C2E82, 0x322870, 0x47348E], lit: 0xFFD36B, dice: &dice)
        b.add(far, depth: 0.18)

        var mid = picture()
        let stone = Ramp(0x8674C2), coral = Ramp(0xE0506E), teal = Ramp(0x38A0A8)
        mid.turret(x: 84, base: 240, width: 50, height: 84, wall: stone, roof: teal, dice: &dice)
        mid.turret(x: 452, base: 240, width: 58, height: 66, wall: stone, roof: coral, dice: &dice)
        mid.turret(x: 532, base: 240, width: 36, height: 96, wall: stone, roof: teal, dice: &dice)
        // The great tower, with the clock that stopped.
        mid.masonry(x: 214, y: 120, width: 108, height: 120, stone, block: 18, course: 10, dice: &dice)
        mid.wash(x: 214, y: 120, width: 8, height: 120, stone, from: 2.4, to: 1.2)
        mid.wash(x: 314, y: 120, width: 8, height: 120, stone, from: 5.2, to: 3.6)
        mid.bevel(x: 204, y: 112, width: 128, height: 10, stone, tone: 4)
        mid.pointedRoof(x: 206, y: 112, width: 124, height: 50, coral)
        for (x, y) in [(232, 204), (260, 204), (288, 204)] {
            mid.arch(x: x, y: y, width: 16, height: 30, stone.tones[1])
            mid.arch(x: x + 3, y: y + 4, width: 10, height: 24, x == 260 ? Tint(0xFFD46A) : Tint(0x342A6A))
        }
        mid.clockFace(x: 268, y: 160, radius: 30)
        b.add(mid, depth: 0.42)
        b.light(268, 160, 50, 0xFFE9B0, strength: 30, layer: 2)

        var back = picture()
        let wall = Ramp(0x6A58A8)
        for x in stride(from: 4, to: width, by: 50) { back.bevel(x: x, y: 210, width: 24, height: 14, wall, tone: 3) }
        back.masonry(x: 0, y: 222, width: width, height: 20, wall, block: 28, course: 10, dice: &dice)
        back.bevel(x: 0, y: 220, width: width, height: 4, wall, tone: 4)
        back.bunting(from: (78, 182), to: (566, 190), sag: 20, colors: [0xF2B23A, 0xE8504A, 0x3AB8C0, 0x9CD85A, 0xE86AA8])
        back.draw(Scenery.chimney(height: 68), x: 58, y: 172)
        back.draw(Scenery.chimney(height: 54), x: 548, y: 186)
        back.draw(Scenery.weathervane(), x: 549, y: 146)
        b.add(back, depth: 0.70)
        b.actor((0..<4).map { Scenery.cat(frame: $0, coat: 0x2E2440) }, x: 62, y: 154, depth: 0.70, after: 3,
                pace: 22)

        b.ground([Ramp(0x6C5CB2), Ramp(0x5A4C9C), Ramp(0x7A68C0)], air: 0xB4609C, haze: 0.34) { x, z in
            let row = Int((z / 24).rounded(.down))
            let column = Int(((x + Double(row & 1) * 22) / 44).rounded(.down))
            let pick = scatter(column, row, 6)
            return (id: column &* 1009 &+ row, ramp: pick == 0 ? 1 : (pick == 1 ? 2 : 0), tone: 3)
        }
        b.crowd([(132, 242), (168, 240), (466, 241), (500, 244), (530, 240)], seed: 3, air: 0x6A4CA0)
        b.front(blocks(0x86589E, lip: 0xD8A060, block: 46, seed: 4))
        return b.scene(.motes)
    }

    // MARK: Night market

    private static func market() -> Scene {
        var b = Builder()
        var dice = Dice(seed: 23)

        var sky = picture()
        sky.fade(rows: 0..<240, [0x1A1046, 0x3A1C6C, 0x762874, 0xC4466E, 0xFF8862, 0xFFC27A])
        sky.stars(70, below: 120, dice: &dice)
        b.add(sky, depth: 0)
        b.clouds(color: 0xD06A94, seed: 31, spots: [(70, 104, 80), (300, 132, 104), (500, 96, 72)], drift: 0.045)

        var far = picture()
        far.town(base: 238, heights: 50...104, walls: [0x6A2E6E, 0x55285F, 0x7A3A72], lit: 0xFFD36B, dice: &dice)
        b.add(far.fogged(Tint(0xB8506E), 0.18), depth: 0.18)

        var mid = picture()
        let walls: [UInt32] = [0xE07A58, 0x4EA0B8, 0xDCA84E, 0x9270C8, 0x5CAC78, 0xD86A8A]
        let roofs: [UInt32] = [0xA8344E, 0x35529E, 0x84462F, 0x4A3A8A, 0x2F6E66, 0x8A3A6A]
        var x = 6
        var index = 0
        while x < width - 40 {
            let w = 50 + dice.int(0...18)
            let h = 66 + dice.int(0...30)
            mid.house(x: x, base: 240, width: w, height: h, wall: Ramp(walls[index % walls.count]),
                      roof: Ramp(roofs[(index + 2) % roofs.count]), dice: &dice)
            x += w + 14 + dice.int(0...18)
            index += 1
        }
        b.add(mid.fogged(Tint(0x8A3A70), 0.12), depth: 0.42)

        var back = picture()
        let cloths: [UInt32] = [0xE8444F, 0x2CA49E, 0xF4B23A]
        let signs = ["NOODLES", "SWEETS", "LANTERNS"]
        let goods: [[UInt32]] = [[0xF2A62E, 0x8FC27A], [0xE86AA8, 0x62C6E6], [0xE4572E, 0xF2C14E]]
        for (i, left) in [44, 262, 484].enumerated() {
            back.stall(x: left, width: 112, cloth: Ramp(cloths[i]), sign: signs[i], goods: goods[i])
        }
        // A string of paper lanterns over the whole street, clear of the signs.
        var previous = (0, 116)
        for px in stride(from: 0, through: width, by: 4) {
            let y = 116 + Int(sine(Double(px % 200) / 200 * Double.pi) * 12)
            back.line(previous.0, previous.1, px, y, Tint(0x241230))
            previous = (px, y)
        }
        for px in stride(from: 24, to: width, by: 48) {
            let y = 116 + Int(sine(Double(px % 200) / 200 * Double.pi) * 12)
            let warm = (px / 48) % 2 == 0
            back.draw(Scenery.lantern(color: warm ? 0xFF6038 : 0xFFB02E), x: px - 8, y: y)
            b.light(px, y + 11, 19, warm ? 0xFF8050 : 0xFFC050, strength: 40, layer: 3)
        }
        b.add(back, depth: 0.70)

        b.ground([Ramp(0xD4845C), Ramp(0xA45270), Ramp(0xB86A58)], air: 0xC8586A, haze: 0.30) { x, z in
            let column = Int((x / 40).rounded(.down)), row = Int((z / 34).rounded(.down))
            let odd = (column &+ row) & 1
            return (id: column &* 1009 &+ row, ramp: odd == 0 ? 0 : (scatter(column, row, 4) == 0 ? 2 : 1), tone: 3)
        }
        b.crowd([(182, 242), (212, 240), (236, 244), (398, 241), (426, 244), (452, 240), (30, 243), (616, 242)],
                seed: 9, air: 0x8A3A6A)
        b.front(blocks(0xA44A40, lip: 0xE8B070, block: 36, seed: 8))
        return b.scene(.motes)
    }

    // MARK: Harbor

    private static func harbor() -> Scene {
        var b = Builder()
        var dice = Dice(seed: 37)

        var sky = picture()
        sky.fade(rows: 0..<224, [0x081242, 0x123874, 0x1C689A, 0x36A0B2, 0x8ADCCA])
        sky.stars(90, below: 130, dice: &dice)
        sky.draw(Scenery.moon(radius: 30), x: 416, y: 92)
        b.add(sky, depth: 0)
        b.light(447, 123, 74, 0xE8FFE0, strength: 34, layer: 0)
        b.clouds(color: 0x6AA8CC, seed: 51, spots: [(30, 100, 84), (220, 128, 110), (480, 150, 76)], drift: 0.055)

        var far = picture()
        far.wash(x: 0, y: 204, width: width, height: 52, Ramp(0x1C6488), from: 4.2, to: 1.4)
        for row in stride(from: 207, to: 240, by: 3) {
            let spread = 8 + (row - 204)
            for _ in 0..<6 {
                far.fill(x: 447 + dice.int(-spread...spread), y: row, width: 3 + dice.int(0...9), height: 1,
                         Tint(0xE4FFE8).opacity(0.7))
            }
        }
        far.draw(Scenery.hill(width: 170, height: 34, color: 0x2C4A7A), x: 44, y: 180)
        far.draw(Scenery.lighthouse(), x: 108, y: 80)
        far.draw(Scenery.ship(), x: 300, y: 132)
        b.add(far, depth: 0.16)
        b.light(130, 101, 34, 0xFFF0B0, strength: 70, layer: 1)
        for (i, spot) in [(40, 212), (230, 224), (480, 216)].enumerated() {
            b.actor((0..<3).map { sparkle(frame: $0, seed: UInt64(i)) }, x: spot.0, y: spot.1, depth: 0.16, after: 1,
                    pace: 16, phase: i * 7)
        }
        for (i, spot) in [(100, 130), (330, 108)].enumerated() {
            b.actor((0..<4).map { Scenery.gull(frame: $0) }, x: spot.0, y: spot.1, depth: 0.3, after: 1,
                    pace: 8, phase: i * 11, drift: 0.32 + Double(i) * 0.14)
        }

        var mid = picture()
        mid.crane(x: 70, top: 110, base: 240, reach: 96, Ramp(0xF2A030))
        mid.crane(x: 548, top: 126, base: 240, reach: -92, Ramp(0xE4603C))
        let boxes: [(Int, Int, UInt32)] = [(20, 214, 0xD8504A), (78, 214, 0x3A9AB8), (49, 188, 0xE0A440),
                                           (468, 216, 0x7A5AC8), (526, 216, 0x4CAC7A), (584, 216, 0xD8504A)]
        for (x, y, color) in boxes { mid.container(x: x, y: y, width: 56, height: 26, Ramp(color)) }
        b.add(mid.fogged(Tint(0x1C5A8A), 0.10), depth: 0.42)

        var back = picture()
        let timber = Ramp(0x8A5838)
        var posts: [Int] = []
        for x in stride(from: 30, to: width, by: 116) {
            posts.append(x)
            back.wash(x: x, y: 206, width: 6, height: 36, timber, from: 2.6, to: 1.6)
            back.wash(x: x + 6, y: 206, width: 6, height: 36, timber, from: 4.6, to: 3.2)
            back.bevel(x: x - 2, y: 202, width: 16, height: 6, timber, tone: 4)
        }
        for i in 0..<(posts.count - 1) {
            var previous = (posts[i] + 12, 212)
            for step in 1...12 {
                let t = Double(step) / 12
                let px = posts[i] + 12 + Int(t * Double(posts[i + 1] - posts[i] - 12))
                let py = 212 + Int(sine(t * Double.pi) * 12)
                back.thickLine(previous.0, previous.1, px, py, 2, Tint(0xD8B078))
                previous = (px, py)
            }
        }
        for (x, y) in [(58, 209), (80, 213), (540, 210), (306, 214)] { back.draw(Scenery.barrel(), x: x, y: y) }
        back.draw(Scenery.crate(width: 30, height: 28, color: 0xB87840), x: 560, y: 212)
        back.draw(Scenery.crate(width: 22, height: 20, color: 0xC89050), x: 590, y: 220)
        b.add(back, depth: 0.70)
        for (i, x) in [(0, posts[1] - 5), (1, posts[3] - 5)] {
            b.actor((0..<8).map { Scenery.perched(frame: $0 / 2) }, x: x, y: 183, depth: 0.70, after: 3,
                    pace: 20, phase: i * 61)
        }

        b.ground([Ramp(0xB87848), Ramp(0xA2643C), Ramp(0xC48854)], air: 0x3A8AA0, haze: 0.28) { x, z in
            let column = Int((x / 26).rounded(.down))
            let joint = Int(((z + Double(scatter(column, 3, 90))) / 96).rounded(.down))
            return (id: column &* 1009 &+ joint, ramp: scatter(column, joint, 3), tone: 3)
        }
        b.crowd([(104, 242), (136, 244), (182, 240), (420, 241), (452, 243), (494, 240)], seed: 14, air: 0x2A6A8A)

        var front = PixelImage(width: 720, height: 24)
        front.wash(x: 0, y: 0, width: 720, height: 24, Ramp(0x14466A), from: 3.4, to: 1.0)
        for _ in 0..<70 {
            front.fill(x: dice.int(0...710), y: dice.int(12...22), width: 4 + dice.int(0...10), height: 1,
                       Tint(0x9CE4D0).opacity(0.5))
        }
        for x in stride(from: 20, to: 720, by: 92) {
            front.wash(x: x, y: 8, width: 6, height: 16, timber, from: 2.4, to: 0.8)
            front.wash(x: x + 6, y: 8, width: 6, height: 16, timber, from: 4.0, to: 2.0)
        }
        front.bevel(x: 0, y: 0, width: 720, height: 10, timber, tone: 3)
        for x in stride(from: 12, to: 720, by: 46) { front.bevel(x: x, y: 3, width: 3, height: 3, Ramp(0x6A6A88)) }
        b.front(front)
        return b.scene(.motes)
    }

    private static func sparkle(frame: Int, seed: UInt64) -> PixelImage {
        var image = PixelImage(width: 120, height: 22)
        var dice = Dice(seed: seed &* 7 &+ UInt64(frame))
        for _ in 0..<12 {
            let x = dice.int(0...110), y = dice.int(1...20)
            image.fill(x: x, y: y, width: 2 + dice.int(0...6), height: 1, Tint(0xB8FFE8).opacity(0.65))
            if dice.chance(0.25) { image.fill(x: x + 2, y: y - 1, width: 1, height: 3, Tint(0xE8FFF4)) }
        }
        return image
    }

    // MARK: Bridge

    private static func bridge() -> Scene {
        var b = Builder()
        var dice = Dice(seed: 41)

        var sky = picture()
        sky.fade(rows: 0..<224, [0x06163A, 0x0C3058, 0x135A70, 0x2C9482, 0x90DCA0])
        sky.stars(120, below: 140, dice: &dice)
        sky.draw(Scenery.moon(radius: 20), x: 158, y: 92)
        b.add(sky, depth: 0)
        b.light(179, 113, 52, 0xF0FFE8, strength: 34, layer: 0)
        b.clouds(color: 0x3E8C92, seed: 61, spots: [(10, 130, 90), (300, 100, 76), (470, 138, 110)], drift: 0.05)

        var far = picture()
        far.town(base: 214, heights: 20...62, walls: [0x14466A, 0x103A5C, 0x1A5274], lit: 0xFFD27A, dice: &dice)
        far.wash(x: 0, y: 214, width: width, height: 42, Ramp(0x14567A), from: 3.8, to: 1.2)
        for x in stride(from: 6, to: width, by: 11) where dice.chance(0.6) {
            let length = dice.int(6...26)
            for y in stride(from: 216, to: 216 + length, by: 3) {
                far.fill(x: x + dice.int(-1...1), y: y, width: 3, height: 1, Tint(0xFFD27A).opacity(0.6))
            }
        }
        b.add(far, depth: 0.18)
        for (i, spot) in [(60, 218), (260, 226), (460, 220)].enumerated() {
            b.actor((0..<3).map { sparkle(frame: $0, seed: UInt64(i) &+ 5) }, x: spot.0, y: spot.1, depth: 0.18,
                    after: 1, pace: 18, phase: i * 9)
        }

        var mid = picture()
        let stone = Ramp(0x4C9298), orange = Ramp(0xE86C3C)
        let towers = [128, 468]
        // Cables first, so the towers stand in front of them.
        for (from, to, low) in [(-90, 150, 96), (150, 490, 214), (490, 730, 96)] {
            var previous = (from, 112)
            for step in 1...40 {
                let t = Double(step) / 40
                let x = from + Int(t * Double(to - from))
                let sag = 4 * t * (1 - t)
                let y = 112 + Int(sag * Double(low - 112 + 80))
                mid.thickLine(previous.0, previous.1, x, min(y, 232), 3, orange.tones[2])
                mid.line(previous.0, previous.1 - 1, x, min(y, 232) - 1, orange.tones[4])
                if step % 3 == 0 { mid.fill(x: x, y: min(y, 232), width: 1, height: max(0, 232 - y), stone.tones[2]) }
                previous = (x, min(y, 232))
            }
        }
        for x in towers {
            mid.masonry(x: x, y: 112, width: 44, height: 132, stone, block: 16, course: 10, dice: &dice)
            mid.wash(x: x + 36, y: 112, width: 8, height: 132, stone, from: 5.0, to: 3.4)
            mid.wash(x: x, y: 112, width: 7, height: 132, stone, from: 2.4, to: 1.4)
            mid.arch(x: x + 12, y: 140, width: 20, height: 40, Tint(0x0C2A48))
            mid.arch(x: x + 12, y: 192, width: 20, height: 50, Tint(0x0C2A48))
            mid.bevel(x: x - 6, y: 102, width: 56, height: 12, orange, tone: 3)
            mid.pointedRoof(x: x + 2, y: 102, width: 40, height: 24, orange)
            mid.banner(x: x + 14, y: 182, width: 16, height: 36, Ramp(0xD8405A), trim: Tint(0xF2C14E))
        }
        mid.bevel(x: 0, y: 232, width: width, height: 14, stone, tone: 2)
        b.add(mid, depth: 0.42)

        var back = picture()
        let rail = Ramp(0x6CB0B0)
        for x in stride(from: 4, to: width, by: 16) {
            back.wash(x: x, y: 220, width: 3, height: 22, rail, from: 2.6, to: 1.8)
            back.wash(x: x + 3, y: 220, width: 3, height: 22, rail, from: 4.8, to: 3.4)
            back.bevel(x: x - 1, y: 227, width: 8, height: 7, rail, tone: 3)
        }
        back.bevel(x: 0, y: 214, width: width, height: 8, rail, tone: 4)
        for x in [62, 204, 436, 578] {
            back.draw(Scenery.lamp(height: 92), x: x - 13, y: 150)
            b.light(x, 160, 40, 0xFFD27A, strength: 52, layer: 3)
        }
        b.add(back, depth: 0.70)

        b.ground([Ramp(0x58A4AC), Ramp(0x3C7C90), Ramp(0x4A90A0)], air: 0x2C8C86, haze: 0.30) { x, z in
            let u = Int(((x + z * 1.5) / 56).rounded(.down)), v = Int(((x - z * 1.5) / 56).rounded(.down))
            let odd = (u &+ v) & 1
            return (id: u &* 1009 &+ v, ramp: odd == 0 ? 0 : (scatter(u, v, 4) == 0 ? 2 : 1), tone: 3)
        }
        b.actor([Scenery.musician(frame: 0), Scenery.musician(frame: 1)].map { $0.fogged(Tint(0x1C6070), 0.15) },
                x: 296, y: 184, depth: StageArt.depth(row: 241), after: Builder.onFloor, pace: 24)
        b.actor((0..<8).map { Scenery.notes(frame: $0) }, x: 328, y: 150, depth: StageArt.depth(row: 241),
                after: Builder.onFloor, pace: 9)
        b.crowd([(112, 242), (146, 240), (262, 244), (368, 243), (492, 241), (524, 244)], seed: 21, air: 0x1C6070)
        b.front(blocks(0x34687C, lip: 0x8CD0C8, block: 52, seed: 15))
        return b.scene(.clear)
    }

    // MARK: Winter station

    private static func station() -> Scene {
        var b = Builder()
        var dice = Dice(seed: 53)

        var sky = picture()
        sky.fade(rows: 0..<240, [0x0C1440, 0x1E2E6A, 0x3C549C, 0x7894CC, 0xD0E0F8])
        sky.stars(70, below: 120, dice: &dice)
        sky.draw(Scenery.moon(radius: 16), x: 500, y: 98)
        b.add(sky, depth: 0)
        b.light(517, 115, 44, 0xE8F0FF, strength: 34, layer: 0)
        b.clouds(color: 0x8A9CD0, seed: 71, spots: [(190, 96, 96), (420, 122, 80)], drift: 0.035)

        var far = picture()
        for (x, w, h, color) in [(-60, 260, 108, 0x8CA2D8), (140, 200, 70, 0xA8BCEA), (300, 280, 118, 0x8CA2D8), (540, 220, 84, 0xA8BCEA)] {
            far.draw(Scenery.hill(width: w, height: h, color: UInt32(color)), x: x, y: 236 - h)
        }
        for x in stride(from: 4, to: width - 20, by: 25) where dice.chance(0.75) {
            let h = 26 + dice.int(0...26)
            far.draw(Scenery.pine(height: h, leaves: 0x2C6A72), x: x + dice.int(-4...4), y: 236 - h)
        }
        far.wash(x: 0, y: 232, width: width, height: 16, Ramp(0xB8C8EE), from: 4.0, to: 2.4)
        b.add(far.fogged(Tint(0x8AA0D4), 0.14), depth: 0.18)

        var mid = picture()
        mid.stationHall(x: 176, base: 240, width: 288, dice: &dice)
        b.add(mid, depth: 0.42)
        b.light(320, 134, 28, 0xFFF0C0, strength: 40, layer: 2)

        var back = picture()
        back.draw(Scenery.locomotive(), x: 30, y: 160)
        back.draw(Scenery.carriage(color: 0x2E8C94), x: 446, y: 168)
        // A platform lamp either side of the doors.
        for x in [224, 418] {
            back.draw(Scenery.lamp(height: 80), x: x - 13, y: 162)
            b.light(x, 172, 34, 0xFFE2A0, strength: 56, layer: 3)
        }
        b.add(back, depth: 0.70)
        b.actor((0..<12).map { Scenery.steam(frame: $0) }, x: 62, y: 96, depth: 0.70, after: 3, pace: 7)

        b.ground([Ramp(0xBCC8EA), Ramp(0xA4B2DA), Ramp(0xD8E4FA), Ramp(0xF2B83A)], air: 0x8AA0D0, haze: 0.28) { x, z in
            if z > 310, z < 320 { return (id: -5, ramp: 3, tone: 3) }
            let row = Int((z / 30).rounded(.down))
            let column = Int(((x + Double(row & 1) * 26) / 52).rounded(.down))
            let fine = scatter(Int((x / 7).rounded(.down)), Int((z / 6).rounded(.down)), 23)
            if fine == 0 { return (id: column &* 1009 &+ row, ramp: 2, tone: 4) }
            return (id: column &* 1009 &+ row, ramp: scatter(column, row, 2), tone: 3)
        }
        b.crowd([(232, 242), (262, 240), (290, 244), (360, 241), (392, 244), (414, 240)], seed: 33, air: 0x5A70B0)

        var front = blocks(0x9A5A66, lip: 0xE8EEFC, block: 34, seed: 19)
        front.bevel(x: 0, y: 4, width: 720, height: 4, Ramp(0xF2B83A))
        b.front(front)
        return b.scene(.snow)
    }

    // MARK: Clockworks

    private static func clockworks() -> Scene {
        var b = Builder()
        var dice = Dice(seed: 67)

        var wall = picture()
        wall.fade(rows: 0..<250, [0x140A16, 0x2C121E, 0x501E24, 0x7C3A28])
        wall.masonry(x: 0, y: 60, width: 118, height: 190, Ramp(0x6A3440), block: 26, course: 13, tone: 2, dice: &dice)
        wall.masonry(x: 522, y: 60, width: 118, height: 190, Ramp(0x6A3440), block: 26, course: 13, tone: 2, dice: &dice)
        wall.stainedClock(x: 320, y: 162, radius: 92)
        b.add(wall, depth: 0.10)
        b.light(320, 162, 128, 0xFFD0A0, strength: 26, layer: 0)

        var deep = picture()
        let dim: UInt32 = 0x7A4A36
        deep.draw(Scenery.gear(radius: 50, color: dim, turn: 0.2), x: 20, y: 56)
        deep.draw(Scenery.gear(radius: 30, color: dim, turn: 0.9), x: 138, y: 180)
        deep.draw(Scenery.gear(radius: 58, color: dim, turn: 0.5), x: 508, y: 64)
        deep.draw(Scenery.gear(radius: 26, color: dim, turn: 0.1), x: 440, y: 192)
        b.add(deep, depth: 0.22)
        func turning(_ radius: Int, _ color: UInt32, backwards: Bool) -> [PixelImage] {
            (0..<9).map { step in
                let turn: Double = Double(step) / 9 * 2 * Double.pi / 5
                return Scenery.gear(radius: radius, color: color, turn: backwards ? -turn : turn)
            }
        }
        b.actor(turning(34, 0xA8603C, backwards: false), x: 106, y: 92, depth: 0.22, after: 1, pace: 7)
        b.actor(turning(24, 0xB87A38, backwards: true), x: 478, y: 150, depth: 0.22, after: 1, pace: 7)

        var mid = picture()
        for x in [206, 428] {
            mid.wash(x: x, y: 0, width: 4, height: 236, Ramp(0x9A6038), from: 2.6, to: 1.6)
            mid.wash(x: x + 4, y: 0, width: 4, height: 236, Ramp(0x9A6038), from: 4.8, to: 3.2)
            for y in stride(from: 20, to: 230, by: 44) { mid.bevel(x: x - 3, y: y, width: 14, height: 7, Ramp(0xC8883C)) }
        }
        b.add(mid, depth: 0.45)
        b.actor((0..<20).map { step -> PixelImage in
            Scenery.pendulum(angle: 0.3 * sine(Double(step) / 20 * 2 * Double.pi), length: 112)
        }, x: 448, y: 60, depth: 0.45, after: 2, pace: 6)
        let brass: UInt32 = 0xD8983A
        b.actor(turning(54, brass, backwards: false), x: -18, y: 168, depth: 0.45, after: 2, pace: 6)
        b.actor(turning(38, 0xC06C3C, backwards: true), x: 80, y: 190, depth: 0.45, after: 2, pace: 6)
        b.actor(turning(60, brass, backwards: true), x: 540, y: 160, depth: 0.45, after: 2, pace: 6)

        var back = picture()
        let rail = Ramp(0xD09038)
        for x in stride(from: 8, to: width, by: 30) {
            back.wash(x: x, y: 216, width: 3, height: 26, rail, from: 2.4, to: 1.6)
            back.wash(x: x + 3, y: 216, width: 3, height: 26, rail, from: 5.0, to: 3.2)
            back.bevel(x: x - 1, y: 212, width: 8, height: 6, rail, tone: 4)
        }
        back.bevel(x: 0, y: 220, width: width, height: 5, rail, tone: 3)
        back.bevel(x: 0, y: 236, width: width, height: 6, rail, tone: 2)
        b.add(back, depth: 0.70)

        b.ground([Ramp(0xC08A40), Ramp(0x9C6434), Ramp(0xD8A850)], air: 0x8A4A30, haze: 0.34) { x, z in
            let row = Int((z / 34).rounded(.down))
            let shifted = x + Double(row & 1) * 30
            let column = Int((shifted / 60).rounded(.down))
            let inX = shifted - Double(column) * 60, inZ = z - Double(row) * 34
            if (inX > 4 && inX < 9 || inX > 51 && inX < 56) && (inZ > 4 && inZ < 10 || inZ > 24 && inZ < 30) {
                return (id: -(column &* 1009 &+ row) - (inX < 30 ? 7 : 8) - (inZ < 17 ? 0 : 100_000), ramp: 2, tone: 4)
            }
            return (id: column &* 1009 &+ row, ramp: scatter(column, row, 3) == 0 ? 1 : 0, tone: 3)
        }
        b.crowd([(96, 242), (130, 244), (166, 240), (444, 241), (480, 244), (516, 240)], seed: 44, air: 0x6A3028,
                toys: true)

        var front = PixelImage(width: 720, height: 24)
        front.wash(x: 0, y: 0, width: 720, height: 24, Ramp(0x4A2430), from: 2.6, to: 0.8)
        let teeth = Ramp(0xC8883C)
        for x in stride(from: 6, to: 720, by: 40) {
            front.polygon([(x, 4), (x + 26, 4), (x + 21, 20), (x + 5, 20)], teeth.tones[2])
            front.polygon([(x + 13, 4), (x + 26, 4), (x + 21, 20), (x + 13, 20)], teeth.tones[4])
        }
        front.bevel(x: 0, y: 0, width: 720, height: 7, teeth, tone: 3)
        for x in stride(from: 20, to: 720, by: 40) { front.bevel(x: x, y: 2, width: 3, height: 3, teeth, tone: 5) }
        b.front(front)
        return b.scene(.embers)
    }
}

// MARK: Buildings and fittings

private extension PixelImage {
    /// A row of rounded city roofs with lit windows.
    mutating func town(base: Int, heights: ClosedRange<Int>, walls: [UInt32], lit: UInt32, dice: inout Dice) {
        var x = -8
        while x < width {
            let w = dice.int(24...48), h = dice.int(heights)
            let ramp = Ramp(walls[dice.int(0...walls.count - 1)])
            let top = base - h
            wash(x: x, y: top, width: w, height: h + 18, ramp, from: 3.6, to: 2.4)
            fill(x: x + w - 3, y: top, width: 3, height: h + 18, ramp.tones[4])
            switch dice.int(0...3) {
            case 0:
                pointedRoof(x: x, y: top, width: w, height: w / 2, ramp)
            case 1:
                disc(x + w / 2, top, w / 2 - 2, ramp.tones[4])
                disc(x + w / 2 - 2, top + 1, w / 2 - 4, ramp.tones[3])
                fill(x: x + w / 2 - 1, y: top - w / 2 - 6, width: 2, height: 9, ramp.tones[5])
            case 2:
                bevel(x: x + w / 4, y: top - 9, width: w / 2, height: 10, ramp, tone: 3)
            default:
                bevel(x: x - 2, y: top - 3, width: w + 4, height: 5, ramp, tone: 4)
            }
            for wy in stride(from: top + 6, to: base - 6, by: 11) {
                for wx in stride(from: x + 5, to: x + w - 7, by: 9) where dice.chance(0.3) {
                    fill(x: wx, y: wy, width: 4, height: 5, Tint(lit))
                    fill(x: wx, y: wy, width: 4, height: 2, Tint(lit).mixed(with: Tint(0xFFFFFF), 0.5))
                }
            }
            x += w + dice.int(1...6)
        }
    }

    /// A cone of tiles seen from the side, lit on the right.
    mutating func pointedRoof(x: Int, y: Int, width w: Int, height h: Int, _ ramp: Ramp) {
        let middle = x + w / 2
        polygon([(x - 3, y), (middle, y - h), (middle, y)], ramp.tones[2])
        polygon([(middle, y), (middle, y - h), (x + w + 3, y)], ramp.tones[4])
        for row in stride(from: y - h + 6, to: y, by: 6) {
            let half = (row - (y - h)) * (w / 2 + 3) / max(1, h)
            fill(x: middle - half, y: row, width: half, height: 1, ramp.tones[1])
            fill(x: middle, y: row, width: half, height: 1, ramp.tones[3])
        }
        fill(x: x - 3, y: y - 1, width: w + 6, height: 2, ramp.tones[1])
        disc(middle, y - h - 2, 3, Tint(0xF2C14E))
        fill(x: middle - 1, y: y - h - 9, width: 2, height: 5, Tint(0xF2C14E))
    }

    mutating func turret(x: Int, base: Int, width w: Int, height h: Int, wall: Ramp, roof: Ramp, dice: inout Dice) {
        let top = base - h
        masonry(x: x, y: top, width: w, height: h, wall, block: 14, course: 9, tone: 2, dice: &dice)
        wash(x: x + w - 6, y: top, width: 6, height: h, wall, from: 4.6, to: 3.0)
        bevel(x: x - 4, y: top - 4, width: w + 8, height: 7, wall, tone: 3)
        pointedRoof(x: x, y: top - 4, width: w, height: w * 3 / 4, roof)
        for wy in stride(from: top + 12, to: base - 24, by: 28) {
            arch(x: x + w / 2 - 5, y: wy, width: 10, height: 16, wall.tones[1])
            arch(x: x + w / 2 - 3, y: wy + 2, width: 6, height: 13, dice.chance(0.65) ? Tint(0xFFD46A) : Tint(0x342A6A))
        }
    }

    /// Little flags on a sagging line.
    mutating func bunting(from: (Int, Int), to: (Int, Int), sag: Int, colors: [UInt32]) {
        var previous = from
        let steps = (to.0 - from.0) / 18
        guard steps > 1 else { return }
        for step in 1...steps {
            let t = Double(step) / Double(steps)
            let x = from.0 + (to.0 - from.0) * step / steps
            let y = from.1 + (to.1 - from.1) * step / steps + Int(sine(t * Double.pi) * Double(sag))
            line(previous.0, previous.1, x, y, Tint(0x241A38))
            let cloth = Ramp(colors[step % colors.count])
            let mx = (previous.0 + x) / 2, my = (previous.1 + y) / 2
            polygon([(mx - 6, my), (mx, my), (mx, my + 13)], cloth.tones[3])
            polygon([(mx, my), (mx + 6, my), (mx, my + 13)], cloth.tones[4])
            previous = (x, y)
        }
    }

    /// A tall narrow house under a tiled roof.
    mutating func house(x: Int, base: Int, width w: Int, height h: Int, wall: Ramp, roof: Ramp, dice: inout Dice) {
        let top = base - h
        wash(x: x, y: top, width: w, height: h, wall, from: 3.8, to: 2.2)
        fill(x: x, y: top, width: 3, height: h, wall.tones[2])
        fill(x: x + w - 3, y: top, width: 3, height: h, wall.tones[5])
        pointedRoof(x: x, y: top + 1, width: w, height: w * 2 / 5, roof)
        let columns = max(1, (w - 8) / 17)
        for wy in stride(from: top + 9, to: base - 30, by: 19) {
            for c in 0..<columns {
                let wx = x + (w * (2 * c + 1)) / (columns * 2) - 4
                let on = dice.chance(0.6)
                fill(x: wx - 1, y: wy - 1, width: 10, height: 13, wall.tones[5])
                fill(x: wx, y: wy, width: 8, height: 11, on ? Tint(0xFFC85A) : Tint(0x2C2A62))
                fill(x: wx, y: wy, width: 8, height: 4, on ? Tint(0xFFEBA8) : Tint(0x424088))
                fill(x: wx + 3, y: wy, width: 1, height: 11, wall.tones[4])
                bevel(x: wx - 2, y: wy + 11, width: 12, height: 3, wall, tone: 4)
            }
        }
        arch(x: x + w / 2 - 7, y: base - 24, width: 14, height: 24, roof.tones[2])
        arch(x: x + w / 2 - 5, y: base - 21, width: 10, height: 21, roof.tones[1])
    }

    /// A market stall: striped awning, painted sign and a counter of goods.
    mutating func stall(x: Int, width w: Int, cloth: Ramp, sign: String, goods: [UInt32]) {
        let wood = Ramp(0x9A6038)
        fill(x: x + 6, y: 186, width: w - 12, height: 44, Tint(0x3A1C3E))
        for post in [x + 2, x + w - 10] {
            wash(x: post, y: 166, width: 4, height: 76, wood, from: 2.4, to: 1.6)
            wash(x: post + 4, y: 166, width: 4, height: 76, wood, from: 4.6, to: 3.0)
        }
        arch(x: x + w / 2 - 12, y: 192, width: 24, height: 34, Tint(0xFFB45A).opacity(0.4))
        let stripes = w / 14
        for stripe in 0..<stripes {
            let left = x + stripe * 14
            let color = stripe % 2 == 0 ? cloth : Ramp(0xF2E6D0)
            polygon([(left + 6, 166), (left + 20, 166), (left + 14, 188), (left, 188)], color.tones[3])
            polygon([(left + 6, 166), (left + 20, 166), (left + 19, 170), (left + 5, 170)], color.tones[5])
            disc(left + 7, 188, 6, color.tones[2])
            disc(left + 7, 187, 5, color.tones[3])
        }
        fill(x: x + 4, y: 188, width: w - 4, height: 2, cloth.tones[1])
        let lettering = PixelFont.render(sign, color: Tint(0xFFF0C0), shadow: Tint(0x3A1420))
        bevel(x: x + (w - lettering.width) / 2 - 6, y: 152, width: lettering.width + 12, height: 15, Ramp(0x8A3450))
        draw(lettering, x: x + (w - lettering.width) / 2, y: 155)
        for (index, color) in goods.enumerated() {
            let tray = Scenery.goods(width: w / 2 - 14, color: color)
            draw(tray, x: x + 12 + index * (w / 2 - 8), y: 210)
        }
        bevel(x: x, y: 222, width: w, height: 7, wood, tone: 4)
        for plank in 0..<(w / 14) { bevel(x: x + 2 + plank * 14, y: 229, width: 13, height: 13, wood, tone: 2) }
    }

    /// A lattice crane with its jib and hook.
    mutating func crane(x: Int, top: Int, base: Int, reach: Int, _ ramp: Ramp) {
        let back = ramp.tones[1], side = ramp.tones[2], front = ramp.tones[4]
        fill(x: x, y: top, width: 3, height: base - top, side)
        fill(x: x + 16, y: top, width: 4, height: base - top, front)
        for y in stride(from: top + 4, to: base - 14, by: 16) {
            line(x + 2, y, x + 16, y + 14, ramp.tones[3])
            line(x + 16, y, x + 2, y + 14, back)
            fill(x: x, y: y, width: 20, height: 2, ramp.tones[3])
        }
        let end = x + 10 + reach
        let left = min(x - (reach > 0 ? 26 : -20), end), right = max(x - (reach > 0 ? 26 : -46), end)
        fill(x: left, y: top + 2, width: right - left, height: 4, front)
        fill(x: left, y: top + 14, width: right - left, height: 3, side)
        for px in stride(from: left, to: right - 10, by: 12) {
            line(px, top + 15, px + 6, top + 5, ramp.tones[3])
            line(px + 6, top + 5, px + 12, top + 15, ramp.tones[3])
        }
        line(x + 10, top - 22, end, top + 2, side)
        fill(x: x + 8, y: top - 24, width: 5, height: 28, front)
        bevel(x: x - 4, y: top + 18, width: 28, height: 20, ramp, tone: 4)
        fill(x: x + 1, y: top + 22, width: 18, height: 10, Tint(0xBDF4FF))
        fill(x: x + 1, y: top + 22, width: 18, height: 3, Tint(0xFFFFFF))
        // Counterweight and hook.
        bevel(x: reach > 0 ? x - 30 : x + 28, y: top + 6, width: 22, height: 18, Ramp(0x6A6A92))
        fill(x: end - 1, y: top + 16, width: 1, height: 40, Tint(0x1A1430))
        bevel(x: end - 5, y: top + 56, width: 9, height: 7, ramp, tone: 4)
        fill(x: end - 1, y: top + 63, width: 2, height: 6, Tint(0x1A1430))
        fill(x: end - 4, y: top + 68, width: 5, height: 2, Tint(0x1A1430))
    }

    /// A shipping box with ribbed sides.
    mutating func container(x: Int, y: Int, width w: Int, height h: Int, _ ramp: Ramp) {
        bevel(x: x, y: y, width: w, height: h, ramp, tone: 3)
        for r in stride(from: x + 4, to: x + w - 5, by: 7) {
            fill(x: r, y: y + 3, width: 2, height: h - 6, ramp.tones[2])
            fill(x: r + 2, y: y + 3, width: 1, height: h - 6, ramp.tones[4])
        }
    }

    mutating func banner(x: Int, y: Int, width w: Int, height h: Int, _ cloth: Ramp, trim: Tint) {
        fill(x: x - 2, y: y - 2, width: w + 4, height: 3, trim)
        wash(x: x, y: y, width: w, height: h, cloth, from: 4.4, to: 2.4)
        polygon([(x, y + h), (x + w / 2, y + h), (x, y + h + 8)], cloth.tones[2])
        polygon([(x + w / 2, y + h), (x + w, y + h), (x + w, y + h + 8)], cloth.tones[3])
        disc(x + w / 2, y + h / 2, w / 4, trim)
        disc(x + w / 2, y + h / 2, w / 4 - 2, cloth.tones[3])
        fill(x: x + w / 2, y: y + h / 2 - 3, width: 1, height: 4, trim)
    }

    /// The station building, its own clock stopped like the rest.
    mutating func stationHall(x: Int, base: Int, width w: Int, dice: inout Dice) {
        let brick = Ramp(0xC0644E), cream = Ramp(0xEADCC0), snow = Ramp(0xDCE8FC), slate = Ramp(0x44609A)
        let top = base - 92
        masonry(x: x, y: top, width: w, height: 92, brick, block: 14, course: 7, dice: &dice)
        for px in [x, x + w - 14, x + w / 2 - 40, x + w / 2 + 26] {
            wash(x: px, y: top, width: 14, height: 92, cream, from: 3.6, to: 2.4)
            fill(x: px + 11, y: top, width: 3, height: 92, cream.tones[5])
        }
        polygon([(x - 8, top), (x + 24, top - 30), (x + w - 24, top - 30), (x + w + 8, top)], slate.tones[3])
        for row in stride(from: top - 24, to: top, by: 6) { fill(x: x + 6, y: row, width: w - 12, height: 1, slate.tones[2]) }
        fill(x: x + 20, y: top - 34, width: w - 40, height: 7, snow.tones[5])
        for px in stride(from: x + 20, to: x + w - 24, by: 12) { disc(px + 4, top - 28, 3 + dice.int(0...2), snow.tones[4]) }
        bevel(x: x - 8, y: top - 2, width: w + 16, height: 6, cream, tone: 4)
        for px in stride(from: x - 6, to: x + w + 6, by: 7) {
            fill(x: px, y: top + 4, width: 2, height: 2 + dice.int(0...6), Tint(0xD8E8FF))
        }
        // The clock gable.
        let middle = x + w / 2
        bevel(x: middle - 26, y: top - 52, width: 52, height: 54, cream, tone: 3)
        pointedRoof(x: middle - 26, y: top - 52, width: 52, height: 22, slate)
        clockFace(x: middle, y: top - 28, radius: 17)
        for wx in [x + 34, x + 70, x + w - 90, x + w - 54] {
            arch(x: wx - 2, y: top + 20, width: 24, height: 40, cream.tones[5])
            arch(x: wx, y: top + 22, width: 20, height: 38, Tint(0xFFC85A))
            arch(x: wx, y: top + 22, width: 20, height: 16, Tint(0xFFEBA8))
            fill(x: wx + 9, y: top + 22, width: 2, height: 38, cream.tones[2])
            fill(x: wx, y: top + 40, width: 20, height: 2, cream.tones[2])
        }
        arch(x: middle - 18, y: base - 58, width: 36, height: 58, cream.tones[4])
        arch(x: middle - 14, y: base - 54, width: 28, height: 54, Tint(0x5A2A3A))
        arch(x: middle - 11, y: base - 50, width: 22, height: 30, Tint(0xFFC85A))
        let lettering = PixelFont.render("TOLLHAVEN", color: Tint(0xFFF4D0), shadow: Tint(0x1A1430))
        bevel(x: middle - lettering.width / 2 - 8, y: top + 7, width: lettering.width + 16, height: 14, Ramp(0x2E5A8A))
        draw(lettering, x: middle - lettering.width / 2, y: top + 10)
    }

    /// The back of the great clock, its glass lit by the moon.
    mutating func stainedClock(x: Int, y: Int, radius: Int) {
        let brass = Ramp(0xD09038)
        let glass: [UInt32] = [0xF2B64A, 0xE8704A, 0xC85A9A, 0x7A62C8, 0x4A8AD0, 0x3AB0A8]
        disc(x, y, radius + 10, brass.tones[1])
        disc(x + 1, y - 1, radius + 8, brass.tones[4])
        disc(x, y, radius + 4, brass.tones[2])
        let outer = Double(radius), inner = outer * 0.55
        for py in (y - radius)...(y + radius) {
            for px in (x - radius)...(x + radius) {
                let dx = Double(px - x), dy = Double(py - y)
                let d = (dx * dx + dy * dy).squareRoot()
                guard d <= outer else { continue }
                // Which twelfth of the face this is, found without trigonometry.
                let turn = angleIndex(dx, dy)
                let ramp = Ramp(glass[(turn + (d < inner ? 3 : 0)) % glass.count])
                let tone = d < inner ? 5 - Int(d / inner * 2) : 5 - Int((d - inner) / (outer - inner) * 2.6)
                let checker = ((px + py) & 1) == 0 && d > outer - 4
                self[px, py] = ramp.tones[max(0, min(6, checker ? tone - 1 : tone))]
            }
        }
        for hour in 0..<12 {
            let a = Double(hour) / 12 * 2 * Double.pi
            thickLine(x + Int(sine(a) * inner), y - Int(cosine(a) * inner),
                      x + Int(sine(a) * outer), y - Int(cosine(a) * outer), 3, brass.tones[1])
        }
        for r in [inner, outer] {
            var previous = (x, y - Int(r))
            for step in 1...72 {
                let a = Double(step) / 72 * 2 * Double.pi
                let next = (x + Int((sine(a) * r).rounded()), y - Int((cosine(a) * r).rounded()))
                thickLine(previous.0, previous.1, next.0, next.1, 3, brass.tones[1])
                previous = next
            }
        }
        // Three seconds to midnight.
        thickLine(x, y, x, y - radius * 3 / 4, 5, Tint(0x2A1420))
        thickLine(x, y, x - radius / 40, y - radius * 2 / 4, 7, Tint(0x2A1420))
        let a = 57.0 / 60 * 2 * Double.pi
        thickLine(x, y, x + Int(sine(a) * outer * 0.82), y - Int(cosine(a) * outer * 0.82), 2, Tint(0xE8404A))
        disc(x, y, 8, brass.tones[3])
        disc(x + 1, y - 1, 4, brass.tones[5])
    }

    /// 0 to 11, clockwise from twelve.
    func angleIndex(_ dx: Double, _ dy: Double) -> Int {
        var best = 0
        var closest = -2.0
        let length = max(1e-9, (dx * dx + dy * dy).squareRoot())
        for index in 0..<12 {
            let a = (Double(index) + 0.5) / 12 * 2 * Double.pi
            let match = (dx * sine(a) - dy * cosine(a)) / length
            if match > closest {
                closest = match
                best = index
            }
        }
        return best
    }
}
