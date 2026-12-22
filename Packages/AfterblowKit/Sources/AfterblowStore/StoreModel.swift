#if canImport(Combine)
import Combine
#endif

/// State of the store as the interface sees it.
///
/// Without a backend the store is off: no products, no purchase calls, no connection to
/// StoreKit at all. That is how the game ships until products exist in App Store Connect.
///
/// It is an `ObservableObject` wherever Combine exists. Announcing changes by hand
/// instead of with `@Published` keeps the logic testable on systems without it.
@MainActor
public final class StoreModel {
    public enum Availability: Sendable, Equatable {
        case disabled
        case loading
        case ready([StoreProduct])
        case failed(StoreError)
    }

    public enum Activity: Sendable, Equatable {
        case purchasing(ProductID)
        case restoring
    }

    /// Something to tell the player once.
    public enum Notice: Sendable, Equatable {
        case purchased(ProductID)
        case pending(ProductID)
        case restored
        case nothingToRestore
        case failed(StoreError)
    }

    public private(set) var availability: Availability { willSet { announceChange() } }
    public private(set) var activity: Activity? { willSet { announceChange() } }
    public private(set) var entitlements = Entitlements() { willSet { announceChange() } }
    public var notice: Notice? { willSet { announceChange() } }

    private let backend: (any StoreBackend)?
    private var listener: Task<Void, Never>?

    public init(backend: (any StoreBackend)?) {
        self.backend = backend
        availability = backend == nil ? .disabled : .loading
    }

    public var isEnabled: Bool { availability != .disabled }

    /// Loads what is owned, then what is on sale, and keeps listening for changes.
    public func start() async {
        guard let backend, listener == nil else { return }
        let changes = await backend.changes()
        listener = Task { [weak self] in
            for await _ in changes {
                await self?.refreshEntitlements()
            }
        }
        await refreshEntitlements()
        await loadProducts()
    }

    public func loadProducts() async {
        guard let backend else { return }
        availability = .loading
        do {
            let products = try await backend.products()
            availability = products.isEmpty ? .failed(.productMissing) : .ready(products)
        } catch {
            availability = .failed(error)
        }
    }

    public func purchase(_ id: ProductID) async {
        guard let backend, activity == nil, entitlements.canBuy(id) else { return }
        activity = .purchasing(id)
        defer { activity = nil }
        do {
            switch try await backend.purchase(id) {
            case .purchased:
                await refreshEntitlements()
                notice = .purchased(id)
            case .pending:
                notice = .pending(id)
            case .cancelled:
                break
            }
        } catch {
            notice = .failed(error)
        }
    }

    public func restore() async {
        guard let backend, activity == nil else { return }
        activity = .restoring
        defer { activity = nil }
        do {
            try await backend.restore()
            await refreshEntitlements()
            notice = entitlements.products.isEmpty ? .nothingToRestore : .restored
        } catch {
            notice = .failed(error)
        }
    }

    /// Reads ownership from the source every time instead of adding to a local copy, so
    /// refunds take things away as reliably as purchases grant them.
    public func refreshEntitlements() async {
        guard let backend else { return }
        entitlements = Entitlements(products: await backend.ownedProducts())
    }

    /// Stops listening. The model can be thrown away afterwards.
    public func stop() {
        listener?.cancel()
        listener = nil
    }

    private func announceChange() {
        #if canImport(Combine)
        objectWillChange.send()
        #endif
    }
}

#if canImport(Combine)
extension StoreModel: ObservableObject {}
#endif
