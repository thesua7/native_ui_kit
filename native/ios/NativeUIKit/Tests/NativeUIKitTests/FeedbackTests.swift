import XCTest
@testable import NativeUIKit

final class FeedbackModelTests: XCTestCase {
    func testShareValidation() throws {
        assertInvalid { try ShareRequest().validate() }
        assertInvalid { try ShareRequest(files: ["/no/such/file"]).validate() }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("share.txt")
        try Data("x".utf8).write(to: file)
        try ShareRequest(files: [file.path]).validate()
        try ShareRequest(text: "Hi").validate()
    }

    func testToastValidationAndDuration() throws {
        assertInvalid { try ToastRequest(message: " ").validate() }
        assertInvalid { try ToastRequest(message: "Hi", actionTitle: "").validate() }
        XCTAssertEqual(ToastRequest(message: "Hi").duration, 2)
        XCTAssertEqual(ToastRequest(message: "Hi", isLong: true).duration, 4)
        XCTAssertEqual(ToastRequest(message: "Hi", actionTitle: "Undo").duration, 6)
    }
}

#if canImport(UIKit)
import UIKit

@MainActor
final class FeedbackPresenterTests: XCTestCase {
    final class NoWindow: PresentationContext {
        var window: UIWindow? { nil }
    }

    func testShareItemsIncludeTextURLAndFiles() {
        let request = ShareRequest(text: "Hi", url: "https://example.com", files: ["/tmp/a.pdf"], subject: "S")
        let items = SharePresenter.items(request)
        XCTAssertEqual(items.count, 3)
        XCTAssertEqual((items[0] as? SubjectItem)?.subject, "S")
        XCTAssertEqual((items[1] as? SubjectItem)?.item as? URL, URL(string: "https://example.com"))
        XCTAssertEqual(items[2] as? URL, URL(fileURLWithPath: "/tmp/a.pdf"))
    }

    func testShareCompletionMapsCancelToNil() {
        var results: [String?] = []
        let controller = SharePresenter().makeController(ShareRequest(text: "Hi")) { results.append($0) }
        controller.completionWithItemsHandler?(.copyToPasteboard, true, nil, nil)
        controller.completionWithItemsHandler?(nil, false, nil, nil)
        XCTAssertEqual(results, [UIActivity.ActivityType.copyToPasteboard.rawValue, nil])
    }

    func testFeedbackWithoutWindowFails() {
        let ui = NativeUI(context: NoWindow(), theme: NativeUITheme(), policy: .queue, presenters: Presenters()) { .active }
        var toast: Result<Bool, NativeUIError>?
        ui.toast(ToastRequest(message: "Hi")) { toast = $0 }
        XCTAssertEqual(try? toast?.get(), nil)
        XCTAssertThrowsError(try ui.showLoading())
        XCTAssertThrowsError(try ui.requestReview())
        ui.haptic(.success)
        ui.hideLoading()
    }

    func testBackgroundToastFails() {
        let ui = NativeUI(context: NoWindow(), theme: NativeUITheme(), policy: .queue, presenters: Presenters()) { .background }
        var code: NativeUIError.Code?
        ui.toast(ToastRequest(message: "Hi")) { if case .failure(let error) = $0 { code = error.code } }
        XCTAssertEqual(code, .appInBackground)
    }
}
#endif
