import AfterblowEngine
import Foundation
import Testing
@testable import AfterblowStore

@Suite("Products")
struct ProductTests {
    /// The limits App Store Connect has for the texts of an in-app purchase.
    @Test("Names and descriptions fit into App Store Connect", arguments: ProductID.allCases)
    func texts(product: ProductID) {
        #expect((2...30).contains(product.name.count))
        #expect((1...45).contains(product.summary.count))
        #expect(product.rawValue.count <= 100)
        #expect(product.rawValue.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "._-".contains($0)) })
    }

    @Test("Premium has everything the others have, and no two of those overlap")
    func contents() {
        let others = ProductID.allCases.filter { $0 != .premium }
        for product in others {
            #expect(ProductID.premium.contents.contains(product.contents) && !product.contents.isEmpty)
            for other in others where other != product {
                #expect(product.contents.colors.isDisjoint(with: other.contents.colors))
                #expect(product.contents.echoes.isDisjoint(with: other.contents.echoes))
            }
        }
        #expect(ProductID(selling: .candy) == .candy && ProductID(selling: .static) == .echoes)
        // These are earned, never sold on their own.
        for colors in [ColorSet.first, .second, .frozen, .gold] { #expect(ProductID(selling: colors) == nil) }
        #expect(!ProductID.premium.contents.colors.contains(.gold) && !ProductID.premium.contents.colors.contains(.frozen))
        #expect(!ProductID.premium.contents.echoes.contains(.rose))
    }

    /// Xcode's test store sells exactly what the game asks for.
    @Test("The StoreKit test file has the same products")
    func storeKitFile() throws {
        struct File: Decodable {
            struct Product: Decodable {
                struct Text: Decodable { let displayName: String, description: String, locale: String }
                let productID: String, type: String, displayPrice: String, familyShareable: Bool
                let localizations: [Text]
            }
            let products: [Product]
        }
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../../../Config/Afterblow.storekit").standardizedFileURL
        // The tests also run inside a simulator, which sees the project only on the same Mac.
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        let file = try JSONDecoder().decode(File.self, from: Data(contentsOf: url))
        #expect(file.products.map(\.productID) == ProductID.allCases.map(\.rawValue))
        for (product, id) in zip(file.products, ProductID.allCases) {
            #expect(product.type == "NonConsumable" && product.familyShareable)
            #expect(product.localizations.map(\.displayName) == [id.name] && product.localizations.map(\.description) == [id.summary])
            #expect(MockBackend.catalog.contains(StoreProduct(id: id, price: "$" + product.displayPrice)))
        }
    }
}

@Suite("Entitlements")
struct EntitlementTests {
    @Test("Owning nothing gives nothing, and everything is for sale")
    func nothing() {
        let entitlements = Entitlements()
        #expect(entitlements.costumes.isEmpty)
        #expect(ProductID.allCases.allSatisfy(entitlements.canBuy))
    }

    @Test("Premium brings the others along, so nobody buys them again")
    func premium() {
        let entitlements = Entitlements(products: [.premium])
        #expect(ProductID.allCases.allSatisfy(entitlements.has))
        #expect(!ProductID.allCases.contains(where: entitlements.canBuy))
        #expect(entitlements.costumes == ProductID.premium.contents)
    }

    @Test("One set is one set")
    func single() {
        let entitlements = Entitlements(products: [.ink, .echoes])
        #expect(entitlements.costumes == Costumes(colors: [.ink], echoes: [.ember, .prism, .static, .void]))
        #expect(entitlements.canBuy(.candy) && entitlements.canBuy(.premium) && !entitlements.canBuy(.ink))
    }

    @Test("Whoever bought everything one by one is not asked to pay for Premium")
    func everythingButPremium() {
        let entitlements = Entitlements(products: Set(ProductID.allCases).subtracting([.premium]))
        #expect(!entitlements.canBuy(.premium) && !entitlements.has(.premium))
    }
}

@Suite("Store")
@MainActor
struct StoreModelTests {
    @Test("Switched off means off: no products and no purchases")
    func disabled() async {
        let store = StoreModel(backend: nil)
        await store.start()
        await store.purchase(.premium)
        await store.restore()
        await store.redeemCode()
        #expect(store.availability == .disabled && !store.isEnabled && !store.takesCodes)
        #expect(store.entitlements == Entitlements() && store.notice == nil && store.price(of: .premium) == nil)
    }

    @Test("Starting loads what is owned and what is for sale")
    func start() async {
        let store = StoreModel(backend: MockBackend(owned: [.premium]))
        #expect(store.availability == .loading && store.price(of: .ink) == nil)
        await store.start()
        #expect(store.availability == .ready(MockBackend.catalog))
        #expect(store.price(of: .ink) == "$0.99" && store.price(of: .premium) == "$0.99")
        #expect(store.entitlements.has(.premium))
        store.stop()
    }

