import SwiftData
import SwiftUI

/// Turns fields on or off, reorders them, and adds custom fields for one collection.
struct FieldConfigurationScreen: View {
    @Environment(\.modelContext) private var modelContext

    let collection: Collection

    @State private var fields: [FieldDefinition] = []
    @State private var isLoading = true
    @State private var isEditing = false
    @State private var showingAdd = false
    @State private var fieldToEditID: UUID?
    @State private var fieldToDelete: FieldDefinition?
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if isLoading && fields.isEmpty {
                ProgressView("Loading fields")
            } else if fields.isEmpty {
                ContentUnavailableView {
                    Label("No fields", systemImage: "list.bullet")
                } description: {
                    Text("This collection has no fields to show.")
                }
            } else {
                fieldList
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Fields")
        .navigationBarTitleDisplayMode(.inline)
        .tint(CollectorChrome.barButton)
        .safeAreaInset(edge: .bottom) {
            if isEditing {
                Button {
                    showingAdd = true
                } label: {
                    Label("Add field", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .padding()
                .background(.bar)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(isEditing ? "Done" : "Edit") {
                    isEditing.toggle()
                }
                .collectorBarButton()
            }
        }
        .task {
            reload()
        }
        .sheet(isPresented: $showingAdd, onDismiss: reload) {
            CustomFieldSheet(collection: collection)
        }
        .sheet(isPresented: editPresented, onDismiss: reload) {
            if let field = fields.first(where: { $0.id == fieldToEditID }) {
                CustomFieldSheet(collection: collection, field: field)
            }
        }
        .alert("Delete this field?", isPresented: deletePresented) {
            Button("Delete", role: .destructive) { confirmDelete() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("“\(fieldToDelete.map { L10n.text($0.label) } ?? String(localized: "This field"))” will be removed. Values stored in it will be removed too.")
        }
        .alert("Could not update fields", isPresented: errorPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var fieldList: some View {
        List {
            Section {
                ForEach(fields) { field in
                    fieldRow(field)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            if !field.isBuiltIn {
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    fieldToDelete = field
                                }
                                Button("Rename", systemImage: "pencil") {
                                    fieldToEditID = field.id
                                }
                                .tint(.accentColor)
                            }
                        }
                        .contextMenu {
                            if !field.isBuiltIn {
                                Button("Rename", systemImage: "pencil") {
                                    fieldToEditID = field.id
                                }
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    fieldToDelete = field
                                }
                            }
                        }
                }
                .onMove(perform: moveFields)
            } footer: {
                Text("Turning a field off hides it. The saved values stay, and they come back when you turn the field on again. Name is always on.")
            }
        }
        .environment(\.editMode, .constant(isEditing ? .active : .inactive))
    }

    private func fieldRow(_ field: FieldDefinition) -> some View {
        let isName = field.key == FieldCatalog.name
        return Toggle(isOn: enabledBinding(for: field)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.text(field.label))
                Text(detail(for: field))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .disabled(isName)
        .accessibilityHint(isName ? "Name is always on" : "Shows or hides this field")
    }

    private func detail(for field: FieldDefinition) -> String {
        if field.key == FieldCatalog.name {
            return String(localized: "Always on")
        }
        if field.fieldType == .dropdown && !field.dropdownOptions.isEmpty {
            let count = field.dropdownOptions.count
            let options = count == 1 ? String(localized: "1 option") : String(localized: "\(count) options")
            return "\(field.fieldType.label) · \(options)"
        }
        return field.isBuiltIn ? field.fieldType.label : "\(field.fieldType.label) · \(String(localized: "Custom"))"
    }

    private func enabledBinding(for field: FieldDefinition) -> Binding<Bool> {
        Binding(
            get: { field.isEnabled },
            set: { isEnabled in
                guard field.isEnabled != isEnabled else { return }
                do {
                    try repository.setEnabled(isEnabled, for: field)
                    reload()
                } catch CollectorError.nameFieldRequired {
                    errorMessage = String(localized: "Name stays on so every item can be identified.")
                } catch {
                    errorMessage = String(localized: "The field could not be updated.")
                }
            }
        )
    }

    private func moveFields(from source: IndexSet, to destination: Int) {
        var reordered = fields
        reordered.move(fromOffsets: source, toOffset: destination)
        fields = reordered
        do {
            try repository.reorderFields(reordered)
        } catch {
            errorMessage = String(localized: "The fields could not be reordered.")
            reload()
        }
    }

    private func confirmDelete() {
        guard let field = fieldToDelete else { return }
        do {
            try repository.softDeleteCustomField(field)
            CollectorHaptics.warning()
            reload()
        } catch CollectorError.builtInFieldProtected {
            errorMessage = String(localized: "Built-in fields can be turned off, not deleted.")
        } catch {
            errorMessage = String(localized: "The field could not be deleted.")
        }
    }

    private func reload() {
        fields = (try? repository.fetchFields(for: collection.id)) ?? []
        isLoading = false
    }

    private var repository: CollectorRepository {
        CollectorRepository(context: modelContext)
    }

    private var editPresented: Binding<Bool> {
        Binding(
            get: { fieldToEditID != nil },
            set: { if !$0 { fieldToEditID = nil } }
        )
    }

    private var deletePresented: Binding<Bool> {
        Binding(
            get: { fieldToDelete != nil },
            set: { if !$0 { fieldToDelete = nil } }
        )
    }

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }
}
