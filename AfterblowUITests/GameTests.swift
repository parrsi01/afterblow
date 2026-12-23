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
        for name in ["Story", "Freestyle", "Daily Bout", "Fighters", "Settings"] { game.expect(name) }
        game.photograph("Title")

        game.tap("Story")
        XCTAssertTrue(game.button(startingWith: "Chapter 16").waitForExistence(timeout: 5) || game.button(startingWith: "Chapter 1").exists)
        game.photograph("Story")
        game.tap("Back")

        game.tap("Freestyle")
        game.expect("Fight!")
        game.photograph("Freestyle")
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

        let first = game.button(startingWith: "Chapter 1,")
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        first.tap()
        game.expect("Skip the conversation")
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
        XCTAssertTrue(first.waitForExistence(timeout: 5))
    }

    // MARK: Fights

    /// Fists, feet, a special, a throw and an echo, until somebody has won.
    @MainActor
    func testAWholeFightFromTheFirstBellToTheRematch() {
        let game = Game(self, "-bout", "juno,mika,cove")
        game.expect("Light", within: 25)
        game.wait(2.5)

        let deadline = Date().addingTimeInterval(110)
        var round = 0
        while !game.button("Rematch").exists, Date() < deadline {
            game.push(right: 1, for: 0.35)
            for name in ["Light", "Light", "Light", "Heavy", "Special"] where game.button(name).exists { game.button(name).tap() }
            if round == 2 { game.photograph("Fight - played by the test") }
            if round % 3 == 2, game.button("Echo").exists { game.button("Echo").tap() }
            if round % 4 == 3, game.button("Surge").exists { game.button("Surge").tap() }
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
}
