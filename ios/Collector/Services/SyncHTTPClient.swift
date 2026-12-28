import Foundation

/// HTTP paths and JSON for the sync server.
/// The rest of the app talks to `SyncTransport` and does not know these paths.
enum SyncAPI {
    static let alive = "/api/alive"
    static let push = "/api/sync/push"
    static let pull = "/api/sync/pull"

    /// Same spelling the push body uses. The server stores that string and looks the photo up by it.
    static func photos(_ id: UUID) -> String { "/api/photos/\(id.uuidString)" }

    static func sinceValue(_ date: Date?) -> String {
        guard let date else { return "0" }
        return iso8601.string(from: date)
    }

    /// Pulls a window that ends at the last pull's server time and starts five minutes earlier.
    /// Nil means the first sync, which asks for `since=0`.
    static func pullSince(_ lastPullServerTime: Date?) -> Date? {
        lastPullServerTime?.addingTimeInterval(-5 * 60)
    }

    /// Writes UTC timestamps with milliseconds. Reads those, and plain ISO8601 without a fraction.
    static let iso8601: ISO8601DateFormatter = fractionalISO8601

    private static let fractionalISO8601: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()

    private static let plainISO8601: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()

    static func date(from text: String) -> Date? {
        fractionalISO8601.date(from: text) ?? plainISO8601.date(from: text)
    }

    static func url(server: String, path: String, query: [URLQueryItem] = []) -> URL? {
        var text = server.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if !text.contains("://") {
            text = "https://\(text)"
        }
        while text.hasSuffix("/") {
            text.removeLast()
        }
        guard var components = URLComponents(string: text + path),
              let scheme = components.scheme,
              scheme == "http" || scheme == "https",
              components.host != nil else {
            return nil
        }
        if !query.isEmpty {
            components.queryItems = query
        }
        return components.url
    }
}

