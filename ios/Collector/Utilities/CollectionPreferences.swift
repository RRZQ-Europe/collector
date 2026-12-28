import Foundation

enum CollectionDisplayMode: String, CaseIterable {
    case grid
    case list
}

/// Remembers the grid or list choice for each collection on this device.
struct CollectionPreferences {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func displayMode(for collectionID: UUID) -> CollectionDisplayMode {
        let raw = defaults.string(forKey: key(collectionID)) ?? ""
        return CollectionDisplayMode(rawValue: raw) ?? .grid
    }

    func setDisplayMode(_ mode: CollectionDisplayMode, for collectionID: UUID) {
        defaults.set(mode.rawValue, forKey: key(collectionID))
    }

    private func key(_ collectionID: UUID) -> String {
        "collection.displayMode.\(collectionID.uuidString)"
    }
}
