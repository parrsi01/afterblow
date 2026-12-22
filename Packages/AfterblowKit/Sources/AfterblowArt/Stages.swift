import AfterblowEngine

/// The painted places fights happen in: a few layers that slide at different speeds.
public enum StageArt {
    public struct Layer: Sendable {
        public let image: PixelImage
        /// 0 stays put behind everything, 1 moves with the floor.
        public let depth: Double
    }

    public struct Scene: Sendable {
        public let layers: [Layer]
        /// Flickering lamps and the like: picture coordinates in the layer at `depth`.
        public let lights: [Light]
        public let weather: Weather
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
    /// The row of the floor layer that fighters stand on.
    public static let floorRow = 272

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

    // MARK: Clocktower rooftop

    private static func rooftop() -> Scene {
        var sky = PixelImage(width: width, height: height)
        sky.gradient(rows: 0..<height, [0x0D0B22, 0x191440, 0x2C2160, 0x4A3275, 0x7A4A7E, 0x9A5C74])
        var dice = Dice(seed: 11)
        sky.stars(150, below: 190, dice: &dice)
        sky.moon(x: 476, y: 62, radius: 24)
        sky.cloudBank(y: 118, color: Tint(0x3B2C68), dice: &dice)
        sky.cloudBank(y: 176, color: Tint(0x553A76), dice: &dice)

        var city = PixelImage(width: width, height: height)
        city.skyline(base: 262, heights: 40...92, color: Tint(0x1D1740), lit: Tint(0xFFC96B), chance: 0.14, dice: &dice)
        city.skyline(base: 280, heights: 18...58, color: Tint(0x140F2E), lit: Tint(0xFFB45A), chance: 0.10, dice: &dice)

        var tower = PixelImage(width: width, height: height)
        // The great clock, stopped three seconds before midnight.
        let stone = Ramp(0x4B3E6E)
        tower.polygon([(150, 272), (158, 96), (262, 96), (270, 272)], stone[2])
        tower.polygon([(232, 272), (236, 96), (262, 96), (270, 272)], stone[1])
        tower.polygon([(146, 100), (210, 36), (274, 100)], stone[1])
        tower.polygon([(146, 100), (210, 36), (210, 100)], stone[2])
        tower.fill(x: 208, y: 18, width: 3, height: 20, Tint(0xF2C14E))
        tower.fill(x: 144, y: 98, width: 132, height: 5, stone[3])
        for row in stride(from: 196, to: 270, by: 24) {
            for column in [176, 206, 236] {
                tower.arch(x: column, y: row, width: 10, height: 16, dice.chance(0.3) ? Tint(0xFFC96B) : stone[0])
            }
        }
        tower.clockFace(x: 210, y: 144, radius: 38)

        var floor = PixelImage(width: width, height: height)
        floor.tiles(top: floorRow - 4, base: Ramp(0x3D3560), rowHeight: 9, tileWidth: 22, dice: &dice)
        floor.fill(x: 0, y: floorRow - 6, width: width, height: 3, Tint(0x8C7FC0))
        floor.fill(x: 0, y: floorRow - 3, width: width, height: 2, Tint(0x231C3E))
        // Chimneys and a weathervane at the ends of the roof.
        let brick = Ramp(0x6E3F52)
        for x in [44, 566] {
            floor.bricks(x: x, y: floorRow - 40, width: 30, height: 36, ramp: brick)
            floor.fill(x: x - 3, y: floorRow - 44, width: 36, height: 5, brick[1])
        }
        return Scene(
            layers: [Layer(image: sky, depth: 0), Layer(image: city, depth: 0.25), Layer(image: tower, depth: 0.5),
                     Layer(image: floor, depth: 1)],
            lights: [Light(x: 210, y: 144, radius: 46, color: Tint(0xFFE9B0, alpha: 40), layer: 2)],
            weather: .motes)
    }

    // MARK: Night market