    @Test("A purchase unlocks at once", arguments: ProductID.allCases)
    func purchase(product: ProductID) async {
        let store = StoreModel(backend: MockBackend())
        await store.start()
        await store.purchase(product)
        #expect(store.entitlements.has(product))
        #expect(store.entitlements.costumes == product.contents)
        #expect(store.notice == .purchased(product))
        #expect(store.activity == nil && store.waiting.isEmpty)
        store.stop()
    }

    /// Closing Apple's purchase sheet brings the game back to the front, where it asks again what
    /// is owned. That answer can be older than the purchase and still come after it.
    @Test("A late answer from before a purchase does not take it away again")
    func lateAnswer() async {
        let backend = LateBackend()
        let store = StoreModel(backend: backend)
        let becomingActive = Task { await store.refreshEntitlements() }
        await eventually { await backend.isAnswerDue }
        await store.purchase(.ink)
        #expect(store.entitlements.has(.ink) && store.notice == .purchased(.ink))
        await backend.answer()
        await becomingActive.value
        #expect(store.entitlements.has(.ink), "paid for, thanked for, and for sale again")
        // The next question is answered as usual.
        await store.refreshEntitlements()
        #expect(store.entitlements.products == [.ink])
    }

    @Test("What is already owned is never charged again")
    func alreadyOwned() async {
        let backend = MockBackend(owned: [.premium])
        let store = StoreModel(backend: backend)
        await store.start()
        for product in ProductID.allCases { await store.purchase(product) }
        #expect(await backend.purchaseCalls == 0)
        store.stop()
    }

    @Test("Cancelling says nothing and changes nothing")
    func cancelled() async {
        let store = StoreModel(backend: MockBackend(scenario: .cancelled))
        await store.start()
        await store.purchase(.candy)
        #expect(store.notice == nil && store.entitlements == Entitlements() && store.waiting.isEmpty)
        store.stop()
    }

    @Test("A purchase that waits for approval unlocks when it is granted")
    func askToBuy() async {
        let backend = MockBackend(scenario: .pending)
        let store = StoreModel(backend: backend)
        await store.start()
        await store.purchase(.midnight)
        #expect(store.notice == .pending(.midnight) && store.waiting == [.midnight])
        #expect(!store.entitlements.has(.midnight))

        await backend.approvePending()
        await eventually { store.entitlements.has(.midnight) && store.notice == .arrived([.midnight]) }
        #expect(store.entitlements.has(.midnight) && store.waiting.isEmpty)
        #expect(store.notice == .arrived([.midnight]))
        store.stop()
    }

    @Test("A refund takes the colours away again")
    func refund() async {
        let backend = MockBackend(owned: [.ink, .candy])
        let store = StoreModel(backend: backend)
        await store.start()
        await backend.refund(.ink)
        await eventually { !store.entitlements.has(.ink) }
        #expect(store.entitlements.products == [.candy])
        #expect(store.notice == nil)
        store.stop()
    }

    @Test("A code brings what it is good for")
    func code() async {
        let store = StoreModel(backend: MockBackend())
        await store.start()
        #expect(store.takesCodes)
        await store.redeemCode()
        await eventually { store.notice == .arrived([.ink]) }
        #expect(store.entitlements.has(.ink) && store.activity == nil)
        store.stop()
    }

    @Test("A tap on the App Store page leads to the product")
    func requestFromTheAppStore() async {
        let backend = MockBackend()
        let store = StoreModel(backend: backend)
        await store.start()
        await backend.request(.phosphor)
        await eventually { store.requested == .phosphor }
        #expect(store.requested == .phosphor)
        // It is the player who decides, not the store.
        #expect(store.entitlements == Entitlements())
        store.stop()
    }

    @Test("Failures are reported and unlock nothing", arguments: [
        (MockBackend.Scenario.offline, StoreError.offline),
        (.notAllowed, .notAllowed),
        (.unverified, .unverified),
    ])
    func failures(scenario: MockBackend.Scenario, error: StoreError) async {
        let store = StoreModel(backend: MockBackend(scenario: scenario))
        await store.start()
        await store.purchase(.premium)
        #expect(store.notice == .failed(error))
        #expect(store.entitlements == Entitlements())
        store.stop()
    }

    @Test("Offline at launch keeps what is owned and can be retried")
    func offlineThenOnline() async {
        let backend = MockBackend(scenario: .offline, owned: [.premium])
        let store = StoreModel(backend: backend)
        await store.start()
        #expect(store.availability == .failed(.offline))
        #expect(store.entitlements.has(.premium))

        await backend.setScenario(.succeeds)
        await store.loadProducts()
        #expect(store.availability == .ready(MockBackend.catalog))
        store.stop()
    }

