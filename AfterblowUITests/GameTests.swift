import StoreKitTest
import XCTest

/// Plays the game on a real or simulated iPhone: every screen, the story, whole fights.
/// Run them with Product > Test in Xcode, or with `make test-ui`.
final class GameTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: Menus

    @MainActor
    func testEveryMenuOpensAndLeadsBack() {
        let game = Game(self, "-unlockAll")
        for name in ["Story", "Freestyle", "Long Night", "Daily Bout", "Fighters", "Shop", "Settings"] { game.expect(name) }
        game.photograph("Title")

        game.tap("Story")
        XCTAssertTrue(game.button(startingWith: "Chapter 16").waitForExistence(timeout: 5) || game.button(startingWith: "Chapter 1").exists)
        game.photograph("Story")
        game.tap("Back")

        game.tap("Freestyle")
        game.expect("Fight!")
        game.photograph("Freestyle")
        game.tap("Back")

        game.tap("Long Night")
        game.expect("Start")
        game.photograph("Long Night")
        game.tap("Back")

        game.tap("Daily Bout")
        game.expect("Fight!")
        game.photograph("Daily Bout")
        game.tap("Back")

        game.tap("Fighters")
        game.expect("Back")
        game.photograph("Fighters")
        game.tap("Back")

        game.tap("Settings")
        game.expect("Music")
        game.photograph("Settings")
        game.tap("Back")
        game.expect("Story")
    }

    @MainActor
    func testFreestyleTakesBothFightersAndTheRules() {
        let game = Game(self, "-unlockAll")
        game.tap("Freestyle")
        game.expect("You: Juno")
        // The last column: right beside the window with the two fighters.
        game.tap("Mika Tanabe, Skater")
        game.expect("You: Mika")
        game.tap("Rival: Random")
        game.tap("The Warden, Keeper of the Clock")
        game.expect("Rival: Warden")
        game.tap("Rounds")
        game.tap("Stage")
        XCTAssertTrue(game.button(startingWith: "Stage: Miller").waitForExistence(timeout: 5))
        game.wait(1)
        game.photograph("Freestyle - both chosen")
        game.tap("Fight!")
        game.expect("Pause", within: 25)
        game.tap("Pause")
        game.tap("Quit")
        // Everything as it was left.
        game.expect("You: Mika")
        game.expect("Rival: Warden")
    }

    @MainActor
    func testTheGalleryShowsMovesAndTheLastFighterStaysHidden() {
        let game = Game(self)
        game.tap("Fighters")
        XCTAssertTrue(game.button("Locked fighter").waitForExistence(timeout: 5), "The Warden should not be playable yet")
        game.tap("Ysolde Karr")
        game.tap("Heavy")
        game.wait(0.35)
        game.photograph("Fighters - a move on show")
        game.tap("Locked fighter")
        XCTAssertTrue(game.app.staticTexts["Finish the story to meet them."].waitForExistence(timeout: 5))
    }

    @MainActor
    func testSwitchesRememberWhatTheyWereSetTo() {
        let game = Game(self)
        game.tap("Settings")
        game.expect("Music")
        XCTAssertEqual(game.button("Music").value as? String, "On")
        game.tap("Music")
        XCTAssertEqual(game.button("Music").value as? String, "Off")
        game.tap("Back")
        game.tap("Settings")
        game.expect("Music")
        XCTAssertEqual(game.button("Music").value as? String, "Off")
    }

    /// Progress goes only after a question, and the settings stay.
    @MainActor
    func testErasingProgressAsksFirst() {
        let game = Game(self, "-night", "juno,4")
        game.tap("Settings")
        game.tap("Music")
        game.tap("Erase progress")
        game.wait(1)
        game.photograph("Settings - erasing")
        game.answer("Cancel")
        game.tap("Back")
        game.tap("Long Night")
        game.expect("Give up")
        game.tap("Back")
        game.tap("Settings")
        game.tap("Erase progress")
        game.answer("Erase")
        XCTAssertEqual(game.button("Music").value as? String, "Off")
        game.tap("Back")
        game.tap("Long Night")
        game.expect("Start")
    }

    // MARK: Shop and wardrobe

    @MainActor
    func testTheShopSellsColorsAndEverybodyWearsThem() {
        let game = Game(self, "-unlockAll")
        game.tap("Shop")
        game.expect("Buy")
        XCTAssertEqual(game.button("Buy").label, "Buy Afterblow Premium for $0.99")
        game.photograph("Shop - Premium")
        for name in ["Midnight Colors", "Ink Colors", "Candy Colors", "Phosphor Colors", "Afterblow Styles"] {
            game.tap(name)
            XCTAssertEqual(game.button("Buy").label, "Buy \(name) for $0.99")
            game.wait(1.2)
            game.photograph("Shop - \(name)")
        }
        game.tap("Midnight Colors")
        game.tap("Buy")
        game.expect(text: "Thank you! Midnight Colors are yours.")
        game.photograph("Shop - bought")
        game.tap("Wear everywhere")
        XCTAssertTrue(game.button("Wear everywhere").label == "All wear it")
        game.tap("Back")

        game.expect("Story")
        game.photograph("Title - dressed")
        game.tap("Fighters")
        game.expect("Midnight colors")
        XCTAssertTrue(game.button("Midnight colors").isSelected)
        game.photograph("Fighters - dressed")
        // Something that can only be earned says how.
        game.tap("Gold colors")
        game.expect(text: "Gold colors: win 25 fights as Juno. 0 so far.")
        // Something that is sold leads to the shop, and back again.
        game.tap("Void afterblow")
        game.wait(1)
        game.photograph("Fighters - trying an afterblow")
        game.tap("Shop ▶")
        game.expect("Buy")
        game.tap("Back")
        game.expect("Midnight colors")
    }

    @MainActor
    func testTheShopCopesWithEverythingThatCanGoWrong() {
        var game = Game(self, "-mockStore", "offline")
        game.tap("Shop")
        game.expect("Try again")
        game.photograph("Shop - offline")
        game.app.terminate()

        game = Game(self, "-mockStore", "pending")
        game.tap("Shop")
        game.tap("Buy")
        game.expect(text: "Waiting for approval")
        XCTAssertFalse(game.button("Buy").exists, "What waits for approval must not be bought twice")
        game.photograph("Shop - waiting")
        game.app.terminate()

        // Whoever changes their mind hears nothing about it, neither while buying nor while restoring.
        game = Game(self, "-mockStore", "cancelled")
        game.tap("Shop")
        game.tap("Buy")
        game.wait(0.5)
        game.expect("Buy")
        game.tap("Restore purchases")
        game.wait(1)
        game.expect(text: "All color sets, all afterblow styles, and second colors for everybody at once.")
        game.app.terminate()

        game = Game(self)
        game.tap("Shop")
        game.tap("Restore purchases")
        game.expect(text: "This Apple Account has not bought anything here yet.")
        game.photograph("Shop - nothing to restore")
        game.app.terminate()

        game = Game(self, "-mockStore", "notAllowed")
        game.tap("Shop")
        game.tap("Buy")
        game.expect(text: "Purchases are switched off on this device.")
    }

    /// One thing a day can be worn for watching an ad. No other ad is ever offered in the shop.
    @MainActor
    func testTheShopLendsOneThingADay() {
        let game = Game(self, "-mockAds", "watched")
        game.tap("Shop")
        game.expect("Buy")
        XCTAssertFalse(game.button("Borrow").exists, "Premium is not for a day")
        game.tap("Ink Colors")
        game.expect("Borrow")
        game.photograph("Shop - for a day")
        game.tap("Borrow")
        game.expect("Wear for today")
        XCTAssertEqual(game.button("Wear for today").label, "Wear on Juno")
        game.tap("Wear for today")
        game.wait(0.5)
        XCTAssertEqual(game.button("Wear for today").label, "Yours until midnight")
        XCTAssertEqual(game.button("Buy").label, "Buy Ink Colors for $0.99", "It can still be bought")
        game.photograph("Shop - borrowed")
        game.tap("Candy Colors")
        game.wait(1)
        XCTAssertFalse(game.button("Borrow").exists, "One thing a day")
        game.app.terminate()

        // Without an ad network there is nothing to see of all this.
        let plain = Game(self)
        plain.tap("Shop")
        plain.tap("Ink Colors")
        plain.expect("Buy")
        XCTAssertFalse(plain.button("Borrow").exists)
    }

    /// Apple's own purchase code against Xcode's test store: the prices, a purchase, what is
    /// left of it after a new start, and a refund. No money and no Apple Account involved.
    @MainActor
    func testBuyingInXcodesTestStore() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Config/Afterblow.storekit")
        let store = try SKTestSession(contentsOf: file)
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
        defer { store.clearTransactions() }

        var game = Game(self, usesTestStore: true)
        game.tap("Shop")
        game.tap("Ink Colors")
        game.expect("Buy", within: 20)
        XCTAssertEqual(game.button("Buy").label, "Buy Ink Colors for $0.99")
        game.photograph("Test store - before")
        game.tap("Buy")
        game.expect("Wear", within: 20)
        game.photograph("Test store - bought")
        XCTAssertEqual(store.allTransactions().map(\.productIdentifier), ["afterblow.colors.ink"])
        game.app.terminate()

        // Still there after a new start, without asking for it.
        game = Game(self, usesTestStore: true)
        game.tap("Shop")
        game.tap("Ink Colors")
        game.expect("Wear", within: 20)

        // The App Store takes it back while the game is running.
        let purchase = try XCTUnwrap(store.allTransactions().first)
        try store.refundTransaction(identifier: purchase.identifier)
        game.expect("Buy", within: 20)
    }

    // MARK: Other screens

    /// The size inside the safe areas of the oldest iPhone that has iOS 15, of one with a home
    /// button, of a small one with a notch, and of the largest.
    @MainActor
    func testEveryMenuFitsOnSmallAndLargeScreens() {
        for size in ["568x320", "667x375", "712x354", "832x419"] {
            let game = Game(self, "-unlockAll", "-canvas", size)
            game.expect("Story")
            game.wait(0.5)
            game.photograph("Size \(size) - Title")
            for name in ["Story", "Freestyle", "Long Night", "Daily Bout", "Fighters", "Shop", "Settings"] {
                game.tap(name)
                game.expect("Back")
                game.wait(1)
                game.photograph("Size \(size) - \(name)")
                game.tap("Back")
            }
            game.app.terminate()
        }
    }

    // MARK: Story

    @MainActor
    func testTheStoryStartsWithWordsAndLessons() {
        let game = Game(self)
        game.tap("Story")
        game.expect("Skip the conversation")
        game.wait(1.5)
        game.photograph("Prologue")
        // The first tap finishes the line, the second turns the page.
        game.tapScreen(0.5, 0.4)
        game.tapScreen(0.5, 0.4)
        game.tap("Skip the conversation")

        // Straight on into the first chapter, without a menu in between.
        game.expect(text: "1. Three Seconds")
        game.wait(1.5)
        game.photograph("Conversation")
        game.tap("Skip the conversation")

        game.wait(1)
        game.photograph("Versus")
        game.expect("Skip the lessons", within: 20)
        game.wait(2.5)
        game.photograph("Lesson")
        game.tap("Skip the lessons")

        game.tap("Pause")
        game.expect("Resume")
        game.photograph("Pause")
        game.tap("Resume")
        game.tap("Pause")
        game.tap("Quit")

        // The words can be read again, but nobody is taught twice.
        let first = game.button(startingWith: "Chapter 1,")
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        first.tap()
        game.tap("Skip the conversation")
        game.expect("Pause", within: 20)
        game.wait(1)
        XCTAssertFalse(game.button("Skip the lessons").exists)
    }

    // MARK: Fights

    /// The seventh day of Daily Bouts brings a new look, and the result offers to put it on.
    @MainActor
    func testWhatAFightBringsIsWornAtOnce() {
        let game = Game(self, "-days", "6")
        game.tap("Daily Bout")
        game.tap("Fight!")
        // Nobody plays: one round and the words around it.
        game.expect("Wear it", within: 150)
        game.wait(0.5)
        game.photograph("Result - something new")
        game.tap("Wear it")
        game.expect("Wearing it")
        game.photograph("Result - wearing it")
        game.tap("Menu")
        game.expect("Daily Bout")
    }

    /// Fists, feet, a special, a throw and an echo, until somebody has won.
    @MainActor
    func testAWholeFightFromTheFirstBellToTheRematch() {
        let game = Game(self, "-bout", "juno,mika,cove")
        game.expect("Light", within: 25)
        game.wait(2.5)

        let stick = game.place(of: "Stick"), light = game.place(of: "Light"), heavy = game.place(of: "Heavy")
        let special = game.place(of: "Special"), again = game.place(of: "Again"), surge = game.place(of: "Surge")
        // The longest fight there can be: three rounds of a minute, and the words between them.
        let deadline = Date().addingTimeInterval(210)
        var round = 0
        while !game.button("Rematch").exists, Date() < deadline {
            game.push(stick, right: 1, for: 0.35)
            [light, light, light, heavy, special].forEach { $0.tap() }
            if round == 2 { game.photograph("Fight - played by the test") }
            if round % 3 == 2 { again.tap() }
            if round % 4 == 3 { surge.tap() }
            round += 1
        }
        game.expect("Rematch", within: 20)
        game.photograph("Result")
        game.tap("Rematch")
        game.expect("Light", within: 20)
        game.tap("Pause")
        game.tap("Quit")
        game.expect("Fight!")
    }

    /// A night that has been going on for four bouts: a gift, the next rival, and giving up.
    @MainActor
    func testTheLongNightGoesOnFromBoutToBout() {
        let game = Game(self, "-night", "juno,4")
        game.tap("Long Night")
        game.expect("Gift")
        game.photograph("Long Night - gifts")
        game.tap("Gift")
        game.expect("Fight!")
        game.photograph("Long Night - next bout")
        game.tap("Fight!")
        game.expect("Pause", within: 25)
        game.tap("Pause")
        XCTAssertFalse(game.button("Restart").exists, "In a night every bout counts")
        game.photograph("Long Night - pause")
        // The night waits.
        game.tap("Quit")
        game.expect("Fight!")
        game.wait(1)
        game.tap("Give up")
        game.answer("Fight on")
        game.tap("Give up")
        game.photograph("Long Night - giving up")
        game.answer("Give up")
        game.expect("Start")
    }

    /// Losing without lifting a thumb: the bout can be fought once more for an ad, but only once.
    @MainActor
    func testTheLastBoutOfANightCanBeFoughtOnceMore() {
        let game = Game(self, "-night", "juno,9", "-mockAds", "watched")
        let again = "Watch an ad: once more"
        game.tap("Long Night")
        game.tap("Gift")
        game.tap("Fight!")
        game.expect("Pause", within: 25)
        game.expect(again, within: 120)
        game.expect("New night")
        XCTAssertTrue(game.app.staticTexts["Advice"].exists, "Whoever loses hears what would have helped")
        game.photograph("Long Night - once more")
        game.tap(again)
        game.expect("Pause", within: 25)
        game.expect("New night", within: 120)
        XCTAssertFalse(game.button(again).exists, "Once a night")
        game.photograph("Long Night - over")
    }

    /// Apple's controller on the glass stands in for a real one: the game's own buttons make
    /// way for it, and come back as soon as somebody touches the screen.
    @MainActor
    func testAGameControllerTakesOver() {
        let game = Game(self, "-virtualPad", "-bout", "juno,mika,cove")
        game.expect("Light", within: 25)
        game.wait(2.5)
        game.photograph("Controller - before")
        // X, on the left of its four buttons.
        game.tapScreen(0.752, 0.704)
        game.wait(0.6)
        game.photograph("Controller - in use")
        XCTAssertFalse(game.button("Light").exists, "The buttons on the glass should make way")
        game.expect("Pause")
        game.tapScreen(0.5, 0.45)
        game.expect("Light")
    }

    /// Two people at the two ends of one phone: each half has its own stick, buttons and verdict.
    @MainActor
    func testTwoPlayersShareTheScreen() {
        let menu = Game(self, "-unlockAll")
        menu.tap("Freestyle")
        menu.expect("You: Juno")
        menu.tap("Mode")
        menu.expect("Player 1: Juno")
        menu.expect("Player 2: Random")
        XCTAssertFalse(menu.button("Skill").exists, "Nobody needs to know how good the computer is")
        menu.photograph("Two players - choosing")
        menu.tap("Fight!")
        menu.wait(1.5)
        menu.photograph("Two players - versus")
        menu.app.terminate()

        let game = Game(self, "-duel", "-bout", "juno,rook,fair")
        game.expect("Player 1 Light", within: 25)
        game.expect("Player 2 Light")
        game.wait(2.5)
        game.photograph("Two players - start")
        // To the right as the first player sees it, which is down on the screen.
        game.push(game.place(of: "Player 1 Stick"), up: -1, for: 1.2)
        for _ in 0..<4 { game.tap("Player 1 Heavy") }
        game.photograph("Two players - first one hits")
        // The other way round for the second.
        game.push(game.place(of: "Player 2 Stick"), up: -1, for: 1.2)
        game.tap("Player 2 Special")
        game.wait(0.3)
        game.photograph("Two players - second one hits")
        game.tap("Pause")
        game.expect("Resume")
        game.photograph("Two players - pause")
        game.tap("Resume")
        let light = game.place(of: "Player 1 Light")
        game.push(game.place(of: "Player 1 Stick"), up: -1, for: 2)
        for _ in 0..<60 where !game.button("Rematch").exists { light.tap() }
        game.expect("Rematch", within: 60)
        game.wait(0.5)
        game.photograph("Two players - result")
        game.tap("Rematch")
        game.expect("Player 2 Light", within: 25)
    }

    /// From the smallest phone the game runs on to the largest one.
    @MainActor
    func testTwoPlayersFitOnEveryScreen() {
        for size in ["568x320", "667x375", "812x375", "956x440", "1024x768"] {
            let game = Game(self, "-canvas", size, "-duel", "-bout", "silas,warden,clock")
            game.expect("Player 2 Light", within: 25)
            game.wait(2.5)
            game.photograph("Two players - \(size)")
            game.app.terminate()
        }
    }

    @MainActor
    func testAFightWaitsWhileThePlayerIsAway() {
        let game = Game(self, "-bout", "rook,dex,fair")
        game.expect("Light", within: 25)
        game.wait(2)
        XCUIDevice.shared.press(.home)
        game.wait(1)
        game.app.activate()
        game.expect("Resume", within: 15)
        game.tap("Resume")
        game.expect("Light")
    }

    /// Everybody fights somewhere, and every place is seen.
    @MainActor
    func testEveryFighterAndEveryStageOnScreen() {
        let bouts = [
            "juno,bram,mill", "sable,rook,cove", "mika,ines,fair", "tobias,vesper,garden", "kato,nova,frost",
            "wen,dex,clock", "ysolde,bolt,garden", "odile,pim,cove", "ash,silas,fair", "lumen,warden,clock",
        ]
        for bout in bouts {
            let game = Game(self, "-unlockAll", "-watch", "-bout", bout)
            game.expect("Pause", within: 25)
            // Past the announcements and into the thick of it.
            game.wait(7)
            game.photograph("Bout - " + bout.replacingOccurrences(of: ",", with: " "))
            game.app.terminate()
        }
    }

    /// What is sold, worn where it matters.
    @MainActor
    func testFightsInEverythingTheShopSells() {
        let looks = [("midnight,ember", "juno,silas,clock"), ("ink,void", "vesper,rook,frost"), ("candy,prism", "bram,dex,fair"),
                     ("phosphor,static", "ysolde,ash,garden")]
        for (look, bout) in looks {
            let game = Game(self, "-unlockAll", "-owned", "premium", "-wear", look, "-watch", "-bout", bout)
            game.expect("Pause", within: 25)
            game.wait(8)
            game.photograph("Look - " + look.replacingOccurrences(of: ",", with: " "))
            game.wait(2.5)
            game.photograph("Look - " + look.replacingOccurrences(of: ",", with: " ") + " 2")
            game.app.terminate()
        }
    }
}
