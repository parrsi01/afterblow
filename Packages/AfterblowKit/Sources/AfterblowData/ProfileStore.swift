import Foundation

/// Where the encoded profile is kept. There is one real implementation and one for tests.
public protocol ProfileStorage: Sendable {
    func read() throws -> Data?
    func readBackup() throws -> Data?
    /// Replaces the saved data and keeps what was there before as the backup.
    func write(_ data: Data) throws
    func erase() throws
}

/// Two small files in Application Support. Writes are atomic, so a crash or a full disk
/// leaves either the old or the new version, never half of one.
public struct FileStorage: ProfileStorage {
    private let file: URL
    private let backup: URL

    public init(directory: URL) {
        file = directory.appendingPathComponent("profile.json")
        backup = directory.appendingPathComponent("profile.backup.json")
    }

    /// The standard location inside the app's container.
    public static func standard() throws -> FileStorage {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return FileStorage(directory: support.appendingPathComponent("Afterblow", isDirectory: true))
    }

    public func read() throws -> Data? { try contents(of: file) }
    public func readBackup() throws -> Data? { try contents(of: backup) }

    public func write(_ data: Data) throws {
        let manager = FileManager.default
        try manager.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let current = try contents(of: file) {
            try current.write(to: backup, options: .atomic)
        }
        try data.write(to: file, options: .atomic)
    }

    public func erase() throws {
        for url in [file, backup] where FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    private func contents(of url: URL) throws -> Data? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try Data(contentsOf: url)
    }
}

/// Keeps data in memory. For tests, previews and runs that must not leave traces.
public final class MemoryStorage: ProfileStorage, @unchecked Sendable {
    // Every access goes through the lock.
    private let lock = NSLock()
    private var current: Data?
    private var previous: Data?
    private var writeError: (any Error)?

    public init(current: Data? = nil, backup: Data? = nil) {
        self.current = current
        previous = backup
    }

    /// Makes every following write fail, to exercise the error path.
    public func failWrites(with error: any Error) {
        lock.withLock { writeError = error }
    }

    public func read() throws -> Data? { lock.withLock { current } }
    public func readBackup() throws -> Data? { lock.withLock { previous } }

    public func write(_ data: Data) throws {
        try lock.withLock {
            if let writeError { throw writeError }
            previous = current
            current = data
        }
    }

    public func erase() throws {
        lock.withLock {
            current = nil
            previous = nil
        }
    }
}

/// Loads and saves the player's profile.
public struct ProfileStore: Sendable {
    public enum LoadResult: Sendable, Equatable {
        /// Nothing was saved yet.
        case fresh
        case loaded(PlayerProfile)
        /// The main file was damaged; this is the previous save.
        case recovered(PlayerProfile)
        /// Both files were damaged. The player has to start over and should be told.
        case lost

        public var profile: PlayerProfile {
            switch self {
            case .loaded(let profile), .recovered(let profile): profile
            case .fresh, .lost: PlayerProfile()
            }
        }
    }

    private let storage: any ProfileStorage

    public init(storage: any ProfileStorage) {
        self.storage = storage
    }

    public func load() -> LoadResult {
        let main = Result { try storage.read() }
        if case .success(let data?) = main, let profile = try? Self.decode(data) {
            return .loaded(profile)
        }
        let backup = try? storage.readBackup()
        if let data = backup ?? nil, let profile = try? Self.decode(data) {
            return .recovered(profile)
        }
        if case .success(nil) = main, (backup ?? nil) == nil { return .fresh }
        return .lost
    }

    public func save(_ profile: PlayerProfile) throws {
        try storage.write(Self.encode(profile))
    }

    public func erase() throws {
        try storage.erase()
    }

    public static func encode(_ profile: PlayerProfile) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(profile)
    }

    static func decode(_ data: Data) throws -> PlayerProfile {
        // Schema migrations go here once there is a second version. Additions need
        // none: missing keys already decode to their defaults.
        try JSONDecoder().decode(PlayerProfile.self, from: data)
    }
}

/// Writes profiles in the background and in order.
///
/// The main thread hands over numbered snapshots. If two of them overtake each other on
/// the way here, the older one is dropped instead of overwriting the newer one.
public actor ProfileSaver {
    private let store: ProfileStore
    private var lastRevision = 0

    public init(store: ProfileStore) {
        self.store = store
    }

    /// Returns `false` if the profile could not be written.
    @discardableResult
    public func save(_ profile: PlayerProfile, revision: Int) -> Bool {
        guard revision > lastRevision else { return true }
        do {
            try store.save(profile)
            lastRevision = revision
            return true
        } catch {
            return false
        }
    }
}
