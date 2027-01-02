#if canImport(StoreKit)
import StoreKit
#if canImport(UIKit)
import UIKit
#endif

/// The real store, on StoreKit 2.
///
/// Only created when purchases are switched on in `Config`. Nothing else in the project
/// imports StoreKit. In a debug build started from Xcode it talks to Xcode's own test store,
/// with the products of `Config/Afterblow.storekit` and no money involved.
public struct StoreKitBackend: StoreBackend {
    /// Products as StoreKit handed them out, so that buying does not have to ask again.
    private actor Shelf {
        private var products: [ProductID: Product] = [:]

        func fill(_ new: [Product]) {
            for product in new {
                if let id = ProductID(rawValue: product.id) { products[id] = product }
            }
        }

        func product(_ id: ProductID) -> Product? { products[id] }
    }

    private let shelf = Shelf()

    public init() {}

    public func products() async throws(StoreError) -> [StoreProduct] {
        do {
            let found = try await Product.products(for: ProductID.allCases.map(\.rawValue))
            await shelf.fill(found)
            return ProductID.allCases.compactMap { id in
                found.first { $0.id == id.rawValue }.map { StoreProduct(id: id, price: $0.displayPrice) }
            }
        } catch {
            throw Self.translate(error)
        }
    }

    public func ownedProducts() async -> Set<ProductID> {
        var owned: Set<ProductID> = []
        for await result in Transaction.currentEntitlements {
            // Unverified transactions are ignored: they were not signed by Apple.
            guard
                case .verified(let transaction) = result,
                transaction.revocationDate == nil,
                let id = ProductID(rawValue: transaction.productID)
            else { continue }
            owned.insert(id)
        }
        return owned
    }

    public func purchase(_ id: ProductID) async throws(StoreError) -> PurchaseResult {
        let result: Product.PurchaseResult
        do {
            if await shelf.product(id) == nil { await shelf.fill(try await Product.products(for: [id.rawValue])) }
            guard let product = await shelf.product(id) else { throw StoreError.productMissing }
            result = try await product.purchase()
        } catch {
            throw Self.translate(error)
        }

        switch result {
        case .success(.verified(let transaction)):
            // Safe to finish right away: ownership is always read from StoreKit, there is
            // nothing left to deliver.
            await transaction.finish()
            return .purchased
        case .success(.unverified):
            throw .unverified
        case .pending:
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            return .cancelled
        }
    }

    public func restore() async throws(StoreError) {
        do {
            try await AppStore.sync()
        } catch {
            throw Self.translate(error)
        }
    }

    public func events() async -> AsyncStream<StoreEvent> {
        AsyncStream { continuation in
            // Also hands over whatever was bought but not finished before the last launch ended.
            let updates = Task {
                for await result in Transaction.updates {
                    if case .verified(let transaction) = result {
                        await transaction.finish()
                    }
                    continuation.yield(.ownershipChanged)
                }
            }
            // Purchases started on the game's App Store page.
            let requests = Task {
                guard #available(iOS 16.4, macOS 14.4, macCatalyst 16.4, *) else { return }
                for await intent in PurchaseIntent.intents {
                    await shelf.fill([intent.product])
                    if let id = ProductID(rawValue: intent.product.id) { continuation.yield(.purchaseRequested(id)) }
                }
            }
            continuation.onTermination = { _ in
                updates.cancel()
                requests.cancel()
            }
        }
    }

    // MARK: Codes

    /// Codes for things that are bought once work from iOS 16.3 on.
    public var takesCodes: Bool {
        #if canImport(UIKit) && !targetEnvironment(macCatalyst)
        if #available(iOS 16.3, *) { return true }
        #endif
        return false
    }

    public func redeemCode() async throws(StoreError) {
        #if canImport(UIKit) && !targetEnvironment(macCatalyst)
        guard #available(iOS 16.3, *) else { throw .unknown }
        do {
            try await Self.showCodeSheet()
        } catch {
            throw Self.translate(error)
        }
        #else
        throw .unknown
        #endif
    }

    #if canImport(UIKit) && !targetEnvironment(macCatalyst)
    @available(iOS 16.3, *)
    @MainActor
    private static func showCodeSheet() async throws {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else {
            throw StoreError.unknown
        }
        try await AppStore.presentOfferCodeRedeemSheet(in: scene)
    }
    #endif

    // MARK: Errors

    private static func translate(_ error: any Error) -> StoreError {
        switch error {
        case let error as StoreError:
            return error
        case let error as Product.PurchaseError:
            switch error {
            case .purchaseNotAllowed: return .notAllowed
            case .productUnavailable: return .productMissing
            default: return .unknown
            }
        case let error as StoreKitError:
            switch error {
            case .userCancelled: return .cancelled
            case .networkError, .systemError: return .offline
            case .notEntitled: return .notAllowed
            case .notAvailableInStorefront: return .productMissing
            default: return .unknown
            }
        default:
            return .unknown
        }
    }
}
#endif