    private static func market() -> Scene {
        var sky = PixelImage(width: width, height: height)
        sky.gradient(rows: 0..<height, [0x141030, 0x2A1844, 0x4D2250, 0x7E3450, 0xB4544A])
        var dice = Dice(seed: 23)
        sky.stars(70, below: 130, dice: &dice)

        var back = PixelImage(width: width, height: height)
        back.skyline(base: 250, heights: 70...150, color: Tint(0x2B1A3C), lit: Tint(0xFFB45A), chance: 0.22, dice: &dice)

        var stalls = PixelImage(width: width, height: height)
        var lights: [Light] = []
        let awnings: [UInt32] = [0xC9364F, 0x2F7F86, 0xE0A82E, 0x6E4AA8, 0x3F6E5A]
        var x = 14
        var index = 0
        while x < width - 90 {
            let w = 82 + dice.int(0...24)
            let top = 178 + dice.int(0...14)
            let cloth = Ramp(awnings[index % awnings.count])
            stalls.fill(x: x + 6, y: top + 22, width: w - 12, height: floorRow - top - 26, Tint(0x241530))
            stalls.fill(x: x + 4, y: top + 22, width: 4, height: floorRow - top - 24, Tint(0x5A3A2A))
            stalls.fill(x: x + w - 8, y: top + 22, width: 4, height: floorRow - top - 24, Tint(0x5A3A2A))
            for stripe in 0..<(w / 12) {
                let sx = x + stripe * 12
                let color = stripe % 2 == 0 ? cloth[2] : Tint(0xEADFC6)
                stalls.polygon([(sx + 8, top), (sx + 20, top), (sx + 18, top + 22), (sx, top + 22)], color)
                stalls.disc(sx + 6, top + 22, 6, color)
            }
            // Goods on the counter.
            stalls.fill(x: x + 8, y: floorRow - 40, width: w - 16, height: 6, Tint(0x7A5036))
            stalls.fill(x: x + 8, y: floorRow - 34, width: w - 16, height: 30, Tint(0x3A2238))
            var gx = x + 12
            while gx < x + w - 14 {
                let goods = Ramp([0xE4572E, 0x8FC27A, 0xF2C14E, 0xC05BD6, 0x62C6E6][dice.int(0...4)])
                let r = 3 + dice.int(0...2)
                stalls.disc(gx + r, floorRow - 40 - r, r, goods[2])
                stalls.disc(gx + r - 1, floorRow - 41 - r, max(1, r - 2), goods[3])
                gx += r * 2 + 2
            }
            stalls.arch(x: x + w / 2 - 8, y: top + 34, width: 16, height: 26, Tint(0xFFC96B).opacity(0.55))
            x += w + 12
            index += 1
        }
        // Two strings of paper lanterns.
        for (row, sag, offset) in [(112, 26.0, 0), (146, 18.0, 36)] {
            var previous = (0, row)
            for px in stride(from: 0, through: width, by: 4) {
                let t = Double((px + offset) % 160) / 160
                let y = row + Int(sine(t * Double.pi) * sag)
                stalls.line(previous.0, previous.1, px, y, Tint(0x1C1026))
                previous = (px, y)
            }
            for px in stride(from: 24 + offset % 40, to: width, by: 40) {
                let t = Double((px + offset) % 160) / 160
                let y = row + Int(sine(t * Double.pi) * sag) + 8
                let paper = Ramp(px % 80 < 40 ? 0xE4572E : 0xF2A62E)
                stalls.ellipse(px, y, 6, 8, paper[2])
                stalls.ellipse(px - 1, y - 1, 3, 5, paper[4])
                stalls.fill(x: px - 3, y: y - 9, width: 6, height: 2, Tint(0x1C1026))
                stalls.fill(x: px - 3, y: y + 8, width: 6, height: 2, Tint(0x1C1026))
                lights.append(Light(x: px, y: y, radius: 16, color: Tint(0xFFB45A, alpha: 46), layer: 2))
            }
        }

        var floor = PixelImage(width: width, height: height)
        floor.cobbles(top: floorRow - 4, base: Ramp(0x5A3E56), dice: &dice)
        floor.fill(x: 0, y: floorRow - 4, width: width, height: 2, Tint(0xB07A72))
        return Scene(
            layers: [Layer(image: sky, depth: 0), Layer(image: back, depth: 0.25), Layer(image: stalls, depth: 0.6),
                     Layer(image: floor, depth: 1)],
            lights: lights, weather: .motes)
    }

