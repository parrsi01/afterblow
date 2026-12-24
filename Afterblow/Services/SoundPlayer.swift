import AfterblowSound
import AVFAudio

/// Plays the effects and loops the music.
///
/// Everything is synthesised at launch and played from memory, so a button is heard the
/// moment it is pressed. The session is `ambient`: the ring switch silences the game,
/// and music from other apps keeps playing.
@MainActor
final class SoundPlayer {
    var areEffectsEnabled = true
    var isMusicEnabled = true {
        didSet { if isMusicEnabled != oldValue { updateMusic() } }
    }

    private let engine = AVAudioEngine()
    private let effectMixer = AVAudioMixerNode()
    private let musicPlayer = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: Synth.sampleRate, channels: 1)!
    private var voices: [AVAudioPlayerNode] = []
    private var nextVoice = 0
    private var started: [SoundEffect: TimeInterval] = [:]
    private var effects: [SoundEffect: AVAudioPCMBuffer] = [:]
    private var songs: [Track: AVAudioPCMBuffer] = [:]
    private var wanted: Track?
    private var playing: Track?
    private var isReady = false
    private var isActive = false
    private var attempts = 0
    private var observers: [any NSObjectProtocol] = []

    // MARK: Lifecycle

    /// The game is playable before this finishes, and stays playable if it fails.
    func prepare() async {
        guard !isReady else { return }
        let made = await Task.detached(priority: .userInitiated) {
            SoundEffect.allCases.map { ($0, Synth.effect($0)) }
        }.value
        for (effect, samples) in made { effects[effect] = buffer(samples) }

        // The session first: the output takes its format from it.
        await Self.configureSession()
        engine.attach(effectMixer)
        engine.attach(musicPlayer)
        engine.connect(effectMixer, to: engine.mainMixerNode, format: format)
        engine.connect(musicPlayer, to: engine.mainMixerNode, format: format)
        musicPlayer.volume = Mix.music
        effectMixer.outputVolume = Mix.effects
        for _ in 0..<Mix.voices {
            let voice = AVAudioPlayerNode()
            engine.attach(voice)
            engine.connect(voice, to: effectMixer, format: format)
            voices.append(voice)
        }
        observeSystem()
        isReady = true
        start()
    }

    /// Call when the app comes to the foreground.
    func activate() {
        isActive = true
        guard isReady, !engine.isRunning else { return }
        Task {
            await Self.configureSession()
            start()
        }
    }

    private func start() {
        guard isActive, isReady, !engine.isRunning else { return }
        // A host with no audio output reports an empty format, and starting then raises
        // an exception that Swift cannot catch. Some only need a moment after launch.
        let output = engine.outputNode.outputFormat(forBus: 0)
        guard output.channelCount > 0, output.sampleRate > 0 else { return tryAgainSoon() }
        // The output may have had another shape, or none, when the engine was put together.
        engine.connect(engine.mainMixerNode, to: engine.outputNode, format: nil)
        engine.prepare()
        do {
            try engine.start()
        } catch {
            // No sound is not a reason to stop the game.
            return tryAgainSoon()
        }
        attempts = 0
        voices.forEach { $0.play() }
        playing = nil
        updateMusic()
    }

    private func tryAgainSoon() {
        guard attempts < 6 else { return }
        attempts += 1
        let wait = 0.4 * Double(attempts)
        Task { [weak self] in
            await Task.pause(wait)
            guard let self, self.isActive else { return }
            self.activate()
        }
    }

    /// Call when the app leaves the foreground. A stopped engine uses no power.
    func deactivate() {
        isActive = false
        attempts = 0
        guard isReady else { return }
        musicPlayer.stop()
        playing = nil
        voices.forEach { $0.stop() }
        engine.stop()
    }

    // MARK: Playing

    func play(_ effect: SoundEffect, volume: Float = 1) {
        guard areEffectsEnabled, isReady, engine.isRunning, let buffer = effects[effect] else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if let last = started[effect], now - last < Mix.gap { return }
        started[effect] = now
        let voice = voices[nextVoice]
        nextVoice = (nextVoice + 1) % voices.count
        voice.volume = volume
        voice.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !voice.isPlaying { voice.play() }
    }

    /// Starts a loop, or silence. The same track carries on without a jump.
    func music(_ track: Track?) {
        wanted = track
        updateMusic()
    }

    private func updateMusic() {
        guard isReady, engine.isRunning else { return }
        // Never play over someone's own music or podcast.
        let allowed = isMusicEnabled && !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint
        let target = allowed ? wanted : nil
        guard target != playing else { return }
        musicPlayer.stop()
        playing = target
        guard let target else { return }
        if let song = songs[target] {
            start(song)
        } else {
            Task {
                let samples = await Task.detached(priority: .utility) { Synth.music(target) }.value
                songs[target] = buffer(samples)
                if playing == target, engine.isRunning, !musicPlayer.isPlaying, let song = songs[target] { start(song) }
            }
        }
    }

    private func start(_ song: AVAudioPCMBuffer) {
        musicPlayer.scheduleBuffer(song, at: nil, options: [.loops, .interrupts])
        musicPlayer.play()
    }

    private func buffer(_ samples: [Float]) -> AVAudioPCMBuffer? {
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0]
        else { return nil }
        buffer.frameLength = buffer.frameCapacity
        samples.withUnsafeBufferPointer { source in
            if let base = source.baseAddress { channel.update(from: base, count: samples.count) }
        }
        return buffer
    }

    // MARK: System

    /// Waking the audio hardware can take a while, so nothing on screen waits for it.
    private static func configureSession() async {
        await Task.detached(priority: .userInitiated) {
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.ambient, mode: .default)
            try? session.setActive(true)
        }.value
    }

    /// Calls, alarms and headphones can stop the engine at any time.
    private func observeSystem() {
        let center = NotificationCenter.default
        let restart: @Sendable (Notification) -> Void = { [weak self] _ in
            Task { @MainActor in
                guard let self, self.isActive else { return }
                self.activate()
                self.updateMusic()
            }
        }
        for name in [
            .AVAudioEngineConfigurationChange,
            AVAudioSession.interruptionNotification,
            AVAudioSession.mediaServicesWereResetNotification,
            AVAudioSession.silenceSecondaryAudioHintNotification,
        ] as [Notification.Name] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main, using: restart))
        }
    }
}
