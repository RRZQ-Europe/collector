import Observation
import PhotosUI
import SwiftUI

/// Holds the unsaved item form so Mac text fields can bind the same way as collection names.
@MainActor
@Observable
final class ItemFormModel {
    var draft: ItemDraft

    init(draft: ItemDraft = ItemDraft()) {
        self.draft = draft
    }

    var name: String {
        get { draft.text[FieldCatalog.name, default: ""] }
        set { draft.text[FieldCatalog.name] = newValue }
    }
}

/// Edit form generated from the collection’s enabled fields.
struct ItemFormView: View {
    @Bindable var form: ItemFormModel
    let fields: [FieldDefinition]
    var isLoadingPhoto: Bool
    var onAddPhoto: (Data) -> Void
    var onPhotoError: (String) -> Void
    var onCamera: () -> Void

    @State private var libraryItems: [PhotosPickerItem] = []

    private var draft: ItemDraft {
        get { form.draft }
        nonmutating set { form.draft = newValue }
    }

    private var enabledFields: [FieldDefinition] {
        fields.filter(\.isEnabled).sorted { $0.sortOrder < $1.sortOrder }
    }

    private var formFields: [FieldDefinition] {
        enabledFields.filter { $0.fieldType != .photo && $0.key != FieldCatalog.status }
    }

    var body: some View {
        Form {
            statusSection
            if enabledFields.contains(where: { $0.key == FieldCatalog.photo }) {
                photoSection
            }
            Section("Details") {
                ForEach(formFields) { field in
                    fieldRow(field)
                }
            }
        }
        .formStyle(.grouped)
    }

