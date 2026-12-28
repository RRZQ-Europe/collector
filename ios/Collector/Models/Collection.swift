import Foundation
import SwiftData

/// A folder of items, such as cards, comics, or coins.
@Model
final class Collection: SyncableRecord {
    var id: UUID = UUID()
    var name: String = ""
    /// Optional user-chosen icon. Full-size image bytes live outside the database row.
    @Attribute(.externalStorage) var iconImageData: Data?
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    var deletedAt: Date?
    /// One set size for every item. Changing it updates the whole collection.
    var totalInSet: Double?

    @Relationship(deleteRule: .cascade, inverse: \FieldDefinition.collection)
    var fields: [FieldDefinition] = []

    @Relationship(deleteRule: .cascade, inverse: \Item.collection)
    var items: [Item] = []

    init(
        name: String,
        iconImageData: Data? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = UUID()
        self.name = name
        self.iconImageData = iconImageData
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = nil
    }

    var activeFields: [FieldDefinition] {
        fields
            .filter { $0.deletedAt == nil }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    /// Fields that are switched on. Hidden fields stay stored and return here when enabled again.
    var enabledFields: [FieldDefinition] {
        activeFields.filter(\.isEnabled)
    }

    var activeItems: [Item] {
        items.filter { $0.deletedAt == nil }
    }

    /// User-chosen icon, otherwise the main photo of the earliest item.
    var previewImageData: Data? {
        if let iconImageData, !iconImageData.isEmpty {
            return iconImageData
        }
        let firstItem = activeItems.min { lhs, rhs in
            if lhs.createdAt != rhs.createdAt {
                return lhs.createdAt < rhs.createdAt
            }
            return lhs.id.uuidString < rhs.id.uuidString
        }
        guard let photo = firstItem?.mainPhoto else { return nil }
        if !photo.thumbnailData.isEmpty { return photo.thumbnailData }
        return photo.imageData.isEmpty ? nil : photo.imageData
    }
}