/// URLSession client. Photo bytes are a separate JPEG request, not part of the push body.
struct SyncHTTPClient: SyncTransport {
    var session: URLSession = SyncHTTPClient.makeSession()

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 60
        configuration.timeoutIntervalForResource = 180
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }

    func checkAlive(serverURL: URL, credentials: SyncCredentials) async throws {
        let url = try endpoint(serverURL, SyncAPI.alive)
        let (data, http) = try await send(url: url, method: "GET", body: nil, credentials: credentials, json: false)
        let alive = try decode(AliveBody.self, from: data, status: http.statusCode, decoder: Self.makeDecoder())
        guard alive.status == "ok" else {
            throw SyncError.server(String(localized: "The server is not ready."))
        }
    }

    func push(_ batch: SyncBatch, serverURL: URL, credentials: SyncCredentials) async throws -> SyncPushResult {
        let url = try endpoint(serverURL, SyncAPI.push)
        let body = try Self.makeEncoder().encode(batch)
        let (data, http) = try await send(url: url, method: "POST", body: body, credentials: credentials, json: true)
        return try decode(SyncPushResult.self, from: data, status: http.statusCode, decoder: Self.makeDecoder())
    }

    func pull(since: Date?, serverURL: URL, credentials: SyncCredentials) async throws -> SyncPullResult {
        let query = [URLQueryItem(name: "since", value: SyncAPI.sinceValue(since))]
        guard let url = SyncAPI.url(server: serverURL.absoluteString, path: SyncAPI.pull, query: query) else {
            throw SyncError.invalidURL
        }
        let (data, http) = try await send(url: url, method: "GET", body: nil, credentials: credentials, json: false)
        return try decode(SyncPullResult.self, from: data, status: http.statusCode, decoder: Self.makeDecoder())
    }

    func uploadAsset(_ asset: SyncAssetUpload, serverURL: URL, credentials: SyncCredentials) async throws {
        let url = try endpoint(serverURL, SyncAPI.photos(asset.id))
        var request = authorized(URLRequest(url: url), credentials: credentials)
        let jpeg = PhotoStorage.jpegForUpload(asset.jpeg)
        guard PhotoStorage.isJPEG(jpeg) else {
            throw SyncError.server(String(localized: "The photo is not a JPEG, so the server will not store it."))
        }
        guard jpeg.count <= Self.maxPhotoBytes else {
            throw SyncError.server(String(localized: "The photo is larger than 5 MB."))
        }
        request.httpMethod = "PUT"
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        request.httpBody = jpeg
        // Success is 204 with an empty body. Any other status leaves the photo for the next sync.
        let (_, http) = try await perform(request)
        guard http.statusCode == 204 else {
            throw SyncError.server(String(localized: "The server returned status \(http.statusCode) instead of 204 for the photo."))
        }
    }

    func downloadAsset(
        _ id: UUID,
        kind: SyncAssetKind,
        serverURL: URL,
        credentials: SyncCredentials
    ) async throws -> Data {
        let url = try endpoint(serverURL, SyncAPI.photos(id))
        var request = authorized(URLRequest(url: url), credentials: credentials)
        request.httpMethod = "GET"
        request.setValue("image/jpeg", forHTTPHeaderField: "Accept")
        let (data, http) = try await perform(request)
        guard !data.isEmpty else {
            throw SyncError.badResponse(status: http.statusCode, underlying: String(localized: "The photo response was empty."))
        }
        return data
    }

    private func endpoint(_ server: URL, _ path: String) throws -> URL {
        guard let url = SyncAPI.url(server: server.absoluteString, path: path) else {
            throw SyncError.invalidURL
        }
        return url
    }

    private func send(
        url: URL,
        method: String,
        body: Data?,
        credentials: SyncCredentials,
        json: Bool = false
    ) async throws -> (Data, HTTPURLResponse) {
        var request = authorized(URLRequest(url: url), credentials: credentials)
        request.httpMethod = method
        if let body {
            request.httpBody = body
            if json {
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            }
        }
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return try await perform(request)
    }

    private func authorized(_ request: URLRequest, credentials: SyncCredentials) -> URLRequest {
        var request = request
        if request.url?.path.hasSuffix(SyncAPI.alive) == true {
            return request
        }
        let key = credentials.userKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !key.isEmpty {
            request.setValue(key, forHTTPHeaderField: "X-User-Key")
        }
        return request
    }

    private func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                throw SyncError.offline
            case .timedOut:
                throw SyncError.timedOut
            case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
                throw SyncError.server(String(localized: "Could not reach the server."))
            default:
                throw SyncError.server(String(localized: "Could not reach the server."))
            }
        }
        guard let http = response as? HTTPURLResponse else {
            throw SyncError.badResponse(status: nil, underlying: String(localized: "The response was not HTTP."))
        }
        guard (200...299).contains(http.statusCode) else {
            throw failure(status: http.statusCode, data: data)
        }
        return (data, http)
    }

    /// Server errors are `{"error":"<code>"}`. A 2xx body is handled by the caller.
    private func failure(status: Int, data: Data) -> SyncError {
        let code = Self.serverErrorCode(in: data)
        if status == 401 {
            return .unauthorized(code ?? "unauthorized")
        }
        if let code {
            let message = String(localized: "The server returned status \(status) (\(code)).")
            return .server(message)
        }
        if (500...599).contains(status) {
            return .server(String(localized: "The server had a problem (HTTP \(status)). Collector will try again."))
        }
        if status == 413 {
            return .server(String(localized: "The server returned status 413. The photo is larger than 5 MB."))
        }
        return .server(String(localized: "The server returned status \(status)."))
    }

    private static func serverErrorCode(in data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let code = object["error"] as? String
        return code?.isEmpty == false ? code : nil
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data, status: Int, decoder: JSONDecoder) throws -> T {
        if Self.looksLikeHTML(data) {
            throw SyncError.server(String(localized: "The server returned HTML instead of JSON (HTTP \(status))."))
        }
        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw SyncError.badResponse(status: status, underlying: String(describing: error))
        }
    }

    private static func looksLikeHTML(_ data: Data) -> Bool {
        guard let text = String(data: data, encoding: .utf8) else { return false }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return trimmed.hasPrefix("<!doctype html") || trimmed.hasPrefix("<html") || trimmed.contains("<html")
    }

    private static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(SyncAPI.iso8601.string(from: date))
        }
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            guard let date = SyncAPI.date(from: text) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: text)
            }
            return date
        }
        return decoder
    }

    private struct AliveBody: Decodable {
        var status: String
        var version: Int
    }

    /// Matches the server's photo limit.
    private static let maxPhotoBytes = 5 * 1024 * 1024
}
