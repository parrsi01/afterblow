import Testing
@testable import AfterblowStore

@Suite("Ads")
@MainActor
struct AdModelTests {
    @Test("Without a network nothing is ever offered")
    func disabled() async {
        let ads = AdModel(backend: nil)
        await ads.prepare()
        let earned = await ads.watch()
        #expect(ads.state == .disabled && !ads.canOffer && !earned)
    }

    @Test("An ad is offered once it is ready, and brings its bonus when it is watched")
    func watched() async {
        let network = MockAds(), ads = AdModel(backend: network)
        #expect(!ads.canOffer)
        await ads.prepare()
        #expect(ads.canOffer)
        let earned = await ads.watch()
        #expect(earned && ads.state == .empty && !ads.canOffer)
        // One ad, one bonus: nothing more until the next one is there.
        let again = await ads.watch(), shows = await network.shows
        #expect(!again && shows == 1)
        await ads.prepare()
        #expect(ads.canOffer)
    }

    @Test("Closing the ad early brings nothing")
    func closed() async {
        let ads = AdModel(backend: MockAds(scenario: .closed))
        await ads.prepare()
        let earned = await ads.watch()
        #expect(!earned && ads.state == .empty)
    }

    @Test("When there is no ad there is no offer, and it can be tried again", arguments: [MockAds.Scenario.nothingToShow, .offline])
    func missing(scenario: MockAds.Scenario) async {
        let network = MockAds(scenario: scenario), ads = AdModel(backend: network)
        await ads.prepare()
        #expect(ads.state == .failed(scenario == .offline ? .offline : .nothingToShow) && !ads.canOffer)
        await network.setScenario(.watched)
        await ads.prepare()
        #expect(ads.canOffer)
    }

    @Test("An ad that breaks down brings nothing and leaves the game as it was")
    func broken() async {
        let ads = AdModel(backend: MockAds(scenario: .broken))
        await ads.prepare()
        let earned = await ads.watch()
        #expect(!earned && ads.state == .failed(.unknown))
    }

    @Test("What is ready is not loaded twice")
    func once() async {
        let network = MockAds(), ads = AdModel(backend: network)
        await ads.prepare()
        await ads.prepare()
        #expect(await network.loads == 1)
    }
}
