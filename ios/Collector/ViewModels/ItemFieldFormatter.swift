import Foundation

/// How an enabled field is shown on the item detail screen.
struct ItemDetailRow: Identifiable, Equatable {
    var id: String
    var label: String
    var value: String
}

enum ItemDraftError: Error, Equatable {
    case nameRequired
    case invalidNumber(String)

    var message: String {
        switch self {
        case .nameRequired:
            String(localized: "Enter a name.")
        case .invalidNumber(let label):
            String(localized: "\(label) must be a number.")
        }
    }
}

/// Formats enabled fields and checks the values typed into the form.
enum ItemFieldFormatter {
    static func detailRows(
        fields: [FieldDefinition],
        values: [String: ItemCardBuilder.Value]
    ) -> [ItemDetailRow] {
        let enabled = fields.filter(\.isEnabled).sorted { $0.sortOrder < $1.sortOrder }
        var rows: [ItemDetailRow] = []
        var index = 0
        while index < enabled.count {
            let field = enabled[index]
            if field.key == FieldCatalog.name || field.key == FieldCatalog.photo || field.key == FieldCatalog.status {
                index += 1
                continue
            }
            if field.key == FieldCatalog.itemNumber || field.key == FieldCatalog.totalInSet {
                let numberEnabled = enabled.contains { $0.key == FieldCatalog.itemNumber }
                let totalEnabled = enabled.contains { $0.key == FieldCatalog.totalInSet }
                let number = numberEnabled ? values[FieldCatalog.itemNumber]?.numberValue : nil
                let total = totalEnabled ? values[FieldCatalog.totalInSet]?.numberValue : nil
                if let fraction = ItemCardBuilder.setFraction(number: number, total: totalEnabled ? total : nil) {
                    let label = numberEnabled ? fieldLabel(enabled, key: FieldCatalog.itemNumber) : L10n.text(field.label)
                    rows.append(ItemDetailRow(id: "set-number", label: label, value: fraction))
                }
                index += 1
                while index < enabled.count &&
                    (enabled[index].key == FieldCatalog.itemNumber || enabled[index].key == FieldCatalog.totalInSet) {
                    index += 1
                }
                continue
            }
            if let text = displayText(for: field, value: values[field.key]) {
                rows.append(ItemDetailRow(id: field.key, label: L10n.text(field.label), value: text))
            }
            index += 1
        }
        return rows
    }

    static func displayText(for field: FieldDefinition, value: ItemCardBuilder.Value?) -> String? {
        switch field.fieldType {
        case .price:
            guard let number = value?.numberValue else { return nil }
            return currency(Decimal(number))
        case .date:
            guard let date = value?.dateValue else { return nil }
            return date.formatted(date: .long, time: .omitted)
        case .bool:
            guard let flag = value?.boolValue else { return nil }
            return flag ? String(localized: "Yes") : String(localized: "No")
        case .tags:
            guard let raw = value?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
                return nil
            }
            return raw.replacingOccurrences(of: "\n", with: ", ")
        case .number:
            guard let number = value?.numberValue else { return nil }
            return plain(number)
        case .photo:
            return nil
        case .text, .longText, .dropdown:
            let raw = value?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !raw.isEmpty else { return nil }
            return field.fieldType == .dropdown ? L10n.text(raw) : raw
        }
    }

    static func currency(_ value: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = .current
        return formatter.string(from: NSDecimalNumber(decimal: value))
            ?? NSDecimalNumber(decimal: value).stringValue
    }

    static func plain(_ value: Double) -> String {
        if value.rounded() == value && abs(value) < Double(Int.max) {
            return String(Int(value))
        }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.maximumFractionDigits = 6
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    /// Keeps digits, one decimal separator, and an optional leading minus.
    static func filteredNumber(_ text: String) -> String {
        var result = ""
        var sawSeparator = false
        for character in text {
            if character.isWholeNumber {
                result.append(character)
            } else if (character == "." || character == ",") && !sawSeparator {
                sawSeparator = true
                result.append(character)
            } else if character == "-" && result.isEmpty {
                result.append(character)
            }
        }
        return result
    }

    static func parseNumber(_ text: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
        return Double(normalized)
    }

    static func parsePrice(_ text: String) -> Decimal? {
        guard let number = parseNumber(text) else { return nil }
        return Decimal(number)
    }

    static func validationErrors(fields: [FieldDefinition], text: [String: String]) -> [ItemDraftError] {
        var errors: [ItemDraftError] = []
        let enabled = fields.filter(\.isEnabled)
        if let name = enabled.first(where: { $0.key == FieldCatalog.name }) {
            let entered = text[name.key]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if entered.isEmpty {
                errors.append(.nameRequired)
            }
        }
        for field in enabled where field.fieldType == .number || field.fieldType == .price {
            let entered = text[field.key]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !entered.isEmpty else { continue }
            if parseNumber(entered) == nil {
                errors.append(.invalidNumber(L10n.text(field.label)))
            }
        }
        return errors
    }

    private static func fieldLabel(_ fields: [FieldDefinition], key: String) -> String {
        L10n.text(fields.first { $0.key == key }?.label ?? key)
    }
}
