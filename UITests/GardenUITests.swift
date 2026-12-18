import XCTest

final class GardenUITests: XCTestCase {
    func testPlantPauseResetAndRestore() throws {
        let app = XCUIApplication()
        app.launch()
        let pause = app.buttons["Pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 10))
        pause.tap()
        XCTAssertTrue(app.buttons["Grow"].exists)
        app.buttons["New garden"].tap()
        app.buttons["Empty garden"].tap()
        let garden = app.buttons["garden"]
        XCTAssertTrue(garden.waitForExistence(timeout: 5))
        XCTAssertEqual(garden.value as? String, "0 living cells")
        app.buttons["Wander"].tap()
        garden.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertEqual(garden.value as? String, "5 living cells")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 10))
        app.buttons["Pause"].tap()
        XCTAssertEqual(garden.value as? String, "5 living cells")
        app.buttons["Grow"].tap()
        XCTAssertTrue(app.buttons["Pause"].exists)
    }
}
