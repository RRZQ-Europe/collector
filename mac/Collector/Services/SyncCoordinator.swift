import Foundation
import SwiftData

/// Forwards local saves to the sync coordinator without creating a loop while applying a pull.
@MainActor
final class SyncCenter {
    static let shared = SyncCenter()
    weak var coordinator: SyncCoordinator?
    var isApplyingRemote = false

    func attach(_ coordinator: SyncCoordinator) {
        self.coordinator = coordinator
    }

    func localDataChanged() {
        guard !isApplyingRemote else { return }
        coordinator?.scheduleAfterLocalChange()
    }
}

enum SyncPhase: Equatable {
    case idle
    case syncing
    case failed
}

/// Which service moves changes while Sync is on. Only one runs at a time.
enum SyncBackend: String, CaseIterable, Identifiable {
    case rest
    case iCloud

    var id: String { rawValue }

    var label: String {
        switch self {
        case .rest: String(localized: "REST API")
        case .iCloud: String(localized: "iCloud")
        }
    }
}

/// Owns the sync switch, the schedule, and the status shown in Settings.
@MainActor
@Observable
final class SyncCoordinator {
    private(set) var phase: SyncPhase = .idle
    private(set) var statusMessage = String(localized: "Sync is off.")
    private(set) var lastSync: Date?
    private(set) var connectionMessage: String?
    private(set) var connectionSucceeded = false
    private(set) var isTesting = false
    private(set) var iCloudAccount = String(localized: "Checking iCloud…")
    private(set) var iCloudLastSync: Date?
    private(set) var iCloudError: String?

    var isEnabled: Bool {
        didSet { persistEnabled() }
    }

    var serverURL: String {
        didSet { defaults.set(serverURL, forKey: Keys.url) }
    }

    var backend: SyncBackend {
        didSet {
            guard backend != oldValue else { return }
            defaults.set(backend.rawValue, forKey: Keys.backend)
            if isEnabled {
                applyBackend()
            } else {
                cloud.stop()
            }
        }
    }

    private let context: ModelContext
    private let transport: SyncTransport
    private let defaults: UserDefaults
    private let secrets: SecretStore
    private let checksums: AssetChecksumStore
    private var userKey: String
    /// Server time from the last pull that was merged. REST only, so it does not share iCloud's clock.
    private var lastPullServerTime: Date?
    private var pushCursor: Date?
    private var rejectedIDs: Set<UUID>
    private var pending: Task<Void, Never>?
    private var syncTask: Task<Void, Never>?
    private var isSyncing = false
    private var syncAgain = false
    private let cloud: CloudKitSync

    var hasUserKey: Bool { !userKey.isEmpty }

    init(
        context: ModelContext,
        transport: SyncTransport = RetryingSyncTransport(base: SyncHTTPClient()),
        defaults: UserDefaults = .standard,
        secrets: SecretStore = KeychainStore(),
        checksums: AssetChecksumStore = AssetChecksumStore()
    ) {
        self.context = context
        self.transport = transport
        self.defaults = defaults
        self.secrets = secrets
        self.checksums = checksums
        isEnabled = defaults.bool(forKey: Keys.enabled)
        serverURL = defaults.string(forKey: Keys.url) ?? ""
        backend = SyncBackend(rawValue: defaults.string(forKey: Keys.backend) ?? "") ?? .rest
        userKey = secrets.string(for: Keys.userKey) ?? ""
        cloud = CloudKitSync(context: context, defaults: defaults)
        lastSync = defaults.object(forKey: Keys.lastSync) as? Date
        iCloudLastSync = defaults.object(forKey: Keys.iCloudLastSync) as? Date
        lastPullServerTime = defaults.object(forKey: Keys.restLastPullServerTime) as? Date
            ?? defaults.object(forKey: Keys.serverCursor) as? Date
        pushCursor = defaults.object(forKey: Keys.pushCursor) as? Date
        rejectedIDs = Set((defaults.stringArray(forKey: Keys.rejected) ?? []).compactMap(UUID.init))
        statusMessage = isEnabled ? (defaults.string(forKey: Keys.status) ?? String(localized: "Not synced yet.")) : String(localized: "Sync is off.")
        cloud.attach(self)
    }

