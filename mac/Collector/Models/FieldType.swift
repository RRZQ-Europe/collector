import Foundation

/// Kinds of data a collection field can store.
enum FieldType: String, Codable, CaseIterable, Identifiable, Sendable {
    case text
    case longText
    case number
    case date
    case bool
    case dropdown
    case price
    case photo
    case tags

    var id: String { rawValue }

    var label: String {
        switch self {
        case .text: String(localized: "Text")
        case .longText: String(localized: "Long text")
        case .number: String(localized: "Number")
        case .date: String(localized: "Date")
        case .bool: String(localized: "Yes/No")
        case .dropdown: String(localized: "Dropdown")
        case .price: String(localized: "Price")
        case .photo: String(localized: "Photo")
        case .tags: String(localized: "Tags")
        }
    }

    /// Types a person can choose when adding their own field.
    static let customTypes: [FieldType] = [.text, .longText, .number, .date, .bool, .dropdown, .price]
}
