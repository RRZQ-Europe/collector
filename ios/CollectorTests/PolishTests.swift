import XCTest
@testable import Collector

final class PolishTests: XCTestCase {
    func testGridColumnsGrowWithWidth() {
        XCTAssertEqual(CollectorLayout.columnCount(for: 390), 2)
        XCTAssertEqual(CollectorLayout.columnCount(for: 500), 2)
        XCTAssertEqual(CollectorLayout.columnCount(for: 768), 4)
        XCTAssertEqual(CollectorLayout.columnCount(for: 1024), 5)
        XCTAssertEqual(CollectorLayout.columnCount(for: 1200), 6)
    }

    func testSearchBlobMatchesEnabledText() {
        let fields = [
            ItemCardBuilder.Field(key: "name", label: "Name", type: .text, sortOrder: 0, isEnabled: true),
            ItemCardBuilder.Field(key: "notes", label: "Notes", type: .longText, sortOrder: 1, isEnabled: false)
        ]
        let values: [String: ItemCardBuilder.Value] = [
            "name": .init(stringValue: "Comet", numberValue: nil, dateValue: nil, boolValue: nil),
            "notes": .init(stringValue: "hidden", numberValue: nil, dateValue: nil, boolValue: nil)
        ]
        let blob = ItemCardBuilder.searchBlob(fields: fields, values: values)
        XCTAssertTrue(blob.localizedStandardContains("Comet"))
        XCTAssertFalse(blob.localizedStandardContains("hidden"))
    }
}
