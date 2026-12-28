import CryptoKit
import Foundation
import SwiftData

/// UserDefaults is safe to read from any thread, but the type is not Sendable.
/// The box is what the compiler checks, so the store itself can stay Sendable.
struct AssetChecksumStore: Sendable {
    private final class Box: @unchecked Sendable {
        let defaults: UserDefaults
        init(_ defaults: UserDefaults) { self.defaults = defaults }
    }

    private let box: Box
    private let key = "sync.assetChecksums"

    init(defaults: UserDefaults = .standard) {
        box = Box(defaults)
    }

    func checksum(for id: UUID) -> String? {
        let map = box.defaults.dictionary(forKey: key) as? [String: String]
        return map?[id.uuidString]
    }

    func set(_ checksum: String, for id: UUID) {
        var map = box.defaults.dictionary(forKey: key) as? [String: String] ?? [:]
        map[id.uuidString] = checksum
        box.defaults.set(map, forKey: key)
    }

    func remove(_ id: UUID) {
        var map = box.defaults.dictionary(forKey: key) as? [String: String] ?? [:]
        map.removeValue(forKey: id.uuidString)
        box.defaults.set(map, forKey: key)
    }
}

enum SyncChecksum {
    static func hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}

struct SyncOutcome: Equatable, Sendable {
    var started: Date
    var serverTime: Date
    var rejected: [UUID]
    /// Set when a JPEG did not get a 204. The pull still ran. Nil when every upload succeeded.
    var uploadError: String?
}

/// Pushes local changes, pulls remote changes, and keeps the newer `updatedAt`.
@MainActor
struct SyncEngine {
    let context: ModelContext
    let transport: SyncTransport
    let checksums: AssetChecksumStore

    func synchronize(
        since: Date? = nil,
        pullSince: Date? = nil,
        pushSince: Date? = nil,
        forceIDs: Set<UUID> = [],
        serverURL: URL,
        credentials: SyncCredentials
    ) async throws -> SyncOutcome {
        let started = Date()
        let outgoing = try localChanges(since: pushSince ?? since, forceIDs: forceIDs)
        let pushed = try await transport.push(outgoing.batch, serverURL: serverURL, credentials: credentials)
        // `rejected` means the server already has that row. It is not a failure.
        // The file upload uses needsUpload, not the push result.
        let uploadError = await uploadPendingPhotos(serverURL: serverURL, credentials: credentials)
        let remote = try await transport.pull(since: pullSince ?? since, serverURL: serverURL, credentials: credentials)
        let downloads = try apply(remote.batch)
        var downloaded: [(UUID, String)] = []
        do {
            for asset in downloads {
                let data = try await transport.downloadAsset(
                    asset.id,
                    kind: asset.kind,
                    serverURL: serverURL,
                    credentials: credentials
                )
                let stored = try writeDownloaded(data, id: asset.id, updatedAt: asset.updatedAt)
                downloaded.append((asset.id, stored))
            }
            try saveWithoutSchedulingAnotherSync()
        } catch {
            context.rollback()
            throw error
        }
        for (id, checksum) in downloaded {
            checksums.set(checksum, for: id)
        }
        return SyncOutcome(
            started: started,
            serverTime: remote.serverTime,
            rejected: pushed.rejected,
            uploadError: uploadError
        )
    }

    /// Uploads every local JPEG that has not received a 204. One failure does not stop the others.
    private func uploadPendingPhotos(serverURL: URL, credentials: SyncCredentials) async -> String? {
        let uploads: [SyncAssetUpload]
        do {
            uploads = try photosToUpload()
        } catch {
            return String(localized: "A photo could not be uploaded. It will be tried again on the next sync.")
        }
        var failures: [String] = []
        for asset in uploads {
            do {
                try await transport.uploadAsset(asset, serverURL: serverURL, credentials: credentials)
                if let photo = try fetchPhoto(asset.id) {
                    photo.needsUpload = false
                    try saveWithoutSchedulingAnotherSync()
                }
            } catch {
                let message = (error as? SyncError)?.message ?? String(localized: "The photo could not be uploaded.")
                failures.append(message)
            }
        }
        guard let first = failures.first else { return nil }
        return String(localized: "A photo could not be uploaded (\(first)). It will be tried again on the next sync.")
    }

