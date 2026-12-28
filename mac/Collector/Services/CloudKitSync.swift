import CloudKit
import Foundation
import Security
import SwiftData

/// Copies the on-device library to the user's private CloudKit database.
/// The SwiftData store stays the source of truth. This runs only while iCloud is the selected backend.
final class CloudKitSync: NSObject, CKSyncEngineDelegate, @unchecked Sendable {
    static let containerID = "iCloud.com.rrzq.Collector"
    static let zoneID = CKRecordZone.ID(zoneName: "Collector", ownerName: CKCurrentUserDefaultName)

    private let context: ModelContext
    private let defaults: UserDefaults
    private weak var owner: SyncCoordinator?
    private var engine: CKSyncEngine?
    private var stopped = true
    private var systemFields: [String: Data] = [:]
    private var uploadedAt: [String: Date] = [:]

    init(context: ModelContext, defaults: UserDefaults) {
        self.context = context
        self.defaults = defaults
        super.init()
        systemFields = Self.loadDataMap(Self.systemFieldsURL)
        uploadedAt = Self.loadDateMap(Self.uploadedAtURL)
    }

    func attach(_ owner: SyncCoordinator) {
        self.owner = owner
    }

    /// Starts the engine and uploads the current library. Local rows are not deleted.
    func start() {
        Task { await self.activate(sendNow: true) }
    }

    func stop() {
        stopped = true
        let current = engine
        engine = nil
        Task { await current?.cancelOperations() }
    }

    func syncNow() {
        Task { await self.activate(sendNow: true) }
    }

    func refreshAccount() {
        Task { await self.publishAccount() }
    }

