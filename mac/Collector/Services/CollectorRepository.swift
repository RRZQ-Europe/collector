import Foundation
import SwiftData

/// Creates, updates, soft-deletes, and fetches the local collection library.
@MainActor
final class CollectorRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    private func saveContext() throws {
        try context.save()
        SyncCenter.shared.localDataChanged()
    }

    // MARK: Collections

    @discardableResult
    func createCollection(name: String, iconImageData: Data? = nil) throws -> Collection {
        let trimmed = try validatedName(name)
        let now = Date.now
        let icon = try compressedIcon(iconImageData)
        let collection = Collection(name: trimmed, iconImageData: icon, createdAt: now, updatedAt: now)
        context.insert(collection)

        for field in FieldCatalog.makeDefinitions(for: collection, now: now) {
            context.insert(field)
            field.collection = collection
        }
        try saveContext()
        return collection
    }

    func rename(_ collection: Collection, to name: String) throws {
        collection.name = try validatedName(name)
        collection.markUpdated()
        try saveContext()
    }

    /// Replaces the collection icon. Pass `nil` to remove it.
    func updateIcon(for collection: Collection, imageData: Data?) throws {
        collection.iconImageData = try compressedIcon(imageData)
        collection.markUpdated()
        try saveContext()
    }

    /// Hides the collection and everything inside it. Rows stay for a later sync.
    func softDelete(_ collection: Collection) throws {
        let now = Date.now
        collection.markDeleted(at: now)
        let fields = try fetchFields(for: collection.id, includingDeleted: false)
        for field in fields {
            field.markDeleted(at: now)
        }
        let items = try fetchItems(in: collection.id, includingDeleted: false)
        for item in items {
            try softDelete(item, at: now, save: false)
        }
        try saveContext()
    }

    func fetchCollections(includingDeleted: Bool = false) throws -> [Collection] {
        let descriptor: FetchDescriptor<Collection>
        if includingDeleted {
            descriptor = FetchDescriptor(sortBy: [SortDescriptor(\.name)])
        } else {
            descriptor = FetchDescriptor(
                predicate: #Predicate { $0.deletedAt == nil },
                sortBy: [SortDescriptor(\.name)]
            )
        }
        return try context.fetch(descriptor)
    }

    func fetchCollection(id: UUID) throws -> Collection? {
        var descriptor = FetchDescriptor<Collection>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    // MARK: Fields

    func fetchFields(for collectionId: UUID, includingDeleted: Bool = false) throws -> [FieldDefinition] {
        let descriptor: FetchDescriptor<FieldDefinition>
        if includingDeleted {
            descriptor = FetchDescriptor(
                predicate: #Predicate { $0.collectionId == collectionId },
                sortBy: [SortDescriptor(\.sortOrder)]
            )
        } else {
            descriptor = FetchDescriptor(
                predicate: #Predicate { $0.collectionId == collectionId && $0.deletedAt == nil },
                sortBy: [SortDescriptor(\.sortOrder)]
            )
        }
        return try context.fetch(descriptor)
    }

    func setEnabled(_ enabled: Bool, for field: FieldDefinition) throws {
        if field.key == FieldCatalog.name && !enabled {
            throw CollectorError.nameFieldRequired
        }
        guard field.isEnabled != enabled else { return }
        field.isEnabled = enabled
        field.markUpdated()
        field.collection?.markUpdated()
        try saveContext()
    }

    func reorderFields(_ fields: [FieldDefinition]) throws {
        let now = Date.now
        for (index, field) in fields.enumerated() where field.sortOrder != index {
            field.sortOrder = index
            field.markUpdated(at: now)
            field.collection?.markUpdated(at: now)
        }
        try saveContext()
    }

    @discardableResult
    func addCustomField(
        to collection: Collection,
        label: String,
        type: FieldType,
        dropdownOptions: [String] = []
    ) throws -> FieldDefinition {
        guard FieldType.customTypes.contains(type) else {
            throw CollectorError.customFieldTypeNotAllowed
        }
        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedLabel.isEmpty else { throw CollectorError.emptyName }
        let options = dropdownOptions
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if type == .dropdown && options.isEmpty {
            throw CollectorError.dropdownOptionsRequired
        }

        let existing = try fetchFields(for: collection.id, includingDeleted: true)
        let key = FieldCatalog.customKey(from: trimmedLabel, existingKeys: Set(existing.map(\.key)))
        let sortOrder = (existing.map(\.sortOrder).max() ?? -1) + 1
        let now = Date.now
        let field = FieldDefinition(
            collectionId: collection.id,
            key: key,
            label: trimmedLabel,
            type: type,
            isBuiltIn: false,
            isEnabled: true,
            sortOrder: sortOrder,
            dropdownOptions: options,
            createdAt: now,
            updatedAt: now
        )
        context.insert(field)
        field.collection = collection
        collection.markUpdated(at: now)
        try saveContext()
        return field
    }

    func renameCustomField(_ field: FieldDefinition, to label: String) throws {
        guard !field.isBuiltIn else { throw CollectorError.builtInFieldProtected }
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CollectorError.emptyName }
        field.label = trimmed
        field.markUpdated()
        field.collection?.markUpdated()
        try saveContext()
    }

    func updateDropdownOptions(_ options: [String], for field: FieldDefinition) throws {
        guard field.fieldType == .dropdown else { return }
        let cleaned = options
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !cleaned.isEmpty else { throw CollectorError.dropdownOptionsRequired }
        field.dropdownOptions = cleaned
        field.markUpdated()
        try saveContext()
    }

    /// Soft-deletes a custom field and the values stored in it. Built-in fields stay.
    func softDeleteCustomField(_ field: FieldDefinition) throws {
        guard !field.isBuiltIn else { throw CollectorError.builtInFieldProtected }
        let now = Date.now
        field.markDeleted(at: now)
        field.collection?.markUpdated(at: now)
        let values = try fetchValues(fieldId: field.id, includingDeleted: false)
        for value in values {
            value.markDeleted(at: now)
        }
        try saveContext()
    }

    // MARK: Items

    @discardableResult
    func createItem(in collection: Collection, status: ItemStatus = .owned) throws -> Item {
        let now = Date.now
        let item = Item(collectionId: collection.id, status: status, createdAt: now, updatedAt: now)
        context.insert(item)
        item.collection = collection
        collection.markUpdated(at: now)
        try writeStatusValue(status, on: item, at: now)
        if let total = collection.totalInSet {
            try writeTotalInSet(total, on: item, at: now)
        }
        try saveContext()
        return item
    }

    /// Stores one total for the collection and writes that same number on every item.
    func setTotalInSet(_ number: Double?, on collection: Collection) throws {
        let now = Date.now
        collection.totalInSet = number
        collection.markUpdated(at: now)
        let items = try fetchItems(in: collection.id)
        for item in items {
            try writeTotalInSet(number, on: item, at: now)
        }
        try saveContext()
    }

    func setStatus(_ status: ItemStatus, on item: Item) throws {
        let now = Date.now
        item.status = status
        item.markUpdated(at: now)
        try writeStatusValue(status, on: item, at: now)
        try saveContext()
    }

    func softDelete(_ item: Item) throws {
        try softDelete(item, at: .now, save: true)
    }

    /// Bumps the item and its collection after an explicit save.
    func markSaved(_ item: Item, collection: Collection) throws {
        let now = Date.now
        item.collection = collection
        item.markUpdated(at: now)
        collection.markUpdated(at: now)
        try saveContext()
    }

    func fetchItems(
        in collectionId: UUID,
        status: ItemStatus? = nil,
        includingDeleted: Bool = false
    ) throws -> [Item] {
        let descriptor: FetchDescriptor<Item>
        if includingDeleted {
            descriptor = FetchDescriptor(
                predicate: #Predicate { $0.collectionId == collectionId },
                sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
            )
        } else if let status {
            let statusRaw = status.rawValue
            descriptor = FetchDescriptor(
                predicate: #Predicate {
                    $0.collectionId == collectionId && $0.deletedAt == nil && $0.statusRaw == statusRaw
                },
                sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
            )
        } else {
            descriptor = FetchDescriptor(
                predicate: #Predicate { $0.collectionId == collectionId && $0.deletedAt == nil },
                sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
            )
        }
        return try context.fetch(descriptor)
    }

    // MARK: Values

    func value(for fieldId: UUID, on itemId: UUID) throws -> ItemValue? {
        var descriptor = FetchDescriptor<ItemValue>(
            predicate: #Predicate { $0.fieldId == fieldId && $0.itemId == itemId && $0.deletedAt == nil }
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    func setText(_ text: String?, for field: FieldDefinition, on item: Item) throws {
        let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines)
        let stored = (trimmed?.isEmpty == false) ? trimmed : nil
        try upsert(
            on: item,
            field: field,
            stringValue: stored,
            numberValue: nil,
            dateValue: nil,
            boolValue: nil
        )
    }

    func setNumber(_ number: Double?, for field: FieldDefinition, on item: Item) throws {
        try upsert(
            on: item,
            field: field,
            stringValue: number.map(canonicalNumber),
            numberValue: number,
            dateValue: nil,
            boolValue: nil
        )
    }

    func setDate(_ date: Date?, for field: FieldDefinition, on item: Item) throws {
        try upsert(
            on: item,
            field: field,
            stringValue: date.map { Self.iso8601.string(from: $0) },
            numberValue: nil,
            dateValue: date,
            boolValue: nil
        )
    }

    func setBool(_ value: Bool?, for field: FieldDefinition, on item: Item) throws {
        try upsert(
            on: item,
            field: field,
            stringValue: value.map { $0 ? "true" : "false" },
            numberValue: nil,
            dateValue: nil,
            boolValue: value
        )
    }

    func setPrice(_ price: Decimal?, for field: FieldDefinition, on item: Item) throws {
        try upsert(
            on: item,
            field: field,
            stringValue: price.map { NSDecimalNumber(decimal: $0).stringValue },
            numberValue: price.map { NSDecimalNumber(decimal: $0).doubleValue },
            dateValue: nil,
            boolValue: nil
        )
    }

    func setTags(_ tags: [String], for field: FieldDefinition, on item: Item) throws {
        let cleaned = tags
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        try upsert(
            on: item,
            field: field,
            stringValue: cleaned.isEmpty ? nil : cleaned.joined(separator: "\n"),
            numberValue: nil,
            dateValue: nil,
            boolValue: nil
        )
    }

    // MARK: Photos

    @discardableResult
    func addPhoto(to item: Item, imageData: Data) throws -> ItemPhoto {
        let jpeg = try PhotoStorage.compressedJPEG(from: imageData)
        let thumbnail = try PhotoStorage.thumbnailJPEG(from: jpeg)
        let existing = try fetchPhotos(for: item.id)
        let sortOrder = (existing.map(\.sortOrder).max() ?? -1) + 1
        let now = Date.now
        let photo = ItemPhoto(
            itemId: item.id,
            sortOrder: sortOrder,
            imageData: jpeg,
            thumbnailData: thumbnail,
            createdAt: now,
            updatedAt: now
        )
        context.insert(photo)
        photo.item = item
        item.markUpdated(at: now)
        item.collection?.markUpdated(at: now)
        try saveContext()
        return photo
    }

    func softDelete(_ photo: ItemPhoto) throws {
        photo.markDeleted()
        photo.item?.markUpdated(at: photo.updatedAt)
        photo.item?.collection?.markUpdated(at: photo.updatedAt)
        try saveContext()
    }

    /// `orderedIDs` is the new left-to-right order. The first id becomes the main photo.
    func reorderPhotos(for item: Item, orderedIDs: [UUID]) throws {
        let photos = try fetchPhotos(for: item.id)
        let byID = Dictionary(uniqueKeysWithValues: photos.map { ($0.id, $0) })
        let now = Date.now
        for (index, id) in orderedIDs.enumerated() {
            guard let photo = byID[id] else { continue }
            if photo.sortOrder != index {
                photo.sortOrder = index
                photo.markUpdated(at: now)
            }
        }
        item.markUpdated(at: now)
        item.collection?.markUpdated(at: now)
        try saveContext()
    }

    func fetchPhotos(for itemId: UUID, includingDeleted: Bool = false) throws -> [ItemPhoto] {
        let descriptor: FetchDescriptor<ItemPhoto>
        if includingDeleted {
            descriptor = FetchDescriptor(
                predicate: #Predicate { $0.itemId == itemId },
                sortBy: [SortDescriptor(\.sortOrder)]
            )
        } else {
            descriptor = FetchDescriptor(
                predicate: #Predicate { $0.itemId == itemId && $0.deletedAt == nil },
                sortBy: [SortDescriptor(\.sortOrder)]
            )
        }
        return try context.fetch(descriptor)
    }

    // MARK: Private

    private static let iso8601: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    private func validatedName(_ name: String) throws -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CollectorError.emptyName }
        return trimmed
    }

    private func compressedIcon(_ imageData: Data?) throws -> Data? {
        guard let imageData else { return nil }
        return try PhotoStorage.compressedJPEG(from: imageData)
    }

    private func softDelete(_ item: Item, at date: Date, save: Bool) throws {
        item.markDeleted(at: date)
        item.collection?.markUpdated(at: date)
        let values = try fetchValues(itemId: item.id, includingDeleted: false)
        for value in values {
            value.markDeleted(at: date)
        }
        let photos = try fetchPhotos(for: item.id)
        for photo in photos {
            photo.markDeleted(at: date)
        }
        if save {
            try saveContext()
        }
    }

    private func writeTotalInSet(_ number: Double?, on item: Item, at date: Date) throws {
        guard let field = try fetchFields(for: item.collectionId).first(where: { $0.key == FieldCatalog.totalInSet }) else {
            return
        }
        try upsert(
            on: item,
            field: field,
            stringValue: number.map(canonicalNumber),
            numberValue: number,
            dateValue: nil,
            boolValue: nil,
            at: date,
            save: false
        )
    }

    private func writeStatusValue(_ status: ItemStatus, on item: Item, at date: Date) throws {
        guard let field = try fetchFields(for: item.collectionId).first(where: { $0.key == FieldCatalog.status }) else {
            return
        }
        try upsert(
            on: item,
            field: field,
            stringValue: status.label,
            numberValue: nil,
            dateValue: nil,
            boolValue: nil,
            at: date,
            save: false
        )
    }

    private func upsert(
        on item: Item,
        field: FieldDefinition,
        stringValue: String?,
        numberValue: Double?,
        dateValue: Date?,
        boolValue: Bool?,
        at date: Date = .now,
        save: Bool = true
    ) throws {
        let stored: ItemValue
        if let existing = try value(for: field.id, on: item.id) {
            stored = existing
        } else {
            stored = ItemValue(itemId: item.id, fieldId: field.id, createdAt: date, updatedAt: date)
            context.insert(stored)
            stored.item = item
            stored.field = field
        }
        stored.stringValue = stringValue
        stored.numberValue = numberValue
        stored.dateValue = dateValue
        stored.boolValue = boolValue
        stored.markUpdated(at: date)
        item.markUpdated(at: date)
        if save {
            try saveContext()
        }
    }

    private func fetchValues(itemId: UUID, includingDeleted: Bool) throws -> [ItemValue] {
        if includingDeleted {
            return try context.fetch(FetchDescriptor<ItemValue>(predicate: #Predicate { $0.itemId == itemId }))
        }
        return try context.fetch(
            FetchDescriptor<ItemValue>(predicate: #Predicate { $0.itemId == itemId && $0.deletedAt == nil })
        )
    }

    private func fetchValues(fieldId: UUID, includingDeleted: Bool) throws -> [ItemValue] {
        if includingDeleted {
            return try context.fetch(FetchDescriptor<ItemValue>(predicate: #Predicate { $0.fieldId == fieldId }))
        }
        return try context.fetch(
            FetchDescriptor<ItemValue>(predicate: #Predicate { $0.fieldId == fieldId && $0.deletedAt == nil })
        )
    }

    private func canonicalNumber(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.maximumFractionDigits = 6
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }
}
