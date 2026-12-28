import AppKit
import AVFoundation
import SwiftUI

extension Notification.Name {
    static let collectorNewCollection = Notification.Name("collectorNewCollection")
    static let collectorOpenSettings = Notification.Name("collectorOpenSettings")
}

enum CollectorImage {
    static func nsImage(from data: Data?) -> NSImage? {
        guard let data, !data.isEmpty else { return nil }
        return NSImage(data: data)
    }
}

enum CollectorColors {
    static let groupedBackground = Color(nsColor: .controlBackgroundColor)
    static let tertiaryFill = Color(nsColor: .quaternaryLabelColor).opacity(0.22)
}

enum CollectorCamera {
    static var isAvailable: Bool {
        AVCaptureDevice.default(for: .video) != nil
    }

    static func openPrivacySettings() {
        let candidates = [
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera",
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Camera",
        ]
        for raw in candidates {
            guard let url = URL(string: raw) else { continue }
            if NSWorkspace.shared.open(url) { return }
        }
    }
}
