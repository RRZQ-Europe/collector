import SwiftData
import XCTest
@testable import Collector

@MainActor
final class ItemEditorTests: XCTestCase {
    private var container: ModelContainer!
    private var repository: CollectorRepository!
    private var editor: ItemEditor!

    override func setUp() async throws {
        container = try Persistence.makeContainer(inMemory: true)
        repository = CollectorRepository(context: container.mainContext)
        editor = ItemEditor(repository: repository)
    }

    override func tearDown() async throws {
        editor = nil
        repository = nil
        container = nil
    }

    func testDetailShowsEnabledFieldsInTheirOwnFormats() throws {
        let collection = try repository.createCollection(name: "Cards")
        let fields = try repository.fetchFields(for: collection.id)
        let item = try repository.createItem(in: collection, status: .wanted)
        try repository.setText("Charizard", for: try field(FieldCatalog.name, in: fields), on: item)
        try repository.setNumber(1999, for: try field(FieldCatalog.year, in: fields), on: item)
        try repository.setNumber(42, for: try field(FieldCatalog.itemNumber, in: fields), on: item)
        try repository.setNumber(151, for: try field(FieldCatalog.totalInSet, in: fields), on: item)
        try repository.setPrice(Decimal(12.5), for: try field(FieldCatalog.estimatedValue, in: fields), on: item)
        let acquired = try field(FieldCatalog.acquiredDate, in: fields)
        try repository.setDate(Date(timeIntervalSince1970: 0), for: acquired, on: item)
        try repository.setText("Hidden note", for: try field(FieldCatalog.notes, in: fields), on: item)
        try repository.setEnabled(true, for: try field(FieldCatalog.estimatedValue, in: fields))
        try repository.setEnabled(true, for: acquired)

        let values = ItemCardBuilder.values(on: item, fields: fields)
        let rows = ItemFieldFormatter.detailRows(fields: fields, values: values)
        XCTAssertEqual(rows.first { $0.id == FieldCatalog.year }?.value, "1999")
        XCTAssertEqual(rows.first { $0.id == "set-number" }?.value, "42 / 151")
        let price = try XCTUnwrap(rows.first { $0.id == FieldCatalog.estimatedValue }?.value)
        XCTAssertTrue(price.contains("12"))
        XCTAssertNotEqual(price, "12.5")
        XCTAssertFalse(rows.contains { $0.value.contains("Hidden note") })
        XCTAssertFalse(rows.contains { $0.id == FieldCatalog.name || $0.id == FieldCatalog.photo })
        XCTAssertNotNil(rows.first { $0.id == FieldCatalog.acquiredDate })
    }

    func testNumberFieldsAcceptNumbersOnlyAndNameIsRequired() {
        XCTAssertEqual(ItemFieldFormatter.filteredNumber("12a.5x"), "12.5")
        XCTAssertEqual(ItemFieldFormatter.parseNumber("42"), 42)
        XCTAssertNil(ItemFieldFormatter.parseNumber("-"))
        XCTAssertEqual(
            ItemFieldFormatter.validationErrors(fields: [], text: [:]),
            []
        )

        let name = FieldDefinition(
            collectionId: UUID(),
            key: FieldCatalog.name,
            label: "Name",
            type: .text,
            isBuiltIn: true,
            isEnabled: true,
            sortOrder: 0
        )
        let year = FieldDefinition(
            collectionId: UUID(),
            key: FieldCatalog.year,
            label: "Year",
            type: .number,
            isBuiltIn: true,
            isEnabled: true,
            sortOrder: 1
        )
        XCTAssertEqual(
            ItemFieldFormatter.validationErrors(fields: [name, year], text: [FieldCatalog.name: "  "]),
            [.nameRequired]
        )
        XCTAssertEqual(
            ItemFieldFormatter.validationErrors(
                fields: [name, year],
                text: [FieldCatalog.name: "Card", FieldCatalog.year: "-"]
            ),
            [.invalidNumber("Year")]
        )
    }

