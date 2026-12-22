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

    func testTextInputCountsGraphemesFiltersDigitsAndShowsACounter() {
        var results: [String?] = []
        let alert = TextInputPresenter().makeController(
            TextInputRequest(title: "Code", keyboard: .number, maxLength: 5), completion: { results.append($0) }
        )
        let field = alert.textFields?.first
        field?.text = "1a2b3c4d"
        field?.sendActions(for: .editingChanged)
        XCTAssertEqual(field?.text, "1234")
        XCTAssertEqual(alert.message, "4/5", "Counter from 80 % of the limit")

        let emoji = TextInputPresenter().makeController(TextInputRequest(title: "Name", maxLength: 2)) { _ in }
        emoji.textFields?.first?.text = "👍🏽👍🏽👍🏽"
        emoji.textFields?.first?.sendActions(for: .editingChanged)
        XCTAssertEqual(emoji.textFields?.first?.text, "👍🏽👍🏽")
    }

    func testTextInputContentTypeSetsAutoFill() {
        let alert = TextInputPresenter().makeController(
            TextInputRequest(title: "Email", label: "Email", contentType: .email), completion: { _ in }
        )
        let field = alert.textFields?.first
        XCTAssertEqual(field?.textContentType, .emailAddress)
        XCTAssertEqual(field?.autocorrectionType, .no)
        XCTAssertEqual(field?.placeholder, "Email")
        let pin = TextInputPresenter().makeController(TextInputRequest(title: "PIN", isSecure: true)) { _ in }
        XCTAssertEqual(pin.textFields?.first?.textContentType, .password)
    }
}
#endif
