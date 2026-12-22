public enum Track: String, CaseIterable, Sendable {
    /// Menus and story.
    case tollhaven
    /// Most fights.
    case afterblow
    /// The clockworks and its keeper.
    case midnight
}

extension Synth {
    /// A loop: eight bars, with tails that run over the end wrapped to the start.
    public static func music(_ track: Track) -> [Float] {
        switch track {
        case .tollhaven: tollhaven()
        case .afterblow: afterblow()
        case .midnight: midnight()
        }
    }

    public static func beatsPerMinute(_ track: Track) -> Double {
        switch track {
        case .tollhaven: 84
        case .afterblow: 140
        case .midnight: 120
        }
    }

    private static func loop(_ track: Track, bars: Int = 8, _ build: (inout [Float], Double) -> Void) -> [Float] {
        let beat = 60 / beatsPerMinute(track)
        var buffer = [Float](repeating: 0, count: Int((Double(bars * 4) * beat * sampleRate).rounded()))
        build(&buffer, beat)
        return buffer
    }

    private static func tollhaven() -> [Float] {
        // A minor, unhurried: a clock that has stopped and a city waiting.
        let chords: [[Int]] = [
            [57, 60, 64], [53, 57, 60], [48, 55, 64], [55, 59, 62],
            [57, 60, 64], [53, 57, 60], [50, 57, 65], [52, 56, 59],
        ]
        let melody: [(Double, Int, Double)] = [
            (0, 76, 2), (2, 72, 2), (4, 69, 3), (8, 67, 1.5), (9.5, 72, 2.5), (12, 71, 3),
            (16, 76, 2), (18, 79, 2), (20, 77, 3), (24, 74, 1.5), (25.5, 72, 2.5), (28, 71, 4),
        ]
        return level(loop(.tollhaven) { buffer, beat in
            for (bar, chord) in chords.enumerated() {
                let start = Double(bar * 4) * beat
                add(voice(.triangle, pitch: note(chord[0] - 12), length: beat * 4, volume: 0.5,
                          attack: 0.05, release: 0.3), to: &buffer, at: start, wrapping: true)
                for step in 0..<8 {
                    let number = chord[[0, 1, 2, 1][step % 4]] + 12
                    add(voice(.pulse(0.125), pitch: note(number), length: beat * 0.5, volume: 0.13, decay: 0.22),
                        to: &buffer, at: start + Double(step) * beat / 2, wrapping: true)
                }
            }
            for (time, number, length) in melody {
                let part = voice(.pulse(0.5), pitch: note(number), length: length * beat, volume: 0.2,
                                 attack: 0.03, decay: length * beat * 0.9, release: 0.2, vibrato: 0.007)
                add(part, to: &buffer, at: time * beat, wrapping: true)
                add(part.map { $0 * 0.35 }, to: &buffer, at: time * beat + beat * 0.75, wrapping: true)
            }
        }, peak: 0.55)
    }

    private static func drums(
        into buffer: inout [Float], beat: Double, bars: Int, kicks: [Double], snares: [Double], hats: Double
    ) {
        let kick = voice(.triangle, pitch: 150, end: 45, length: 0.16, volume: 1, decay: 0.08)
        let snare = voice(.noise, pitch: 4200, length: 0.14, volume: 0.42, decay: 0.045)
        let hat = voice(.noise, pitch: 11_000, length: 0.04, volume: 0.16, decay: 0.014)
        for bar in 0..<bars {
            let start = Double(bar * 4) * beat
            for time in kicks { add(kick, to: &buffer, at: start + time * beat, wrapping: true) }
            for time in snares { add(snare, to: &buffer, at: start + time * beat, wrapping: true) }
            var time = 0.0
            while time < 4 {
                add(hat, to: &buffer, at: start + time * beat, wrapping: true)
                time += hats
            }
        }
    }

