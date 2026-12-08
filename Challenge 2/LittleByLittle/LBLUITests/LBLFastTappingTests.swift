import XCTest

/// Taps through the app as fast as a kid would, to catch crashes that only happen when
/// screens open and close quickly (for example while a 3D model is still loading).
/// Uses demo data, so the real data on the device is untouched.
@MainActor
final class LBLFastTappingTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
    }

    func testCreatingGoalsQuicklyDoesNotCrash() {
        launch("empty")
        tap(app.buttons["Choose a goal"])
        createGoal(item: "Bike")

        for item in ["Phone", "Console", "Guitar", "Skateboard"] {
            tap(element(startingWith: "New goal"))
            createGoal(item: item)
        }
    }

    func testSwitchingScreensQuicklyDoesNotCrash() {
        launch("goals")
        for _ in 0..<12 {
            tap(element(startingWith: "Game console"), wait: false)
            tap(element(startingWith: "New bike"), wait: false)
            tap(app.buttons["See chores"], wait: false)
            backFromChores()
            tap(element(startingWith: "New goal"), wait: false)
            tap(app.buttons["Bike"], wait: false)
            app.navigationBars.buttons.element(boundBy: 0).tap()
            tap(app.buttons["Phone"], wait: false)
            app.navigationBars.buttons.element(boundBy: 0).tap()
            tap(app.buttons["Cancel"], wait: false)
            assertStillRunning()
        }
    }

    // MARK: - Helpers

    /// Picks an item, adds one chore and creates the goal, without pausing in between.
    private func createGoal(item: String) {
        tap(app.buttons[item])
        tap(app.buttons["Next: add chores"])
        tap(element(startingWith: "Wash dishes"))
        app.typeText("5")
        tap(app.buttons["Add"])
        tap(app.buttons["Create Goal"])
        assertStillRunning()
    }

    private func backFromChores() {
        let back = app.navigationBars.buttons.element(boundBy: 0)
        if back.waitForExistence(timeout: 3) { back.tap() }
    }

    private func launch(_ demo: String) {
        app = XCUIApplication()
        app.launchArguments = ["-LBLDemo", demo]
        app.launch()
    }

    private func assertStillRunning(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(app.state, .runningForeground, "The app crashed or closed", file: file, line: line)
    }

    private func element(startingWith label: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", label))
            .firstMatch
    }

    /// Taps as soon as the element exists. With `wait: false` it only waits briefly, like a
    /// quick double-tap, and skips the element if it isn't there yet.
    private func tap(_ element: XCUIElement, wait: Bool = true, file: StaticString = #filePath, line: UInt = #line) {
        if wait {
            XCTAssertTrue(element.waitForExistence(timeout: 8), "Couldn't find \(element)", file: file, line: line)
            element.tap()
        } else if element.waitForExistence(timeout: 1.5), element.isHittable {
            element.tap()
        }
    }
}
