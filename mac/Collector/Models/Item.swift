import Foundation
import SwiftData

/// One object inside a collection.
@Model
final class Item: SyncableRecord {
    var id: UUID = UUID()
    var collectionId: UUID = UUID()
    var statusRaw: String = ItemStatus.owned.rawValue
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    var deletedAt: Date?

    var collection: Collection?

    @Relationship(deleteRule: .cascade, inverse: \ItemValue.item)
    var values: [ItemValue] = []

    @Relationship(deleteRule: .cascade, inverse: \ItemPhoto.item)
    var photos: [ItemPhoto] = []

    init(
        collectionId: UUID,
        status: ItemStatus = .owned,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = UUID()
        self.collectionId = collectionId
        self.statusRaw = status.rawValue
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = nil
    }

    var status: ItemStatus {
        get { ItemStatus(rawValue: statusRaw) ?? .owned }
        set { statusRaw = newValue.rawValue }
    }

    /// The first non-deleted photo, which is the main photo.
    var mainPhoto: ItemPhoto? {
        photos
            .filter { $0.deletedAt == nil }
            .sorted { $0.sortOrder < $1.sortOrder }
            .first
    }
}
