public enum SoundEffect: String, CaseIterable, Sendable {
    case select, confirm, back
    case swing, light, heavy, block, counter, clash
    case jump, land, knockdown
    case special, launch, surge, echo, warp, denied
    case pickup, heal, meow, sting, slow
    case bell, fight, knockout, victory, defeat
}

extension Synth {
    public static func effect(_ effect: SoundEffect) -> [Float] {
        switch effect {
        case .select:
            return level(voice(.pulse(0.25), pitch: note(81), length: 0.06, decay: 0.03), peak: 0.35)
        case .confirm:
            return level(mix(0.2, [
                (0, voice(.pulse(0.25), pitch: note(76), length: 0.08, decay: 0.05)),
                (0.07, voice(.pulse(0.25), pitch: note(83), length: 0.12, decay: 0.07)),
            ]), peak: 0.4)
        case .back:
            return level(voice(.pulse(0.25), pitch: note(72), end: note(64), length: 0.1, decay: 0.07), peak: 0.35)
        case .swing:
            return level(voice(.noise, pitch: 2600, end: 900, length: 0.09, attack: 0.02, decay: 0.05), peak: 0.22)
        case .light:
            return level(mix(0.12, [
                (0, voice(.noise, pitch: 5200, end: 1800, length: 0.07, decay: 0.025)),
                (0, voice(.pulse(0.5), pitch: 210, end: 90, length: 0.09, decay: 0.04)),
            ]), peak: 0.62)
        case .heavy:
            return level(mix(0.26, [
                (0, voice(.noise, pitch: 3400, end: 500, length: 0.18, decay: 0.06)),
                (0, voice(.triangle, pitch: 170, end: 42, length: 0.24, volume: 1.5, decay: 0.11)),
            ]), peak: 0.85)
        case .block:
            return level(mix(0.12, [
                (0, voice(.pulse(0.12), pitch: 1180, end: 940, length: 0.07, decay: 0.03)),
                (0, voice(.noise, pitch: 8000, length: 0.03, volume: 0.6, decay: 0.012)),
            ]), peak: 0.45)
        case .counter:
            return level(mix(0.34, [
                (0, voice(.pulse(0.25), pitch: note(88), length: 0.1, decay: 0.06)),
                (0.05, voice(.pulse(0.25), pitch: note(95), length: 0.28, decay: 0.12, vibrato: 0.01)),
                (0, voice(.noise, pitch: 7000, length: 0.05, decay: 0.02)),
            ]), peak: 0.6)
        case .clash:
            return level(mix(0.2, [
                (0, voice(.pulse(0.5), pitch: 620, end: 1500, length: 0.1, decay: 0.05)),
                (0, voice(.noise, pitch: 6000, length: 0.14, decay: 0.05)),
            ]), peak: 0.55)
        case .jump:
            return level(voice(.pulse(0.5), pitch: 220, end: 520, length: 0.12, decay: 0.09), peak: 0.22)
        case .land:
            return level(voice(.noise, pitch: 900, end: 300, length: 0.08, decay: 0.03), peak: 0.28)
        case .knockdown:
            return level(mix(0.3, [
                (0, voice(.noise, pitch: 1200, end: 200, length: 0.22, decay: 0.08)),
                (0, voice(.triangle, pitch: 90, end: 36, length: 0.28, decay: 0.14)),
            ]), peak: 0.7)
        case .special:
            return level(mix(0.3, [
                (0, voice(.pulse(0.25), pitch: note(64), end: note(88), length: 0.18, decay: 0.2)),
                (0.04, voice(.triangle, pitch: note(52), end: note(76), length: 0.22, decay: 0.2)),
            ]), peak: 0.42)
        case .launch:
            return level(mix(0.22, [
                (0, voice(.noise, pitch: 900, end: 4200, length: 0.16, attack: 0.03, decay: 0.09)),
                (0, voice(.sine, pitch: 320, end: 760, length: 0.14, decay: 0.09)),
            ]), peak: 0.35)
        case .surge:
            let notes = [57, 64, 69, 73, 76, 81, 85, 88]
            var parts = notes.enumerated().map { index, number in
                (Double(index) * 0.045, voice(.pulse(0.25), pitch: note(number), length: 0.16, decay: 0.12))
            }
            parts.append((0, voice(.noise, pitch: 400, end: 5000, length: 0.5, volume: 0.5, attack: 0.3, release: 0.1)))
            parts.append((0.36, voice(.triangle, pitch: note(45), length: 0.4, volume: 1.4, decay: 0.3)))
            return level(mix(0.8, parts), peak: 0.75)
        case .echo:
            // Something from three seconds ago, coming back.
            let call = mix(0.26, [
                (0, voice(.sine, pitch: note(81), end: note(69), length: 0.24, attack: 0.06, decay: 0.2)),
                (0, voice(.pulse(0.125), pitch: note(57), end: note(69), length: 0.24, volume: 0.45, attack: 0.1, decay: 0.3)),
            ])
            return level(trail(call, delay: 0.11, keep: 0.55, repeats: 3), peak: 0.55)
        case .warp:
            return level(mix(0.22, [
                (0, voice(.sine, pitch: 1500, end: 180, length: 0.2, decay: 0.16, vibrato: 0.06)),
            ]), peak: 0.4)
        case .denied:
            return level(mix(0.18, [
                (0, voice(.pulse(0.5), pitch: 150, length: 0.06)),
                (0.08, voice(.pulse(0.5), pitch: 130, length: 0.08)),
            ]), peak: 0.3)
        case .pickup:
            return level(mix(0.24, [
                (0, voice(.pulse(0.25), pitch: note(79), length: 0.07, decay: 0.05)),
                (0.06, voice(.pulse(0.25), pitch: note(84), length: 0.07, decay: 0.05)),
                (0.12, voice(.pulse(0.25), pitch: note(91), length: 0.12, decay: 0.07)),
            ]), peak: 0.45)
        case .heal:
            return level(mix(0.36, [72, 76, 79, 84].enumerated().map { index, number in
                (Double(index) * 0.06, voice(.triangle, pitch: note(number), length: 0.18, decay: 0.12))
            }), peak: 0.5)
        case .meow:
            // Up, and down again: the mouth opens and closes on the way.
            return level(mix(0.46, [
                (0, voice(.saw, pitch: 520, end: 860, length: 0.16, volume: 0.5, attack: 0.05, release: 0.004)),
                (0.156, voice(.saw, pitch: 860, end: 560, length: 0.26, volume: 0.5, release: 0.1, vibrato: 0.012)),
                (0, voice(.sine, pitch: 1040, end: 2580, length: 0.16, volume: 0.6, attack: 0.05, release: 0.004)),
                (0.156, voice(.sine, pitch: 2580, end: 1120, length: 0.24, volume: 0.6, release: 0.1, vibrato: 0.012)),
            ]), peak: 0.5)
        case .sting:
            return level(mix(0.16, [
                (0, voice(.pulse(0.125), pitch: 2300, end: 1500, length: 0.05, decay: 0.03)),
                (0.05, voice(.pulse(0.125), pitch: 2700, end: 1700, length: 0.05, volume: 0.8, decay: 0.03)),
                (0, voice(.noise, pitch: 7000, end: 3000, length: 0.08, volume: 0.6, decay: 0.03)),
            ]), peak: 0.42)
        case .slow:
            // A clock that is running down.
            var parts: [(Double, [Float])] = []
            for (time, pitch) in [(0.0, 1500.0), (0.11, 1200), (0.25, 960), (0.43, 770), (0.66, 615)] {
                parts.append((time, voice(.triangle, pitch: pitch, length: 0.05, volume: 1.2, decay: 0.02)))
                parts.append((time, voice(.noise, pitch: pitch * 4, length: 0.03, volume: 0.4, decay: 0.01)))
            }
            parts.append((0, voice(.sine, pitch: 420, end: 105, length: 0.78, volume: 0.55, attack: 0.05, release: 0.2)))
            return level(mix(0.82, parts), peak: 0.5)
        case .bell:
            return level(mix(0.7, [
                (0, voice(.sine, pitch: note(76), length: 0.7, decay: 0.25)),
                (0, voice(.sine, pitch: note(76) * 2.76, length: 0.45, volume: 0.45, decay: 0.12)),
                (0, voice(.sine, pitch: note(76) * 5.4, length: 0.2, volume: 0.2, decay: 0.05)),
            ]), peak: 0.55)
        case .fight:
            return level(mix(0.42, [
                (0, voice(.pulse(0.25), pitch: note(69), length: 0.09, decay: 0.08)),
                (0.09, voice(.pulse(0.25), pitch: note(69), length: 0.09, decay: 0.08)),
                (0.18, voice(.pulse(0.25), pitch: note(76), length: 0.24, decay: 0.16, vibrato: 0.012)),
                (0.18, voice(.triangle, pitch: note(52), length: 0.24, volume: 1.2, decay: 0.2)),
            ]), peak: 0.6)
        case .knockout:
            return level(mix(1.0, [
                (0, voice(.noise, pitch: 2400, end: 120, length: 0.7, decay: 0.22)),
                (0, voice(.triangle, pitch: 190, end: 30, length: 0.9, volume: 1.6, decay: 0.4)),
                (0, voice(.pulse(0.5), pitch: 110, end: 40, length: 0.5, volume: 0.5, decay: 0.2)),
            ]), peak: 0.9)
        case .victory:
            let tune: [(Double, Int, Double)] = [
                (0, 69, 0.12), (0.13, 73, 0.12), (0.26, 76, 0.12), (0.39, 81, 0.3), (0.72, 78, 0.12), (0.85, 81, 0.6),
            ]
            var parts = tune.map { time, number, length in
                (time, voice(.pulse(0.25), pitch: note(number), length: length, decay: length, vibrato: 0.008))
            }
            parts.append((0.39, voice(.triangle, pitch: note(57), length: 1.0, decay: 0.8)))
            return level(mix(1.5, parts), peak: 0.55)
        case .defeat:
            let tune: [(Double, Int, Double)] = [(0, 69, 0.28), (0.3, 65, 0.28), (0.6, 62, 0.3), (0.92, 57, 0.7)]
            return level(mix(1.65, tune.map { time, number, length in
                (time, voice(.triangle, pitch: note(number), length: length, decay: length, vibrato: 0.01))
            }), peak: 0.55)
        }
    }
}
