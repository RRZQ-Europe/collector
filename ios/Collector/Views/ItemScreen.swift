import AVFoundation
import SwiftData
import SwiftUI
import UIKit

struct ItemEditRoute: Hashable {
    let collectionID: UUID
    /// Nil opens a new item.
    let itemID: UUID?
}

/// Detail for one item, and the form used to edit or create it.
struct ItemScreen: View {
    let collection: Collection
    let itemID: UUID?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var fields: [FieldDefinition] = []
    @State private var item: Item?
    @State private var draft = ItemDraft()
    @State private var isEditing = false
    @State private var didLoad = false
    @State private var page = 0
    @State private var showZoom = false
    @State private var showCamera = false
    @State private var isLoadingPhoto = false
    @State private var isSaving = false
    @State private var confirmDelete = false
    @State private var cameraMessage: String?
    @State private var alertMessage: String?

    var body: some View {
        screenContent
            .background {
                if !isEditing {
                    CollectorPaperBackground()
                }
            }
            .toolbarBackground(isEditing ? .automatic : .hidden, for: .navigationBar)
            .toolbarColorScheme(isEditing ? nil : .light, for: .navigationBar)
            .preferredColorScheme(isEditing ? nil : .light)
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .tint(CollectorChrome.barButton)
            .toolbar { toolbar }
            .onAppear(perform: loadIfNeeded)
            .sheet(isPresented: $showCamera) {
                CameraPicker { data in
                    var photos = draft.photos
                    photos.append(DraftPhoto(imageData: data))
                    draft.photos = photos
                }
                .ignoresSafeArea()
            }
            .fullScreenCover(isPresented: $showZoom) {
                ItemPhotoZoomScreen(photos: detailPhotos, page: page)
            }
            .alert("Delete this item?", isPresented: $confirmDelete) {
                Button("Delete", role: .destructive, action: deleteItem)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("“\(displayName)” will be removed from this collection.")
            }
            .alert("Camera", isPresented: cameraAlertPresented) {
                Button("OK", role: .cancel) {}
                if cameraMessage == Self.settingsMessage {
                    Button("Open Settings", action: openSettings)
                }
            } message: {
                Text(cameraMessage ?? "")
            }
            .alert("Could not save", isPresented: alertPresented) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
    }

    private var screenContent: some View {
        Group {
            if !didLoad {
                ProgressView("Loading item")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if itemID != nil && item == nil {
                ContentUnavailableView {
                    Label("Item removed", systemImage: "trash")
                } description: {
                    Text("This item is no longer in the collection.")
                }
            } else if isEditing {
                ItemFormView(
                    draft: $draft,
                    fields: fields,
                    isLoadingPhoto: isLoadingPhoto,
                    onAddPhoto: { data in
                        var photos = draft.photos
                        photos.append(DraftPhoto(imageData: data))
                        draft.photos = photos
                    },
                    onPhotoError: { message in
                        alertMessage = message
                        CollectorHaptics.error()
                    },
                    onCamera: openCamera
                )
            } else {
                detail
            }
        }
    }

    private var detail: some View {
        let rows = ItemFieldFormatter.detailRows(fields: fields, values: storedValues)
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                statusPicker
                if showsPhotos {
                    ItemPhotoCarousel(photos: detailPhotos, page: $page) {
                        guard !detailPhotos.isEmpty else { return }
                        showZoom = true
                    }
                }
                Text(displayName)
                    .font(.title2.bold())
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                if rows.isEmpty {
                    Text("No other details yet.")
                        .foregroundStyle(.secondary)
                } else {
                    detailList(rows)
                }
                if item != nil {
                    Button("Delete item", role: .destructive) {
                        confirmDelete = true
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding()
        }
        .scrollContentBackground(.hidden)
    }

    private var statusPicker: some View {
        Picker("Status", selection: statusBinding) {
            ForEach(ItemStatus.allCases) { status in
                Text(status.displayLabel).tag(status)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Status")
    }

    private func detailList(_ rows: [ItemDetailRow]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: 4) {
                    Text(row.label)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(row.value)
                        .font(.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                Divider()
            }
        }
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        if isEditing {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", action: cancel)
                    .collectorBarButton()
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", action: save)
                    .disabled(isLoadingPhoto || isSaving)
                    .collectorBarButton()
            }
        } else if item != nil {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { beginEditing() }
                    .collectorBarButton()
            }
        }
    }

    private var navigationTitle: String {
        if item == nil {
            return String(localized: "New item")
        }
        return isEditing ? String(localized: "Edit item") : displayName
    }

    private var displayName: String {
        let stored = storedValues[FieldCatalog.name]?.stringValue?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return stored.isEmpty ? String(localized: "Untitled") : stored
    }

    private var showsPhotos: Bool {
        fields.contains { $0.key == FieldCatalog.photo && $0.isEnabled }
    }

    private var detailPhotos: [DraftPhoto] {
        guard showsPhotos, let item else { return [] }
        return item.photos
            .filter { $0.deletedAt == nil }
            .sorted { $0.sortOrder < $1.sortOrder }
            .map { DraftPhoto(imageData: $0.imageData, thumbnailData: $0.thumbnailData, persistedID: $0.id) }
    }

    private var storedValues: [String: ItemCardBuilder.Value] {
        guard let item else { return [:] }
        var values = ItemCardBuilder.values(on: item, fields: fields)
        if let total = collection.totalInSet {
            values[FieldCatalog.totalInSet] = ItemCardBuilder.Value(
                stringValue: nil,
                numberValue: total,
                dateValue: nil,
                boolValue: nil
            )
        }
        return values
    }

    private var statusBinding: Binding<ItemStatus> {
        Binding(
            get: { item?.status ?? .owned },
            set: { newStatus in
                guard let item, item.status != newStatus else { return }
                let repository = CollectorRepository(context: modelContext)
                do {
                    try repository.setStatus(newStatus, on: item)
                    CollectorHaptics.selection()
                } catch {
                    alertMessage = String(localized: "The status could not be changed.")
                    CollectorHaptics.error()
                }
            }
        )
    }

    private var cameraAlertPresented: Binding<Bool> {
        Binding(
            get: { cameraMessage != nil },
            set: { if !$0 { cameraMessage = nil } }
        )
    }

    private var alertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }

    private func loadIfNeeded() {
        guard !didLoad else { return }
        didLoad = true
        let repository = CollectorRepository(context: modelContext)
        do {
            fields = try repository.fetchFields(for: collection.id)
            if let itemID {
                item = try repository.fetchItems(in: collection.id, includingDeleted: true)
                    .first { $0.id == itemID }
                isEditing = false
            } else {
                isEditing = true
            }
            draft = ItemDraft.make(
                item: item,
                fields: fields,
                photos: currentPhotos(),
                totalInSet: collection.totalInSet
            )
        } catch {
            alertMessage = String(localized: "This item could not be opened.")
            CollectorHaptics.error()
        }
    }

    private func currentPhotos() -> [ItemPhoto] {
        guard let item else { return [] }
        return item.photos
            .filter { $0.deletedAt == nil }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    private func beginEditing() {
        draft = ItemDraft.make(
            item: item,
            fields: fields,
            photos: currentPhotos(),
            totalInSet: collection.totalInSet
        )
        isEditing = true
    }

    private func cancel() {
        if item == nil {
            dismiss()
        } else {
            isEditing = false
        }
    }

    private func save() {
        if let error = draft.validationErrors(fields: fields).first {
            alertMessage = error.message
            CollectorHaptics.error()
            return
        }
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        let repository = CollectorRepository(context: modelContext)
        let editor = ItemEditor(repository: repository)
        do {
            let saved = try editor.save(draft: draft, fields: fields, collection: collection, item: item)
            item = saved
            fields = try repository.fetchFields(for: collection.id)
            draft = ItemDraft.make(
                item: saved,
                fields: fields,
                photos: currentPhotos(),
                totalInSet: collection.totalInSet
            )
            page = min(page, max(detailPhotos.count - 1, 0))
            isEditing = false
            CollectorHaptics.success()
        } catch let error as ItemDraftError {
            alertMessage = error.message
            CollectorHaptics.error()
        } catch CollectorError.invalidImage {
            alertMessage = String(localized: "One of the photos could not be used. Choose a different photo.")
            CollectorHaptics.error()
        } catch {
            alertMessage = String(localized: "The item could not be saved.")
            CollectorHaptics.error()
        }
    }

    private func deleteItem() {
        guard let item else { return }
        let repository = CollectorRepository(context: modelContext)
        do {
            try repository.softDelete(item)
            CollectorHaptics.warning()
            dismiss()
        } catch {
            alertMessage = String(localized: "The item could not be deleted.")
            CollectorHaptics.error()
        }
    }

    private func openCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            cameraMessage = String(localized: "This device has no camera. Choose a photo from your library instead.")
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            showCamera = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                Task { @MainActor in
                    if granted {
                        showCamera = true
                    } else {
                        cameraMessage = Self.settingsMessage
                        CollectorHaptics.error()
                    }
                }
            }
        default:
            cameraMessage = Self.settingsMessage
            CollectorHaptics.error()
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    private static let settingsMessage = String(localized: "Camera access is off. You can turn it on in Settings.")
}
