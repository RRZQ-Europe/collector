import Foundation

/// The built-in fields every new collection receives.
/// People can switch each one on or off for that collection.
enum FieldCatalog {
    struct Spec: Equatable, Sendable {
        let key: String
        let label: String
        let type: FieldType
        let defaultEnabled: Bool
        let sortOrder: Int
        let dropdownOptions: [String]
    }

    static let name = "name"
    static let year = "year"
    static let season = "season"
    static let itemNumber = "itemNumber"
    static let totalInSet = "totalInSet"
    static let photo = "photo"
    static let description = "description"
    static let status = "status"
    static let condition = "condition"
    static let edition = "edition"
    static let publisher = "publisher"
    static let acquiredDate = "acquiredDate"
    static let acquiredPrice = "acquiredPrice"
    static let estimatedValue = "estimatedValue"
    static let quantity = "quantity"
    static let barcode = "barcode"
    static let tags = "tags"
    static let notes = "notes"

    static let statusOptions = ["Owned", "Wanted"]
    static let conditionOptions = ["Mint", "Near Mint", "Good", "Fair", "Poor"]

    static let builtInFields: [Spec] = [
        Spec(key: name, label: "Name", type: .text, defaultEnabled: true, sortOrder: 0, dropdownOptions: []),
        Spec(key: year, label: "Year", type: .number, defaultEnabled: true, sortOrder: 1, dropdownOptions: []),
        Spec(key: season, label: "Season", type: .text, defaultEnabled: false, sortOrder: 2, dropdownOptions: []),
        Spec(key: itemNumber, label: "Item number", type: .number, defaultEnabled: true, sortOrder: 3, dropdownOptions: []),
        Spec(key: totalInSet, label: "Total in set", type: .number, defaultEnabled: true, sortOrder: 4, dropdownOptions: []),
        Spec(key: photo, label: "Photo", type: .photo, defaultEnabled: true, sortOrder: 5, dropdownOptions: []),
        Spec(key: description, label: "Description", type: .longText, defaultEnabled: true, sortOrder: 6, dropdownOptions: []),
        Spec(key: status, label: "Status", type: .dropdown, defaultEnabled: true, sortOrder: 7, dropdownOptions: statusOptions),
        Spec(key: condition, label: "Condition", type: .dropdown, defaultEnabled: false, sortOrder: 8, dropdownOptions: conditionOptions),
        Spec(key: edition, label: "Edition/Variant", type: .text, defaultEnabled: false, sortOrder: 9, dropdownOptions: []),
        Spec(key: publisher, label: "Publisher/Manufacturer", type: .text, defaultEnabled: false, sortOrder: 10, dropdownOptions: []),
        Spec(key: acquiredDate, label: "Acquired date", type: .date, defaultEnabled: false, sortOrder: 11, dropdownOptions: []),
        Spec(key: acquiredPrice, label: "Acquired price", type: .price, defaultEnabled: false, sortOrder: 12, dropdownOptions: []),
        Spec(key: estimatedValue, label: "Estimated value", type: .price, defaultEnabled: false, sortOrder: 13, dropdownOptions: []),
        Spec(key: quantity, label: "Quantity", type: .number, defaultEnabled: false, sortOrder: 14, dropdownOptions: []),
        Spec(key: barcode, label: "Barcode/Serial", type: .text, defaultEnabled: false, sortOrder: 15, dropdownOptions: []),
        Spec(key: tags, label: "Tags", type: .tags, defaultEnabled: false, sortOrder: 16, dropdownOptions: []),
        Spec(key: notes, label: "Notes", type: .longText, defaultEnabled: false, sortOrder: 17, dropdownOptions: []),
    ]

    static let defaultEnabledKeys = Set(builtInFields.filter(\.defaultEnabled).map(\.key))

    static func makeDefinitions(for collection: Collection, now: Date = .now) -> [FieldDefinition] {
        builtInFields.map { spec in
            FieldDefinition(
                collectionId: collection.id,
                key: spec.key,
                label: spec.label,
                type: spec.type,
                isBuiltIn: true,
                isEnabled: spec.defaultEnabled,
                sortOrder: spec.sortOrder,
                dropdownOptions: spec.dropdownOptions,
                createdAt: now,
                updatedAt: now
            )
        }
    }

    /// Stable key for a custom field, unique among keys already used in the collection.
    static func customKey(from label: String, existingKeys: Set<String>) -> String {
        let words = label
            .lowercased()
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
        let base: String
        if let first = words.first {
            let rest = words.dropFirst().map { word in
                word.prefix(1).uppercased() + word.dropFirst()
            }
            base = ([first] + rest).joined()
        } else {
            base = "field"
        }
        let starting = base.isEmpty ? "field" : base
        if !existingKeys.contains(starting) {
            return starting
        }
        var suffix = 2
        while existingKeys.contains("\(starting)\(suffix)") {
            suffix += 1
        }
        return "\(starting)\(suffix)"
    }
}
