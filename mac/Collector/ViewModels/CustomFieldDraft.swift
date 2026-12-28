import Foundation
import Observation

/// Label, type, and dropdown options for a new or existing custom field.
@MainActor
@Observable
final class CustomFieldDraft {
    struct Option: Identifiable, Equatable {
        let id = UUID()
        var text: String
    }

    var label: String
    var type: FieldType
    var options: [Option]
    let isNew: Bool

    init(field: FieldDefinition? = nil) {
        if let field {
            label = field.label
            type = field.fieldType
            options = field.dropdownOptions.map { Option(text: $0) }
            isNew = false
        } else {
            label = ""
            type = .text
            options = [Option(text: "")]
            isNew = true
        }
    }

    var title: String {
        isNew ? String(localized: "Add field") : String(localized: "Edit field")
    }

    var optionTexts: [String] {
        options
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var canSave: Bool {
        let hasLabel = !label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if type == .dropdown {
            return hasLabel && !optionTexts.isEmpty
        }
        return hasLabel
    }

    func addOption() {
        options.append(Option(text: ""))
    }

    func removeOptions(at offsets: IndexSet) {
        options.remove(atOffsets: offsets)
        if options.isEmpty {
            options = [Option(text: "")]
        }
    }
}
