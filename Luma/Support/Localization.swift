import Foundation

/// Resolves model text and formatted messages through the same table as SwiftUI.
/// Persistence keys and enum raw values remain independent of the UI language.
enum L10n {
    static func string(_ key: String) -> String {
        NSLocalizedString(key, bundle: .main, comment: "")
    }

    static func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: string(key), locale: Locale.current, arguments: arguments)
    }
}
