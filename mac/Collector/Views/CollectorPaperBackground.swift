import AppKit
import SwiftUI

/// Navigation bar buttons. Dark brown on the cream bar, and a lighter gold when the screen is dark.
enum CollectorChrome {
    static let barButton = Color(nsColor: NSColor(name: nil) { appearance in
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        if dark {
            return NSColor(red: 0.96, green: 0.78, blue: 0.38, alpha: 1)
        }
        return NSColor(red: 0.28, green: 0.16, blue: 0.06, alpha: 1)
    })

    static func applyBarButtonColor() {}
}

extension View {
    /// Paints a toolbar control with the high-contrast bar color.
    func collectorBarButton() -> some View {
        foregroundStyle(CollectorChrome.barButton)
            .tint(CollectorChrome.barButton)
    }
}

/// Title and actions for a Mac panel, without the empty navigation band.
struct CollectorPanelHeader<Actions: View>: View {
    let title: String
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(title)
                .font(.title2.weight(.semibold))
            Spacer(minLength: 12)
            actions()
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 8)
    }
}

/// Cream paper used behind the home screen, a collection, and an item.
struct CollectorPaperBackground: View {
    var body: some View {
        GeometryReader { proxy in
            Image("CollectorBackground")
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
        }
        .ignoresSafeArea()
    }
}
