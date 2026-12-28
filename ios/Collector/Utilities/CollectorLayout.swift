import SwiftUI

/// Grid columns sized so a cover stays close to the iPhone width.
/// iPhone stays at two columns. Wider iPads get at least three or four.
enum CollectorLayout {
    static func columnCount(for width: CGFloat) -> Int {
        let usable = width > 0 ? width : 390
        if usable < 500 { return 2 }
        let spacing: CGFloat = 16
        let padding: CGFloat = 32
        let target: CGFloat = 170
        let fit = Int((usable - padding + spacing) / (target + spacing))
        let minimum: Int
        if usable >= 1000 {
            minimum = 4
        } else if usable >= 700 {
            minimum = 3
        } else {
            minimum = 2
        }
        return max(minimum, max(2, fit))
    }

    static func columns(for width: CGFloat) -> [GridItem] {
        Array(
            repeating: GridItem(.flexible(minimum: 0, maximum: .infinity), spacing: 16),
            count: columnCount(for: width)
        )
    }
}
