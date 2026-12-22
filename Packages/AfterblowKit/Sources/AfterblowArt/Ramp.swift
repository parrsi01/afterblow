/// The shades of one material, from deep shadow to highlight.
///
/// Shadows lean towards violet and highlights towards warm yellow, which is what keeps
/// pixel art from looking like flat colour with black and white mixed in.
public struct Ramp: Sendable, Equatable {
    public let shades: [Tint]
    /// Seven finer steps of the same colour, darkest first, for smooth shading. The
    /// fourth is the colour itself.
    let tones: [Tint]
    /// Outline colour: nearly black, still carrying the material's hue.
    public let line: Tint

    public init(_ hex: UInt32) {
        let (h, s, v) = Ramp.hsv(Tint(hex))
        func shade(_ toward: Double, _ turn: Double, _ saturation: Double, _ value: Double) -> Tint {
            var hue = h
            var delta = toward - h
            if delta > 180 { delta -= 360 }
            if delta < -180 { delta += 360 }
            hue += max(-turn, min(turn, delta))
            return Ramp.rgb(hue, min(1, max(0, s * saturation + (s < 0.08 && toward == 260 ? 0.09 : 0))), min(1, max(0, value)))
        }
        shades = [
            shade(260, 26, 1.18, v * 0.48),
            shade(260, 14, 1.10, v * 0.72),
            Tint(hex),
            shade(48, 10, 0.86, v * 1.16 + 0.04),
            shade(48, 18, 0.62, v * 1.30 + 0.12),
        ]
        line = shade(262, 40, 1.25, v * 0.20 + 0.02)
        tones = [
            shade(258, 34, 1.24, v * 0.40),
            shade(258, 24, 1.18, v * 0.57),
            shade(258, 12, 1.09, v * 0.79),
            Tint(hex),
            shade(46, 8, 0.93, v * 1.10 + 0.04),
            shade(46, 14, 0.80, v * 1.20 + 0.09),
            shade(50, 22, 0.42, v * 1.30 + 0.22),
        ]
    }

    public subscript(index: Int) -> Tint { shades[max(0, min(4, index))] }

    /// The colour a garment takes in a fighter's second set. Coloured cloth moves round
    /// the colour wheel, dark neutrals take a teal cast, white stays white.
    public static func alternate(_ hex: UInt32) -> UInt32 {
        let (h, s, v) = hsv(Tint(hex))
        let tint: Tint
        if s >= 0.22 {
            tint = rgb(h + 150, s * 0.95, v)
        } else if v < 0.85 {
            tint = rgb(188, min(1, s + 0.36), min(1, v * 1.1 + 0.05))
        } else {
            return hex
        }
        return UInt32(tint.r) << 16 | UInt32(tint.g) << 8 | UInt32(tint.b)
    }


    static func hsv(_ t: Tint) -> (Double, Double, Double) {
        let r = Double(t.r) / 255, g = Double(t.g) / 255, b = Double(t.b) / 255
        let high = max(r, g, b), low = min(r, g, b), span = high - low
        var hue = 0.0
        if span > 0 {
            if high == r { hue = (g - b) / span }
            else if high == g { hue = (b - r) / span + 2 }
            else { hue = (r - g) / span + 4 }
            hue *= 60
            if hue < 0 { hue += 360 }
        }
        return (hue, high == 0 ? 0 : span / high, high)
    }

    static func rgb(_ hue: Double, _ s: Double, _ v: Double) -> Tint {
        var h = hue.truncatingRemainder(dividingBy: 360)
        if h < 0 { h += 360 }
        let c = v * s
        let x = c * (1 - abs((h / 60).truncatingRemainder(dividingBy: 2) - 1))
        let m = v - c
        let (r, g, b): (Double, Double, Double)
        switch Int(h / 60) {
        case 0: (r, g, b) = (c, x, 0)
        case 1: (r, g, b) = (x, c, 0)
        case 2: (r, g, b) = (0, c, x)
        case 3: (r, g, b) = (0, x, c)
        case 4: (r, g, b) = (x, 0, c)
        default: (r, g, b) = (c, 0, x)
        }
        func byte(_ value: Double) -> UInt8 { UInt8(max(0, min(255, ((value + m) * 255).rounded()))) }
        return Tint(byte(r), byte(g), byte(b))
    }
}