    // MARK: Harbor

    private static func harbor() -> Scene {
        var sky = PixelImage(width: width, height: height)
        sky.gradient(rows: 0..<200, [0x2A2A5E, 0x54407E, 0x99548A, 0xE0776C, 0xFFB36A, 0xFFD98E])
        var dice = Dice(seed: 37)
        sky.disc(430, 180, 30, Tint(0xFFF0C0))
        sky.cloudBank(y: 66, color: Tint(0x6E4A86), dice: &dice)
        sky.cloudBank(y: 128, color: Tint(0xC96A7C), dice: &dice)
        sky.gradient(rows: 200..<height, [0xB4647A, 0x5E4A7C, 0x2E3466, 0x1C2450])
        // Sun on the water.
        for row in stride(from: 202, to: 270, by: 3) {
            let spread = 10 + (row - 200) / 2
            for _ in 0..<7 {
                let gx = 430 + dice.int(-spread...spread)
                sky.fill(x: gx, y: row, width: 3 + dice.int(0...8), height: 1, Tint(0xFFD98E).opacity(0.75))
            }
        }

        var far = PixelImage(width: width, height: height)
        let haze = Tint(0x5A3F6E)
        far.fill(x: 0, y: 196, width: 250, height: 6, haze)
        far.skyline(base: 200, heights: 6...30, color: haze, lit: Tint(0xFFD98E), chance: 0.12, dice: &dice, upTo: 240)
        // A ship riding at anchor.
        far.polygon([(490, 210), (610, 210), (592, 228), (508, 228)], Tint(0x2E2450))
        far.fill(x: 524, y: 196, width: 56, height: 14, Tint(0x463466))
        far.fill(x: 556, y: 176, width: 10, height: 22, Tint(0x2E2450))
        for px in stride(from: 530, to: 576, by: 9) { far.fill(x: px, y: 201, width: 4, height: 4, Tint(0xFFD98E)) }

        var cranes = PixelImage(width: width, height: height)
        let iron = Tint(0x231A3C), rust = Tint(0x3C2850)
        for (x, top, reach) in [(96, 70, 108), (330, 104, -84), (566, 88, -112)] {
            cranes.fill(x: x, y: top, width: 9, height: floorRow - top - 8, iron)
            cranes.fill(x: x + 26, y: top + 30, width: 6, height: floorRow - top - 38, rust)
            for y in stride(from: top + 30, to: floorRow - 20, by: 22) {
                cranes.line(x + 8, y, x + 28, y + 20, rust)
                cranes.line(x + 28, y, x + 8, y + 20, rust)
            }
            let end = x + reach
            cranes.line(x + 4, top, end, top + 14, iron)
            cranes.line(x + 4, top + 1, end, top + 15, iron)
            cranes.line(x + 4, top + 12, end, top + 15, iron)
            cranes.line(x + 4, top - 26, end, top + 14, rust)
            cranes.fill(x: x + 2, y: top - 28, width: 5, height: 30, iron)
            cranes.line(end, top + 15, end, top + 70, Tint(0x171029))
            cranes.fill(x: end - 4, y: top + 70, width: 9, height: 5, iron)
            cranes.fill(x: x - 8, y: top + 6, width: 18, height: 14, rust)
            cranes.fill(x: x - 5, y: top + 9, width: 8, height: 6, Tint(0xFFD98E))
        }
        // Stacked containers.
        for (x, y, color) in [(24, 228, 0x8A3A48), (84, 228, 0x2F6070), (54, 204, 0x8A6A2E), (420, 232, 0x4A3A78), (480, 232, 0x8A3A48)] {
            let ramp = Ramp(UInt32(color))
            cranes.fill(x: x, y: y, width: 56, height: 24, ramp[1])
            for r in stride(from: x + 3, to: x + 54, by: 6) { cranes.fill(x: r, y: y + 2, width: 2, height: 20, ramp[2]) }
            cranes.fill(x: x, y: y, width: 56, height: 2, ramp[3])
        }

        var floor = PixelImage(width: width, height: height)
        floor.planks(top: floorRow - 4, base: Ramp(0x6A4A48), dice: &dice)
        floor.fill(x: 0, y: floorRow - 4, width: width, height: 2, Tint(0xD99A7A))
        for x in [36, 214, 420, 596] {
            floor.fill(x: x, y: floorRow - 20, width: 12, height: 17, Tint(0x2A1E30))
            floor.fill(x: x - 2, y: floorRow - 22, width: 16, height: 4, Tint(0x5A4050))
        }
        return Scene(
            layers: [Layer(image: sky, depth: 0), Layer(image: far, depth: 0.2), Layer(image: cranes, depth: 0.55),
                     Layer(image: floor, depth: 1)],
            lights: [], weather: .motes)
    }

