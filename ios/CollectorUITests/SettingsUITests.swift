import XCTest

final class SettingsUITests: XCTestCase {
    func testSettingsShowsSyncControls() {
        let app = XCUIApplication()
        app.launch()

        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 4))
        let sync = app.switches["Sync"]
        XCTAssertTrue(sync.waitForExistence(timeout: 2))
        if (sync.value as? String) == "1" {
            XCTAssertTrue(app.segmentedControls["Sync with"].waitForExistence(timeout: 2))
        } else {
            XCTAssertFalse(app.buttons["Test connection"].exists)
            XCTAssertFalse(app.buttons["iCloud"].exists)
        }
        let credit = app.staticTexts["by RRZQ"]
        if !credit.exists {
            app.swipeUp()
        }
        XCTAssertTrue(credit.waitForExistence(timeout: 2))
        XCTAssertTrue(app.links["https://github.com/RRZQ-Europe/collector"].exists)
    }
}
