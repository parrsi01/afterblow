#if canImport(Combine)
import Combine
#endif

/// Why there was no ad.
public enum AdError: Error, Sendable, Equatable {
    /// No network has one for this player right now. Common, and no reason to worry.
    case nothingToShow
    case offline
    case unknown
}

/// What the game needs from an ad network: one full-screen ad at a time that the player asked
/// for and gets something for. There is no network in the project; `docs/ADS.md` says what it
/// takes to add one. `MockAds` plays any situation on demand.
public protocol AdBackend: Sendable {
    /// Gets the next ad ready, and asks for consent first where the law wants that.
    func load() async throws(AdError)
    /// Shows it over the game. Returns whether it ran long enough to earn the bonus.
    func show() async throws(AdError) -> Bool
}

/// Ads as the interface sees them.
///
/// The game never shows an ad by itself. A button offers one, says that it is an ad and what
/// it brings, and is only there while an ad is ready. Without a backend there are no such
/// buttons at all. That is how the game ships until there is an ad network.
@MainActor
public final class AdModel {
    public enum State: Sendable, Equatable {
        case disabled
        /// None is ready yet.
        case empty
        case ready
        case showing
        case failed(AdError)
    }

    public private(set) var state: State { willSet { announceChange() } }

    private let backend: (any AdBackend)?
    private var isLoading = false

    public init(backend: (any AdBackend)?) {
        self.backend = backend
        state = backend == nil ? .disabled : .empty
    }

    /// Whether a button may offer an ad now.
    public var canOffer: Bool { state == .ready }

    /// Gets the next ad ready, unless there is one already. After a failure it tries again.
    public func prepare() async {
        guard let backend, !isLoading, state != .ready, state != .showing else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            try await backend.load()
            state = .ready
        } catch {
            state = .failed(error)
        }
    }

    /// Shows the ad that is ready. Returns whether the player gets what it was for.
    /// The next one has to be prepared afterwards.
    public func watch() async -> Bool {
        guard let backend, state == .ready else { return false }
        state = .showing
        do {
            let earned = try await backend.show()
            state = .empty
            return earned
        } catch {
            state = .failed(error)
            return false
        }
    }

    private func announceChange() {
        #if canImport(Combine)
        objectWillChange.send()
        #endif
    }
}

#if canImport(Combine)
extension AdModel: ObservableObject {}
#endif
