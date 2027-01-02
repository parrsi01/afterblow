import UIKit
import XCTest

/// The game as a player's thumbs know it: starts it, presses its buttons, takes pictures.
///
/// Every start is with an empty save that is never written to disk, so no test sees what
/// another one did. Pictures go into the test report. On a simulator they are also written
/// to `Screenshots/<device>` next to the project, where other tools can look at them.
@MainActor
struct Game {
    let app = XCUIApplication()
    private let test: XCTestCase

    /// See `AppConfiguration` for the arguments. Purchases go to a pretend store, unless the
    /// test brings Xcode's.
    init(_ test: XCTestCase, _ arguments: String..., usesTestStore: Bool = false) {
        self.test = test
        app.launchArguments = ["-temporaryProfile"] + arguments
        if !usesTestStore, !arguments.contains("-mockStore") { app.launchArguments += ["-mockStore", "succeeds"] }
        app.launch()
    }

    // MARK: Pressing things

    func button(_ name: String) -> XCUIElement { app.buttons[name].firstMatch }

    /// A button whose label begins like this, for those that say more than their name.
    func button(startingWith start: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
    }

    func expect(_ name: String, within seconds: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        guard !button(name).waitForExistence(timeout: seconds) else { return }
        // Whoever reads the report wants to see what was there instead.
        photograph("Missing - \(name)")
        XCTFail("There is no button called \(name)", file: file, line: line)
    }

    /// The buttons of a result are there for a second before they take a tap.
    func tap(_ name: String, within seconds: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        expect(name, within: seconds, file: file, line: line)
        let button = button(name)
        for _ in 0..<15 where !button.isEnabled { wait(0.2) }
        button.tap()
    }

    /// Words that are only there to be read.
    func expect(text: String, within seconds: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.staticTexts[text].firstMatch.waitForExistence(timeout: seconds), "Nowhere does it say \(text)", file: file, line: line)
    }

    /// Somewhere on the screen, in shares of its width and height.
    func tapScreen(_ x: CGFloat = 0.5, _ y: CGFloat = 0.5) { point(x, y).tap() }

    private func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    /// Where a button is, as a place on the screen: pressing there works even if the button
    /// goes away in the meantime, as the controls do when a fight ends.
    func place(of name: String) -> XCUICoordinate {
        let frame = button(name).frame
        return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY))
    }

    /// Answers the question that has come up.
    func answer(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let choice = app.alerts.buttons[name].firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 10), "Nothing asks for \(name)", file: file, line: line)
        choice.tap()
    }

    /// Pushes the stick and holds it there.
    func push(_ stick: XCUICoordinate, right: CGFloat = 0, up: CGFloat = 0, for seconds: TimeInterval) {
        let there = stick.withOffset(CGVector(dx: right * 40, dy: -up * 40))
        stick.press(forDuration: 0.02, thenDragTo: there, withVelocity: .fast, thenHoldForDuration: seconds)
    }

    /// Goes to another app for a moment. The Home button does nothing on a simulated phone that
    /// folds, so Settings is opened there.
    func leave(for seconds: TimeInterval = 1, file: StaticString = #filePath, line: UInt = #line) {
        XCUIDevice.shared.press(.home)
        if !isAway(within: 3) { XCUIApplication(bundleIdentifier: "com.apple.Preferences").launch() }
        XCTAssertTrue(isAway(within: 10), "The game is still in front", file: file, line: line)
        wait(seconds)
        app.activate()
    }

    private func isAway(within seconds: TimeInterval) -> Bool {
        let end = Date(timeIntervalSinceNow: seconds)
        while app.state == .runningForeground, Date() < end { wait(0.2) }
        return app.state != .runningForeground
    }

    func wait(_ seconds: TimeInterval) { _ = XCTWaiter.wait(for: [XCTestExpectation(description: "time passes")], timeout: seconds) }

    // MARK: Pictures

    func photograph(_ name: String) {
        // The whole screen, because a picture of only the app comes out cropped in landscape.
        // It may arrive lying on its side, so it is drawn once more to stand upright.
        let shot = XCUIScreen.main.screenshot().image
        let format = UIGraphicsImageRendererFormat()
        format.scale = shot.scale
        let upright = UIGraphicsImageRenderer(size: shot.size, format: format).image { _ in
            shot.draw(in: CGRect(origin: .zero, size: shot.size))
        }
        let attachment = XCTAttachment(image: upright)
        attachment.name = name
        attachment.lifetime = .keepAlways
        test.add(attachment)
        #if targetEnvironment(simulator)
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Screenshots", isDirectory: true)
            .appendingPathComponent(UIDevice.current.name, isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? upright.pngData()?.write(to: folder.appendingPathComponent(name + ".png"))
        #endif
    }
}