    // MARK: Bridge

    private static func bridge() -> Scene {
        var sky = PixelImage(width: width, height: height)
        sky.gradient(rows: 0..<206, [0x07132B, 0x0E2444, 0x17405C, 0x2A6470, 0x4E8A7C])
        var dice = Dice(seed: 41)
        sky.stars(110, below: 140, dice: &dice)
        sky.moon(x: 148, y: 56, radius: 17)
        sky.gradient(rows: 206..<height, [0x1C4A5C, 0x103048, 0x0A1C34])

        var far = PixelImage(width: width, height: height)
        far.skyline(base: 208, heights: 24...70, color: Tint(0x102A44), lit: Tint(0xFFD27A), chance: 0.2, dice: &dice)
        for x in stride(from: 6, to: width, by: 11) where dice.chance(0.6) {
            let length = dice.int(6...34)
            for y in stride(from: 210, to: 210 + length, by: 3) {
                far.fill(x: x + dice.int(-1...1), y: y, width: 3, height: 1, Tint(0xFFD27A).opacity(0.5))
            }
        }

        var arches = PixelImage(width: width, height: height)
        let stone = Ramp(0x2E5560)
        arches.fill(x: 0, y: 232, width: width, height: floorRow - 232, stone[1])
        for x in stride(from: 20, to: width, by: 150) {
            // Suspension towers.
            arches.fill(x: x, y: 96, width: 14, height: 136, stone[1])
            arches.fill(x: x + 2, y: 96, width: 4, height: 136, stone[2])
            arches.polygon([(x - 4, 96), (x + 7, 78), (x + 18, 96)], stone[2])
            var previous = (x + 7, 100)
            for px in stride(from: x + 7, through: x + 157, by: 6) {
                let t = Double(px - x - 7) / 150
                let y = 100 + Int(sine(t * Double.pi) * 96)
                arches.line(previous.0, previous.1, px, y, stone[2])
                arches.line(px, y, px, 232, stone[0])
                previous = (px, y)
            }
        }

        var floor = PixelImage(width: width, height: height)
        var lights: [Light] = []
        floor.bricks(x: 0, y: floorRow - 24, width: width, height: 20, ramp: Ramp(0x35505E))
        floor.fill(x: 0, y: floorRow - 28, width: width, height: 5, Tint(0x6E98A0))
        floor.tiles(top: floorRow - 4, base: Ramp(0x44606C), rowHeight: 11, tileWidth: 30, dice: &dice)
        floor.fill(x: 0, y: floorRow - 4, width: width, height: 2, Tint(0x9CC4C4))
        for x in stride(from: 70, to: width, by: 166) {
            floor.fill(x: x, y: floorRow - 104, width: 4, height: 76, Tint(0x0F1C2C))
            floor.fill(x: x - 4, y: floorRow - 34, width: 12, height: 8, Tint(0x0F1C2C))
            floor.disc(x + 2, floorRow - 112, 9, Tint(0xFFE2A0))
            floor.disc(x + 1, floorRow - 113, 5, Tint(0xFFF8E0))
            floor.fill(x: x - 6, y: floorRow - 123, width: 17, height: 4, Tint(0x0F1C2C))
            lights.append(Light(x: x + 2, y: floorRow - 112, radius: 40, color: Tint(0xFFD27A, alpha: 40), layer: 3))
        }
        return Scene(
            layers: [Layer(image: sky, depth: 0), Layer(image: far, depth: 0.18), Layer(image: arches, depth: 0.45),
                     Layer(image: floor, depth: 1)],
            lights: lights, weather: .clear)
    }

