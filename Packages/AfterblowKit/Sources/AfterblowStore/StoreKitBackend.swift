#if canImport(StoreKit)
import StoreKit

/// The real store, on StoreKit 2.
///
/// Only created when purchases are switched on in `Config/Shared.xcconfig`. Nothing else
/// in the project imports StoreKit.
public struct StoreKitBackend: StoreBackend {
    public init() {}

    public func products() async throws(StoreError) -> [StoreProduct] {
        do {
            let order = ProductID.allCases
            return try await Product.products(for: order.map(\.rawValue))
                .compactMap { product in
                    ProductID(rawValue: product.id).map {
                        StoreProduct(
                            id: $0,
                            name: product.displayName,
                            summary: product.description,
                            price: product.displayPrice
                        )
                    }
                }
                .sorted { order.firstIndex(of: $0.id) ?? 0 < order.firstIndex(of: $1.id) ?? 0 }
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
            guard let product = try await Product.products(for: [id.rawValue]).first else {
                throw StoreError.productMissing
            }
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

    public func changes() async -> AsyncStream<Void> {
        AsyncStream { continuation in
            let task = Task {
                for await result in Transaction.updates {
                    if case .verified(let transaction) = result {
                        await transaction.finish()
                    }
                    continuation.yield()
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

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
            case .networkError, .systemError: return .offline
            case .notEntitled: return .notAllowed
            default: return .unknown
            }
        default:
            return .unknown
        }
    }
}
#endif
