import SwiftData
import SwiftUI

/// Creates a custom field, or renames one and edits its dropdown options.
struct CustomFieldSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let collection: Collection
    let field: FieldDefinition?
    var onClose: (() -> Void)? = nil

    @State private var draft: CustomFieldDraft
    @State private var errorMessage: String?

    init(collection: Collection, field: FieldDefinition? = nil, onClose: (() -> Void)? = nil) {
        self.collection = collection
        self.field = field
        self.onClose = onClose
        _draft = State(initialValue: CustomFieldDraft(field: field))
    }

    var body: some View {
        VStack(spacing: 0) {
            CollectorPanelHeader(title: draft.title) {
                Button("Cancel") { close() }
                    .keyboardShortcut(.cancelAction)
                Button(draft.isNew ? String(localized: "Add") : String(localized: "Save")) { save() }
                    .disabled(!draft.canSave)
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            }
            Form {
                Section("Label") {
                    TextField("Label", text: $draft.label)
                        .accessibilityLabel("Label")
                }

                Section("Type") {
                    if draft.isNew {
                        ForEach(FieldType.customTypes) { type in
                            typeOption(type)
                        }
                    } else {
                        Text(draft.type.label)
                    }
                }

                if draft.type == .dropdown {
                    Section {
                        ForEach($draft.options) { $option in
                            HStack {
                                TextField("Option", text: $option.text)
                                Button(role: .destructive) {
                                    if let index = draft.options.firstIndex(where: { $0.id == option.id }) {
                                        draft.removeOptions(at: IndexSet(integer: index))
                                    }
                                } label: {
                                    Image(systemName: "minus.circle")
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("Remove option")
                            }
                        }
                        .onMove { source, destination in
                            draft.options.move(fromOffsets: source, toOffset: destination)
                        }

                        Button("Add option", systemImage: "plus") {
                            draft.addOption()
                        }
                    } header: {
                        Text("Options")
                    } footer: {
                        Text("Add each choice a person can pick.")
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
        }
        .background(CollectorPaperBackground())
        .tint(CollectorChrome.barButton)
        .frame(minWidth: 460, idealWidth: 500, minHeight: 480, idealHeight: 560)
        .alert("Could not save", isPresented: errorPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func typeOption(_ type: FieldType) -> some View {
        let selected = draft.type == type
        return Button {
            draft.type = type
        } label: {
            HStack {
                Text(type.label)
                    .foregroundStyle(selected ? Color.accentColor : Color.primary)
                    .fontWeight(selected ? .semibold : .regular)
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private func save() {
        let repository = CollectorRepository(context: modelContext)
        do {
            if let field {
                try repository.renameCustomField(field, to: draft.label)
                if field.fieldType == .dropdown {
                    try repository.updateDropdownOptions(draft.optionTexts, for: field)
                }
            } else {
                try repository.addCustomField(
                    to: collection,
                    label: draft.label,
                    type: draft.type,
                    dropdownOptions: draft.type == .dropdown ? draft.optionTexts : []
                )
            }
            close()
        } catch CollectorError.emptyName {
            errorMessage = String(localized: "Enter a label.")
        } catch CollectorError.dropdownOptionsRequired {
            errorMessage = String(localized: "Add at least one dropdown option.")
        } catch CollectorError.customFieldTypeNotAllowed {
            errorMessage = String(localized: "Choose a text, number, date, yes/no, dropdown, or price field.")
        } catch CollectorError.builtInFieldProtected {
            errorMessage = String(localized: "Built-in fields cannot be renamed.")
        } catch {
            errorMessage = String(localized: "The field could not be saved.")
        }
    }

    private func close() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }
}
