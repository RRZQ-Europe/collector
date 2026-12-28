import SwiftData
import XCTest
@testable import Collector

@MainActor
final class SyncEngineTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!
    private var transport: MockSyncTransport!
    private var defaults: UserDefaults!
    private var engine: SyncEngine!

    override func setUp() async throws {
        container = try Persistence.makeContainer(inMemory: true)
        context = container.mainContext
        transport = MockSyncTransport()
        let suite = "SyncEngineTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        engine = SyncEngine(
            context: context,
            transport: transport,
            checksums: AssetChecksumStore(defaults: defaults)
        )
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: defaults.dictionaryRepresentation().keys.first ?? "")
        engine = nil
        transport = nil
        context = nil
        container = nil
    }

    func testAliveURLUsesTheServerRoot() {
        let url = SyncAPI.url(server: "https://example.com/", path: SyncAPI.alive)
        XCTAssertEqual(url?.absoluteString, "https://example.com/api/alive")
        let plain = SyncAPI.url(server: "sync.example.com", path: SyncAPI.alive)
        XCTAssertEqual(plain?.absoluteString, "https://sync.example.com/api/alive")
        XCTAssertEqual(SyncAPI.sinceValue(nil), "0")
        XCTAssertEqual(SyncAPI.sinceValue(Date(timeIntervalSince1970: 0)), "1970-01-01T00:00:00.000Z")
        XCTAssertNil(SyncAPI.pullSince(nil))
        let serverTime = Date(timeIntervalSince1970: 1_000)
        XCTAssertEqual(SyncAPI.pullSince(serverTime), serverTime.addingTimeInterval(-300))
        XCTAssertEqual(SyncAPI.sinceValue(SyncAPI.pullSince(serverTime)), "1970-01-01T00:11:40.000Z")
        let local = SyncAPI.url(server: "http://localhost/collectorAPI/", path: SyncAPI.push)
        XCTAssertEqual(local?.absoluteString, "http://localhost/collectorAPI/api/sync/push")
    }

    func testPullDecodesTheContractAndPhotosOmitCreatedAt() throws {
        let photoID = UUID()
        let itemID = UUID()
        let json = """
        {"serverTime":"2020-01-02T03:04:05Z","collections":[],"fields":[],"items":[],"values":[],"photos":[{"id":"\(photoID.uuidString)","itemId":"\(itemID.uuidString)","sortOrder":1,"updatedAt":"2020-01-02T03:04:05Z","deletedAt":null}]}
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            return try XCTUnwrap(SyncAPI.date(from: text))
        }
        let pull = try decoder.decode(SyncPullResult.self, from: Data(json.utf8))
        XCTAssertEqual(pull.photos.first?.id, photoID)
        XCTAssertEqual(pull.photos.first?.createdAt, pull.photos.first?.updatedAt)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(SyncAPI.iso8601.string(from: date))
        }
        let encoded = try encoder.encode(pull.photos[0])
        let object = try XCTUnwrap(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        XCTAssertEqual(object["createdAt"] as? String, "2020-01-02T03:04:05.000Z")
        XCTAssertTrue(object["deletedAt"] is NSNull)
        XCTAssertEqual(object["sortOrder"] as? Int, 1)
        XCTAssertEqual(object["id"] as? String, photoID.uuidString)

        let when = Date(timeIntervalSince1970: 10)
        let batch = SyncBatch(
            collections: [SyncCollection(id: photoID, name: "Hallo", createdAt: when, updatedAt: when, deletedAt: nil)],
            values: [SyncValue(
                id: itemID,
                itemId: itemID,
                fieldId: photoID,
                stringValue: nil,
                numberValue: nil,
                dateValue: nil,
                boolValue: nil,
                createdAt: when,
                updatedAt: when,
                deletedAt: nil
            )]
        )
        let body = try JSONSerialization.jsonObject(with: encoder.encode(batch)) as? [String: Any]
        let collection = (body?["collections"] as? [[String: Any]])?.first
        XCTAssertTrue(collection?["totalInSet"] is NSNull)
        XCTAssertTrue(collection?["deletedAt"] is NSNull)
        XCTAssertEqual(collection?["id"] as? String, photoID.uuidString)
        let value = (body?["values"] as? [[String: Any]])?.first
        XCTAssertTrue(value?["stringValue"] is NSNull)
        XCTAssertTrue(value?["numberValue"] is NSNull)
        XCTAssertTrue(value?["dateValue"] is NSNull)
        XCTAssertTrue(value?["boolValue"] is NSNull)

        let lower = #"{"id":"\#(photoID.uuidString.lowercased())","collectionId":"\#(itemID.uuidString.lowercased())","statusRaw":"owned","createdAt":"2020-01-02T03:04:05.000Z","updatedAt":"2020-01-02T03:04:05.000Z","deletedAt":null}"#
        let item = try decoder.decode(SyncItem.self, from: Data(lower.utf8))
        XCTAssertEqual(item.id, photoID)
        let sent = try JSONSerialization.jsonObject(with: encoder.encode(item)) as? [String: Any]
        XCTAssertEqual(sent?["id"] as? String, photoID.uuidString)
    }

    func testNewerRemoteWinsAndOlderRemoteDoesNot() async throws {
        let id = UUID()
        let localDate = Date(timeIntervalSince1970: 100)
        let collection = Collection(name: "Local", createdAt: localDate, updatedAt: localDate)
        collection.id = id
        context.insert(collection)
        try context.save()

        transport.pullBatch.collections = [
            SyncCollection(
                id: id,
                name: "From server",
                createdAt: localDate,
                updatedAt: Date(timeIntervalSince1970: 200),
                deletedAt: nil
            )
        ]
        _ = try await engine.synchronize(since: nil, serverURL: server, credentials: credentials)
        XCTAssertEqual(try fetchCollection(id)?.name, "From server")

        transport.pullBatch.collections = [
            SyncCollection(
                id: id,
                name: "Stale",
                createdAt: localDate,
                updatedAt: Date(timeIntervalSince1970: 150),
                deletedAt: nil
            )
        ]
        _ = try await engine.synchronize(since: nil, serverURL: server, credentials: credentials)
        XCTAssertEqual(try fetchCollection(id)?.name, "From server")
    }

    func testRemoteSoftDeleteMarksTheLocalItemAndKeepsTheRow() async throws {
        let collection = try makeCollection(name: "Coins")
        let item = Item(collectionId: collection.id, createdAt: Date(timeIntervalSince1970: 10), updatedAt: Date(timeIntervalSince1970: 10))
        item.collection = collection
        context.insert(item)
        try context.save()
        let deletedAt = Date(timeIntervalSince1970: 50)

        transport.pullBatch.items = [
            SyncItem(
                id: item.id,
                collectionId: collection.id,
                statusRaw: ItemStatus.owned.rawValue,
                createdAt: item.createdAt,
                updatedAt: deletedAt,
                deletedAt: deletedAt
            )
        ]
        _ = try await engine.synchronize(since: nil, serverURL: server, credentials: credentials)

        let stored = try fetchItem(item.id)
        XCTAssertEqual(stored?.deletedAt, deletedAt)
        XCTAssertEqual(try context.fetch(FetchDescriptor<Item>()).count, 1)
    }

    func testPushIncludesOnlyChangesSinceTheCursor() async throws {
        let older = try makeCollection(name: "Old", updatedAt: Date(timeIntervalSince1970: 20))
        let newer = try makeCollection(name: "New", updatedAt: Date(timeIntervalSince1970: 80))
        _ = try await engine.synchronize(
            since: Date(timeIntervalSince1970: 50),
            serverURL: server,
            credentials: credentials
        )
        let names = transport.pushed.first?.collections.map(\.name).sorted()
        XCTAssertEqual(names, ["New"])
        XCTAssertFalse(transport.pushed.first?.collections.contains { $0.id == older.id } ?? true)
        XCTAssertEqual(newer.name, "New")
    }

    func testFailedPullLeavesLocalDataInPlace() async throws {
        let collection = try makeCollection(name: "Stay")
        transport.pullError = SyncError.offline
        do {
            _ = try await engine.synchronize(since: nil, serverURL: server, credentials: credentials)
            XCTFail("Expected the pull to fail")
        } catch SyncError.offline {
        } catch {
            XCTFail("Unexpected error \(error)")
        }
        XCTAssertEqual(try fetchCollection(collection.id)?.name, "Stay")
        XCTAssertNil(try fetchCollection(collection.id)?.deletedAt)
    }

    func testFailedDownloadRollsBackANewerRemoteName() async throws {
        let id = UUID()
        let collection = Collection(name: "Mine", createdAt: .now, updatedAt: Date(timeIntervalSince1970: 10))
        collection.id = id
        context.insert(collection)
        try context.save()
        let photoID = UUID()
        let itemID = UUID()
        transport.pullBatch.collections = [
            SyncCollection(
                id: id,
                name: "Theirs",
                createdAt: collection.createdAt,
                updatedAt: Date(timeIntervalSince1970: 20),
                deletedAt: nil
            )
        ]
        transport.pullBatch.photos = [
            SyncPhoto(
                id: photoID,
                itemId: itemID,
                sortOrder: 0,
                createdAt: Date(timeIntervalSince1970: 20),
                updatedAt: Date(timeIntervalSince1970: 20),
                deletedAt: nil
            )
        ]
        transport.downloadError = SyncError.timedOut
        do {
            _ = try await engine.synchronize(since: nil, serverURL: server, credentials: credentials)
            XCTFail("Expected the download to fail")
        } catch {}
        XCTAssertEqual(try fetchCollection(id)?.name, "Mine")
    }

    func testChangedPhotoUploadsAndUnchangedPhotoDoesNot() async throws {
        let collection = try makeCollection(name: "Cards")
        let item = Item(collectionId: collection.id)
        item.collection = collection
        context.insert(item)
        let photo = ItemPhoto(
            itemId: item.id,
            sortOrder: 0,
            imageData: try TestImages.solidPNG(width: 30, height: 20),
            thumbnailData: Data([1])
        )
        photo.item = item
        context.insert(photo)
        try context.save()

        let outcome = try await engine.synchronize(since: nil, serverURL: server, credentials: credentials)
        XCTAssertEqual(transport.uploads.map(\.id), [photo.id])
        XCTAssertEqual(transport.uploads.first?.kind, .itemPhoto)
        XCTAssertNil(outcome.uploadError)
        XCTAssertFalse(photo.needsUpload)

        transport.uploads = []
        transport.pushed = []
        _ = try await engine.synchronize(
            since: Date(timeIntervalSince1970: 0),
            serverURL: server,
            credentials: credentials
        )
        XCTAssertTrue(transport.uploads.isEmpty)
    }

    func testPhotoUploadsWhenMetadataWasNotInThePush() async throws {
        let collection = try makeCollection(name: "Cards")
        let item = Item(collectionId: collection.id, createdAt: Date(timeIntervalSince1970: 10), updatedAt: Date(timeIntervalSince1970: 10))
        item.collection = collection
        context.insert(item)
        let photo = ItemPhoto(
            itemId: item.id,
            sortOrder: 0,
            imageData: Data([0xFF, 0xD8, 0xFF, 0xD9]),
            thumbnailData: Data([1]),
            createdAt: Date(timeIntervalSince1970: 10),
            updatedAt: Date(timeIntervalSince1970: 10)
        )
        photo.item = item
        photo.needsUpload = true
        context.insert(photo)
        try context.save()

        transport.pushResult = SyncPushResult(serverTime: Date(timeIntervalSince1970: 500), accepted: 0, rejected: [photo.id])
        let outcome = try await engine.synchronize(
            pushSince: Date(timeIntervalSince1970: 100),
            serverURL: server,
            credentials: credentials
        )
        XCTAssertFalse(transport.pushed.first?.photos.contains { $0.id == photo.id } ?? true)
        XCTAssertEqual(transport.uploads.map(\.id), [photo.id])
        XCTAssertEqual(outcome.rejected, [photo.id])
        XCTAssertNil(outcome.uploadError)
        XCTAssertFalse(photo.needsUpload)
        XCTAssertEqual(transport.pullCount, 1)
    }

    func testFailedUploadDoesNotBlockThePullOrClearTheFlag() async throws {
        let collection = try makeCollection(name: "Cards")
        let item = Item(collectionId: collection.id)
        item.collection = collection
        context.insert(item)
        let photo = ItemPhoto(
            itemId: item.id,
            sortOrder: 0,
            imageData: Data([0xFF, 0xD8, 0xFF, 0xD9]),
            thumbnailData: Data([1])
        )
        photo.item = item
        context.insert(photo)
        let other = ItemPhoto(
            itemId: item.id,
            sortOrder: 1,
            imageData: Data([0xFF, 0xD8, 0xFF, 0xD9]),
            thumbnailData: Data([1])
        )
        other.item = item
        context.insert(other)
        try context.save()

        transport.failUploadIDs = [photo.id]
        let outcome = try await engine.synchronize(since: nil, serverURL: server, credentials: credentials)
        XCTAssertEqual(transport.pullCount, 1)
        XCTAssertNotNil(outcome.uploadError)
        XCTAssertTrue(photo.needsUpload)
        XCTAssertFalse(other.needsUpload)
        XCTAssertEqual(try fetchCollection(collection.id)?.name, "Cards")
    }

    func testRetryRepeatsATimeoutAndThenSucceeds() async throws {
        let flaky = FlakySyncTransport()
        let retrying = RetryingSyncTransport(base: flaky, attempts: 3, initialDelayNanoseconds: 0)
        let batch = try await retrying.pull(since: nil, serverURL: URL(string: "https://example.com")!, credentials: SyncCredentials(userKey: "b"))
        XCTAssertTrue(batch.collections.isEmpty)
        XCTAssertEqual(flaky.pulls, 2)
    }

    private var server: URL { URL(string: "https://example.com")! }
    private var credentials: SyncCredentials { SyncCredentials(userKey: "key") }

    private func makeCollection(name: String, updatedAt: Date = Date(timeIntervalSince1970: 10)) throws -> Collection {
        let collection = Collection(name: name, createdAt: updatedAt, updatedAt: updatedAt)
        context.insert(collection)
        try context.save()
        return collection
    }

    private func fetchCollection(_ id: UUID) throws -> Collection? {
        var descriptor = FetchDescriptor<Collection>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func fetchItem(_ id: UUID) throws -> Item? {
        var descriptor = FetchDescriptor<Item>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}

final class MockSyncTransport: SyncTransport, @unchecked Sendable {
    var pushed: [SyncBatch] = []
    var pullBatch = SyncBatch()
    var uploads: [SyncAssetUpload] = []
    var pullError: Error?
    var downloadError: Error?
    var pushResult = SyncPushResult(serverTime: Date(timeIntervalSince1970: 500), accepted: 1, rejected: [])
    var failUploadIDs: Set<UUID> = []
    var pullCount = 0

    func checkAlive(serverURL: URL, credentials: SyncCredentials) async throws {}

    func push(_ batch: SyncBatch, serverURL: URL, credentials: SyncCredentials) async throws -> SyncPushResult {
        pushed.append(batch)
        return pushResult
    }

    func pull(since: Date?, serverURL: URL, credentials: SyncCredentials) async throws -> SyncPullResult {
        pullCount += 1
        if let pullError { throw pullError }
        return SyncPullResult(
            serverTime: Date(timeIntervalSince1970: 500),
            collections: pullBatch.collections,
            fields: pullBatch.fields,
            items: pullBatch.items,
            values: pullBatch.values,
            photos: pullBatch.photos
        )
    }

    func uploadAsset(_ asset: SyncAssetUpload, serverURL: URL, credentials: SyncCredentials) async throws {
        if failUploadIDs.contains(asset.id) {
            throw SyncError.offline
        }
        uploads.append(asset)
    }

    func downloadAsset(
        _ id: UUID,
        kind: SyncAssetKind,
        serverURL: URL,
        credentials: SyncCredentials
    ) async throws -> Data {
        if let downloadError { throw downloadError }
        return Data([0xFF, 0xD8, 0xFF])
    }
}

final class FlakySyncTransport: SyncTransport, @unchecked Sendable {
    var pulls = 0

    func checkAlive(serverURL: URL, credentials: SyncCredentials) async throws {}
    func push(_ batch: SyncBatch, serverURL: URL, credentials: SyncCredentials) async throws -> SyncPushResult {
        SyncPushResult(serverTime: Date(timeIntervalSince1970: 1), accepted: 0, rejected: [])
    }
    func pull(since: Date?, serverURL: URL, credentials: SyncCredentials) async throws -> SyncPullResult {
        pulls += 1
        if pulls == 1 { throw SyncError.timedOut }
        return SyncPullResult(
            serverTime: Date(timeIntervalSince1970: 1),
            collections: [],
            fields: [],
            items: [],
            values: [],
            photos: []
        )
    }
    func uploadAsset(_ asset: SyncAssetUpload, serverURL: URL, credentials: SyncCredentials) async throws {}
    func downloadAsset(_ id: UUID, kind: SyncAssetKind, serverURL: URL, credentials: SyncCredentials) async throws -> Data {
        Data()
    }
}
