import Foundation

/// Every stored record carries the timestamps sync will use later.
protocol SyncableRecord: AnyObject {
    var updatedAt: Date { get set }
    var deletedAt: Date? { get set }
}

extension SyncableRecord {
    func markUpdated(at date: Date = .now) {
        updatedAt = date
    }

    func markDeleted(at date: Date = .now) {
        deletedAt = date
        updatedAt = date
    }
}
