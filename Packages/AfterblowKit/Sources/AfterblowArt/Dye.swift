import AfterblowEngine
import Foundation

/// Works out the colour sets that were not rendered.
///
/// Every drawing of a fighter comes with two palettes for the same pixels, one rendered in
/// the first colours and one in the second. What changes between the two is cloth; what
/// stays is skin, hair, metal and wood. That is enough to dye the clothes any number of
/// times without shipping another pixel.
enum Dye {
    /// One palette for each of `ColorSet.allCases`, from the two that were rendered.
    static func palettes(first: [UInt32], second: [UInt32], for id: FighterID) -> [[UInt32]] {
        let threads = weave(first, second, for: id)
        return ColorSet.allCases.map { set in
            switch set {
            case .first: first
            case .second: second
            default: threads.map { dyed($0, set, accent: Tint(FighterArt.accent(id, colors: set))) }
            }
        }
    }

    private static func dyed(_ thread: Thread, _ set: ColorSet, accent: Tint) -> UInt32 {
        // Number 0 is the empty pixel.
        guard thread.alpha > 0 else { return 0 }
        guard thread.alpha == 255 else {
            // The see-through ones are the light a blow leaves behind: the set's own colour,
            // as bright as it was.
            let light = min(thread.color.r, thread.color.g, thread.color.b)
            var tint = Color(accent).mixed(with: Color(1, 1, 1), light).tint
            tint.a = thread.alpha
            return tint.packed
        }
        return dyed(thread, set).tint.packed
    }

    private static func dyed(_ thread: Thread, _ set: ColorSet) -> Color {
        let light = thread.light
        switch set {
        case .first, .second:
            return thread.color
        case .midnight:
            let cloth = Ramp.navy[thread.shade].mixed(with: Ramp.brass[thread.shade], thread.trim)
            // White things look as they do by moonlight.
            return thread.color.mixed(with: cloth, thread.cloth).mixed(with: Ramp.silver[light], thread.pale)
        case .candy:
            let cloth = Ramp.pink[thread.shade].mixed(with: Ramp.mint[thread.shade], thread.trim)
            return thread.color.mixed(with: cloth, thread.cloth)
        case .ink:
            return Ramp.paper[(light - 0.06) * 1.22].mixed(with: Ramp.red[thread.shade], thread.trim)
        case .phosphor:
            // Half of it in six plain steps, the way an old screen had only a few.
            let bright = pow(min(1, light * 1.12), 0.85)
            return Ramp.phosphor[(bright * 6).rounded() / 6 * 0.5 + bright * 0.5]
        case .gold:
            return Ramp.gold[light * 1.08]
        case .frozen:
            return Ramp.ice[light * 1.1 + 0.02]
        }
    }

    // MARK: Telling cloth from the rest

    /// What one entry of a palette is.
    private struct Thread {
        var color: Color
        var alpha: UInt8
        var light: Double
        /// 1 for cloth, 0 for what keeps its colour in every set.
        var cloth: Double
        /// 1 for cloth of another colour than most of what the fighter wears.
        var trim: Double
        /// 1 for white things that are not cloth: gloves, hair, a shirt front.
        var pale: Double
        /// From 0 in the dark to 1 in full light, whatever colour the cloth is.
        var shade: Double
    }

    private static func weave(_ first: [UInt32], _ second: [UInt32], for id: FighterID) -> [Thread] {
        let main = mainHue(id) / 360
        let colors = first.map { Color(Tint(packed: $0)) }, others = second.map { Color(Tint(packed: $0)) }
        let tones = colors.map(\.tone), lights = colors.map(\.light)
        let changes = zip(colors, others).map { smooth(0.03, 0.14, $0.distance(to: $1)) }
        let whole = first.map { $0 >> 24 == 255 }
        // Cloth is known by its second colour, because white cloth has none in the first set.
        let stuff = first.indices.map { changes[$0] > 0.5 ? others[$0].tone : tones[$0] }
        let solid = first.indices.filter { whole[$0] }
        return first.indices.map { i in
            let tone = tones[i], change = changes[i], isGrey = stuff[i].saturation < 0.2
            // The brightest entry of the same stuff tells how much light falls on this one.
            var bright = tone.value, lit = lights[i]
            for j in solid where whole[i] && (changes[j] > 0.5) == (change > 0.5) {
                guard isGrey ? stuff[j].saturation < 0.2
                    : stuff[j].saturation >= 0.2 && gap(stuff[j].hue, stuff[i].hue) < 0.05 else { continue }
                bright = max(bright, tones[j].value)
                lit = max(lit, lights[j])
            }
            let share = 0.5 * tone.value / max(bright, 0.001) + 0.5 * lights[i] / max(lit, 0.001)
            let pale = (1 - smooth(0.10, 0.24, tone.saturation)) * smooth(0.35, 0.6, tone.value)
            // White cloth may have caught a little colour from what is next to it.
            let white = (1 - smooth(0.30, 0.45, tone.saturation)) * smooth(0.55, 0.8, tone.value) * change
            return Thread(
                color: colors[i], alpha: UInt8(first[i] >> 24), light: lights[i], cloth: change,
                trim: smooth(0.06, 0.085, gap(tone.hue, main)) * smooth(0.2, 0.36, tone.saturation) * change * (1 - white),
                pale: pale * (1 - change),
                // Black boots stay darker than a yellow coat. White hardly has shadows, so it
                // would come out too bright.
                shade: share * (0.42 + 0.58 * smooth(0.22, 0.6, bright)) * (1 - 0.14 * white))
        }
    }