    private var statusSection: some View {
        Section {
            Picker("Status", selection: $form.draft.status) {
                ForEach(ItemStatus.allCases) { status in
                    Text(status.displayLabel).tag(status)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Status")
        }
    }

    private var photoSection: some View {
        Section {
            if draft.photos.isEmpty {
                Text("The first photo you add becomes the main photo.")
                    .foregroundStyle(.secondary)
            }
            ForEach(draft.photos) { photo in
                photoRow(photo)
            }
            PhotosPicker(selection: $libraryItems, maxSelectionCount: 12, matching: .images) {
                Label("Photo library", systemImage: "photo")
            }
            .onChange(of: libraryItems) { _, items in
                guard !items.isEmpty else { return }
                let chosen = items
                libraryItems = []
                Task { await load(chosen) }
            }
            Button {
                onCamera()
            } label: {
                Label("Camera", systemImage: "camera")
            }
            if isLoadingPhoto {
                ProgressView("Adding photo")
            }
        } header: {
            Text("Photos")
        } footer: {
            Text("Drag to reorder. The first photo is the main photo.")
        }
    }

    private func photoRow(_ photo: DraftPhoto) -> some View {
        HStack(spacing: 12) {
            photoThumbnail(photo.imageData)
            VStack(alignment: .leading, spacing: 2) {
                if draft.photos.first?.id == photo.id {
                    Text("Main photo")
                        .font(.headline)
                } else {
                    Text("Photo")
                        .font(.headline)
                }
            }
            Spacer(minLength: 0)
            Menu {
                if let index = draft.photos.firstIndex(where: { $0.id == photo.id }), index > 0 {
                    Button("Move up") { move(photo.id, by: -1) }
                    Button("Make main photo") { update { $0.makeMain(photo.id) } }
                }
                if let index = draft.photos.firstIndex(where: { $0.id == photo.id }),
                   index < draft.photos.count - 1 {
                    Button("Move down") { move(photo.id, by: 1) }
                }
                Button("Delete", role: .destructive) { update { $0.deletePhoto(photo.id) } }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .accessibilityLabel(draft.photos.first?.id == photo.id ? "Main photo actions" : "Photo actions")
        }
        .draggable(photo.id.uuidString) {
            photoThumbnail(photo.imageData)
        }
        .dropDestination(for: String.self) { items, _ in
            guard let raw = items.first, let id = UUID(uuidString: raw) else { return false }
            update { $0.movePhoto(id: id, before: photo.id) }
            return true
        }
    }

    private func photoThumbnail(_ data: Data) -> some View {
        Group {
            if let image = CollectorImage.nsImage(from: data) {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "photo")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(CollectorColors.tertiaryFill)
            }
        }
        .frame(width: 56, height: 56)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    @ViewBuilder
    private func fieldRow(_ field: FieldDefinition) -> some View {
        switch field.fieldType {
        case .photo:
            EmptyView()
        case .text:
            if field.key == FieldCatalog.name {
                TextField(L10n.text(field.label), text: $form.name)
                    .accessibilityLabel(L10n.text(field.label))
            } else {
                TextField(L10n.text(field.label), text: textBinding(field.key))
                    .accessibilityLabel(L10n.text(field.label))
            }
        case .longText:
            TextField(L10n.text(field.label), text: textBinding(field.key), axis: .vertical)
                .lineLimit(3...8)
                .accessibilityLabel(L10n.text(field.label))
        case .number, .price:
            if field.key == FieldCatalog.totalInSet {
                VStack(alignment: .leading, spacing: 4) {
                    TextField(L10n.text(field.label), text: numberBinding(field.key))
                        .accessibilityLabel(L10n.text(field.label))
                    Text("Applies to every item in this collection.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                TextField(L10n.text(field.label), text: numberBinding(field.key))
                    .accessibilityLabel(L10n.text(field.label))
            }
        case .date:
            Group {
                Toggle(L10n.text(field.label), isOn: dateToggle(field.key))
                if draft.hasDate[field.key] == true {
                    DatePicker(
                        L10n.text(field.label),
                        selection: dateBinding(field.key),
                        displayedComponents: .date
                    )
                    .labelsHidden()
                }
            }
        case .bool:
            Toggle(L10n.text(field.label), isOn: boolBinding(field.key))
        case .dropdown:
            Picker(L10n.text(field.label), selection: textBinding(field.key)) {
                Text("Not set").tag("")
                ForEach(dropdownOptions(field), id: \.self) { option in
                    Text(L10n.text(option)).tag(option)
                }
            }
        case .tags:
            TextField("Tags, separated by commas", text: textBinding(field.key))
                .accessibilityLabel(L10n.text(field.label))
        }
    }

    private func move(_ id: UUID, by delta: Int) {
        update { draft in
            guard let index = draft.photos.firstIndex(where: { $0.id == id }) else { return }
            let destination = index + delta
            guard draft.photos.indices.contains(destination) else { return }
            draft.photos.swapAt(index, destination)
        }
    }

    private func update(_ change: (inout ItemDraft) -> Void) {
        var copy = draft
        change(&copy)
        draft = copy
    }

    private func dropdownOptions(_ field: FieldDefinition) -> [String] {
        var options = field.dropdownOptions
        let current = form.draft.text[field.key] ?? ""
        if !current.isEmpty && !options.contains(current) {
            options.append(current)
        }
        return options
    }

    private func textBinding(_ key: String) -> Binding<String> {
        Binding(
            get: { form.draft.text[key, default: ""] },
            set: { form.draft.text[key] = $0 }
        )
    }

    private func numberBinding(_ key: String) -> Binding<String> {
        Binding(
            get: { form.draft.text[key, default: ""] },
            set: { form.draft.text[key] = ItemFieldFormatter.filteredNumber($0) }
        )
    }

    private func dateToggle(_ key: String) -> Binding<Bool> {
        Binding(
            get: { form.draft.hasDate[key] ?? false },
            set: { isOn in
                form.draft.hasDate[key] = isOn
                if isOn && form.draft.dates[key] == nil {
                    form.draft.dates[key] = .now
                }
            }
        )
    }

    private func dateBinding(_ key: String) -> Binding<Date> {
        Binding(
            get: { form.draft.dates[key] ?? .now },
            set: { form.draft.dates[key] = $0 }
        )
    }

    private func boolBinding(_ key: String) -> Binding<Bool> {
        Binding(
            get: { form.draft.bools[key] ?? false },
            set: { form.draft.bools[key] = $0 }
        )
    }

    private func load(_ items: [PhotosPickerItem]) async {
        for item in items {
            guard let transfer = try? await item.loadTransferable(type: PickedImage.self) else {
                onPhotoError("That photo could not be read. Try a different one.")
                continue
            }
            onAddPhoto(transfer.data)
        }
    }
}