    func scheduleUpload() {
        Task { await self.enqueueLocalRecords() }
    }

    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        switch event {
        case .stateUpdate(let update):
            store(update.stateSerialization)
        case .accountChange(let change):
            await handleAccountChange(change)
        case .fetchedDatabaseChanges(let changes):
            await handleZoneDeletions(changes.deletions)
        case .fetchedRecordZoneChanges(let changes):
            guard !stopped else { return }
            await apply(changes)
        case .sentRecordZoneChanges(let sent):
            await handleSent(sent)
        case .willSendChanges, .willFetchChanges:
            await MainActor.run { self.owner?.cloudKitDidStart() }
        case .didSendChanges, .didFetchChanges:
            await MainActor.run { self.owner?.cloudKitDidFinish() }
        case .didFetchRecordZoneChanges(let done):
            if let error = done.error {
                await MainActor.run { self.owner?.cloudKitDidFail(error.localizedDescription) }
            }
        case .sentDatabaseChanges(let sent):
            if let error = sent.failedZoneSaves.first?.error {
                await MainActor.run { self.owner?.cloudKitDidFail(error.localizedDescription) }
            }
        default:
            break
        }
    }

    func nextRecordZoneChangeBatch(
        _ context: CKSyncEngine.SendChangesContext,
        syncEngine: CKSyncEngine
    ) async -> CKSyncEngine.RecordZoneChangeBatch? {
        guard !stopped else { return nil }
        let pending = syncEngine.state.pendingRecordZoneChanges.filter { change in
            switch change {
            case .saveRecord(let id), .deleteRecord(let id):
                return id.zoneID == Self.zoneID
            @unknown default:
                return false
            }
        }
        return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: pending) { recordID in
            await self.makeRecord(for: recordID)
        }
    }

    private func activate(sendNow: Bool) async {
        let status = await publishAccount()
        guard status == .available else { return }
        guard let container = Self.makeContainer() else { return }
        stopped = false
        if engine == nil {
            var configuration = CKSyncEngine.Configuration(
                database: container.privateCloudDatabase,
                stateSerialization: loadState(),
                delegate: self
            )
            configuration.automaticallySync = true
            engine = CKSyncEngine(configuration)
        }
        guard let engine else { return }
        let zone = CKRecordZone(zoneID: Self.zoneID)
        engine.state.add(pendingDatabaseChanges: [.saveZone(zone)])
        await enqueueLocalRecords()
        guard sendNow else { return }
        await MainActor.run { self.owner?.cloudKitDidStart() }
        do {
            try await engine.sendChanges()
            try await engine.fetchChanges()
        } catch {
            await MainActor.run { self.owner?.cloudKitDidFail(error.localizedDescription) }
        }
    }

    private func publishAccount() async -> CKAccountStatus {
        guard let container = Self.makeContainer() else {
            await MainActor.run {
                self.owner?.cloudKitAccountDidChange(
                    String(localized: "iCloud is not available in this copy of Collector."),
                    error: String(localized: "This Mac app is not signed for the Collector iCloud container. Collections stay on this Mac.")
                )
            }
            return .couldNotDetermine
        }
        let status: CKAccountStatus
        do {
            status = try await container.accountStatus()
        } catch {
            await MainActor.run {
                self.owner?.cloudKitAccountDidChange(String(localized: "iCloud is not available right now."), error: error.localizedDescription)
            }
            return .couldNotDetermine
        }
        let (label, error) = Self.accountText(status)
        await MainActor.run { self.owner?.cloudKitAccountDidChange(label, error: error) }
        return status
    }

    /// `CKContainer(identifier:)` traps when the signed app is missing this container.
    static func makeContainer() -> CKContainer? {
        guard isCloudKitEntitled else { return nil }
        return CKContainer(identifier: containerID)
    }

    static var isCloudKitEntitled: Bool {
        guard let task = SecTaskCreateFromSelf(nil) else { return false }
        let containers = entitlementStrings(
            SecTaskCopyValueForEntitlement(
                task,
                "com.apple.developer.icloud-container-identifiers" as CFString,
                nil
            )
        )
        guard containers.contains(containerID) else { return false }
        let services = entitlementStrings(
            SecTaskCopyValueForEntitlement(
                task,
                "com.apple.developer.icloud-services" as CFString,
                nil
            )
        )
        return services.contains("CloudKit")
    }

    private static func entitlementStrings(_ value: CFTypeRef?) -> [String] {
        if let strings = value as? [String] { return strings }
        if let array = value as? [Any] { return array.compactMap { $0 as? String } }
        return []
    }

    private static func accountText(_ status: CKAccountStatus) -> (String, String?) {
        switch status {
        case .available:
            return (String(localized: "Signed in to iCloud"), nil)
        case .noAccount:
            return (
                String(localized: "Not signed in to iCloud."),
                String(localized: "Sign in to iCloud in the Settings app, then try again.")
            )
        case .restricted:
            return (
                String(localized: "iCloud is restricted on this device."),
                String(localized: "iCloud sync is restricted on this device.")
            )
        case .temporarilyUnavailable:
            return (
                String(localized: "iCloud is not available right now."),
                String(localized: "iCloud is temporarily unavailable.")
            )
        case .couldNotDetermine:
            return (String(localized: "iCloud is not available right now."), nil)
        @unknown default:
            return (String(localized: "iCloud is not available right now."), nil)
        }
    }

    private func handleAccountChange(_ change: CKSyncEngine.Event.AccountChange) async {
        switch change.changeType {
        case .signOut:
            await MainActor.run {
                self.owner?.cloudKitAccountDidChange(
                    String(localized: "Not signed in to iCloud."),
                    error: String(localized: "Sign in to iCloud in the Settings app, then try again. Collections on this device were kept.")
                )
            }
        case .signIn, .switchAccounts:
            _ = await publishAccount()
            await enqueueLocalRecords()
        @unknown default:
            _ = await publishAccount()
        }
    }

    /// A zone removed in iCloud does not delete the library on this device.
    private func handleZoneDeletions(_ deletions: [CKDatabase.DatabaseChange.Deletion]) async {
        guard deletions.contains(where: { $0.zoneID == Self.zoneID && $0.reason == .purged }) else { return }
        systemFields = [:]
        uploadedAt = [:]
        saveMaps()
        await MainActor.run {
            self.owner?.cloudKitDidFail(String(localized: "iCloud data for Collector was removed. This device kept its library and will upload it again."))
        }
        await enqueueLocalRecords()
    }

    @MainActor
    private func enqueueLocalRecords() async {
        guard !stopped, let engine else { return }
        var pending: [CKSyncEngine.PendingRecordZoneChange] = []
        func consider(_ id: UUID, updatedAt: Date) {
            let name = id.uuidString
            if let sent = uploadedAt[name], updatedAt <= sent { return }
            let recordID = CKRecord.ID(recordName: name, zoneID: Self.zoneID)
            pending.append(.saveRecord(recordID))
        }
        do {
            for row in try context.fetch(FetchDescriptor<Collection>()) {
                consider(row.id, updatedAt: row.updatedAt)
            }
            for row in try context.fetch(FetchDescriptor<FieldDefinition>()) {
                consider(row.id, updatedAt: row.updatedAt)
            }
            for row in try context.fetch(FetchDescriptor<Item>()) {
                consider(row.id, updatedAt: row.updatedAt)
            }
            for row in try context.fetch(FetchDescriptor<ItemValue>()) {
                consider(row.id, updatedAt: row.updatedAt)
            }
            for row in try context.fetch(FetchDescriptor<ItemPhoto>()) {
                consider(row.id, updatedAt: row.updatedAt)
            }
        } catch {
            owner?.cloudKitDidFail(String(localized: "The library could not be prepared for iCloud."))
            return
        }
        guard !pending.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: pending)
    }

    private func makeRecord(for recordID: CKRecord.ID) async -> CKRecord? {
        await MainActor.run { self.record(for: recordID) }
    }

    @MainActor
    private func record(for recordID: CKRecord.ID) -> CKRecord? {
        guard let id = UUID(uuidString: recordID.recordName) else { return nil }
        if let row = fetchCollection(id) {
            let record = baseRecord(recordID, type: "Collection")
            record["name"] = row.name as CKRecordValue
            record["totalInSet"] = row.totalInSet.map { NSNumber(value: $0) }
            stamp(record, createdAt: row.createdAt, updatedAt: row.updatedAt, deletedAt: row.deletedAt)
            return record
        }
        if let row = fetchField(id) {
            let record = baseRecord(recordID, type: "FieldDefinition")
            record["collectionId"] = row.collectionId.uuidString as CKRecordValue
            record["key"] = row.key as CKRecordValue
            record["label"] = row.label as CKRecordValue
            record["typeRaw"] = row.typeRaw as CKRecordValue
            record["isBuiltIn"] = NSNumber(value: row.isBuiltIn)
            record["isEnabled"] = NSNumber(value: row.isEnabled)
            record["sortOrder"] = NSNumber(value: row.sortOrder)
            record["dropdownOptions"] = row.dropdownOptions as CKRecordValue
            stamp(record, createdAt: row.createdAt, updatedAt: row.updatedAt, deletedAt: row.deletedAt)
            return record
        }
        if let row = fetchItem(id) {
            let record = baseRecord(recordID, type: "Item")
            record["collectionId"] = row.collectionId.uuidString as CKRecordValue
            record["statusRaw"] = row.statusRaw as CKRecordValue
            stamp(record, createdAt: row.createdAt, updatedAt: row.updatedAt, deletedAt: row.deletedAt)
            return record
        }
        if let row = fetchValue(id) {
            let record = baseRecord(recordID, type: "ItemValue")
            record["itemId"] = row.itemId.uuidString as CKRecordValue
            record["fieldId"] = row.fieldId.uuidString as CKRecordValue
            record["stringValue"] = row.stringValue as CKRecordValue?
            record["numberValue"] = row.numberValue.map { NSNumber(value: $0) }
            record["dateValue"] = row.dateValue as CKRecordValue?
            record["boolValue"] = row.boolValue.map { NSNumber(value: $0) }
            stamp(record, createdAt: row.createdAt, updatedAt: row.updatedAt, deletedAt: row.deletedAt)
            return record
        }
        if let row = fetchPhoto(id) {
            let record = baseRecord(recordID, type: "ItemPhoto")
            record["itemId"] = row.itemId.uuidString as CKRecordValue
            record["sortOrder"] = NSNumber(value: row.sortOrder)
            if PhotoStorage.isJPEG(row.imageData),
               let url = writeTemporaryJPEG(row.imageData, name: row.id.uuidString) {
                record["image"] = CKAsset(fileURL: url)
            }
            stamp(record, createdAt: row.createdAt, updatedAt: row.updatedAt, deletedAt: row.deletedAt)
            return record
        }
        return nil
    }

    private func baseRecord(_ recordID: CKRecord.ID, type: String) -> CKRecord {
        if let data = systemFields[recordID.recordName],
           let unarchiver = try? NSKeyedUnarchiver(forReadingFrom: data) {
            unarchiver.requiresSecureCoding = true
            if let stored = CKRecord(coder: unarchiver) {
                return stored
            }
        }
        return CKRecord(recordType: type, recordID: recordID)
    }

    private func stamp(_ record: CKRecord, createdAt: Date, updatedAt: Date, deletedAt: Date?) {
        record["createdAt"] = createdAt as CKRecordValue
        record["updatedAt"] = updatedAt as CKRecordValue
        record["deletedAt"] = deletedAt as CKRecordValue?
    }

    @MainActor
    private func apply(_ changes: CKSyncEngine.Event.FetchedRecordZoneChanges) {
        SyncCenter.shared.isApplyingRemote = true
        defer { SyncCenter.shared.isApplyingRemote = false }
        for change in changes.modifications {
            apply(change.record)
        }
        for deletion in changes.deletions {
            applyDeletion(deletion.recordID)
        }
        try? context.save()
    }

    @MainActor
    private func apply(_ record: CKRecord) {
        guard let id = UUID(uuidString: record.recordID.recordName) else { return }
        let remoteUpdated = record["updatedAt"] as? Date ?? record.modificationDate ?? .distantPast
        remember(record)
        switch record.recordType {
        case "Collection":
            applyCollection(record, id: id, remoteUpdated: remoteUpdated)
        case "FieldDefinition":
            applyField(record, id: id, remoteUpdated: remoteUpdated)
        case "Item":
            applyItem(record, id: id, remoteUpdated: remoteUpdated)
        case "ItemValue":
            applyValue(record, id: id, remoteUpdated: remoteUpdated)
        case "ItemPhoto":
            applyPhoto(record, id: id, remoteUpdated: remoteUpdated)
        default:
            break
        }
        uploadedAt[id.uuidString] = remoteUpdated
        saveMaps()
    }

    /// A cloud deletion hides the local row. A newer local edit is kept and sent again.
    @MainActor
    private func applyDeletion(_ recordID: CKRecord.ID) {
        guard let id = UUID(uuidString: recordID.recordName) else { return }
        let sent = uploadedAt[id.uuidString]
        let localUpdated = localUpdatedAt(id)
        if let localUpdated, sent == nil || localUpdated > (sent ?? .distantPast) {
            engine?.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
            return
        }
        markDeleted(id)
        try? context.save()
    }

    @MainActor
    private func handleSent(_ sent: CKSyncEngine.Event.SentRecordZoneChanges) {
        for record in sent.savedRecords {
            remember(record)
            if let updated = record["updatedAt"] as? Date {
                uploadedAt[record.recordID.recordName] = updated
            }
        }
        saveMaps()
        for failure in sent.failedRecordSaves {
            resolve(failure)
        }
    }

    @MainActor
    private func resolve(_ failure: CKSyncEngine.Event.SentRecordZoneChanges.FailedRecordSave) {
        guard failure.error.code == .serverRecordChanged, let server = failure.error.serverRecord else {
            owner?.cloudKitDidFail(failure.error.localizedDescription)
            return
        }
        let localUpdated = failure.record["updatedAt"] as? Date ?? .distantPast
        let remoteUpdated = server["updatedAt"] as? Date ?? server.modificationDate ?? .distantPast
        remember(server)
        if remoteUpdated > localUpdated {
            apply(server)
            try? context.save()
        } else {
            engine?.state.add(pendingRecordZoneChanges: [.saveRecord(failure.record.recordID)])
        }
    }

    @MainActor
    private func applyCollection(_ record: CKRecord, id: UUID, remoteUpdated: Date) {
        let name = record["name"] as? String ?? ""
        let total = (record["totalInSet"] as? NSNumber)?.doubleValue
        if let existing = fetchCollection(id) {
            guard remoteUpdated > existing.updatedAt else { return }
            existing.name = name
            existing.totalInSet = total
            existing.createdAt = record["createdAt"] as? Date ?? existing.createdAt
            existing.updatedAt = remoteUpdated
            existing.deletedAt = record["deletedAt"] as? Date
            return
        }
        let created = Collection(
            name: name,
            createdAt: record["createdAt"] as? Date ?? remoteUpdated,
            updatedAt: remoteUpdated
        )
        created.id = id
        created.totalInSet = total
        created.deletedAt = record["deletedAt"] as? Date
        context.insert(created)
    }

    @MainActor
    private func applyField(_ record: CKRecord, id: UUID, remoteUpdated: Date) {
        guard let collectionId = uuid(record["collectionId"]) else { return }
        let collection = fetchCollection(collectionId)
        if let existing = fetchField(id) {
            guard remoteUpdated > existing.updatedAt else { return }
            fill(existing, record: record, collectionId: collectionId, collection: collection, updated: remoteUpdated)
            return
        }
        let created = FieldDefinition(
            collectionId: collectionId,
            key: record["key"] as? String ?? "",
            label: record["label"] as? String ?? "",
            type: FieldType(rawValue: record["typeRaw"] as? String ?? "") ?? .text,
            isBuiltIn: (record["isBuiltIn"] as? NSNumber)?.boolValue ?? false,
            isEnabled: (record["isEnabled"] as? NSNumber)?.boolValue ?? true,
            sortOrder: (record["sortOrder"] as? NSNumber)?.intValue ?? 0,
            dropdownOptions: record["dropdownOptions"] as? [String] ?? [],
            createdAt: record["createdAt"] as? Date ?? remoteUpdated,
            updatedAt: remoteUpdated
        )
        created.id = id
        created.deletedAt = record["deletedAt"] as? Date
        created.collection = collection
        context.insert(created)
    }

    @MainActor
    private func fill(
        _ field: FieldDefinition,
        record: CKRecord,
        collectionId: UUID,
        collection: Collection?,
        updated: Date
    ) {
        field.collectionId = collectionId
        field.collection = collection ?? field.collection
        field.key = record["key"] as? String ?? field.key
        field.label = record["label"] as? String ?? field.label
        field.typeRaw = record["typeRaw"] as? String ?? field.typeRaw
        field.isBuiltIn = (record["isBuiltIn"] as? NSNumber)?.boolValue ?? field.isBuiltIn
        field.isEnabled = (record["isEnabled"] as? NSNumber)?.boolValue ?? field.isEnabled
        field.sortOrder = (record["sortOrder"] as? NSNumber)?.intValue ?? field.sortOrder
        field.dropdownOptions = record["dropdownOptions"] as? [String] ?? field.dropdownOptions
        field.createdAt = record["createdAt"] as? Date ?? field.createdAt
        field.updatedAt = updated
        field.deletedAt = record["deletedAt"] as? Date
    }

    @MainActor
    private func applyItem(_ record: CKRecord, id: UUID, remoteUpdated: Date) {
        guard let collectionId = uuid(record["collectionId"]) else { return }
        let collection = fetchCollection(collectionId)
        if let existing = fetchItem(id) {
            guard remoteUpdated > existing.updatedAt else { return }
            existing.collectionId = collectionId
            existing.collection = collection ?? existing.collection
            existing.statusRaw = record["statusRaw"] as? String ?? existing.statusRaw
            existing.createdAt = record["createdAt"] as? Date ?? existing.createdAt
            existing.updatedAt = remoteUpdated
            existing.deletedAt = record["deletedAt"] as? Date
            return
        }
        let created = Item(
            collectionId: collectionId,
            status: ItemStatus(rawValue: record["statusRaw"] as? String ?? "") ?? .owned,
            createdAt: record["createdAt"] as? Date ?? remoteUpdated,
            updatedAt: remoteUpdated
        )
        created.id = id
        created.deletedAt = record["deletedAt"] as? Date
        created.collection = collection
        context.insert(created)
    }

    @MainActor
    private func applyValue(_ record: CKRecord, id: UUID, remoteUpdated: Date) {
        guard let itemId = uuid(record["itemId"]), let fieldId = uuid(record["fieldId"]) else { return }
        let item = fetchItem(itemId)
        let field = fetchField(fieldId)
        if let existing = fetchValue(id) {
            guard remoteUpdated > existing.updatedAt else { return }
            existing.itemId = itemId
            existing.fieldId = fieldId
            existing.item = item ?? existing.item
            existing.field = field ?? existing.field
            existing.stringValue = record["stringValue"] as? String
            existing.numberValue = (record["numberValue"] as? NSNumber)?.doubleValue
            existing.dateValue = record["dateValue"] as? Date
            existing.boolValue = (record["boolValue"] as? NSNumber)?.boolValue
            existing.createdAt = record["createdAt"] as? Date ?? existing.createdAt
            existing.updatedAt = remoteUpdated
            existing.deletedAt = record["deletedAt"] as? Date
            return
        }
        let created = ItemValue(
            itemId: itemId,
            fieldId: fieldId,
            stringValue: record["stringValue"] as? String,
            numberValue: (record["numberValue"] as? NSNumber)?.doubleValue,
            dateValue: record["dateValue"] as? Date,
            boolValue: (record["boolValue"] as? NSNumber)?.boolValue,
            createdAt: record["createdAt"] as? Date ?? remoteUpdated,
            updatedAt: remoteUpdated
        )
        created.id = id
        created.deletedAt = record["deletedAt"] as? Date
        created.item = item
        created.field = field
        context.insert(created)
    }

    @MainActor
    private func applyPhoto(_ record: CKRecord, id: UUID, remoteUpdated: Date) {
        guard let itemId = uuid(record["itemId"]) else { return }
        let item = fetchItem(itemId)
        let image = imageData(from: record["image"] as? CKAsset)
        if let existing = fetchPhoto(id) {
            guard remoteUpdated > existing.updatedAt else { return }
            existing.itemId = itemId
            existing.item = item ?? existing.item
            existing.sortOrder = (record["sortOrder"] as? NSNumber)?.intValue ?? existing.sortOrder
            if let image {
                existing.imageData = image
                existing.thumbnailData = (try? PhotoStorage.thumbnailJPEG(from: image)) ?? Data()
                existing.needsUpload = true
            }
            existing.createdAt = record["createdAt"] as? Date ?? existing.createdAt
            existing.updatedAt = remoteUpdated
            existing.deletedAt = record["deletedAt"] as? Date
            return
        }
        let jpeg = image ?? Data()
        let created = ItemPhoto(
            itemId: itemId,
            sortOrder: (record["sortOrder"] as? NSNumber)?.intValue ?? 0,
            imageData: jpeg,
            thumbnailData: (try? PhotoStorage.thumbnailJPEG(from: jpeg)) ?? Data(),
            createdAt: record["createdAt"] as? Date ?? remoteUpdated,
            updatedAt: remoteUpdated
        )
        created.id = id
        created.deletedAt = record["deletedAt"] as? Date
        created.item = item
        context.insert(created)
    }

    @MainActor
    private func markDeleted(_ id: UUID) {
        let now = Date()
        if let row = fetchCollection(id), row.deletedAt == nil {
            row.deletedAt = now
            row.updatedAt = now
        } else if let row = fetchField(id), row.deletedAt == nil {
            row.deletedAt = now
            row.updatedAt = now
        } else if let row = fetchItem(id), row.deletedAt == nil {
            row.deletedAt = now
            row.updatedAt = now
        } else if let row = fetchValue(id), row.deletedAt == nil {
            row.deletedAt = now
            row.updatedAt = now
        } else if let row = fetchPhoto(id), row.deletedAt == nil {
            row.deletedAt = now
            row.updatedAt = now
        }
        uploadedAt[id.uuidString] = now
        saveMaps()
    }

    @MainActor
    private func localUpdatedAt(_ id: UUID) -> Date? {
        fetchCollection(id)?.updatedAt
            ?? fetchField(id)?.updatedAt
            ?? fetchItem(id)?.updatedAt
            ?? fetchValue(id)?.updatedAt
            ?? fetchPhoto(id)?.updatedAt
    }

    @MainActor
    private func fetchCollection(_ id: UUID) -> Collection? {
        var descriptor = FetchDescriptor<Collection>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    @MainActor
    private func fetchField(_ id: UUID) -> FieldDefinition? {
        var descriptor = FetchDescriptor<FieldDefinition>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    @MainActor
    private func fetchItem(_ id: UUID) -> Item? {
        var descriptor = FetchDescriptor<Item>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    @MainActor
    private func fetchValue(_ id: UUID) -> ItemValue? {
        var descriptor = FetchDescriptor<ItemValue>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    @MainActor
    private func fetchPhoto(_ id: UUID) -> ItemPhoto? {
        var descriptor = FetchDescriptor<ItemPhoto>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    private func uuid(_ value: CKRecordValue?) -> UUID? {
        guard let text = value as? String else { return nil }
        return UUID(uuidString: text)
    }

    private func imageData(from asset: CKAsset?) -> Data? {
        guard let url = asset?.fileURL else { return nil }
        return try? Data(contentsOf: url)
    }

    private func writeTemporaryJPEG(_ data: Data, name: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name).jpg")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private func remember(_ record: CKRecord) {
        let coder = NSKeyedArchiver(requiringSecureCoding: true)
        record.encodeSystemFields(with: coder)
        coder.finishEncoding()
        systemFields[record.recordID.recordName] = coder.encodedData
    }

    private func store(_ serialization: CKSyncEngine.State.Serialization) {
        guard let data = try? JSONEncoder().encode(serialization) else { return }
        try? data.write(to: Self.stateURL, options: .atomic)
    }

    private func loadState() -> CKSyncEngine.State.Serialization? {
        guard let data = try? Data(contentsOf: Self.stateURL) else { return nil }
        return try? JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: data)
    }

    private func saveMaps() {
        Self.store(systemFields, Self.systemFieldsURL)
        let dates = uploadedAt.mapValues { $0.timeIntervalSince1970 }
        Self.store(dates, Self.uploadedAtURL)
    }

    private static func loadDataMap(_ url: URL) -> [String: Data] {
        guard let data = try? Data(contentsOf: url) else { return [:] }
        return (try? PropertyListDecoder().decode([String: Data].self, from: data)) ?? [:]
    }

    private static func loadDateMap(_ url: URL) -> [String: Date] {
        guard let data = try? Data(contentsOf: url) else { return [:] }
        let raw = (try? PropertyListDecoder().decode([String: Double].self, from: data)) ?? [:]
        return raw.mapValues { Date(timeIntervalSince1970: $0) }
    }

    private static func store<T: Encodable>(_ value: T, _ url: URL) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let data = try? PropertyListEncoder().encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("CollectorCloudKit", isDirectory: true)
    }

    private static var stateURL: URL { directory.appendingPathComponent("engine-state.json") }
    private static var systemFieldsURL: URL { directory.appendingPathComponent("system-fields.plist") }
    private static var uploadedAtURL: URL { directory.appendingPathComponent("uploaded-at.plist") }
}
