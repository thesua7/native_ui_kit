import XCTest
@testable import NativeUIKit

@MainActor
final class ValidationTests: XCTestCase {
    private let anchor = AnchorRect(x: 10, y: 10, width: 40, height: 20)

    func testActionSheetValidation() {
        XCTAssertNoThrow(try ActionSheetRequest(items: [MenuItem(title: "A")]).validate())
        assertInvalid { try ActionSheetRequest(items: []).validate() }
        assertInvalid { try ActionSheetRequest(items: [MenuItem(title: " ")]).validate() }
        assertInvalid {
            try ActionSheetRequest(items: [MenuItem(title: "A")], anchor: AnchorRect(x: 0, y: 0, width: -1, height: 0))
                .validate()
        }
    }

    func testContextMenuValidation() {
        XCTAssertNoThrow(try ContextMenuRequest(items: [MenuItem(title: "Copy")], anchor: anchor).validate())
        assertInvalid { try ContextMenuRequest(items: [], anchor: anchor).validate() }
        assertInvalid {
            try ContextMenuRequest(items: [MenuItem(title: "A")], anchor: AnchorRect(x: .nan, y: 0, width: 1, height: 1))
                .validate()
        }
    }

    func testTextInputValidation() {
        XCTAssertNoThrow(try TextInputRequest(title: "Name", maxLength: 5).validate())
        assertInvalid { try TextInputRequest(title: nil).validate() }
        assertInvalid { try TextInputRequest(title: "Name", maxLength: 0).validate() }
        assertInvalid { try TextInputRequest(title: "Name", initialText: "toolong", maxLength: 3).validate() }
    }
}
