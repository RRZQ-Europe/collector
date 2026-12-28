import SwiftUI

/// Shown when a collection or item was removed while its screen was open.
struct MissingRecordView: View {
    var title: String

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: "trash")
        } description: {
            Text("It was removed from this device.")
        }
    }
}
