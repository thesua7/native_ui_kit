#if canImport(UIKit)
import UIKit
import XCTest
@testable import NativeUIKit

@MainActor
final class PresenterTests: XCTestCase {
    func testActionSheetAddsItemsAndCancel() {
        let sheet = ActionSheetPresenter().makeController(
            ActionSheetRequest(
                title: "Share", items: [MenuItem(title: "Copy"), MenuItem(title: "Delete", isDestructive: true)]
            ),
            completion: { _ in }
        )
        XCTAssertEqual(sheet.preferredStyle, .actionSheet)
        XCTAssertEqual(sheet.actions.map(\.title), ["Copy", "Delete", "Cancel"])
        XCTAssertEqual(sheet.actions.map(\.style), [.default, .destructive, .cancel])
    }

    func testTextInputConfiguresField() {
        let alert = TextInputPresenter().makeController(
            TextInputRequest(
                title: "Password", placeholder: "Required", initialText: "ab", keyboard: .email,
                isSecure: true, maxLength: 4, confirmTitle: "Sign in"
            ),
            completion: { _ in }
        )
        let field = alert.textFields?.first
        XCTAssertEqual(field?.placeholder, "Required")
        XCTAssertEqual(field?.text, "ab")
        XCTAssertEqual(field?.isSecureTextEntry, true)
        XCTAssertEqual(field?.keyboardType, .emailAddress)
        XCTAssertEqual(alert.actions.map(\.title), ["Cancel", "Sign in"])
        XCTAssertEqual(alert.preferredAction?.title, "Sign in")
    }

    func testTextInputTruncatesToMaxLength() {
        let alert = TextInputPresenter().makeController(
            TextInputRequest(title: "Code", maxLength: 3), completion: { _ in }
        )
        let field = alert.textFields?.first
        field?.text = "12345"
        field?.sendActions(for: .editingChanged)
        XCTAssertEqual(field?.text, "123")
    }
}
#endif