    private func photosToUpload() throws -> [SyncAssetUpload] {
        var uploads: [SyncAssetUpload] = []
        let photos = try context.fetch(FetchDescriptor<ItemPhoto>())
        for photo in photos {
            guard photo.needsUpload, photo.deletedAt == nil, !photo.imageData.isEmpty else { continue }
            let jpeg = PhotoStorage.jpegForUpload(photo.imageData)
            uploads.append(
                SyncAssetUpload(id: photo.id, kind: .itemPhoto, jpeg: jpeg, checksum: SyncChecksum.hex(jpeg))
            )
        }
        return uploads
    }

    private struct Outgoing {
        var batch = SyncBatch()
    }

    private struct PendingDownload {
        var id: UUID
        var kind: SyncAssetKind
        var updatedAt: Date
    }

    private func localChanges(since cursor: Date?, forceIDs: Set<UUID>) throws -> Outgoing {
        var outgoing = Outgoing()
        let collections = try context.fetch(FetchDescriptor<Collection>())
        for collection in collections where shouldSend(collection.id, updatedAt: collection.updatedAt, since: cursor, forceIDs: forceIDs) {
            outgoing.batch.collections.append(
                SyncCollection(
                    id: collection.id,
                    name: collection.name,
                    totalInSet: collection.totalInSet,
                    createdAt: collection.createdAt,
                    updatedAt: collection.updatedAt,
                    deletedAt: collection.deletedAt
                )
            )
        }

        let fields = try context.fetch(FetchDescriptor<FieldDefinition>())
        for field in fields where shouldSend(field.id, updatedAt: field.updatedAt, since: cursor, forceIDs: forceIDs) {
            outgoing.batch.fields.append(
                SyncField(
                    id: field.id,
                    collectionId: field.collectionId,
                    key: field.key,
                    label: field.label,
                    typeRaw: field.typeRaw,
                    isBuiltIn: field.isBuiltIn,
                    isEnabled: field.isEnabled,
                    sortOrder: field.sortOrder,
                    dropdownOptions: field.dropdownOptions,
                    createdAt: field.createdAt,
                    updatedAt: field.updatedAt,
                    deletedAt: field.deletedAt
                )
            )
        }

        let items = try context.fetch(FetchDescriptor<Item>())
        for item in items where shouldSend(item.id, updatedAt: item.updatedAt, since: cursor, forceIDs: forceIDs) {
            outgoing.batch.items.append(
                SyncItem(
                    id: item.id,
                    collectionId: item.collectionId,
                    statusRaw: item.statusRaw,
                    createdAt: item.createdAt,
                    updatedAt: item.updatedAt,
                    deletedAt: item.deletedAt
                )
            )
        }

        let values = try context.fetch(FetchDescriptor<ItemValue>())
        for value in values where shouldSend(value.id, updatedAt: value.updatedAt, since: cursor, forceIDs: forceIDs) {
            outgoing.batch.values.append(
                SyncValue(
                    id: value.id,
                    itemId: value.itemId,
                    fieldId: value.fieldId,
                    stringValue: value.stringValue,
                    numberValue: value.numberValue,
                    dateValue: value.dateValue,
                    boolValue: value.boolValue,
                    createdAt: value.createdAt,
                    updatedAt: value.updatedAt,
                    deletedAt: value.deletedAt
                )
            )
        }

        let photos = try context.fetch(FetchDescriptor<ItemPhoto>())
        for photo in photos where shouldSend(photo.id, updatedAt: photo.updatedAt, since: cursor, forceIDs: forceIDs) {
            outgoing.batch.photos.append(
                SyncPhoto(
                    id: photo.id,
                    itemId: photo.itemId,
                    sortOrder: photo.sortOrder,
                    createdAt: photo.createdAt,
                    updatedAt: photo.updatedAt,
                    deletedAt: photo.deletedAt
                )
            )
        }
        return outgoing
    }

