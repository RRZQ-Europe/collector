import SwiftData
import XCTest
@testable import Collector

@MainActor
final class CollectionItemsTests: XCTestCase {
    private var container: ModelContainer!
    private var repository: CollectorRepository!

    override func setUp() async throws {
        container = try Persistence.makeContainer(inMemory: true)
        repository = CollectorRepository(context: container.mainContext)
    }

    override func tearDown() async throws {
        repository = nil
        container = nil
    }

    func testCardsUseOnlyEnabledFields() throws {
        let collection = try repository.createCollection(name: "Cards")
        let item = try repository.createItem(in: collection)
        let definitions = try repository.fetchFields(for: collection.id)
        let year = try XCTUnwrap(definitions.first { $0.key == FieldCatalog.year })
        let number = try XCTUnwrap(definitions.first { $0.key == FieldCatalog.itemNumber })
        let total = try XCTUnwrap(definitions.first { $0.key == FieldCatalog.totalInSet })
        let notes = try XCTUnwrap(definitions.first { $0.key == FieldCatalog.notes })
        let photo = try XCTUnwrap(definitions.first { $0.key == FieldCatalog.photo })

        try repository.setText("Charizard", for: try XCTUnwrap(definitions.first { $0.key == FieldCatalog.name }), on: item)
        try repository.setNumber(1999, for: year, on: item)
        try repository.setNumber(42, for: number, on: item)
        try repository.setNumber(151, for: total, on: item)
        try repository.setText("Secret note", for: notes, on: item)

        var content = card(for: item, fields: definitions)
        XCTAssertEqual(content.name, "Charizard")
        XCTAssertEqual(content.lines, ["1999", "42 / 151"])
        XCTAssertTrue(content.showsPhoto)
        XCTAssertFalse(content.lines.contains { $0.contains("Secret note") })

        try repository.setEnabled(false, for: photo)
        try repository.setEnabled(false, for: year)
        content = card(for: item, fields: definitions)
        XCTAssertFalse(content.showsPhoto)
        XCTAssertEqual(content.lines.first, "42 / 151")
        XCTAssertEqual(content.lines.count, 2)
    }

    func testSearchMatchesEnabledTextOnly() throws {
        let collection = try repository.createCollection(name: "Comics")
        let item = try repository.createItem(in: collection)
        let definitions = try repository.fetchFields(for: collection.id)
        let name = try XCTUnwrap(definitions.first { $0.key == FieldCatalog.name })
        let notes = try XCTUnwrap(definitions.first { $0.key == FieldCatalog.notes })
        try repository.setText("Blue beetle", for: name, on: item)
        try repository.setText("Signed at the shop", for: notes, on: item)

        let fields = ItemCardBuilder.fields(from: definitions)
        let values = ItemCardBuilder.values(on: item, fields: definitions)
        XCTAssertTrue(ItemCardBuilder.matches(query: "beetle", fields: fields, values: values))
        XCTAssertFalse(ItemCardBuilder.matches(query: "signed", fields: fields, values: values))

        try repository.setEnabled(true, for: notes)
        let enabledNotes = ItemCardBuilder.fields(from: definitions)
        XCTAssertTrue(ItemCardBuilder.matches(query: "signed", fields: enabledNotes, values: values))
    }

    func testSortAndStatusFilter() {
        let oldest = Date(timeIntervalSince1970: 10)
        let middle = Date(timeIntervalSince1970: 20)
        let newest = Date(timeIntervalSince1970: 30)
        let items = [
            ItemCardBuilder.Sortable(id: UUID(), createdAt: oldest, name: "Zed", year: nil, number: 2, status: .owned),
            ItemCardBuilder.Sortable(id: UUID(), createdAt: newest, name: "Ada", year: 2001, number: nil, status: .wanted),
            ItemCardBuilder.Sortable(id: UUID(), createdAt: middle, name: "Bea", year: 1990, number: 10, status: .owned),
        ]

        XCTAssertEqual(ItemCardBuilder.sorted(items, by: .name).map(\.name), ["Ada", "Bea", "Zed"])
        XCTAssertEqual(ItemCardBuilder.sorted(items, by: .year).map(\.name), ["Bea", "Ada", "Zed"])
        XCTAssertEqual(ItemCardBuilder.sorted(items, by: .number).map(\.name), ["Zed", "Bea", "Ada"])
        XCTAssertEqual(ItemCardBuilder.sorted(items, by: .recent).map(\.name), ["Ada", "Bea", "Zed"])

        let owned = items.filter { ItemStatusFilter.owned.status == $0.status }
        XCTAssertEqual(owned.map(\.name), ["Zed", "Bea"])
    }

    func testDisplayModeIsRememberedPerCollection() {
        let suiteName = "CollectionItemsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let preferences = CollectionPreferences(defaults: defaults)
        let first = UUID()
        let second = UUID()

        XCTAssertEqual(preferences.displayMode(for: first), .grid)
        preferences.setDisplayMode(.list, for: first)
        XCTAssertEqual(preferences.displayMode(for: first), .list)
        XCTAssertEqual(preferences.displayMode(for: second), .grid)
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func card(for item: Item, fields: [FieldDefinition]) -> ItemCardBuilder.Content {
        ItemCardBuilder.content(
            fields: ItemCardBuilder.fields(from: fields),
            values: ItemCardBuilder.values(on: item, fields: fields)
        )
    }
}
