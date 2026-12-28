import Foundation
import SwiftData

/// One column of data for every item in a collection.
@Model
final class FieldDefinition: SyncableRecord {
    var id: UUID = UUID()
    var collectionId: UUID = UUID()
    var key: String = ""
    var label: String = ""
    var typeRaw: String = FieldType.text.rawValue
    var isBuiltIn: Bool = false
    var isEnabled: Bool = true
    var sortOrder: Int = 0
    var dropdownOptions: [String] = []
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    var deletedAt: Date?

    var collection: Collection?

    @Relationship(deleteRule: .cascade, inverse: \ItemValue.field)
    var values: [ItemValue] = []

    init(
        collectionId: UUID,
        key: String,
        label: String,
        type: FieldType,
        isBuiltIn: Bool,
        isEnabled: Bool,
        sortOrder: Int,
        dropdownOptions: [String] = [],
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = UUID()
        self.collectionId = collectionId
        self.key = key
        self.label = label
        self.typeRaw = type.rawValue
        self.isBuiltIn = isBuiltIn
        self.isEnabled = isEnabled
        self.sortOrder = sortOrder
        self.dropdownOptions = dropdownOptions
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = nil
    }

    var fieldType: FieldType {
        get { FieldType(rawValue: typeRaw) ?? .text }
        set { typeRaw = newValue.rawValue }
    }
}