    /// Applies remote rows that are strictly newer. Returns photos and icons that need bytes.
    private func apply(_ remote: SyncBatch) throws -> [PendingDownload] {
        var downloads: [PendingDownload] = []
        for record in remote.collections {
            try upsertCollection(record)
        }
        for record in remote.fields {
            try upsertField(record)
        }
        for record in remote.items {
            try upsertItem(record)
        }
        for record in remote.values {
            try upsertValue(record)
        }
        for record in remote.photos where try upsertPhoto(record) {
            downloads.append(PendingDownload(id: record.id, kind: .itemPhoto, updatedAt: record.updatedAt))
        }
        return downloads
    }

    private func upsertCollection(_ record: SyncCollection) throws {
        if let existing = try fetchCollection(record.id) {
            guard record.updatedAt > existing.updatedAt else { return }
            existing.name = record.name
            existing.totalInSet = record.totalInSet
            existing.createdAt = record.createdAt
            existing.updatedAt = record.updatedAt
            existing.deletedAt = record.deletedAt
            return
        }
        let created = Collection(
            name: record.name,
            iconImageData: nil,
            createdAt: record.createdAt,
            updatedAt: record.updatedAt
        )
        created.id = record.id
        created.deletedAt = record.deletedAt
        created.totalInSet = record.totalInSet
        context.insert(created)
    }

    private func upsertField(_ record: SyncField) throws {
        let collection = try fetchCollection(record.collectionId)
        if let existing = try fetchField(record.id) {
            guard record.updatedAt > existing.updatedAt else { return }
            fill(existing, with: record, collection: collection)
            return
        }
        let created = FieldDefinition(
            collectionId: record.collectionId,
            key: record.key,
            label: record.label,
            type: FieldType(rawValue: record.typeRaw) ?? .text,
            isBuiltIn: record.isBuiltIn,
            isEnabled: record.isEnabled,
            sortOrder: record.sortOrder,
            dropdownOptions: record.dropdownOptions,
            createdAt: record.createdAt,
            updatedAt: record.updatedAt
        )
        created.id = record.id
        created.deletedAt = record.deletedAt
        created.collection = collection
        context.insert(created)
    }

    private func fill(_ field: FieldDefinition, with record: SyncField, collection: Collection?) {
        field.collectionId = record.collectionId
        field.collection = collection ?? field.collection
        field.key = record.key
        field.label = record.label
        field.typeRaw = record.typeRaw
        field.isBuiltIn = record.isBuiltIn
        field.isEnabled = record.isEnabled
        field.sortOrder = record.sortOrder
        field.dropdownOptions = record.dropdownOptions
        field.createdAt = record.createdAt
        field.updatedAt = record.updatedAt
        field.deletedAt = record.deletedAt
    }

    private func upsertItem(_ record: SyncItem) throws {
        let collection = try fetchCollection(record.collectionId)
        if let existing = try fetchItem(record.id) {
            guard record.updatedAt > existing.updatedAt else { return }
            existing.collectionId = record.collectionId
            existing.collection = collection ?? existing.collection
            existing.statusRaw = record.statusRaw
            existing.createdAt = record.createdAt
            existing.updatedAt = record.updatedAt
            existing.deletedAt = record.deletedAt
            return
        }
        let created = Item(
            collectionId: record.collectionId,
            status: ItemStatus(rawValue: record.statusRaw) ?? .owned,
            createdAt: record.createdAt,
            updatedAt: record.updatedAt
        )
        created.id = record.id
        created.deletedAt = record.deletedAt
        created.collection = collection
        context.insert(created)
    }

