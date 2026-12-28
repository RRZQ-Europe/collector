import Foundation
import SwiftData

enum ItemSort: String, CaseIterable, Identifiable {
    case name
    case year
    case number
    case recent

    var id: String { rawValue }

    var label: String {
        switch self {
        case .name: String(localized: "Name")
        case .year: String(localized: "Year")
        case .number: String(localized: "Number")
        case .recent: String(localized: "Recently added")
        }
    }
}

enum ItemStatusFilter: String, CaseIterable, Identifiable {
    case all
    case owned
    case wanted

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: String(localized: "All")
        case .owned: String(localized: "Owned")
        case .wanted: String(localized: "Wanted")
        }
    }

    var status: ItemStatus? {
        switch self {
        case .all: nil
        case .owned: .owned
        case .wanted: .wanted
        }
    }
}

/// Turns enabled fields into the text shown on an item card.
enum ItemCardBuilder {
    struct Field: Equatable {
        var key: String
        var label: String
        var type: FieldType
        var sortOrder: Int
        var isEnabled: Bool
    }

    struct Value: Equatable {
        var stringValue: String?
        var numberValue: Double?
        var dateValue: Date?
        var boolValue: Bool?
    }

    struct Content: Equatable {
        var name: String
        /// At most two lines, drawn only from enabled fields.
        var lines: [String]
        var showsPhoto: Bool
    }

    struct Sortable: Equatable, Identifiable {
        var id: UUID
        var createdAt: Date
        var name: String
        var year: Double?
        var number: Double?
        var status: ItemStatus
    }

    static func fields(from definitions: [FieldDefinition]) -> [Field] {
        definitions.map { definition in
            Field(
                key: definition.key,
                label: definition.label,
                type: definition.fieldType,
                sortOrder: definition.sortOrder,
                isEnabled: definition.isEnabled
            )
        }
    }

    static func values(on item: Item, fields: [FieldDefinition]) -> [String: Value] {
        let keys = Dictionary(uniqueKeysWithValues: fields.map { ($0.id, $0.key) })
        var stored: [String: Value] = [:]
        for value in item.values where value.deletedAt == nil {
            guard let key = keys[value.fieldId] else { continue }
            stored[key] = Value(
                stringValue: value.stringValue,
                numberValue: value.numberValue,
                dateValue: value.dateValue,
                boolValue: value.boolValue
            )
        }
        return stored
    }

    static func content(fields: [Field], values: [String: Value]) -> Content {
        let enabled = fields.filter(\.isEnabled).sorted { $0.sortOrder < $1.sortOrder }
        let name = text(values[FieldCatalog.name])?.nilIfBlank ?? "Untitled"
        let showsPhoto = enabled.contains { $0.key == FieldCatalog.photo }
        return Content(name: name, lines: keyLines(enabled: enabled, values: values), showsPhoto: showsPhoto)
    }

    /// One string used to filter a large list without reading each field again.
    static func searchBlob(fields: [Field], values: [String: Value]) -> String {
        fields
            .filter { $0.isEnabled && isSearchable($0.type) }
            .compactMap { text(values[$0.key]) }
            .joined(separator: "\n")
    }

    static func matches(query: String, fields: [Field], values: [String: Value]) -> Bool {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return true }
        let enabledText = fields.filter { $0.isEnabled && isSearchable($0.type) }
        return enabledText.contains { field in
            guard let haystack = text(values[field.key]) else { return false }
            return haystack.localizedStandardContains(needle)
        }
    }

    static func sorted(_ items: [Sortable], by sort: ItemSort) -> [Sortable] {
        switch sort {
        case .name:
            return items.sorted { compareText($0.name, $1.name) }
        case .year:
            return items.sorted { compareNumber($0.year, $1.year) || ($0.year == $1.year && compareText($0.name, $1.name)) }
        case .number:
            return items.sorted { compareNumber($0.number, $1.number) || ($0.number == $1.number && compareText($0.name, $1.name)) }
        case .recent:
            return items.sorted { $0.createdAt > $1.createdAt }
        }
    }

    static func setFraction(number: Double?, total: Double?) -> String? {
        switch (number, total) {
        case let (number?, total?):
            return "\(plain(number)) / \(plain(total))"
        case let (number?, nil):
            return plain(number)
        default:
            return nil
        }
    }

    private static func keyLines(enabled: [Field], values: [String: Value]) -> [String] {
        var lines: [String] = []
        var index = 0
        while index < enabled.count && lines.count < 2 {
            let field = enabled[index]
            if field.key == FieldCatalog.name || field.key == FieldCatalog.photo {
                index += 1
                continue
            }
            if field.key == FieldCatalog.itemNumber || field.key == FieldCatalog.totalInSet {
                let numberEnabled = enabled.contains { $0.key == FieldCatalog.itemNumber }
                let totalEnabled = enabled.contains { $0.key == FieldCatalog.totalInSet }
                let number = numberEnabled ? values[FieldCatalog.itemNumber]?.numberValue : nil
                let total = totalEnabled ? values[FieldCatalog.totalInSet]?.numberValue : nil
                if let fraction = setFraction(number: number, total: totalEnabled ? total : nil) {
                    lines.append(fraction)
                }
                index += 1
                while index < enabled.count &&
                    (enabled[index].key == FieldCatalog.itemNumber || enabled[index].key == FieldCatalog.totalInSet) {
                    index += 1
                }
                continue
            }
            if let line = line(for: field, value: values[field.key]) {
                lines.append(line)
            }
            index += 1
        }
        return lines
    }

    private static func line(for field: Field, value: Value?) -> String? {
        guard let text = text(value)?.nilIfBlank else { return nil }
        if field.key == FieldCatalog.year {
            return text
        }
        let shown = field.type == .dropdown ? L10n.text(text) : text
        return "\(L10n.text(field.label)) · \(shown)"
    }

    private static func text(_ value: Value?) -> String? {
        guard let value else { return nil }
        if let number = value.numberValue {
            return plain(number)
        }
        if let date = value.dateValue {
            return date.formatted(date: .abbreviated, time: .omitted)
        }
        if let bool = value.boolValue {
            return bool ? String(localized: "Yes") : String(localized: "No")
        }
        if let string = value.stringValue?.nilIfBlank {
            return string.replacingOccurrences(of: "\n", with: ", ")
        }
        return nil
    }

    private static func isSearchable(_ type: FieldType) -> Bool {
        switch type {
        case .text, .longText, .dropdown, .tags:
            true
        case .number, .date, .bool, .price, .photo:
            false
        }
    }

    private static func plain(_ value: Double) -> String {
        if value.rounded() == value && abs(value) < Double(Int.max) {
            return String(Int(value))
        }
        return String(value)
    }

    private static func compareText(_ lhs: String, _ rhs: String) -> Bool {
        let leftBlank = lhs.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let rightBlank = rhs.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if leftBlank != rightBlank { return !leftBlank }
        return lhs.localizedCaseInsensitiveCompare(rhs) == .orderedAscending
    }

    private static func compareNumber(_ lhs: Double?, _ rhs: Double?) -> Bool {
        switch (lhs, rhs) {
        case let (left?, right?) where left != right:
            return left < right
        case (_?, nil):
            return true
        case (nil, _?):
            return false
        default:
            return false
        }
    }
}

private extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
