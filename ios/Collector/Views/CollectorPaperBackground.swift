import SwiftUI
import UIKit

/// Navigation bar buttons. Dark brown on the cream bar, and a lighter gold when the screen is dark.
enum CollectorChrome {
    static let barButtonUIColor = UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 0.96, green: 0.78, blue: 0.38, alpha: 1)
        }
        return UIColor(red: 0.28, green: 0.16, blue: 0.06, alpha: 1)
    }

    static let barButton = Color(uiColor: barButtonUIColor)

    /// Toolbar icons follow the app accent unless the bar tint is set in UIKit.
    static func applyBarButtonColor() {
        UINavigationBar.appearance().tintColor = barButtonUIColor
        UIBarButtonItem.appearance().tintColor = barButtonUIColor
    }
}

extension View {
    /// Paints a toolbar control with the high-contrast bar color.
    func collectorBarButton() -> some View {
        foregroundStyle(CollectorChrome.barButton)
            .tint(CollectorChrome.barButton)
    }
}

/// Cream paper used behind the home screen, a collection, and an item.
struct CollectorPaperBackground: View {
    var body: some View {
        Image("CollectorBackground")
            .resizable()
            .scaledToFill()
            .ignoresSafeArea()
    }
}
