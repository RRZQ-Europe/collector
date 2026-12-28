import AVFoundation
import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Sheet for a new collection, a new name, or a new icon.
struct CollectionEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let collection: Collection?

    @State private var model: CollectionEditorModel
    @State private var photoItem: PhotosPickerItem?
    @State private var isLoadingPhoto = false
    @State private var showCamera = false
    @State private var cameraMessage: String?
    @State private var errorMessage: String?

    init(purpose: CollectionEditorModel.Purpose, collection: Collection? = nil) {
        self.collection = collection
        _model = State(
            initialValue: CollectionEditorModel(
                purpose: purpose,
                name: collection?.name ?? "",
                imageData: purpose == .changeIcon ? collection?.iconImageData : nil
            )
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                if model.showsName {
                    Section("Name") {
                        TextField("Name", text: $model.name)
                            .textInputAutocapitalization(.words)
                            .submitLabel(.done)
                    }
                }
                if model.showsIcon {
                    iconSection
                }
            }
            .navigationTitle(model.title)
            .navigationBarTitleDisplayMode(.inline)
            .tint(CollectorChrome.barButton)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .collectorBarButton()
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(model.saveTitle) { save() }
                        .disabled(!model.canSave || isLoadingPhoto)
                        .collectorBarButton()
                }
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { data in
                    model.setImage(data)
                }
                .ignoresSafeArea()
            }
            .alert("Camera", isPresented: cameraAlertPresented) {
                Button("OK", role: .cancel) {}
                if cameraMessage == Self.settingsMessage {
                    Button("Open Settings") { openSettings() }
                }
            } message: {
                Text(cameraMessage ?? "")
            }
            .alert("Could not save", isPresented: errorAlertPresented) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var iconSection: some View {
        Section("Icon") {
            HStack {
                Spacer()
                CollectionPreviewImage(imageData: model.displayedImage)
                    .frame(width: 120, height: 120)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        if isLoadingPhoto {
                            ProgressView()
                        }
                    }
                Spacer()
            }
            .listRowBackground(Color.clear)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(model.displayedImage == nil ? "Default icon" : "Selected icon")

            PhotosPicker(selection: $photoItem, matching: .images) {
                Label("Photo library", systemImage: "photo")
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                loadPhoto(item)
            }

            Button {
                openCamera()
            } label: {
                Label("Camera", systemImage: "camera")
            }

            if model.displayedImage != nil {
                Button("Remove icon", role: .destructive) {
                    model.removeImage()
                    photoItem = nil
                }
            }
        }
    }

    private var cameraAlertPresented: Binding<Bool> {
        Binding(
            get: { cameraMessage != nil },
            set: { if !$0 { cameraMessage = nil } }
        )
    }

    private var errorAlertPresented: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private func loadPhoto(_ item: PhotosPickerItem) {
        isLoadingPhoto = true
        Task {
            defer { isLoadingPhoto = false }
            do {
                guard let transfer = try await item.loadTransferable(type: PickedImage.self) else {
                    errorMessage = String(localized: "That photo could not be read.")
                    return
                }
                model.setImage(transfer.data)
            } catch {
                errorMessage = String(localized: "That photo could not be read.")
            }
        }
    }

    private func openCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            cameraMessage = String(localized: "This device has no camera. Choose a photo from your library instead.")
            CollectorHaptics.error()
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

    private func save() {
        let repository = CollectorRepository(context: modelContext)
        do {
            switch model.purpose {
            case .create:
                try repository.createCollection(name: model.name, iconImageData: model.displayedImage)
            case .rename:
                guard let collection else { return }
                try repository.rename(collection, to: model.name)
            case .changeIcon:
                guard let collection else { return }
                try repository.updateIcon(for: collection, imageData: model.displayedImage)
            }
            CollectorHaptics.success()
            dismiss()
        } catch CollectorError.emptyName {
            errorMessage = String(localized: "Enter a name.")
            CollectorHaptics.error()
        } catch CollectorError.invalidImage {
            errorMessage = String(localized: "That image could not be used. Choose a different photo.")
            CollectorHaptics.error()
        } catch {
            errorMessage = String(localized: "The collection could not be saved.")
            CollectorHaptics.error()
        }
    }

    private static let settingsMessage = String(localized: "Camera access is off. You can turn it on in Settings.")
}

/// Image bytes from the photo library, including HEIC and JPEG.
struct PickedImage: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { data in
            PickedImage(data: data)
        }
    }
}