    private static func afterblow() -> [Float] {
        // E minor with a galloping bass.
        let roots = [40, 40, 36, 38, 40, 40, 43, 35]
        let riff: [(Double, Int, Double)] = [
            (0, 76, 0.5), (0.75, 74, 0.25), (1, 71, 1), (2.5, 74, 0.5), (3, 76, 1),
            (4, 79, 0.75), (4.75, 78, 0.75), (5.5, 76, 0.5), (6, 71, 2),
            (8, 72, 0.5), (8.75, 74, 0.25), (9, 76, 1), (10.5, 72, 0.5), (11, 71, 1),
            (12, 74, 1.5), (13.5, 78, 0.5), (14, 81, 2),
        ]
        return level(loop(.afterblow) { buffer, beat in
            for (bar, root) in roots.enumerated() {
                let start = Double(bar * 4) * beat
                for quarter in 0..<4 {
                    for (offset, octave, length) in [(0.0, 0, 0.45), (0.5, 0, 0.22), (0.75, 12, 0.22)] {
                        add(voice(.triangle, pitch: note(root + octave), length: length * beat, volume: 0.55,
                                  release: 0.02), to: &buffer, at: start + (Double(quarter) + offset) * beat, wrapping: true)
                    }
                }
                // Off-beat chord stabs.
                for time in [1.5, 3.5] {
                    for interval in [24, 27, 31] {
                        add(voice(.pulse(0.25), pitch: note(root + interval), length: beat * 0.3, volume: 0.07, decay: 0.1),
                            to: &buffer, at: start + time * beat, wrapping: true)
                    }
                }
            }
            for pass in 0..<2 {
                for (time, number, length) in riff {
                    add(voice(.pulse(pass == 0 ? 0.25 : 0.5), pitch: note(number), length: length * beat, volume: 0.17,
                              decay: max(0.12, length * beat), vibrato: length >= 1 ? 0.008 : 0),
                        to: &buffer, at: (Double(pass * 16) + time) * beat, wrapping: true)
                }
            }
            drums(into: &buffer, beat: beat, bars: 8, kicks: [0, 1.75, 2], snares: [1, 3], hats: 0.5)
        }, peak: 0.6)
    }

    private static func midnight() -> [Float] {
        // D minor over a tick and a tock, with a bell every other bar.
        let roots = [38, 38, 34, 33, 38, 38, 31, 33]
        let line: [(Double, Int, Double)] = [
            (0, 74, 1.5), (1.5, 77, 0.5), (2, 81, 2), (4, 79, 1), (5, 77, 1), (6, 76, 2),
            (8, 74, 1.5), (9.5, 70, 0.5), (10, 74, 2), (12, 73, 3), (15, 76, 1),
        ]
        return level(loop(.midnight) { buffer, beat in
            for (bar, root) in roots.enumerated() {
                let start = Double(bar * 4) * beat
                for eighth in 0..<8 {
                    add(voice(.pulse(0.5), pitch: note(root + (eighth % 4 == 2 ? 12 : 0)), length: beat * 0.4,
                              volume: 0.2, decay: 0.16), to: &buffer, at: start + Double(eighth) * beat / 2, wrapping: true)
                }
                for quarter in 0..<4 {
                    add(voice(.noise, pitch: quarter % 2 == 0 ? 9000 : 6200, length: 0.03, volume: 0.35, decay: 0.01),
                        to: &buffer, at: start + Double(quarter) * beat, wrapping: true)
                }
                if bar % 2 == 0 {
                    add(voice(.sine, pitch: note(root + 36), length: beat * 4, volume: 0.22, decay: beat * 1.4),
                        to: &buffer, at: start, wrapping: true)
                    add(voice(.sine, pitch: note(root + 36) * 2.76, length: beat * 2, volume: 0.08, decay: beat * 0.5),
                        to: &buffer, at: start, wrapping: true)
                }
            }
            for pass in 0..<2 {
                for (time, number, length) in line {
                    add(voice(.triangle, pitch: note(number), length: length * beat, volume: 0.36,
                              attack: 0.02, release: 0.1, vibrato: 0.009),
                        to: &buffer, at: (Double(pass * 16) + time) * beat, wrapping: true)
                }
            }
            drums(into: &buffer, beat: beat, bars: 8, kicks: [0, 2.5], snares: [2], hats: 1)
        }, peak: 0.6)
    }
}
