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
