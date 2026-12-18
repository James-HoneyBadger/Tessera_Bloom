import XCTest

final class GardenUITests: XCTestCase {
    func testPlantPauseResetAndRestore() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Tessera Bloom"].waitForExistence(timeout: 10))
        let pause = app.buttons["Pause"]
        if pause.exists { pause.tap() }
        XCTAssertTrue(app.buttons["Grow"].exists)
        app.buttons["New garden"].tap()
        app.buttons["Empty garden"].tap()
        let garden = app.buttons["garden"]
        XCTAssertTrue(garden.waitForExistence(timeout: 5))
        XCTAssertEqual(garden.value as? String, "0 living cells")
        tapVisible(app.buttons["Wander"], app)
        for _ in 0..<3 where !garden.isHittable { app.swipeDown() }
        garden.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertEqual(garden.value as? String, "5 living cells")
        tapVisible(app.buttons["Undo last change"], app)
        XCTAssertEqual(garden.value as? String, "0 living cells")
        tapVisible(app.buttons["Island"], app)
        for _ in 0..<3 where !garden.isHittable { app.swipeDown() }
        garden.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertEqual(garden.value as? String, "4 living cells")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Grow"].waitForExistence(timeout: 10))
        XCTAssertEqual(garden.value as? String, "4 living cells")
        app.buttons["Grow"].tap()
        XCTAssertTrue(app.buttons["Pause"].exists)
    }

    func testSettingsAndSeedSelectionPersist() {
        let app = XCUIApplication()
        app.launch()
        if app.buttons["Pause"].exists { app.buttons["Pause"].tap() }
        tapVisible(app.buttons["Ripple"], app)
        let settings = app.buttons["Garden settings"]
        for _ in 0..<3 where !settings.isHittable { app.swipeDown() }
        settings.tap()
        XCTAssertTrue(app.navigationBars["Garden settings"].waitForExistence(timeout: 5))
        tapVisible(app.buttons["Slow"], app)
        tapVisible(app.buttons["Twilight"], app)
        app.buttons["Done"].tap()
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Grow"].waitForExistence(timeout: 10))
        let ripple = app.buttons["Ripple"]
        for _ in 0..<3 where !ripple.isHittable { app.swipeUp() }
        XCTAssertTrue(ripple.isSelected)
        for _ in 0..<3 where !settings.isHittable { app.swipeDown() }
        settings.tap()
        XCTAssertTrue(app.navigationBars["Garden settings"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Slow"].isSelected || app.buttons["Slow"].value as? String == "Selected")
        XCTAssertTrue(app.buttons["Twilight"].isSelected || app.buttons["Twilight"].value as? String == "Selected")
        app.buttons["Done"].tap()
    }

    private func tapVisible(_ element: XCUIElement, _ app: XCUIApplication) {
        for _ in 0..<5 where !element.isHittable { app.swipeUp() }
        XCTAssertTrue(element.isHittable, "Control should be visible: \(element)")
        element.tap()
    }
}
