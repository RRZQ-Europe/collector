import Foundation

/// The network boundary. Tests supply a stand-in; the app uses the HTTP client.
protocol SyncTransport: Sendable {
    func checkAlive(serverURL: URL, credentials: SyncCredentials) async throws
    func push(_ batch: SyncBatch, serverURL: URL, credentials: SyncCredentials) async throws -> SyncPushResult
    func pull(since: Date?, serverURL: URL, credentials: SyncCredentials) async throws -> SyncPullResult
    func uploadAsset(_ asset: SyncAssetUpload, serverURL: URL, credentials: SyncCredentials) async throws
    func downloadAsset(
        _ id: UUID,
        kind: SyncAssetKind,
        serverURL: URL,
        credentials: SyncCredentials
    ) async throws -> Data
}

/// Repeats a transport call when the failure is temporary.
struct RetryingSyncTransport: SyncTransport {
    var base: SyncTransport
    var attempts: Int = 3
    /// First wait before a retry. Each later wait is twice as long.
    var initialDelayNanoseconds: UInt64 = 1_000_000_000

    func checkAlive(serverURL: URL, credentials: SyncCredentials) async throws {
        try await retry { try await base.checkAlive(serverURL: serverURL, credentials: credentials) }
    }

    func push(_ batch: SyncBatch, serverURL: URL, credentials: SyncCredentials) async throws -> SyncPushResult {
        try await retry { try await base.push(batch, serverURL: serverURL, credentials: credentials) }
    }

    func pull(since: Date?, serverURL: URL, credentials: SyncCredentials) async throws -> SyncPullResult {
        try await retry { try await base.pull(since: since, serverURL: serverURL, credentials: credentials) }
    }

    func uploadAsset(_ asset: SyncAssetUpload, serverURL: URL, credentials: SyncCredentials) async throws {
        try await retry { try await base.uploadAsset(asset, serverURL: serverURL, credentials: credentials) }
    }

    func downloadAsset(
        _ id: UUID,
        kind: SyncAssetKind,
        serverURL: URL,
        credentials: SyncCredentials
    ) async throws -> Data {
        try await retry {
            try await base.downloadAsset(id, kind: kind, serverURL: serverURL, credentials: credentials)
        }
    }

    private func retry<T>(_ operation: () async throws -> T) async throws -> T {
        var delay = initialDelayNanoseconds
        var last: Error = SyncError.badResponse(status: nil, underlying: String(localized: "No response."))
        let tries = max(1, attempts)
        for attempt in 0..<tries {
            do {
                return try await operation()
            } catch {
                last = error
                let canRetry = SyncError.isRetryable(error) && attempt < tries - 1
                if !canRetry { throw error }
                try await Task.sleep(nanoseconds: delay)
                delay *= 2
            }
        }
        throw last
    }
}
