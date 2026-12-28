import XCTest

final class CollectionScreenUITests: XCTestCase {
    func testEmptyCollectionCanSwitchModeAndOpenANewItem() {
        let app = XCUIApplication()
        app.launch()
        openFirstCollection(in: app)

        XCTAssertTrue(app.staticTexts["No items yet"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["0 owned, 0 wanted"].exists)
        XCTAssertTrue(app.buttons["All"].exists)
        XCTAssertTrue(app.buttons["Owned"].exists)
        XCTAssertTrue(app.buttons["Wanted"].exists)

        let showAsList = app.buttons["Show as list"]
        let showAsGrid = app.buttons["Show as grid"]
        if showAsList.waitForExistence(timeout: 2) {
            showAsList.tap()
            XCTAssertTrue(showAsGrid.waitForExistence(timeout: 2))
        } else {
            XCTAssertTrue(showAsGrid.waitForExistence(timeout: 2))
            showAsGrid.tap()
            XCTAssertTrue(showAsList.waitForExistence(timeout: 2))
        }

        app.buttons["Add item"].firstMatch.tap()
        let newItem = app.navigationBars["New item"]
        XCTAssertTrue(newItem.waitForExistence(timeout: 4))
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 3))
        newItem.buttons["Cancel"].tap()

        let fields = app.buttons["Fields"]
        XCTAssertTrue(fields.waitForExistence(timeout: 4))
        fields.tap()
        XCTAssertTrue(app.navigationBars["Fields"].waitForExistence(timeout: 5))
    }

    private func openFirstCollection(in app: XCUIApplication) {
        let existing = app.buttons.matching(NSPredicate(format: "label CONTAINS 'items'")).firstMatch
        if existing.waitForExistence(timeout: 2) {
            existing.tap()
            return
        }

        app.buttons["New collection"].firstMatch.tap()
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 2))
        name.tap()
        name.typeText("Cards")
        app.buttons["Add"].tap()

        let created = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Cards'")).firstMatch
        XCTAssertTrue(created.waitForExistence(timeout: 3))
        created.tap()
    }
}