    // MARK: Winter station

    private static func station() -> Scene {
        var sky = PixelImage(width: width, height: height)
        sky.gradient(rows: 0..<height, [0x1B2448, 0x2F3C68, 0x506090, 0x8494B8, 0xC0CCE0])
        var dice = Dice(seed: 53)
        sky.stars(40, below: 120, dice: &dice)

        var hills = PixelImage(width: width, height: height)
        hills.hills(base: 232, height: 80, color: Tint(0x6A7AA8), snow: Tint(0xD6E0F2), dice: &dice)
        hills.hills(base: 252, height: 52, color: Tint(0x48598A), snow: Tint(0xB4C4E4), dice: &dice)
        for x in stride(from: 8, to: width, by: 19) where dice.chance(0.7) {
            hills.pine(x: x + dice.int(-5...5), y: 250, height: 22 + dice.int(0...22), color: Tint(0x223458), snow: Tint(0xC8D6F0))
        }

        var platform = PixelImage(width: width, height: height)
        var lights: [Light] = []
        // A waiting train.
        let car = Ramp(0x7A3048)
        for x in stride(from: -20, to: width, by: 212) {
            platform.fill(x: x, y: 170, width: 204, height: 76, car[2])
            platform.fill(x: x, y: 164, width: 204, height: 8, Tint(0xD6E0F2))
            platform.fill(x: x, y: 232, width: 204, height: 14, car[1])
            platform.fill(x: x, y: 222, width: 204, height: 3, Tint(0xE6C25A))
            for w in stride(from: x + 14, to: x + 190, by: 34) {
                platform.fill(x: w, y: 184, width: 24, height: 28, car[0])
                platform.fill(x: w + 2, y: 186, width: 20, height: 24, Tint(0xFFD98E))
                platform.fill(x: w + 2, y: 186, width: 20, height: 6, Tint(0xFFF0C0))
                platform.fill(x: w + 11, y: 186, width: 2, height: 24, car[0])
            }
            for w in [x + 24, x + 56, x + 148, x + 180] {
                platform.disc(w, 250, 9, Tint(0x141428))
                platform.disc(w, 250, 3, Tint(0x6A7090))
            }
        }
        // Canopy.
        platform.fill(x: 0, y: 92, width: width, height: 10, Tint(0x2A2A46))
        platform.fill(x: 0, y: 86, width: width, height: 7, Tint(0xE4ECFA))
        for x in stride(from: 0, to: width, by: 7) {
            platform.fill(x: x, y: 102, width: 2, height: 3 + dice.int(0...7), Tint(0xC8D6F0))
        }
        for x in stride(from: 90, to: width, by: 184) {
            platform.fill(x: x, y: 102, width: 6, height: floorRow - 106, Tint(0x2A2A46))
            platform.line(x + 3, 126, x - 20, 102, Tint(0x2A2A46))
            platform.line(x + 3, 126, x + 26, 102, Tint(0x2A2A46))
            platform.fill(x: x - 7, y: 140, width: 20, height: 14, Tint(0x1A1A30))
            platform.fill(x: x - 4, y: 143, width: 14, height: 8, Tint(0xFFD98E))
            lights.append(Light(x: x + 3, y: 147, radius: 30, color: Tint(0xFFD98E, alpha: 40), layer: 2))
        }
        // The station clock shows the same three seconds to midnight.
        platform.fill(x: 317, y: 100, width: 3, height: 14, Tint(0x1A1A30))
        platform.clockFace(x: 318, y: 128, radius: 15)

        var floor = PixelImage(width: width, height: height)
        floor.tiles(top: floorRow - 4, base: Ramp(0x6E7490), rowHeight: 12, tileWidth: 26, dice: &dice)
        floor.fill(x: 0, y: floorRow - 6, width: width, height: 4, Tint(0xEDF3FF))
        floor.fill(x: 0, y: floorRow - 2, width: width, height: 2, Tint(0xE6B84C))
        for _ in 0..<240 {
            let x = dice.int(0...width - 6), y = dice.int(floorRow + 2...height - 4)
            floor.fill(x: x, y: y, width: dice.int(2...7), height: dice.int(1...2), Tint(0xE4ECFA).opacity(0.85))
        }
        return Scene(
            layers: [Layer(image: sky, depth: 0), Layer(image: hills, depth: 0.2), Layer(image: platform, depth: 0.6),
                     Layer(image: floor, depth: 1)],
            lights: lights, weather: .snow)
    }

