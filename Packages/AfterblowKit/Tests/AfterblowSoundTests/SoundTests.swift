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
}
