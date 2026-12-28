import SwiftData
import XCTest
@testable import Collector

@MainActor
final class CollectionCreationTests: XCTestCase {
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

    func testCatalogListsEveryBuiltInField() {
        let fields = FieldCatalog.builtInFields
        XCTAssertEqual(fields.map(\.key), [
            FieldCatalog.name,
            FieldCatalog.year,
            FieldCatalog.season,
            FieldCatalog.itemNumber,
            FieldCatalog.totalInSet,
            FieldCatalog.photo,
            FieldCatalog.description,
            FieldCatalog.status,
            FieldCatalog.condition,
            FieldCatalog.edition,
            FieldCatalog.publisher,
            FieldCatalog.acquiredDate,
            FieldCatalog.acquiredPrice,
            FieldCatalog.estimatedValue,
            FieldCatalog.quantity,
            FieldCatalog.barcode,
            FieldCatalog.tags,
            FieldCatalog.notes,
        ])
        XCTAssertEqual(
            FieldCatalog.defaultEnabledKeys,
            [
                FieldCatalog.name,
                FieldCatalog.year,
                FieldCatalog.itemNumber,
                FieldCatalog.totalInSet,
                FieldCatalog.photo,
                FieldCatalog.status,
                FieldCatalog.description,
            ]
        )
        XCTAssertEqual(
            fields.first { $0.key == FieldCatalog.condition }?.dropdownOptions,
            FieldCatalog.conditionOptions
        )
        XCTAssertEqual(
            fields.first { $0.key == FieldCatalog.status }?.dropdownOptions,
            ["Owned", "Wanted"]
        )
    }

    func testCreatingCollectionPersistsBuiltInFieldsWithDefaults() throws {
        let collection = try repository.createCollection(name: "  Pokémon cards  ")
        let fields = try repository.fetchFields(for: collection.id)

        XCTAssertEqual(collection.name, "Pokémon cards")
        XCTAssertNil(collection.deletedAt)
        XCTAssertEqual(fields.count, FieldCatalog.builtInFields.count)
        XCTAssertEqual(fields.map(\.key), FieldCatalog.builtInFields.map(\.key))

        for spec in FieldCatalog.builtInFields {
            let field = try XCTUnwrap(fields.first { $0.key == spec.key })
            XCTAssertEqual(field.label, spec.label)
            XCTAssertEqual(field.fieldType, spec.type)
            XCTAssertEqual(field.isEnabled, spec.defaultEnabled)
            XCTAssertTrue(field.isBuiltIn)
            XCTAssertEqual(field.sortOrder, spec.sortOrder)
            XCTAssertEqual(field.dropdownOptions, spec.dropdownOptions)
            XCTAssertEqual(field.collectionId, collection.id)
            XCTAssertEqual(field.collection?.id, collection.id)
            XCTAssertNil(field.deletedAt)
            XCTAssertNotNil(field.createdAt)
            XCTAssertNotNil(field.updatedAt)
        }

        let enabled = Set(fields.filter(\.isEnabled).map(\.key))
        XCTAssertEqual(enabled, FieldCatalog.defaultEnabledKeys)
    }

    func testEachCollectionGetsItsOwnFieldCopies() throws {
        let cards = try repository.createCollection(name: "Cards")
        let comics = try repository.createCollection(name: "Comics")
        let cardFields = try repository.fetchFields(for: cards.id)
        let comicFields = try repository.fetchFields(for: comics.id)

        XCTAssertEqual(cardFields.count, comicFields.count)
        XCTAssertTrue(Set(cardFields.map(\.id)).isDisjoint(with: Set(comicFields.map(\.id))))
        XCTAssertEqual(try repository.fetchCollections().map(\.name), ["Cards", "Comics"])
    }

    func testSoftDeletedCollectionIsHiddenButKept() throws {
        let collection = try repository.createCollection(name: "Coins")
        _ = try repository.createItem(in: collection)
        try repository.softDelete(collection)

        XCTAssertTrue(try repository.fetchCollections().isEmpty)
        let stored = try XCTUnwrap(repository.fetchCollection(id: collection.id))
        XCTAssertNotNil(stored.deletedAt)
        XCTAssertEqual(stored.updatedAt, stored.deletedAt)

        let fields = try repository.fetchFields(for: collection.id, includingDeleted: true)
        XCTAssertEqual(fields.count, FieldCatalog.builtInFields.count)
        XCTAssertTrue(fields.allSatisfy { $0.deletedAt != nil })
        XCTAssertTrue(try repository.fetchItems(in: collection.id).isEmpty)
        XCTAssertEqual(try repository.fetchItems(in: collection.id, includingDeleted: true).count, 1)
    }
}
