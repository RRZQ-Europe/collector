import Foundation

/// Whether an item is already in the collection or still wanted.
enum ItemStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case owned
    case wanted

    var id: String { rawValue }

    /// English value stored on the item and sent to the server.
    var label: String {
        switch self {
        case .owned: "Owned"
        case .wanted: "Wanted"
        }
    }

    var displayLabel: String { L10n.text(label) }
}