    @Test("Restoring tells the difference between something and nothing")
    func restore() async {
        let empty = StoreModel(backend: MockBackend())
        await empty.restore()
        #expect(empty.notice == .nothingToRestore)

        let owner = StoreModel(backend: MockBackend(owned: [.premium]))
        await owner.restore()
        #expect(owner.notice == .restored && owner.entitlements.has(.premium))
    }

    @Test("Closing Apple's sign-in is not a failure")
    func cancelledRestore() async {
        let store = StoreModel(backend: MockBackend(scenario: .cancelled))
        await store.restore()
        #expect(store.notice == nil && store.activity == nil)
    }

    @Test("What arrives while something else is being bought is announced as well")
    func arrivalDuringAPurchase() async {
        for ending in [PurchaseResult.purchased, .cancelled] {
            let backend = SlowBackend()
            let store = StoreModel(backend: backend)
            await store.start()
            let purchase = Task { await store.purchase(.ink) }
            await eventually { store.activity == .purchasing(.ink) }
            // A parent says yes to what was asked for yesterday.
            await backend.give(.candy)
            await eventually { store.entitlements.has(.candy) }
            await backend.finish(ending)
            await purchase.value
            #expect(store.notice == .arrived(ending == .purchased ? [.candy, .ink] : [.candy]))
            store.stop()
        }
    }

    @Test("What the App Store does not know is not on the shelf")
    func missingProducts() async {
        let store = StoreModel(backend: SlowBackend(sells: [.ink, .echoes]))
        #expect(ProductID.allCases.allSatisfy(store.isOnShelf), "nobody knows yet")
        await store.start()
        #expect(ProductID.allCases.filter(store.isOnShelf) == [.ink, .echoes])
        // Theirs already: it stays, to be worn.
        let owner = StoreModel(backend: SlowBackend(sells: [.ink], owned: [.candy]))
        await owner.start()
        #expect(ProductID.allCases.filter(owner.isOnShelf) == [.ink, .candy])
        store.stop()
        owner.stop()
    }

    /// Lets the listener task run until the condition holds, or gives up.
    private func eventually(_ condition: () async -> Bool) async {
        for _ in 0..<200 {
            if await condition() { return }
            try? await Task.sleep(nanoseconds: 5_000_000)
        }
    }
}

/// A store that takes its time with the first question of what is owned.
private actor LateBackend: StoreBackend {
    private var owned: Set<ProductID> = []
    private var questions = 0
    private(set) var isAnswerDue = false

    func ownedProducts() async -> Set<ProductID> {
        questions += 1
        let now = owned
        if questions == 1 {
            isAnswerDue = true
            while isAnswerDue { try? await Task.sleep(nanoseconds: 1_000_000) }
        }
        return now
    }

    func answer() { isAnswerDue = false }

    func purchase(_ id: ProductID) async throws(StoreError) -> PurchaseResult {
        owned.insert(id)
        return .purchased
    }

    func products() async throws(StoreError) -> [StoreProduct] { MockBackend.catalog }
    func restore() async throws(StoreError) {}
    func events() async -> AsyncStream<StoreEvent> { AsyncStream { $0.finish() } }
    func redeemCode() async throws(StoreError) {}
    nonisolated var takesCodes: Bool { false }
}

/// A store whose purchases take as long as the test wants, and which can lack some products.
private actor SlowBackend: StoreBackend {
    private let sells: Set<ProductID>
    private var owned: Set<ProductID>
    private var ending: PurchaseResult?
    private var continuation: AsyncStream<StoreEvent>.Continuation?

    init(sells: Set<ProductID> = Set(ProductID.allCases), owned: Set<ProductID> = []) {
        self.sells = sells
        self.owned = owned
    }

    func give(_ id: ProductID) {
        owned.insert(id)
        continuation?.yield(.ownershipChanged)
    }

    func finish(_ result: PurchaseResult) { ending = result }

    func purchase(_ id: ProductID) async throws(StoreError) -> PurchaseResult {
        while ending == nil { try? await Task.sleep(nanoseconds: 1_000_000) }
        if ending == .purchased { owned.insert(id) }
        return ending ?? .cancelled
    }

    func ownedProducts() async -> Set<ProductID> { owned }
    func products() async throws(StoreError) -> [StoreProduct] { MockBackend.catalog.filter { sells.contains($0.id) } }
    func restore() async throws(StoreError) {}
    func events() async -> AsyncStream<StoreEvent> {
        let (stream, continuation) = AsyncStream.makeStream(of: StoreEvent.self)
        self.continuation = continuation
        return stream
    }
    func redeemCode() async throws(StoreError) {}
    nonisolated var takesCodes: Bool { false }
}
