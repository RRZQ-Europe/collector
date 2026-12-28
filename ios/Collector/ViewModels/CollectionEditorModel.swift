import Foundation
import Observation

/// Name and optional icon for creating or editing a collection.
@MainActor
@Observable
final class CollectionEditorModel {
    enum Purpose: Equatable {
        case create
        case rename
        case changeIcon
    }

    let purpose: Purpose
    var name: String
    var imageData: Data?
    var removedImage = false
    private let originalImage: Data?

    init(purpose: Purpose, name: String = "", imageData: Data? = nil) {
        self.purpose = purpose
        self.name = name
        self.imageData = imageData
        self.originalImage = imageData
    }

    var title: String {
        switch purpose {
        case .create: String(localized: "New collection")
        case .rename: String(localized: "Rename")
        case .changeIcon: String(localized: "Change icon")
        }
    }

    var saveTitle: String {
        purpose == .create ? String(localized: "Add") : String(localized: "Save")
    }

    var showsName: Bool {
        purpose != .changeIcon
    }

    var showsIcon: Bool {
        purpose != .rename
    }

    var displayedImage: Data? {
        removedImage ? nil : imageData
    }

    var canSave: Bool {
        switch purpose {
        case .create, .rename:
            return !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .changeIcon:
            return removedImage || imageData != originalImage
        }
    }

    func setImage(_ data: Data) {
        imageData = data
        removedImage = false
    }

    func removeImage() {
        imageData = nil
        removedImage = true
    }
}
