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
        for language in ["en", "ja", "ko", "zh-Hans"] {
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
        }
    }
}
