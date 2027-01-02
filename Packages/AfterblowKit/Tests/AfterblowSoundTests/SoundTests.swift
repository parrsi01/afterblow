import AfterblowEngine
import Foundation
import Testing
@testable import AfterblowSound

@Suite("Sound")
struct SoundTests {
    @Test(arguments: SoundEffect.allCases)
    func everyEffectIsShortAudibleAndInRange(effect: SoundEffect) {
        let samples = Synth.effect(effect)
        let seconds = Double(samples.count) / Synth.sampleRate
        let peak = samples.reduce(0) { max($0, abs($1)) }
        #expect(seconds > 0.04 && seconds < 2)
        #expect(peak > 0.1 && peak <= 0.95)
        #expect(samples == Synth.effect(effect))
    }

    @Test(arguments: Track.allCases)
    func musicLoopsAWholeNumberOfBars(track: Track) {
        let samples = Synth.music(track)
        let beats = Double(samples.count) / Synth.sampleRate * Synth.beatsPerMinute(track) / 60
        #expect(abs(beats - 32) < 0.01)
        let peak = samples.reduce(0) { max($0, abs($1)) }
        #expect(peak > 0.4 && peak <= 0.65)
        // The join between the end and the start is no bigger a step than any other.
        let steps = zip(samples, samples.dropFirst()).map { abs($1 - $0) }
        #expect(abs(samples[0] - samples[samples.count - 1]) <= (steps.max() ?? 0))
    }

    /// Whole fights, mixed the way the phone does it. The loudest moment must stay below what
    /// a speaker can do, or it crackles exactly when it matters.
    @Test func nothingCracklesInTheBusiestFights() {
        let effects = Dictionary(uniqueKeysWithValues: SoundEffect.allCases.map { ($0, Synth.effect($0)) })
        let music = Synth.music(.afterblow)
        let perTick = Synth.sampleRate / 60
        for seed in 1...12 as ClosedRange<UInt64> {
            var match = Match(setup: MatchSetup(
                first: FighterID.allCases[Int(seed * 3) % 20], second: FighterID.allCases[Int(seed * 7 + 5) % 20], seed: seed))
            var pilots = [Pilot(skill: .hard, seed: seed), Pilot(skill: .hard, seed: seed &+ 5)]
            var started: [SoundEffect: Int] = [:], tick = 0
            var voices: [(start: Int, samples: [Float], volume: Float)] = []
            var peak: Float = 0
            while match.phase != .matchOver, tick < 20_000 {
                match.step([pilots[0].input(side: 0, match: match), pilots[1].input(side: 1, match: match)])
                let now = Int(Double(tick) * perTick)
                for cue in match.events.compactMap({ $0.cue(in: match) }) {
                    if let last = started[cue.effect], Double(tick - last) / 60 < Mix.gap { continue }
                    started[cue.effect] = tick
                    voices.append((now, effects[cue.effect]!, cue.volume * Mix.effects))
                    if voices.count > Mix.voices { voices.removeFirst() }
                }
                voices.removeAll { $0.start + $0.samples.count <= now }
                // Every third sample is close enough for waves this slow, and three times as fast.
                for sample in stride(from: now, to: Int(Double(tick + 1) * perTick), by: 3) {
                    var sum = music[sample % music.count] * Mix.music
                    for voice in voices where sample - voice.start < voice.samples.count {
                        sum += voice.samples[sample - voice.start] * voice.volume
                    }
                    peak = max(peak, abs(sum))
                }
                tick += 1
            }
            #expect(peak < 1, "seed \(seed) peaks at \(peak)")
        }
    }
}

private let folder = ProcessInfo.processInfo.environment["AFTERBLOW_SOUNDS"]

/// Every effect and track as raw samples, 32-bit floats, for `Tools/film.py` and for listening.
@Test(.enabled(if: folder != nil))
func writeSounds() throws {
    let folder = URL(fileURLWithPath: folder!, isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    func write(_ samples: [Float], _ name: String) throws {
        try samples.withUnsafeBytes { try Data($0).write(to: folder.appendingPathComponent("\(name).f32")) }
    }
    for effect in SoundEffect.allCases { try write(Synth.effect(effect), effect.rawValue) }
    for track in Track.allCases { try write(Synth.music(track), "music-\(track.rawValue)") }
}
