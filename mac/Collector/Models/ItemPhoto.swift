import Foundation
import SwiftData

/// A photo attached to an item. The lowest `sortOrder` is the main photo.
@Model
final class ItemPhoto: SyncableRecord {
    var id: UUID = UUID()
    var itemId: UUID = UUID()
    var sortOrder: Int = 0
    /// Compressed JPEG, stored outside the database row.
    @Attribute(.externalStorage) var imageData: Data = Data()
    /// Smaller JPEG used by grids and lists.
    @Attribute(.externalStorage) var thumbnailData: Data = Data()
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    var deletedAt: Date?
    /// True until this device gets HTTP 204 for the JPEG. Existing rows start true so the file is sent once.
    var needsUpload: Bool = true

    var item: Item?

    init(
        itemId: UUID,
        sortOrder: Int,
        imageData: Data,
        thumbnailData: Data,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = UUID()
        self.itemId = itemId
        self.sortOrder = sortOrder
        self.imageData = imageData
        self.thumbnailData = thumbnailData
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = nil
        self.needsUpload = true
    }
}
