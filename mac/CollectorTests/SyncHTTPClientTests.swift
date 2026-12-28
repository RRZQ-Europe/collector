import SwiftData
import XCTest
@testable import Collector

/// Stands in for the server. Each test sets `handler` before calling the client.
final class SyncURLStub: URLProtocol, @unchecked Sendable {
    struct Response {
        var status: Int
        var body: Data = Data()
        var headers: [String: String] = ["Content-Type": "application/json"]
    }

    static let lock = NSLock()
    static var handler: ((URLRequest) -> Response)?
    static var requests: [URLRequest] = []
    static var bodies: [Data] = []

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let body = Self.payload(of: request)
        Self.lock.lock()
        Self.requests.append(request)
        Self.bodies.append(body)
        let response = Self.handler?(request)
        Self.lock.unlock()
        guard let response, let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        let http = HTTPURLResponse(
            url: url,
            statusCode: response.status,
            httpVersion: "HTTP/1.1",
            headerFields: response.headers
        )!
        client?.urlProtocol(self, didReceive: http, cacheStoragePolicy: .notAllowed)
        if !response.body.isEmpty {
            client?.urlProtocol(self, didLoad: response.body)
        }
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    static func reset() {
        lock.lock()
        handler = nil
        requests = []
        bodies = []
        lock.unlock()
    }

    static func payload(of request: URLRequest) -> Data {
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return Data() }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 4096)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let count = stream.read(buffer, maxLength: 4096)
            if count <= 0 { break }
            data.append(buffer, count: count)
        }
        return data
    }

    static func recorded() -> [URLRequest] {
        lock.lock()
        defer { lock.unlock() }
        return requests
    }
}

@MainActor
final class SyncHTTPClientTests: XCTestCase {
    private var client: SyncHTTPClient!
    private let server = URL(string: "http://localhost/collectorAPI")!
    private let credentials = SyncCredentials(userKey: "  secret-key  ")

    override func setUp() async throws {
        SyncURLStub.reset()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [SyncURLStub.self]
        client = SyncHTTPClient(session: URLSession(configuration: configuration))
    }

    override func tearDown() async throws {
        SyncURLStub.reset()
        client = nil
    }

    func testRejectedPushDoesNotStopPhotoUploadOrPull() async throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let collection = Collection(name: "Hallo")
        let item = Item(collectionId: collection.id)
        item.collection = collection
        let photo = ItemPhoto(
            itemId: item.id,
            sortOrder: 0,
            imageData: Data([0xFF, 0xD8, 0xFF, 0xD9]),
            thumbnailData: Data([0xFF, 0xD8, 0xFF])
        )
        photo.item = item
        context.insert(collection)
        context.insert(item)
        context.insert(photo)
        try context.save()

