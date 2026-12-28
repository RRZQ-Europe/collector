import SwiftData
import XCTest
@testable import Collector

@MainActor
final class FieldConfigurationTests: XCTestCase {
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

    func testDisablingAFieldKeepsItsValue() throws {
        let collection = try repository.createCollection(name: "Comics")
        let item = try repository.createItem(in: collection)
        let notes = try XCTUnwrap(repository.fetchFields(for: collection.id).first { $0.key == FieldCatalog.notes })

        try repository.setText("Signed copy", for: notes, on: item)
        try repository.setEnabled(false, for: notes)

        let hidden = try repository.value(for: notes.id, on: item.id)
        XCTAssertEqual(hidden?.stringValue, "Signed copy")
        XCTAssertNil(hidden?.deletedAt)
        XCTAssertFalse(notes.isEnabled)
        XCTAssertFalse(collection.enabledFields.contains { $0.id == notes.id })

        try repository.setEnabled(true, for: notes)
        XCTAssertEqual(try repository.value(for: notes.id, on: item.id)?.stringValue, "Signed copy")
        XCTAssertTrue(collection.enabledFields.contains { $0.id == notes.id })

        let unchanged = notes.updatedAt
        try repository.setEnabled(true, for: notes)
        XCTAssertEqual(notes.updatedAt, unchanged)
    }

    func testNameStaysOnAndBuiltInFieldsCannotBeDeleted() throws {
        let collection = try repository.createCollection(name: "Coins")
        let name = try XCTUnwrap(repository.fetchFields(for: collection.id).first { $0.key == FieldCatalog.name })

        XCTAssertThrowsError(try repository.setEnabled(false, for: name)) { error in
            XCTAssertEqual(error as? CollectorError, .nameFieldRequired)
        }
        XCTAssertTrue(name.isEnabled)

        XCTAssertThrowsError(try repository.softDeleteCustomField(name)) { error in
            XCTAssertEqual(error as? CollectorError, .builtInFieldProtected)
        }
        XCTAssertNil(name.deletedAt)
    }

    func testCustomFieldReorderAndSoftDeleteRemovesValues() throws {
        let collection = try repository.createCollection(name: "Stamps")
        let item = try repository.createItem(in: collection)
        let originalKeys = try repository.fetchFields(for: collection.id).map(\.key)

        XCTAssertThrowsError(
            try repository.addCustomField(to: collection, label: "Grade", type: .dropdown, dropdownOptions: [])
        ) { error in
            XCTAssertEqual(error as? CollectorError, .dropdownOptionsRequired)
        }

        let grade = try repository.addCustomField(
            to: collection,
            label: "Grade",
            type: .dropdown,
            dropdownOptions: [" Mint ", "Good"]
        )
        XCTAssertFalse(grade.isBuiltIn)
        XCTAssertTrue(grade.isEnabled)
        XCTAssertEqual(grade.dropdownOptions, ["Mint", "Good"])
        XCTAssertEqual(grade.sortOrder, originalKeys.count)

        try repository.setText("Mint", for: grade, on: item)
        try repository.renameCustomField(grade, to: "Centering")
        try repository.updateDropdownOptions(["Poor", "Fair", "Good"], for: grade)
        XCTAssertEqual(grade.label, "Centering")
        XCTAssertEqual(grade.dropdownOptions, ["Poor", "Fair", "Good"])

        let fields = try repository.fetchFields(for: collection.id)
        try repository.reorderFields(Array(fields.reversed()))
        let reordered = try repository.fetchFields(for: collection.id)
        XCTAssertEqual(reordered.map(\.key), fields.map(\.key).reversed())

        try repository.softDeleteCustomField(grade)
        XCTAssertNotNil(grade.deletedAt)
        XCTAssertNil(try repository.value(for: grade.id, on: item.id))
        XCTAssertFalse(try repository.fetchFields(for: collection.id).contains { $0.id == grade.id })

        let gradeId = grade.id
        let storedValues = try container.mainContext.fetch(
            FetchDescriptor<ItemValue>(predicate: #Predicate { $0.fieldId == gradeId })
        )
        XCTAssertEqual(storedValues.count, 1)
        XCTAssertNotNil(storedValues.first?.deletedAt)
        XCTAssertEqual(storedValues.first?.stringValue, "Mint")
    }
}
