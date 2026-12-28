import Foundation

/// Writes an item draft through the repository.
@MainActor
struct ItemEditor {
    let repository: CollectorRepository

    @discardableResult
    func save(draft: ItemDraft, fields: [FieldDefinition], collection: Collection, item: Item?) throws -> Item {
        if let error = draft.validationErrors(fields: fields).first {
            throw error
        }
        let saved: Item
        if let item {
            saved = item
            if item.status != draft.status {
                try repository.setStatus(draft.status, on: item)
            }
        } else {
            saved = try repository.createItem(in: collection, status: draft.status)
        }

        for field in fields where field.isEnabled && field.key != FieldCatalog.totalInSet {
            try write(field, draft: draft, on: saved)
        }
        if fields.contains(where: { $0.key == FieldCatalog.totalInSet && $0.isEnabled }) {
            let total = ItemFieldFormatter.parseNumber(draft.text[FieldCatalog.totalInSet] ?? "")
            try repository.setTotalInSet(total, on: collection)
        }
        if fields.contains(where: { $0.key == FieldCatalog.photo && $0.isEnabled }) {
            try writePhotos(draft.photos, on: saved)
        }
        try repository.markSaved(saved, collection: collection)
        return saved
    }

    private func write(_ field: FieldDefinition, draft: ItemDraft, on item: Item) throws {
        if field.fieldType == .photo || field.key == FieldCatalog.status {
            return
        }
        switch field.fieldType {
        case .photo:
            break
        case .number:
            try repository.setNumber(ItemFieldFormatter.parseNumber(draft.text[field.key] ?? ""), for: field, on: item)
        case .price:
            try repository.setPrice(ItemFieldFormatter.parsePrice(draft.text[field.key] ?? ""), for: field, on: item)
        case .date:
            let date = draft.hasDate[field.key] == true ? draft.dates[field.key] : nil
            try repository.setDate(date, for: field, on: item)
        case .bool:
            try repository.setBool(draft.bools[field.key] ?? false, for: field, on: item)
        case .tags:
            let parts = (draft.text[field.key] ?? "").split { $0 == "," || $0 == "\n" }.map(String.init)
            try repository.setTags(parts, for: field, on: item)
        case .text, .longText, .dropdown:
            try repository.setText(draft.text[field.key], for: field, on: item)
        }
    }

    private func writePhotos(_ photos: [DraftPhoto], on item: Item) throws {
        let existing = try repository.fetchPhotos(for: item.id)
        let kept = Set(photos.compactMap(\.persistedID))
        for photo in existing where !kept.contains(photo.id) {
            try repository.softDelete(photo)
        }
        var ordered: [UUID] = []
        for photo in photos {
            if let persistedID = photo.persistedID {
                ordered.append(persistedID)
            } else {
                let created = try repository.addPhoto(to: item, imageData: photo.imageData)
                ordered.append(created.id)
            }
        }
        try repository.reorderPhotos(for: item, orderedIDs: ordered)
    }
}
