import Foundation

enum AppLanguage: String, CaseIterable {
    case system
    case english = "en"
    case simplified = "zh-Hans"
    case traditional = "zh-Hant"
    case japanese = "ja"
    case korean = "ko"

    static let key = "preferences.language"

    var locale: Locale {
        self == .system ? .autoupdatingCurrent : Locale(identifier: rawValue)
    }

    var bundle: Bundle {
        guard self != .system,
              let url = Bundle.main.url(forResource: rawValue, withExtension: "lproj"),
              let bundle = Bundle(url: url) else { return .main }
        return bundle
    }

    // AppKit and service errors don't inherit SwiftUI's environment locale.
    static func text(_ key: String.LocalizationValue) -> String {
        let language = AppLanguage(rawValue: UserDefaults.standard.string(forKey: Self.key) ?? "") ?? .system
        return String(localized: key, bundle: language.bundle, locale: language.locale)
    }
}
