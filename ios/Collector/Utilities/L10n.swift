import Foundation

/// Looks up a stored English label in Localizable.xcstrings.
/// A custom name that is not in the catalog is returned unchanged.
enum L10n {
    static func text(_ key: String) -> String {
        String(localized: String.LocalizationValue(stringLiteral: key))
    }
}