    // MARK: Clockworks

    private static func clockworks() -> Scene {
        var wall = PixelImage(width: width, height: height)
        wall.gradient(rows: 0..<height, [0x120B18, 0x22121F, 0x3A1F25, 0x5A3026, 0x6E3E28])
        // The back of the great clock face, moonlight through it.
        wall.disc(320, 176, 96, Tint(0x2A1C30))
        wall.disc(320, 176, 90, Tint(0x8C7AA8))
        wall.disc(320, 176, 84, Tint(0xC9B8D8))
        for hour in 0..<12 {
            let a = Double(hour) / 12 * 2 * Double.pi
            let x0 = 320 + Int(sine(a) * 66), y0 = 176 - Int(cosine(a) * 66)
            let x1 = 320 + Int(sine(a) * 80), y1 = 176 - Int(cosine(a) * 80)
            wall.thickLine(x0, y0, x1, y1, 3, Tint(0x3A2A48))
        }
        wall.thickLine(320, 176, 320, 106, 3, Tint(0x2A1C30))
        wall.thickLine(320, 176, 291, 132, 4, Tint(0x2A1C30))
        wall.disc(320, 176, 7, Tint(0x2A1C30))

        var gears = PixelImage(width: width, height: height)
        let dim = Ramp(0x6A4430)
        for (x, y, r, teeth) in [(70, 74, 62, 16), (168, 168, 34, 11), (552, 96, 78, 20), (466, 196, 36, 12), (30, 214, 40, 12), (612, 222, 30, 10)] {
            gears.gear(x: x, y: y, radius: r, teeth: teeth, ramp: dim)
        }
        for x in [224, 414] {
            gears.fill(x: x, y: 0, width: 5, height: 214, dim[1])
            gears.disc(x + 2, 222, 16, dim[2])
            gears.disc(x - 2, 218, 7, dim[3])
        }

        var near = PixelImage(width: width, height: height)
        let brass = Ramp(0xB0782E)
        near.gear(x: -6, y: 262, radius: 56, teeth: 15, ramp: brass)
        near.gear(x: 646, y: 250, radius: 64, teeth: 17, ramp: brass)
        near.gear(x: 612, y: 10, radius: 40, teeth: 12, ramp: brass)
        near.gear(x: 34, y: 6, radius: 34, teeth: 11, ramp: brass)

        var floor = PixelImage(width: width, height: height)
        floor.fill(x: 0, y: floorRow - 4, width: width, height: height - floorRow + 4, Tint(0x2A1A22))
        floor.fill(x: 0, y: floorRow - 4, width: width, height: 3, brass[4])
        floor.fill(x: 0, y: floorRow - 1, width: width, height: 4, brass[2])
        floor.fill(x: 0, y: floorRow + 3, width: width, height: 2, brass[0])
        for row in stride(from: floorRow + 9, to: height, by: 8) {
            for x in stride(from: (row / 8 % 2) * 8, to: width, by: 16) {
                floor.fill(x: x, y: row, width: 9, height: 3, Tint(0x5A3C30))
                floor.fill(x: x + 1, y: row + 3, width: 9, height: 2, Tint(0x120B14))
            }
        }
        for x in stride(from: 16, to: width, by: 64) {
            floor.disc(x, floorRow + 2, 2, brass[4])
        }
        return Scene(
            layers: [Layer(image: wall, depth: 0.12), Layer(image: gears, depth: 0.4), Layer(image: near, depth: 0.8),
                     Layer(image: floor, depth: 1)],
            lights: [Light(x: 320, y: 176, radius: 110, color: Tint(0xC9B8FF, alpha: 30), layer: 0)],
            weather: .embers)
    }
}
