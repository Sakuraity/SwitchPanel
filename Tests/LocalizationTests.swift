import XCTest
@testable import SwitchPanel

final class LocalizationTests: XCTestCase {
    func testEveryLanguageShipsMatchingStringsAndPermissionText() throws {
        let app = Bundle(for: AppDelegate.self)
        func strings(_ language: String, _ table: String) throws -> [String: String] {
            let folder = try XCTUnwrap(app.resourceURL).appendingPathComponent("\(language).lproj")
            let data = try Data(contentsOf: folder.appendingPathComponent("\(table).strings"))
            return try PropertyListDecoder().decode([String: String].self, from: data)
        }

        let original = try strings("zh-Hans", "Localizable")
        for option in AppLanguage.allCases where option != .system {
            let language = option.rawValue
            let localized = try strings(language, "Localizable")
            XCTAssertEqual(Set(localized.keys), Set(original.keys), language)
            for (key, value) in localized {
                XCTAssertFalse(value.isEmpty, key)
                let format = /%(?:lld|d|@)/
                XCTAssertEqual(key.matches(of: format).map { String($0.output) },
                               value.matches(of: format).map { String($0.output) }, "\(language): \(key)")
            }
            let info = try strings(language, "InfoPlist")
            XCTAssertFalse(try XCTUnwrap(info["NSAppleEventsUsageDescription"]).isEmpty)
            for key in ["NSLocationUsageDescription", "NSLocationWhenInUseUsageDescription"] {
                XCTAssertFalse(try XCTUnwrap(app.infoDictionary?[key] as? String).isEmpty)
                XCTAssertFalse(try XCTUnwrap(info[key]).isEmpty)
            }
        }
    }

    func testExplicitLanguageOverridesAndRestoresSystemLanguage() {
        let defaults = UserDefaults.standard
        let previous = defaults.object(forKey: AppLanguage.key)
        defer { defaults.set(previous, forKey: AppLanguage.key) }
        defaults.removeObject(forKey: AppLanguage.key)
        let original = ToggleID.lockScreen.displayName
        for (language, title) in [("en", "Lock Screen"), ("zh-Hant", "鎖定螢幕"), ("zh-Hans", "锁定屏幕"),
                                  ("ja", "画面をロック"), ("ko", "화면 잠금"), ("system", original)] {
            defaults.set(language, forKey: AppLanguage.key)
            XCTAssertEqual(ToggleID.lockScreen.displayName, title)
        }
    }
}