    func testSaveWritesValuesAndUpdatesTheTimestamp() throws {
        let collection = try repository.createCollection(name: "Comics")
        let fields = try repository.fetchFields(for: collection.id)
        var draft = ItemDraft.make(item: nil, fields: fields, photos: [])
        draft.status = .wanted
        draft.text[FieldCatalog.name] = "Blue Beetle"
        draft.text[FieldCatalog.year] = "2006"
        draft.text[FieldCatalog.itemNumber] = "4"
        draft.text[FieldCatalog.totalInSet] = "20"
        draft.text[FieldCatalog.description] = "First issue"

        let saved = try editor.save(draft: draft, fields: fields, collection: collection, item: nil)
        let stale = Date(timeIntervalSince1970: 0)
        saved.updatedAt = stale
        draft.text[FieldCatalog.description] = "First issue, signed"
        let again = try editor.save(draft: draft, fields: fields, collection: collection, item: saved)

        XCTAssertEqual(again.status, .wanted)
        XCTAssertGreaterThan(again.updatedAt, stale)
        let values = ItemCardBuilder.values(on: again, fields: fields)
        XCTAssertEqual(values[FieldCatalog.name]?.stringValue, "Blue Beetle")
        XCTAssertEqual(values[FieldCatalog.year]?.numberValue, 2006)
        XCTAssertEqual(
            ItemFieldFormatter.detailRows(fields: fields, values: values).first { $0.id == "set-number" }?.value,
            "4 / 20"
        )
        XCTAssertEqual(values[FieldCatalog.description]?.stringValue, "First issue, signed")
        XCTAssertEqual(collection.totalInSet, 20)
    }

    func testTotalInSetUpdatesEveryItem() throws {
        let collection = try repository.createCollection(name: "Cards")
        let fields = try repository.fetchFields(for: collection.id)
        let first = try repository.createItem(in: collection)
        let second = try repository.createItem(in: collection)
        try repository.setNumber(4, for: try field(FieldCatalog.itemNumber, in: fields), on: first)
        try repository.setTotalInSet(151, on: collection)

        XCTAssertEqual(collection.totalInSet, 151)
        XCTAssertEqual(ItemCardBuilder.values(on: first, fields: fields)[FieldCatalog.totalInSet]?.numberValue, 151)
        XCTAssertEqual(ItemCardBuilder.values(on: second, fields: fields)[FieldCatalog.totalInSet]?.numberValue, 151)

        let third = try repository.createItem(in: collection)
        XCTAssertEqual(ItemCardBuilder.values(on: third, fields: fields)[FieldCatalog.totalInSet]?.numberValue, 151)

        try repository.setTotalInSet(nil, on: collection)
        XCTAssertNil(collection.totalInSet)
        XCTAssertNil(ItemCardBuilder.values(on: first, fields: fields)[FieldCatalog.totalInSet]?.numberValue)
    }

    func testSaveLeavesDisabledValuesAndCanReorderPhotos() throws {
        let collection = try repository.createCollection(name: "Coins")
        let fields = try repository.fetchFields(for: collection.id)
        let item = try repository.createItem(in: collection)
        let notes = try field(FieldCatalog.notes, in: fields)
        try repository.setText("Keep me", for: notes, on: item)
        try repository.setText("Penny", for: try field(FieldCatalog.name, in: fields), on: item)
        let first = try repository.addPhoto(to: item, imageData: TestImages.solidPNG(width: 40, height: 40))
        let second = try repository.addPhoto(to: item, imageData: TestImages.solidPNG(width: 80, height: 40))

        var draft = ItemDraft.make(item: item, fields: fields, photos: try repository.fetchPhotos(for: item.id))
        draft.makeMain(draft.photos[1].id)
        draft.text[FieldCatalog.notes] = "Should not replace the hidden note"
        _ = try editor.save(draft: draft, fields: fields, collection: collection, item: item)

        XCTAssertEqual(try repository.value(for: notes.id, on: item.id)?.stringValue, "Keep me")
        let photos = try repository.fetchPhotos(for: item.id)
        XCTAssertEqual(photos.first?.id, second.id)
        XCTAssertEqual(photos.last?.id, first.id)
        XCTAssertEqual(photos.first?.sortOrder, 0)
    }

    func testDeleteSoftDeletesTheItem() throws {
        let collection = try repository.createCollection(name: "Stamps")
        let item = try repository.createItem(in: collection)
        try repository.softDelete(item)
        XCTAssertNotNil(item.deletedAt)
        XCTAssertTrue(try repository.fetchItems(in: collection.id).isEmpty)
    }

    private func field(_ key: String, in fields: [FieldDefinition]) throws -> FieldDefinition {
        try XCTUnwrap(fields.first { $0.key == key })
    }
}