        let rejected = """
        {"serverTime":"2026-12-13T10:54:46.361Z","accepted":0,"rejected":["E784756E-48DF-4E6D-A9D3-F174AD5C6734","8734B7F3-A3B4-44CB-8EBA-EF201B6D1845","\(photo.id.uuidString)"]}
        """
        let pull = """
        {"serverTime":"2026-12-13T10:54:46.361Z","collections":[],"fields":[],"items":[],"values":[],"photos":[]}
        """
        SyncURLStub.handler = { request in
            let path = request.url?.path ?? ""
            if path.hasSuffix(SyncAPI.push) {
                return SyncURLStub.Response(status: 200, body: Data(rejected.utf8))
            }
            if request.httpMethod == "PUT" {
                return SyncURLStub.Response(status: 204, body: Data(), headers: [:])
            }
            if path.hasSuffix(SyncAPI.pull) {
                return SyncURLStub.Response(status: 200, body: Data(pull.utf8))
            }
            return SyncURLStub.Response(status: 500, body: Data(#"{"error":"unexpected"}"#.utf8))
        }

        let defaults = UserDefaults(suiteName: "SyncHTTP.\(UUID().uuidString)")!
        let engine = SyncEngine(
            context: context,
            transport: client,
            checksums: AssetChecksumStore(defaults: defaults)
        )
        let outcome = try await engine.synchronize(serverURL: server, credentials: credentials)
        XCTAssertEqual(outcome.rejected.map(\.uuidString), [
            "E784756E-48DF-4E6D-A9D3-F174AD5C6734",
            "8734B7F3-A3B4-44CB-8EBA-EF201B6D1845",
            photo.id.uuidString,
        ])

        let calls = SyncURLStub.recorded()
        XCTAssertEqual(calls.map(\.httpMethod), ["POST", "PUT", "GET"])
        let upload = try XCTUnwrap(calls.first { $0.httpMethod == "PUT" })
        XCTAssertEqual(upload.url?.path, "/collectorAPI/api/photos/\(photo.id.uuidString)")
        XCTAssertEqual(upload.value(forHTTPHeaderField: "Content-Type"), "image/jpeg")
        XCTAssertEqual(upload.value(forHTTPHeaderField: "X-User-Key"), "secret-key")
        let uploadIndex = try XCTUnwrap(calls.firstIndex { $0.httpMethod == "PUT" })
        XCTAssertEqual(Array(SyncURLStub.bodies[uploadIndex].prefix(3)), [0xFF, 0xD8, 0xFF])
    }

    func testPhotoPut204WithEmptyBodySucceeds() async throws {
        SyncURLStub.handler = { _ in SyncURLStub.Response(status: 204, body: Data(), headers: [:]) }
        let asset = SyncAssetUpload(id: UUID(), kind: .itemPhoto, jpeg: Data([0xFF, 0xD8, 0xFF, 0xD9]), checksum: "a")
        try await client.uploadAsset(asset, serverURL: server, credentials: credentials)
    }

    func testPhotoPut404IncludesTheServerError() async throws {
        let body = Data(#"{"error":"photo_meta_not_found"}"#.utf8)
        SyncURLStub.handler = { _ in SyncURLStub.Response(status: 404, body: body) }
        let asset = SyncAssetUpload(id: UUID(), kind: .itemPhoto, jpeg: Data([0xFF, 0xD8, 0xFF, 0xD9]), checksum: "a")
        do {
            try await client.uploadAsset(asset, serverURL: server, credentials: credentials)
            XCTFail("Expected the missing photo meta to fail")
        } catch let error as SyncError {
            XCTAssertTrue(error.message.contains("photo_meta_not_found"), error.message)
            XCTAssertTrue(error.message.contains("404"), error.message)
        }
    }

    func testPullDecodesNullsBoolsFractionalDatesAndUnknownKeys() async throws {
        let collectionID = UUID()
        let fieldID = UUID()
        let itemID = UUID()
        let valueID = UUID()
        let photoID = UUID()
        let json = """
        {"serverTime":"2026-12-13T10:54:46.361Z","ignored":"extra",
        "collections":[{"id":"\(collectionID.uuidString)","name":"Hallo","totalInSet":null,"createdAt":"2026-12-11T11:18:21.000Z","updatedAt":"2026-12-11T11:18:21.000Z","deletedAt":null,"note":"skip"}],
        "fields":[{"id":"\(fieldID.uuidString)","collectionId":"\(collectionID.uuidString)","key":"status","label":"Status","typeRaw":"dropdown","isBuiltIn":true,"isEnabled":false,"sortOrder":2,"dropdownOptions":["Owned","Wanted"],"createdAt":"2026-12-11T11:18:21.000Z","updatedAt":"2026-12-11T11:18:21.000Z","deletedAt":null}],
        "items":[{"id":"\(itemID.uuidString)","collectionId":"\(collectionID.uuidString)","statusRaw":"wanted","createdAt":"2020-01-02T03:04:05Z","updatedAt":"2026-12-11T11:18:21.000Z","deletedAt":null}],
        "values":[{"id":"\(valueID.uuidString)","itemId":"\(itemID.uuidString)","fieldId":"\(fieldID.uuidString)","stringValue":null,"numberValue":null,"dateValue":"2026-12-11T11:18:21.000Z","boolValue":true,"createdAt":"2026-12-11T11:18:21.000Z","updatedAt":"2026-12-11T11:18:21.000Z","deletedAt":null}],
        "photos":[{"id":"\(photoID.uuidString)","itemId":"\(itemID.uuidString)","sortOrder":1,"createdAt":"2026-12-11T11:18:21.000Z","updatedAt":"2026-12-11T11:18:21.000Z","deletedAt":null}]}
        """
        SyncURLStub.handler = { _ in SyncURLStub.Response(status: 200, body: Data(json.utf8)) }
        let pull = try await client.pull(since: nil, serverURL: server, credentials: credentials)
        XCTAssertEqual(pull.collections.first?.totalInSet, nil)
        XCTAssertEqual(pull.fields.first?.isBuiltIn, true)
        XCTAssertEqual(pull.fields.first?.isEnabled, false)
        XCTAssertEqual(pull.fields.first?.dropdownOptions, ["Owned", "Wanted"])
        XCTAssertEqual(pull.values.first?.stringValue, nil)
        XCTAssertEqual(pull.values.first?.numberValue, nil)
        XCTAssertEqual(pull.values.first?.boolValue, true)
        XCTAssertNotNil(pull.values.first?.dateValue)
        XCTAssertEqual(pull.items.first?.statusRaw, "wanted")
        XCTAssertNil(pull.photos.first?.deletedAt)
        let since = SyncURLStub.recorded().first?.url?.query ?? ""
        XCTAssertTrue(since.contains("since=0"))
    }

    func testUnauthorizedSaysWrongKey() async throws {
        SyncURLStub.handler = { _ in
            SyncURLStub.Response(status: 401, body: Data(#"{"error":"unauthorized"}"#.utf8))
        }
        do {
            _ = try await client.push(SyncBatch(), serverURL: server, credentials: credentials)
            XCTFail("Expected a rejected key")
        } catch let error as SyncError {
            XCTAssertTrue(error.message.localizedCaseInsensitiveContains("wrong key"), error.message)
            XCTAssertTrue(error.message.contains("unauthorized"), error.message)
        }
    }

    func testHTMLBodyIsNotReportedAsAGenericDecodeFailure() async throws {
        let html = "<html><body>Checking your browser</body></html>"
        SyncURLStub.handler = { _ in
            SyncURLStub.Response(status: 200, body: Data(html.utf8), headers: ["Content-Type": "text/html"])
        }
        do {
            _ = try await client.pull(since: nil, serverURL: server, credentials: credentials)
            XCTFail("Expected HTML to be rejected")
        } catch let error as SyncError {
            XCTAssertTrue(error.message.contains("HTML"), error.message)
            XCTAssertTrue(error.message.contains("JSON"), error.message)
        }
    }

    func testAliveDoesNotSendTheUserKey() async throws {
        SyncURLStub.handler = { _ in
            SyncURLStub.Response(status: 200, body: Data(#"{"status":"ok","version":1}"#.utf8))
        }
        try await client.checkAlive(serverURL: server, credentials: credentials)
        let request = try XCTUnwrap(SyncURLStub.recorded().first)
        XCTAssertEqual(request.url?.path, "/collectorAPI/api/alive")
        XCTAssertNil(request.value(forHTTPHeaderField: "X-User-Key"))
    }
}