    /// The colour, in degrees round the wheel, of most of what somebody wears in the first set.
    private static func mainHue(_ id: FighterID) -> Double {
        switch id {
        case .juno: 225
        case .bram: 35
        case .sable: 275
        case .rook: 225
        case .mika: 255
        case .ines: 255
        case .tobias: 45
        case .vesper: 265
        case .kato: 35
        case .nova: 235
        case .wen: 105
        case .dex: 220
        case .ysolde: 355
        case .bolt: 225
        case .odile: 222
        case .pim: 145
        case .ash: 38
        case .silas: 215
        case .lumen: 185
        case .warden: 255
        }
    }

    // MARK: Arithmetic

    private struct Color {
        var r: Double, g: Double, b: Double

        init(_ r: Double, _ g: Double, _ b: Double) { (self.r, self.g, self.b) = (r, g, b) }
        init(_ tint: Tint) { self.init(Double(tint.r) / 255, Double(tint.g) / 255, Double(tint.b) / 255) }

        var tint: Tint {
            func byte(_ x: Double) -> UInt8 { UInt8((min(1, max(0, x)) * 255).rounded()) }
            return Tint(byte(r), byte(g), byte(b))
        }

        var light: Double { 0.299 * r + 0.587 * g + 0.114 * b }

        func mixed(with other: Color, _ amount: Double) -> Color {
            Color(r + (other.r - r) * amount, g + (other.g - g) * amount, b + (other.b - b) * amount)
        }

        func distance(to other: Color) -> Double { max(abs(r - other.r), abs(g - other.g), abs(b - other.b)) }

        var tone: (hue: Double, saturation: Double, value: Double) {
            let most = max(r, g, b), span = most - min(r, g, b)
            guard span > 0.000_001 else { return (0, 0, most) }
            var hue = most == r ? (g - b) / span : most == g ? 2 + (b - r) / span : 4 + (r - g) / span
            if hue < 0 { hue += 6 }
            return (hue / 6, span / most, most)
        }
    }

    /// A row of colours from dark to light.
    private struct Ramp {
        let stops: [(at: Double, color: Color)]

        init(_ stops: (Double, UInt32)...) { self.stops = stops.map { ($0, Color(Tint($1))) } }

        subscript(_ place: Double) -> Color {
            guard let first = stops.first, place > first.at else { return stops[0].color }
            for (low, high) in zip(stops, stops.dropFirst()) where place <= high.at {
                return low.color.mixed(with: high.color, (place - low.at) / (high.at - low.at))
            }
            return stops[stops.count - 1].color
        }

        static let navy = Ramp((0, 0x05050F), (0.25, 0x0B1030), (0.5, 0x141F54), (0.72, 0x1F3178), (0.88, 0x2E489C), (1, 0x5876CC))
        static let brass = Ramp((0, 0x1E0F08), (0.25, 0x6A3E12), (0.5, 0xBE7C1C), (0.72, 0xEEB034), (0.88, 0xFFD868), (1, 0xFFF6CF))
        static let silver = Ramp((0, 0x070817), (0.3, 0x2A3568), (0.6, 0x8C9CD0), (0.85, 0xD4DEFA), (1, 0xFAFCFF))
        static let pink = Ramp((0, 0x2A0E26), (0.25, 0x7A2C5A), (0.5, 0xCC5088), (0.72, 0xF874A8), (0.88, 0xFF9CC4), (1, 0xFFD8E8))
        static let mint = Ramp((0, 0x0A2426), (0.25, 0x1E6260), (0.5, 0x34AC92), (0.72, 0x60DEB6), (0.88, 0x98F4D2), (1, 0xE2FFF2))
        static let paper = Ramp((0, 0x0A080E), (0.2, 0x211E28), (0.42, 0x5C5762), (0.6, 0xA8A19E), (0.78, 0xE4DCCE), (1, 0xFFFBF0))
        static let red = Ramp((0, 0x16030A), (0.3, 0x580816), (0.55, 0xA81222), (0.78, 0xE0202E), (0.92, 0xFF4840), (1, 0xFF9080))
        static let phosphor = Ramp((0, 0x03100A), (0.2, 0x0B3A20), (0.42, 0x178040), (0.66, 0x46D65C), (0.86, 0xB0FF8A), (1, 0xF4FFDC))
        /// Metal: a second dark band below the brightest one.
        static let gold = Ramp(
            (0, 0x160804), (0.12, 0x3E1C0A), (0.28, 0x8A4A10), (0.42, 0xD08A1A), (0.52, 0xFFC43C), (0.6, 0xF0A828), (0.74, 0xFFD656),
            (0.88, 0xFFF2A6), (1, 0xFFFFF0))
        static let ice = Ramp((0, 0x081030), (0.18, 0x1A3876), (0.4, 0x3C80CC), (0.62, 0x84CCF4), (0.8, 0xC8F0FF), (1, 0xFFFFFF))
    }

    /// How far apart two places on the colour wheel are, once round being 1.
    private static func gap(_ a: Double, _ b: Double) -> Double {
        let far = abs(a - b)
        return min(far, 1 - far)
    }

    /// 0 below `low`, 1 above `high` and a soft slope between them.
    private static func smooth(_ low: Double, _ high: Double, _ x: Double) -> Double {
        let t = min(1, max(0, (x - low) / (high - low)))
        return t * t * (3 - 2 * t)
    }
}
