import XCTest
@testable import NativeUIKit

@MainActor
final class CoreTests: XCTestCase {
    func testOnceCallbackRunsOnce() {
        var values: [Int] = []
        let once = OnceCallback<Int> { values.append($0) }
        once(1)
        once(2)
        XCTAssertEqual(values, [1])
        XCTAssertTrue(once.isCompleted)
    }

    func testThemeMergeKeepsBaseWhenOverrideIsDefault() {
        let base = NativeUITheme(tintColor: RGBAColor(argb: 0xFF00FF00), appearance: .dark)
        XCTAssertEqual(base.merged(with: NativeUITheme()), base)
        XCTAssertEqual(base.merged(with: nil), base)
        let merged = base.merged(with: NativeUITheme(appearance: .light))
        XCTAssertEqual(merged.appearance, .light)
        XCTAssertEqual(merged.tintColor, base.tintColor)
    }

    func testARGBColor() {
        let color = RGBAColor(argb: 0x80FF0000)
        XCTAssertEqual(color.red, 1)
        XCTAssertEqual(color.green, 0)
        XCTAssertEqual(color.alpha, 128.0 / 255, accuracy: 0.0001)
    }

    func testAlertValidation() {
        XCTAssertNoThrow(try AlertRequest(title: "Hi").validate())
        assertInvalid { try AlertRequest(title: " ", message: nil).validate() }
        assertInvalid { try AlertRequest(title: "Hi", actions: [DialogAction(title: "")]).validate() }
        assertInvalid {
            try AlertRequest(title: "Hi", actions: [
                DialogAction(title: "A", style: .cancel), DialogAction(title: "B", style: .cancel),
            ]).validate()
        }
    }
}

func assertInvalid(_ block: () throws -> Void, file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertThrowsError(try block(), file: file, line: line) {
        XCTAssertEqual(($0 as? NativeUIError)?.code, .invalidArgument, file: file, line: line)
    }
}

final class LocalizationTests: XCTestCase {
    private let keys = [
        "ok", "cancel", "done", "start", "end", "loading", "invalid", "discardChanges", "keepEditing",
    ]

    func testEveryShippedLanguageTranslatesEveryString() throws {
        let languages = ["en", "bn", "ar", "es", "fr", "de", "hi", "ja", "zh-Hans"]
        for language in languages {
            let path = try XCTUnwrap(
                Strings.resourceBundle.path(forResource: language, ofType: "lproj"), "\(language) is missing"
            )
            let bundle = try XCTUnwrap(Bundle(path: path))
            for key in keys {
                let value = bundle.localizedString(forKey: "nativeui.\(key)", value: nil, table: nil)
                XCTAssertNotEqual(value, "nativeui.\(key)", "\(language) lacks \(key)")
                XCTAssertFalse(value.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }
}
