import XCTest
@testable import Luma

final class LocalizationTests: XCTestCase {
    func testShippedLanguagesContainTheSameNonemptyKeys() throws {
        let english = try strings(language: "en")
        let chinese = try strings(language: "zh-Hans")

        XCTAssertTrue(Bundle.main.localizations.contains("en"))
        XCTAssertTrue(Bundle.main.localizations.contains("zh-Hans"))
        XCTAssertGreaterThan(english.count, 100)
        XCTAssertEqual(Set(english.keys), Set(chinese.keys))
        for (key, value) in chinese {
            XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, key)
        }
    }

    func testTranslationsPreserveFormatArgumentTypesAndPositions() throws {
        let english = try strings(language: "en")
        let chinese = try strings(language: "zh-Hans")
        for (key, value) in english {
            XCTAssertEqual(try arguments(in: value), try arguments(in: XCTUnwrap(chinese[key])), key)
        }
    }

    func testChineseNextPhaseMessageReordersTimeAndPhase() throws {
        let chinese = try strings(language: "zh-Hans")
        let format = try XCTUnwrap(chinese["Next: %@ at %@"])
        XCTAssertEqual(String(format: format, "晚间", "20:00"), "下一次：20:00 进入晚间")
    }

    private func strings(language: String) throws -> [String: String] {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: language))
        let data = try Data(contentsOf: url)
        return try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String])
    }

    private func arguments(in format: String) throws -> [Int: String] {
        let expression = try NSRegularExpression(pattern: #"%(?:(\d+)\$)?([@d])"#)
        let text = format as NSString
        var result: [Int: String] = [:]
        var implicitPosition = 0
        for match in expression.matches(in: format, range: NSRange(location: 0, length: text.length)) {
            implicitPosition += 1
            let position = match.range(at: 1).location == NSNotFound
                ? implicitPosition
                : Int(text.substring(with: match.range(at: 1)))!
            result[position] = text.substring(with: match.range(at: 2))
        }
        return result
    }
}
