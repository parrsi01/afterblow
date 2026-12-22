import Foundation

/// A very small synthesiser: the waves and envelopes an old sound chip would have,
/// computed into plain sample buffers. No samples, nothing licensed, the same bytes on
/// every run.
public enum Synth {
    public static let sampleRate = 22_050.0

    enum Wave {
        case sine, triangle, saw
        /// A square wave; the number is how much of each cycle is high.
        case pulse(Double)
        /// Hiss, stepped at the note's frequency so low notes rumble.
        case noise
    }

    /// One voice: a wave that starts at `pitch`, slides to `end`, and dies away.
    static func voice(
        _ wave: Wave, pitch: Double, end: Double? = nil, length: Double, volume: Double = 1,
        attack: Double = 0.004, decay: Double? = nil, release: Double = 0.02, vibrato: Double = 0,
        seed: UInt32 = 1
    ) -> [Float] {
        let count = max(1, Int(length * sampleRate))
        var out = [Float](repeating: 0, count: count)
        var phase = 0.0
        var noise = seed &* 2_654_435_761 | 1
        var held = 1.0
        let target = end ?? pitch
        for index in 0..<count {
            let t = Double(index) / sampleRate
            let progress = Double(index) / Double(count)
            var frequency = pitch * pow(target / pitch, progress)
            if vibrato > 0 { frequency *= 1 + vibrato * sin(t * 38) * min(1, t * 6) }
            let previous = phase
            phase += frequency / sampleRate
            if phase >= 1 { phase -= phase.rounded(.down) }
            let value: Double
            switch wave {
            case .sine: value = sin(phase * 2 * .pi)
            case .triangle: value = 4 * abs(phase - 0.5) - 1
            case .saw: value = 2 * phase - 1
            case .pulse(let duty): value = phase < duty ? 1 : -1
            case .noise:
                if phase < previous || index == 0 {
                    noise ^= noise << 13
                    noise ^= noise >> 17
                    noise ^= noise << 5
                    held = Double(noise % 2001) / 1000 - 1
                }
                value = held
            }
            var envelope = min(1, t / max(attack, 0.000_1))
            if let decay { envelope *= exp(-t / decay) }
            envelope *= min(1, (length - t) / max(release, 0.000_1))
            out[index] = Float(value * envelope * volume)
        }
        return out
    }

    /// Adds `part` into `track` starting at `time`. With `wrapping`, what runs off the
    /// end comes back at the start, so a loop has no seam.
    static func add(_ part: [Float], to track: inout [Float], at time: Double, wrapping: Bool = false) {
        let start = Int((time * sampleRate).rounded())
        for (offset, sample) in part.enumerated() {
            var index = start + offset
            if wrapping {
                index %= track.count
            } else if index >= track.count {
                break
            }
            track[index] += sample
        }
    }

    static func mix(_ length: Double, _ parts: [(Double, [Float])]) -> [Float] {
        var track = [Float](repeating: 0, count: Int(length * sampleRate))
        for (time, part) in parts { add(part, to: &track, at: time) }
        return track
    }

    /// Scales so the loudest sample sits at `peak`.
    static func level(_ track: [Float], peak: Float) -> [Float] {
        let loudest = track.reduce(0) { max($0, abs($1)) }
        guard loudest > 0 else { return track }
        return track.map { $0 * peak / loudest }
    }

    /// A small echo, for the sounds that belong to the past.
    static func trail(_ track: [Float], delay: Double, keep: Float, repeats: Int) -> [Float] {
        let step = Int(delay * sampleRate)
        var out = track + [Float](repeating: 0, count: step * repeats)
        var gain = keep
        for index in 1...max(1, repeats) {
            for (offset, sample) in track.enumerated() { out[offset + step * index] += sample * gain }
            gain *= keep
        }
        return out
    }

    /// Frequency of a note by its MIDI number; 69 is the A above middle C.
    static func note(_ number: Int) -> Double {
        440 * pow(2, Double(number - 69) / 12)
    }
}
