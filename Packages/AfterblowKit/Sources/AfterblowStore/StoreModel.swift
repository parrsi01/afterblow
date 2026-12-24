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
        case redeeming
    }

    /// Something to tell the player once.
    public enum Notice: Sendable, Equatable {
        case purchased(ProductID)
        case pending(ProductID)
        /// Something arrived without a purchase here: approved by a parent, bought with a
        /// code or on another device.
        case arrived(Set<ProductID>)
        case restored
        case nothingToRestore
        case failed(StoreError)
    }

    public private(set) var availability: Availability { willSet { announceChange() } }
    public private(set) var activity: Activity? { willSet { announceChange() } }
    public private(set) var entitlements = Entitlements() { willSet { announceChange() } }
    /// Bought, but somebody else has to say yes first.
    public private(set) var waiting: Set<ProductID> = [] { willSet { announceChange() } }
    public var notice: Notice? { willSet { announceChange() } }
    /// Somebody wants this product and is on the way from the App Store page to the shop.
    public var requested: ProductID? { willSet { announceChange() } }

    private let backend: (any StoreBackend)?
    private var listener: Task<Void, Never>?
    /// How often it was asked what is owned, and the latest of those questions with an answer.
    private var questions = 0, answered = 0
    /// What arrived by itself while something else was being bought.
    private var meanwhile: Set<ProductID> = []

    public init(backend: (any StoreBackend)?) {
        self.backend = backend
        availability = backend == nil ? .disabled : .loading
    }

    public var isEnabled: Bool { availability != .disabled }

    public var takesCodes: Bool { backend?.takesCodes ?? false }

    /// What the App Store asks for a product, once it has answered.
    public func price(of id: ProductID) -> String? {
        guard case .ready(let products) = availability else { return nil }
        return products.first { $0.id == id }?.price
    }

    /// Whether it belongs on the shelf. Something the App Store does not know has no price and
    /// cannot be bought, so it is left out unless the player has it already or is getting it.
    public func isOnShelf(_ id: ProductID) -> Bool {
        guard case .ready(let products) = availability else { return true }
        return products.contains { $0.id == id } || entitlements.has(id) || waiting.contains(id)
    }

    /// Loads what is owned, then what is on sale, and keeps listening for changes.
    public func start() async {
        guard let backend, listener == nil else { return }
        let events = await backend.events()
        listener = Task { [weak self] in
            for await event in events {
                switch event {
                case .ownershipChanged: await self?.ownershipChanged()
                case .purchaseRequested(let id): self?.requested = id
                }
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
        notice = nil
        meanwhile = []
        defer { activity = nil }
        do {
            switch try await backend.purchase(id) {
            case .purchased:
                await refreshEntitlements()
                notice = meanwhile.isEmpty ? .purchased(id) : .arrived(meanwhile.union([id]))
            case .pending:
                waiting.insert(id)
                notice = .pending(id)
            case .cancelled:
                if !meanwhile.isEmpty { notice = .arrived(meanwhile) }
            }
        } catch {
            if error != .cancelled { notice = .failed(error) }
        }
    }

    public func restore() async {
        guard let backend, activity == nil else { return }
        activity = .restoring
        notice = nil
        defer { activity = nil }
        do {
            try await backend.restore()
            await refreshEntitlements()
            notice = entitlements.products.isEmpty ? .nothingToRestore : .restored
        } catch {
            if error != .cancelled { notice = .failed(error) }
        }
    }

    /// Lets the player type in a code. What it was good for arrives by itself.
    public func redeemCode() async {
        guard let backend, activity == nil else { return }
        activity = .redeeming
        notice = nil
        defer { activity = nil }
        do {
            try await backend.redeemCode()
        } catch {
            if error != .cancelled { notice = .failed(error) }
        }
    }

    /// Reads ownership from the source every time instead of adding to a local copy, so
    /// refunds take things away as reliably as purchases grant them.
    public func refreshEntitlements() async {
        guard let backend else { return }
        questions += 1
        let question = questions
        let owned = await backend.ownedProducts()
        // Two can be under way at once: closing Apple's purchase sheet asks as well. An answer
        // from before the purchase must not undo the one from after it.
        guard question > answered else { return }
        answered = question
        if owned != entitlements.products { entitlements = Entitlements(products: owned) }
        if !waiting.isDisjoint(with: owned) { waiting.subtract(owned) }
    }

    private func ownershipChanged() async {
        let before = entitlements.products
        await refreshEntitlements()
        var new = entitlements.products.subtracting(before)
        if case .purchasing(let id) = activity {
            // What is being bought here says so itself, and the rest is told together with it.
            new.remove(id)
            meanwhile.formUnion(new)
        } else if !new.isEmpty {
            notice = .arrived(new)
        }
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
