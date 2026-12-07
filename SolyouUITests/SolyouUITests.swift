import XCTest

final class SolyouUITests: XCTestCase {
    func testAddBuildHabitAndTick() {
        let app = launchClean()
        addHabit(named: "Read", quit: false, in: app)
        app.tabBars.buttons["Today"].tap()
        let complete = app.buttons["complete.Read"]
        XCTAssertTrue(complete.waitForExistence(timeout: 5))
        complete.tap()
        XCTAssertTrue(app.staticTexts["1 day streak"].waitForExistence(timeout: 5))
    }

    func testAddQuitHabitAndLogSlip() {
        let app = launchClean()
        addHabit(named: "Coffee", quit: true, in: app)
        app.tabBars.buttons["Today"].tap()
        XCTAssertTrue(app.staticTexts["1 day clean"].waitForExistence(timeout: 5))
        app.buttons["slip.Coffee"].tap()
        app.buttons["Log slip"].tap()
        XCTAssertTrue(app.staticTexts["0 days clean"].waitForExistence(timeout: 5))
    }

    func testThreeDayMilestoneAppears() {
        let days = ["2026-04-01T12:00:00Z", "2026-04-02T12:00:00Z", "2026-04-03T12:00:00Z"]
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-store"]
        app.launchEnvironment["SOLYOU_NOW"] = days[0]
        app.launch()
        addHabit(named: "Read", quit: false, in: app)
        tickRead(in: app)
        app.terminate()

        app.launchArguments = ["-ui-testing"]
        for day in days.dropFirst() {
            app.launchEnvironment["SOLYOU_NOW"] = day
            app.launch()
            tickRead(in: app)
            if day != days[2] {
                app.terminate()
            }
        }

        XCTAssertTrue(app.buttons["milestone.continue"].waitForExistence(timeout: 5))
    }

    private func launchClean() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-store"]
        app.launch()
        return app
    }

    private func addHabit(named name: String, quit: Bool, in app: XCUIApplication) {
        let add = app.buttons["addHabit"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        let field = app.textFields["habitName"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(name)
        if quit {
            app.buttons["kindQuit"].tap()
        }
        app.buttons["saveHabit"].tap()
        XCTAssertTrue(app.buttons["addHabit"].firstMatch.waitForExistence(timeout: 5))
    }

    private func tickRead(in app: XCUIApplication) {
        app.tabBars.buttons["Today"].tap()
        let complete = app.buttons["complete.Read"]
        XCTAssertTrue(complete.waitForExistence(timeout: 5))
        complete.tap()
    }
}
