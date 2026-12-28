import XCTest

final class FieldsNavigationTests: XCTestCase {
    func testOpeningFieldsStaysResponsive() {
        let app = XCUIApplication()
        app.launch()

        let fieldsButton = app.buttons["Fields"]
        if !fieldsButton.waitForExistence(timeout: 2) {
            openFirstCollection(in: app)
        }

        let fields = app.buttons["Fields"]
        XCTAssertTrue(fields.waitForExistence(timeout: 4))
        fields.tap()

        XCTAssertTrue(
            app.navigationBars["Fields"].waitForExistence(timeout: 5),
            "The Fields screen did not open."
        )
        XCTAssertTrue(app.staticTexts["Name"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Edit"].exists)

        let year = app.switches.matching(NSPredicate(format: "label BEGINSWITH 'Year'")).firstMatch
        XCTAssertTrue(year.waitForExistence(timeout: 2))
        year.tap()
        XCTAssertTrue(app.navigationBars["Fields"].exists)
        XCTAssertTrue(app.buttons["Edit"].isHittable)
    }

    private func openFirstCollection(in app: XCUIApplication) {
        let existing = app.buttons.matching(NSPredicate(format: "label CONTAINS 'items'")).firstMatch
        if existing.waitForExistence(timeout: 2) {
            existing.tap()
            return
        }

        app.buttons["New collection"].tap()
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
