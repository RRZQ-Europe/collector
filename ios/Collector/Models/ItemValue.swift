import Foundation
import SwiftData

/// The stored value of one field on one item.
///
/// `stringValue` is the canonical form used for sync:
/// text as entered, numbers and prices as plain decimal strings,
/// dates as ISO-8601, booleans as "true" or "false", tags separated by newlines.
@Model
final class ItemValue: SyncableRecord {
    var id: UUID = UUID()
    var itemId: UUID = UUID()
    var fieldId: UUID = UUID()
    var stringValue: String?
    var numberValue: Double?
    var dateValue: Date?
    var boolValue: Bool?
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    var deletedAt: Date?

    var item: Item?
    var field: FieldDefinition?

    init(
        itemId: UUID,
        fieldId: UUID,
        stringValue: String? = nil,
        numberValue: Double? = nil,
        dateValue: Date? = nil,
        boolValue: Bool? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = UUID()
        self.itemId = itemId
        self.fieldId = fieldId
        self.stringValue = stringValue
        self.numberValue = numberValue
        self.dateValue = dateValue
        self.boolValue = boolValue
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = nil
    }
}
