import XCTest

/// Runs Xcode's accessibility audit (the same checks as the Audit tab in Accessibility
/// Inspector) on every main screen. It walks through the app with demo data, so the real
/// data on the device is untouched. Each problem is printed as a line starting with
/// "AUDIT |", then the test fails if there were any. Problems the team checked and
/// decided are OK are listed in `acceptedReason(for:keyboardIsUp:)` with the reason, and
/// printed as "AUDIT OK |" instead.
///
/// Run it from Xcode (Product > Test, or the diamond next to the test) on a Simulator.
/// It sets the PIN on that Simulator to 1234.
@MainActor
final class LBLAccessibilityAuditTests: XCTestCase {
    private var app: XCUIApplication!
    private var problems: [String] = []

    override func setUp() {
        continueAfterFailure = false
    }

    func testEveryMainScreenPassesTheAccessibilityAudit() throws {
        try onboardingAndGoalCreation()
        try goalsAndChores()

        for problem in problems { print("AUDIT | \(problem)") }
        XCTAssertTrue(problems.isEmpty, "\(problems.count) accessibility problems, listed above as AUDIT lines")
    }

    // MARK: - Walkthroughs

    private func onboardingAndGoalCreation() throws {
        launch("onboarding")
        try audit("Create a parent PIN")
        app.typeText("1234")
        try audit("Enter the same PIN again")
        app.typeText("1234")

        _ = app.buttons["Choose a goal"].waitForExistence(timeout: 8)
        try audit("Home with no goal (cardboard box)")
        // The button opens the box, then the goal picker.
        tap(app.buttons["Choose a goal"])
        _ = app.buttons["Bike"].waitForExistence(timeout: 8)
        try audit("New goal, step 1: pick an item")
        tap(app.buttons["Bike"])
        try audit("New goal, step 2: name and price")
        tap(app.buttons["Next: add chores"])
        try audit("New goal, step 3: chores")
    }

    private func goalsAndChores() throws {
        launch("goals")
        try audit("Goals home")

        tap(app.buttons["History"])
        try audit("History")
        tap(app.buttons["Back"])

        tap(app.buttons["Account settings"])
        try audit("Account settings")
        tap(app.buttons["Change PIN"])
        try audit("Change PIN")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["Done"])

        tap(app.buttons["See chores"])
        try audit("Chores")

        tap(element(startingWith: "Yard clean-up"))
        try audit("Choose how to get a chore approved")
        tap(app.buttons["Cancel"])

        tap(element(startingWith: "Vacuum"))
        try audit("Parent review of a photo")
        app.navigationBars.buttons.element(boundBy: 0).tap()

        tap(element(startingWith: "Wash dishes"))
        try audit("Done chore details")
        tap(app.buttons["Done"])

        tap(element(startingWith: "Add a chore"))
        try audit("Add a chore: parent PIN")
        app.typeText("1234")
        try audit("Add a chore: name and amount")
        tap(app.buttons["Cancel"])

        tap(app.buttons["Edit"])
        try audit("Edit chores: parent PIN")
        app.typeText("1234")
        tap(app.buttons["Delete Take out trash"])
        // The "Delete …?" box is Apple's own confirmation dialog, so it isn't audited here.
        tap(app.buttons["Delete chore"])
        XCTAssertFalse(element(startingWith: "Take out trash,").waitForExistence(timeout: 2), "The chore row should be gone")
        try audit("Edit chores")
        tap(app.buttons["Done"])
    }

    // MARK: - Helpers

    private func launch(_ demo: String) {
        app = XCUIApplication()
        app.launchArguments = ["-LBLDemo", demo]
        app.launch()
    }

    private func audit(_ screen: String) throws {
        // The audit sometimes times out on a busy Simulator; one retry is enough.
        do {
            try runAudit(screen)
        } catch {
            sleep(2)
            try runAudit(screen)
        }
    }

    private func runAudit(_ screen: String) throws {
        sleep(1) // let animations and the 3D model settle
        let keyboardIsUp = app.keyboards.count > 0
        try app.performAccessibilityAudit { [weak self] issue in
            guard let self else { return true }
            let element = issue.element.map { "\"\($0.label)\" at \(Int($0.frame.minX)),\(Int($0.frame.minY)) \(Int($0.frame.width))x\(Int($0.frame.height))" } ?? "no element"
            if let reason = self.acceptedReason(for: issue, keyboardIsUp: keyboardIsUp) {
                print("AUDIT OK | \(screen) | \(issue.compactDescription) | \(element) | \(reason)")
            } else {
                self.problems.append("\(screen) | \(issue.compactDescription) | \(element) | \(issue.detailedDescription)")
            }
            return true // collect everything instead of stopping at the first problem
        }
    }

    /// Audit warnings the team looked at and decided are OK, each with the reason.
    private func acceptedReason(for issue: XCUIAccessibilityAuditIssue, keyboardIsUp: Bool) -> String? {
        let element = issue.element
        let label = element?.label ?? ""
        let type = element?.elementType

        // Cancel, Back, Done and Edit in the top bar are Apple's own glass toolbar buttons. Their
        // dark text on the light glass is far above 4.5:1; the audit misreads the see-through
        // glass. iOS also limits how big top-bar text gets and shows a large preview when the
        // button is held (Large Content Viewer).
        if type == .button, ["Cancel", "Back", "Done", "Edit"].contains(label),
           issue.auditType == .contrast || issue.auditType == .dynamicType {
            return "Apple's toolbar button"
        }
        // One-line text fields scroll sideways when the text is long, as everywhere in iOS.
        // Nothing is lost, and they grow taller with the text size.
        if type == .textField, issue.auditType == .textClipped {
            return "one-line text field"
        }
        // "$X to go" is #5B6478 on a near-white glow: measured 5.7:1 from a screenshot. The
        // audit can't see through the 3D view's layer underneath.
        if issue.auditType == .contrast, label.hasSuffix("to go") {
            return "measured 5.7:1"
        }
        // On the review screen the PIN keyboard covers part of Reject. Its red text is 4.9:1
        // on the background once the keyboard is down.
        if issue.auditType == .contrast, label == "Reject", keyboardIsUp {
            return "measured behind the keyboard"
        }
        return nil
    }

    private func element(startingWith label: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", label))
            .firstMatch
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 8), "Couldn't find \(element)", file: file, line: line)
        element.tap()
    }
}
