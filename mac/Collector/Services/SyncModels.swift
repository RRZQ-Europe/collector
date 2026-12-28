import Foundation

struct SyncCredentials: Equatable, Sendable {
    var userKey: String

    /// The server uses the key alone to choose the data space.
    var isComplete: Bool {
        !userKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

enum SyncAssetKind: String, Codable, Sendable {
    case itemPhoto
}

/// Metadata exchanged in the push and pull. Photo bytes travel in their own request.
struct SyncBatch: Equatable, Sendable, Codable {
    var collections: [SyncCollection] = []
    var fields: [SyncField] = []
    var items: [SyncItem] = []
    var values: [SyncValue] = []
    var photos: [SyncPhoto] = []

    var isEmpty: Bool {
        collections.isEmpty && fields.isEmpty && items.isEmpty && values.isEmpty && photos.isEmpty
    }
}

struct SyncCollection: Equatable, Sendable {
    var id: UUID
    var name: String
    var totalInSet: Double? = nil
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?
}

struct SyncPushResult: Equatable, Sendable, Codable {
    var serverTime: Date
    var accepted: Int
    var rejected: [UUID]
}

struct SyncPullResult: Equatable, Sendable, Codable {
    var serverTime: Date
    var collections: [SyncCollection]
    var fields: [SyncField]
    var items: [SyncItem]
    var values: [SyncValue]
    var photos: [SyncPhoto]

    var batch: SyncBatch {
        SyncBatch(
            collections: collections,
            fields: fields,
            items: items,
            values: values,
            photos: photos
        )
    }
}

struct SyncField: Equatable, Sendable {
    var id: UUID
    var collectionId: UUID
    var key: String
    var label: String
    var typeRaw: String
    var isBuiltIn: Bool
    var isEnabled: Bool
    var sortOrder: Int
    var dropdownOptions: [String]
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?
}

struct SyncItem: Equatable, Sendable {
    var id: UUID
    var collectionId: UUID
    var statusRaw: String
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?
}

struct SyncValue: Equatable, Sendable {
    var id: UUID
    var itemId: UUID
    var fieldId: UUID
    var stringValue: String?
    var numberValue: Double?
    var dateValue: Date?
    var boolValue: Bool?
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?
}

struct SyncPhoto: Equatable, Sendable, Codable {
    var id: UUID
    var itemId: UUID
    var sortOrder: Int
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?

    init(
        id: UUID,
        itemId: UUID,
        sortOrder: Int,
        createdAt: Date,
        updatedAt: Date,
        deletedAt: Date?
    ) {
        self.id = id
        self.itemId = itemId
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, itemId, sortOrder, createdAt, updatedAt, deletedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        itemId = try container.decode(UUID.self, forKey: .itemId)
        sortOrder = try container.decode(Int.self, forKey: .sortOrder)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? updatedAt
        deletedAt = try container.decodeIfPresent(Date.self, forKey: .deletedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(itemId, forKey: .itemId)
        try container.encode(sortOrder, forKey: .sortOrder)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encode(deletedAt, forKey: .deletedAt)
    }
}

extension KeyedEncodingContainer {
    /// Writes JSON null when the value is missing. The server rejects an omitted key.
    mutating func encodeNullable<T: Encodable>(_ value: T?, forKey key: Key) throws {
        if let value {
            try encode(value, forKey: key)
        } else {
            try encodeNil(forKey: key)
        }
    }
}

extension SyncCollection: Codable {
    private enum CodingKeys: String, CodingKey {
        case id, name, totalInSet, createdAt, updatedAt, deletedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        totalInSet = try container.decodeIfPresent(Double.self, forKey: .totalInSet)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        deletedAt = try container.decodeIfPresent(Date.self, forKey: .deletedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encodeNullable(totalInSet, forKey: .totalInSet)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encodeNullable(deletedAt, forKey: .deletedAt)
    }
}

extension SyncField: Codable {
    private enum CodingKeys: String, CodingKey {
        case id, collectionId, key, label, typeRaw, isBuiltIn, isEnabled, sortOrder, dropdownOptions
        case createdAt, updatedAt, deletedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        collectionId = try container.decode(UUID.self, forKey: .collectionId)
        key = try container.decode(String.self, forKey: .key)
        label = try container.decode(String.self, forKey: .label)
        typeRaw = try container.decode(String.self, forKey: .typeRaw)
        isBuiltIn = try container.decode(Bool.self, forKey: .isBuiltIn)
        isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        sortOrder = try container.decode(Int.self, forKey: .sortOrder)
        dropdownOptions = try container.decodeIfPresent([String].self, forKey: .dropdownOptions) ?? []
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        deletedAt = try container.decodeIfPresent(Date.self, forKey: .deletedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(collectionId, forKey: .collectionId)
        try container.encode(key, forKey: .key)
        try container.encode(label, forKey: .label)
        try container.encode(typeRaw, forKey: .typeRaw)
        try container.encode(isBuiltIn, forKey: .isBuiltIn)
        try container.encode(isEnabled, forKey: .isEnabled)
        try container.encode(sortOrder, forKey: .sortOrder)
        try container.encode(dropdownOptions, forKey: .dropdownOptions)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encodeNullable(deletedAt, forKey: .deletedAt)
    }
}

extension SyncItem: Codable {
    private enum CodingKeys: String, CodingKey {
        case id, collectionId, statusRaw, createdAt, updatedAt, deletedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        collectionId = try container.decode(UUID.self, forKey: .collectionId)
        statusRaw = try container.decode(String.self, forKey: .statusRaw)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        deletedAt = try container.decodeIfPresent(Date.self, forKey: .deletedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(collectionId, forKey: .collectionId)
        try container.encode(statusRaw, forKey: .statusRaw)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encodeNullable(deletedAt, forKey: .deletedAt)
    }
}

extension SyncValue: Codable {
    private enum CodingKeys: String, CodingKey {
        case id, itemId, fieldId, stringValue, numberValue, dateValue, boolValue
        case createdAt, updatedAt, deletedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        itemId = try container.decode(UUID.self, forKey: .itemId)
        fieldId = try container.decode(UUID.self, forKey: .fieldId)
        stringValue = try container.decodeIfPresent(String.self, forKey: .stringValue)
        numberValue = try container.decodeIfPresent(Double.self, forKey: .numberValue)
        dateValue = try container.decodeIfPresent(Date.self, forKey: .dateValue)
        boolValue = try container.decodeIfPresent(Bool.self, forKey: .boolValue)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        deletedAt = try container.decodeIfPresent(Date.self, forKey: .deletedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(itemId, forKey: .itemId)
        try container.encode(fieldId, forKey: .fieldId)
        try container.encodeNullable(stringValue, forKey: .stringValue)
        try container.encodeNullable(numberValue, forKey: .numberValue)
        try container.encodeNullable(dateValue, forKey: .dateValue)
        try container.encodeNullable(boolValue, forKey: .boolValue)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encodeNullable(deletedAt, forKey: .deletedAt)
    }
}

struct SyncAssetUpload: Equatable, Sendable {
    var id: UUID
    var kind: SyncAssetKind
    var jpeg: Data
    var checksum: String
}

struct SyncAssetDownload: Equatable, Sendable {
    var id: UUID
    var kind: SyncAssetKind
}

enum SyncError: Error, Equatable {
    case invalidURL
    case missingCredentials
    case offline
    case timedOut
    case unauthorized(String)
    case server(String)
    case badResponse(status: Int?, underlying: String)

    var message: String {
        switch self {
        case .invalidURL:
            String(localized: "Enter a server URL, such as https://example.com.")
        case .missingCredentials:
            String(localized: "Enter a user key before syncing.")
        case .offline:
            String(localized: "Offline. Your collections stay on this device.")
        case .timedOut:
            String(localized: "The server took too long to respond. Your collections stay on this device.")
        case .unauthorized(let code):
            String(localized: "Wrong key. The server said \(code).")
        case .server(let message):
            message
        case .badResponse(let status, let underlying):
            if let status {
                String(localized: "Could not read response (HTTP \(status)). \(underlying)")
            } else {
                String(localized: "Could not read response. \(underlying)")
            }
        }
    }

    static func isRetryable(_ error: Error) -> Bool {
        if let sync = error as? SyncError {
            switch sync {
            case .timedOut, .server:
                return true
            case .invalidURL, .missingCredentials, .offline, .unauthorized, .badResponse:
                return false
            }
        }
        return false
    }
}