    private func upsertValue(_ record: SyncValue) throws {
        let item = try fetchItem(record.itemId)
        let field = try fetchField(record.fieldId)
        if let existing = try fetchValue(record.id) {
            guard record.updatedAt > existing.updatedAt else { return }
            fill(existing, with: record, item: item, field: field)
            return
        }
        let created = ItemValue(
            itemId: record.itemId,
            fieldId: record.fieldId,
            stringValue: record.stringValue,
            numberValue: record.numberValue,
            dateValue: record.dateValue,
            boolValue: record.boolValue,
            createdAt: record.createdAt,
            updatedAt: record.updatedAt
        )
        created.id = record.id
        created.deletedAt = record.deletedAt
        created.item = item
        created.field = field
        context.insert(created)
    }

    private func fill(_ value: ItemValue, with record: SyncValue, item: Item?, field: FieldDefinition?) {
        value.itemId = record.itemId
        value.fieldId = record.fieldId
        value.item = item ?? value.item
        value.field = field ?? value.field
        value.stringValue = record.stringValue
        value.numberValue = record.numberValue
        value.dateValue = record.dateValue
        value.boolValue = record.boolValue
        value.createdAt = record.createdAt
        value.updatedAt = record.updatedAt
        value.deletedAt = record.deletedAt
    }

    private func upsertPhoto(_ record: SyncPhoto) throws -> Bool {
        let item = try fetchItem(record.itemId)
        if let existing = try fetchPhoto(record.id) {
            if record.updatedAt > existing.updatedAt {
                existing.itemId = record.itemId
                existing.item = item ?? existing.item
                existing.sortOrder = record.sortOrder
                existing.createdAt = record.createdAt
                existing.updatedAt = record.updatedAt
                existing.deletedAt = record.deletedAt
            }
            return existing.deletedAt == nil && existing.imageData.isEmpty
        }
        let created = ItemPhoto(
            itemId: record.itemId,
            sortOrder: record.sortOrder,
            imageData: Data(),
            thumbnailData: Data(),
            createdAt: record.createdAt,
            updatedAt: record.updatedAt
        )
        created.id = record.id
        created.deletedAt = record.deletedAt
        created.item = item
        context.insert(created)
        return record.deletedAt == nil
    }

    private func writeDownloaded(_ data: Data, id: UUID, updatedAt: Date) throws -> String {
        let jpeg = try PhotoStorage.compressedJPEG(from: data)
        guard let photo = try fetchPhoto(id) else {
            throw SyncError.badResponse(status: nil, underlying: String(localized: "The downloaded photo is no longer on this device."))
        }
        photo.imageData = jpeg
        photo.thumbnailData = try PhotoStorage.thumbnailJPEG(from: jpeg)
        photo.updatedAt = updatedAt
        photo.needsUpload = false
        return SyncChecksum.hex(jpeg)
    }

    private func saveWithoutSchedulingAnotherSync() throws {
        SyncCenter.shared.isApplyingRemote = true
        defer { SyncCenter.shared.isApplyingRemote = false }
        try context.save()
    }

    private func shouldSend(_ id: UUID, updatedAt: Date, since cursor: Date?, forceIDs: Set<UUID>) -> Bool {
        if forceIDs.contains(id) { return true }
        guard let cursor else { return true }
        return updatedAt > cursor
    }

    private func fetchCollection(_ id: UUID) throws -> Collection? {
        var descriptor = FetchDescriptor<Collection>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func fetchField(_ id: UUID) throws -> FieldDefinition? {
        var descriptor = FetchDescriptor<FieldDefinition>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func fetchItem(_ id: UUID) throws -> Item? {
        var descriptor = FetchDescriptor<Item>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func fetchValue(_ id: UUID) throws -> ItemValue? {
        var descriptor = FetchDescriptor<ItemValue>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func fetchPhoto(_ id: UUID) throws -> ItemPhoto? {
        var descriptor = FetchDescriptor<ItemPhoto>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}