    func setUserKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        userKey = trimmed
        try? secrets.set(trimmed, for: Keys.userKey)
    }

    func clearUserKey() {
        userKey = ""
        try? secrets.set(nil, for: Keys.userKey)
    }

    func scheduleAfterLocalChange() {
        guard isEnabled else { return }
        if backend == .iCloud {
            cloud.scheduleUpload()
            return
        }
        pending?.cancel()
        pending = Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled, let self else { return }
            await self.sync(manual: false)
        }
    }

    func syncAfterActivation() {
        guard isEnabled else { return }
        if backend == .iCloud {
            cloud.start()
            return
        }
        syncTask?.cancel()
        syncTask = Task { await sync(manual: false) }
    }

    func syncNow() {
        if backend == .iCloud {
            cloud.syncNow()
            return
        }
        syncTask?.cancel()
        syncTask = Task { await sync(manual: true) }
    }

    func refreshICloudAccount() {
        cloud.refreshAccount()
    }

    func testConnection() async {
        connectionMessage = nil
        connectionSucceeded = false
        guard let server = SyncAPI.url(server: serverURL, path: "") else {
            connectionMessage = SyncError.invalidURL.message
            return
        }
        isTesting = true
        defer { isTesting = false }
        do {
            try await transport.checkAlive(serverURL: server, credentials: credentials)
            connectionSucceeded = true
            connectionMessage = String(localized: "Connection succeeded.")
            CollectorHaptics.success()
        } catch let error as SyncError {
            connectionMessage = String(localized: "Connection failed. \(error.message)")
            CollectorHaptics.error()
        } catch {
            connectionMessage = String(localized: "Connection failed. Could not reach the server.")
            CollectorHaptics.error()
        }
    }

    private var credentials: SyncCredentials {
        SyncCredentials(userKey: userKey)
    }

    private func sync(manual: Bool) async {
        guard backend == .rest else { return }
        guard isEnabled || manual else { return }
        guard isEnabled else {
            statusMessage = String(localized: "Turn on sync first.")
            phase = .failed
            persistStatus()
            if manual { CollectorHaptics.error() }
            return
        }
        guard let server = SyncAPI.url(server: serverURL, path: "") else {
            statusMessage = SyncError.invalidURL.message
            phase = .failed
            persistStatus()
            return
        }
        guard credentials.isComplete else {
            statusMessage = SyncError.missingCredentials.message
            phase = .failed
            persistStatus()
            return
        }
        if isSyncing {
            syncAgain = true
            return
        }
        isSyncing = true
        phase = .syncing
        statusMessage = String(localized: "Syncing…")
        let engine = SyncEngine(context: context, transport: transport, checksums: checksums)
        do {
            let outcome = try await engine.synchronize(
                pullSince: SyncAPI.pullSince(lastPullServerTime),
                pushSince: pushCursor,
                forceIDs: rejectedIDs,
                serverURL: server,
                credentials: credentials
            )
            lastSync = Date()
            lastPullServerTime = outcome.serverTime
            pushCursor = outcome.started
            rejectedIDs = Set(outcome.rejected)
            defaults.set(lastSync, forKey: Keys.lastSync)
            defaults.set(outcome.serverTime, forKey: Keys.restLastPullServerTime)
            defaults.set(outcome.started, forKey: Keys.pushCursor)
            defaults.set(outcome.rejected.map(\.uuidString), forKey: Keys.rejected)
            if !outcome.rejected.isEmpty {
                print("Sync push rejected \(outcome.rejected.count) unchanged record(s).")
            }
            if let uploadError = outcome.uploadError {
                statusMessage = uploadError
                phase = .failed
                if manual { CollectorHaptics.error() }
            } else {
                statusMessage = String(localized: "Synced.")
                phase = .idle
                if manual { CollectorHaptics.success() }
            }
        } catch let error as SyncError {
            statusMessage = error.message
            phase = .failed
            if manual { CollectorHaptics.error() }
        } catch {
            statusMessage = String(localized: "Sync did not finish. Your collections stay on this device.")
            phase = .failed
            if manual { CollectorHaptics.error() }
        }
        persistStatus()
        isSyncing = false
        if syncAgain && isEnabled {
            syncAgain = false
            await sync(manual: false)
        }
    }

    private func persistEnabled() {
        defaults.set(isEnabled, forKey: Keys.enabled)
        if isEnabled {
            statusMessage = String(localized: "Sync is on.")
            persistStatus()
            applyBackend()
        } else {
            pending?.cancel()
            syncTask?.cancel()
            cloud.stop()
            statusMessage = String(localized: "Sync is off.")
            phase = .idle
            persistStatus()
        }
    }

    /// Stops the backend that is no longer selected, then starts the selected one.
    private func applyBackend() {
        guard isEnabled else {
            cloud.stop()
            return
        }
        pending?.cancel()
        syncTask?.cancel()
        if backend == .rest {
            cloud.stop()
            syncAfterActivation()
        } else {
            cloud.start()
        }
    }

    func cloudKitDidStart() {
        guard backend == .iCloud, isEnabled else { return }
        phase = .syncing
        iCloudError = nil
    }

    func cloudKitDidFinish() {
        guard backend == .iCloud, isEnabled else { return }
        iCloudLastSync = Date()
        defaults.set(iCloudLastSync, forKey: Keys.iCloudLastSync)
        iCloudError = nil
        phase = .idle
    }

    func cloudKitDidFail(_ message: String) {
        guard backend == .iCloud else { return }
        iCloudError = message
        phase = .failed
    }

    func cloudKitAccountDidChange(_ label: String, error: String?) {
        iCloudAccount = label
        if backend == .iCloud {
            iCloudError = error
        }
    }

    private func persistStatus() {
        defaults.set(statusMessage, forKey: Keys.status)
    }

    private enum Keys {
        static let enabled = "sync.enabled"
        static let url = "sync.serverURL"
        static let status = "sync.status"
        static let lastSync = "sync.lastSync"
        static let iCloudLastSync = "sync.iCloudLastSync"
        static let backend = "sync.backend"
        static let restLastPullServerTime = "sync.rest.lastPullServerTime"
        /// Previous pull cursor. Read once so an update keeps the overlap instead of starting at zero.
        static let serverCursor = "sync.serverCursor"
        static let pushCursor = "sync.pushCursor"
        static let rejected = "sync.rejected"
        static let userKey = "sync.userKey"
    }
}
