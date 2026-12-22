import Testing
@testable import AfterblowStore

@Suite("Entitlements")
struct EntitlementTests {
    @Test("Owning nothing unlocks nothing")
    func nothing() {
        let entitlements = Entitlements()
        #expect(!entitlements.isPremium)
        #expect(ProductID.allCases.allSatisfy(entitlements.canBuy))
    }

    @Test("Premium is bought once")
    func premium() {
        let entitlements = Entitlements(products: [.premium])
        #expect(entitlements.isPremium)
        #expect(!ProductID.allCases.contains(where: entitlements.canBuy))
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
        #expect(store.availability == .disabled && !store.isEnabled)
        #expect(store.entitlements == Entitlements() && store.notice == nil)
    }

    @Test("Starting loads what is owned and what is for sale")
    func start() async {
        let store = StoreModel(backend: MockBackend(owned: [.premium]))
        #expect(store.availability == .loading)
        await store.start()
        #expect(store.availability == .ready(MockBackend.catalog))
        #expect(store.entitlements.isPremium)
        store.stop()
    }

    @Test("A purchase unlocks at once")
    func purchase() async {
        let store = StoreModel(backend: MockBackend())
        await store.start()
        await store.purchase(.premium)
        #expect(store.entitlements.isPremium)
        #expect(store.notice == .purchased(.premium))
        #expect(store.activity == nil)
        store.stop()
    }

    @Test("What is already owned is never charged again")
    func alreadyOwned() async {
        let backend = MockBackend(owned: [.premium])
        let store = StoreModel(backend: backend)
        await store.start()
        await store.purchase(.premium)
        await store.purchase(.premium)
        #expect(await backend.purchaseCalls == 0)
        store.stop()
    }

    @Test("Cancelling says nothing and changes nothing")
    func cancelled() async {
        let store = StoreModel(backend: MockBackend(scenario: .cancelled))
        await store.start()
        await store.purchase(.premium)
        #expect(store.notice == nil && store.entitlements == Entitlements())
        store.stop()
    }

    @Test("A purchase that waits for approval unlocks when it is granted")
    func askToBuy() async {
        let backend = MockBackend(scenario: .pending)
        let store = StoreModel(backend: backend)
        await store.start()
        await store.purchase(.premium)
        #expect(store.notice == .pending(.premium))
        #expect(!store.entitlements.isPremium)

        await backend.approvePending()
        await eventually { store.entitlements.isPremium }
        #expect(store.entitlements.isPremium)
        store.stop()
    }

    @Test("A refund takes the theme away again")
    func refund() async {
        let backend = MockBackend(owned: [.premium])
        let store = StoreModel(backend: backend)
        await store.start()
        #expect(store.entitlements.isPremium)
        await backend.refund(.premium)
        await eventually { !store.entitlements.isPremium }
        #expect(!store.entitlements.isPremium)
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
        #expect(store.entitlements.isPremium)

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
        #expect(owner.notice == .restored && owner.entitlements.isPremium)
    }

    /// Lets the listener task run until the condition holds, or gives up.
    private func eventually(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() {
            try? await Task.sleep(nanoseconds: 5_000_000)
        }
    }
}
