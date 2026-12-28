import Foundation

/// One photo in the edit form. The first photo is the main photo.
struct DraftPhoto: Identifiable, Equatable {
    var id: UUID
    /// JPEG or the original pick. Nil until a new photo's bytes are ready.
    var imageData: Data
    /// Small JPEG for grids and the carousel. Full `imageData` is used when zooming.
    var thumbnailData: Data?
    /// Set when this photo is already stored on the item.
    var persistedID: UUID?

    var previewData: Data {
        if let thumbnailData, !thumbnailData.isEmpty {
            return thumbnailData
        }
        return imageData
    }

    init(id: UUID = UUID(), imageData: Data, thumbnailData: Data? = nil, persistedID: UUID? = nil) {
        self.id = id
        self.imageData = imageData
        self.thumbnailData = thumbnailData
        self.persistedID = persistedID
    }
}

/// Unsaved item form. Nothing here is written until Save.
struct ItemDraft: Equatable {
    var status: ItemStatus = .owned
    var text: [String: String] = [:]
    var dates: [String: Date] = [:]
    var hasDate: [String: Bool] = [:]
    var bools: [String: Bool] = [:]
    var photos: [DraftPhoto] = []

    static func make(
        item: Item?,
        fields: [FieldDefinition],
        photos: [ItemPhoto],
        totalInSet: Double? = nil
    ) -> ItemDraft {
        var draft = ItemDraft()
        draft.status = item?.status ?? .owned
        for field in fields where field.isEnabled {
            let stored = item?.values.first { $0.fieldId == field.id && $0.deletedAt == nil }
            switch field.fieldType {
            case .number, .price:
                if field.key == FieldCatalog.totalInSet {
                    let shared = totalInSet ?? stored?.numberValue
                    draft.text[field.key] = shared.map(ItemFieldFormatter.plain) ?? ""
                } else {
                    draft.text[field.key] = stored?.numberValue.map(ItemFieldFormatter.plain) ?? ""
                }
            case .date:
                if let date = stored?.dateValue {
                    draft.dates[field.key] = date
                    draft.hasDate[field.key] = true
                } else {
                    draft.dates[field.key] = .now
                    draft.hasDate[field.key] = false
                }
            case .bool:
                draft.bools[field.key] = stored?.boolValue ?? false
            case .tags:
                draft.text[field.key] = stored?.stringValue?
                    .replacingOccurrences(of: "\n", with: ", ") ?? ""
            case .photo:
                break
            case .text, .longText, .dropdown:
                draft.text[field.key] = stored?.stringValue ?? ""
            }
        }
        if fields.contains(where: { $0.key == FieldCatalog.photo && $0.isEnabled }) {
            draft.photos = photos.map { photo in
                DraftPhoto(imageData: photo.imageData, thumbnailData: photo.thumbnailData, persistedID: photo.id)
            }
        }
        return draft
    }

    func validationErrors(fields: [FieldDefinition]) -> [ItemDraftError] {
        ItemFieldFormatter.validationErrors(fields: fields, text: text)
    }

    mutating func deletePhoto(_ id: UUID) {
        photos.removeAll { $0.id == id }
    }

    mutating func makeMain(_ id: UUID) {
        guard let index = photos.firstIndex(where: { $0.id == id }), index > 0 else { return }
        let photo = photos.remove(at: index)
        photos.insert(photo, at: 0)
    }

    mutating func movePhoto(id: UUID, before target: UUID) {
        guard id != target,
              let from = photos.firstIndex(where: { $0.id == id }),
              let to = photos.firstIndex(where: { $0.id == target }) else { return }
        let photo = photos.remove(at: from)
        let destination = photos.firstIndex(where: { $0.id == target }) ?? to
        photos.insert(photo, at: destination)
    }

    mutating func movePhotos(from offsets: IndexSet, to offset: Int) {
        photos.move(fromOffsets: offsets, toOffset: offset)
    }
}
