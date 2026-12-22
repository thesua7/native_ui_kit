#if canImport(UIKit)
import UIKit
import XCTest
@testable import NativeUIKit

@MainActor
final class NativeUIFacadeTests: XCTestCase {
    final class FixedContext: PresentationContext {
        let window: UIWindow?
        init(window: UIWindow?) { self.window = window }
    }

    final class FakeAlert: AlertPresenting, Dismissible {
        var completions: [(Int?) -> Void] = []
        var themes: [NativeUITheme] = []
        var dismissCount = 0
        func present(
            _ request: AlertRequest, theme: NativeUITheme, from host: UIViewController,
            completion: @escaping (Int?) -> Void
        ) -> Dismissible {
            completions.append(completion)
            themes.append(theme)
            return self
        }
        func dismiss() { dismissCount += 1 }
    }

    private func makeUI(
        fake: FakeAlert, state: UIApplication.State = .active, window: UIWindow? = nil
    ) -> NativeUI {
        let host = window ?? {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 600))
            window.rootViewController = UIViewController()
            return window
        }()
        return NativeUI(
            context: FixedContext(window: host), theme: NativeUITheme(), policy: .queue,
            presenters: Presenters(alert: fake), appState: { state }
        )
    }

    func testAlertCompletesWithIndex() {
        let fake = FakeAlert()
        let ui = makeUI(fake: fake)
        var results: [Result<Int?, NativeUIError>] = []
        ui.alert(AlertRequest(title: "Hi")) { results.append($0) }
        fake.completions[0](1)
        fake.completions[0](2)
        XCTAssertEqual(results, [.success(1)])
    }

    func testInvalidRequestFailsWithoutPresenting() {
        let fake = FakeAlert()
        let ui = makeUI(fake: fake)
        var result: Result<Int?, NativeUIError>?
        ui.alert(AlertRequest(title: nil)) { result = $0 }
        XCTAssertEqual(try? result?.get(), nil)
        guard case .failure(let error)? = result else {
            return XCTFail("Expected a failure")
        }
        XCTAssertEqual(error.code, .invalidArgument)
        XCTAssertTrue(fake.completions.isEmpty)
    }

    func testBackgroundFails() {
        let fake = FakeAlert()
        let ui = makeUI(fake: fake, state: .background)
        var result: Result<Int?, NativeUIError>?
        ui.alert(AlertRequest(title: "Hi")) { result = $0 }
        guard case .failure(let error)? = result else {
            return XCTFail("Expected a failure")
        }
        XCTAssertEqual(error.code, .appInBackground)
    }

    func testNoWindowFails() {
        let fake = FakeAlert()
        let ui = NativeUI(
            context: FixedContext(window: nil), theme: NativeUITheme(), policy: .queue,
            presenters: Presenters(alert: fake), appState: { .active }
        )
        var result: Result<Int?, NativeUIError>?
        ui.alert(AlertRequest(title: "Hi")) { result = $0 }
        guard case .failure(let error)? = result else {
            return XCTFail("Expected a failure")
        }
        XCTAssertEqual(error.code, .noPresenter)
    }

    func testCancelAllCompletesPendingWithNil() {
        let fake = FakeAlert()
        let ui = makeUI(fake: fake)
        var results: [Result<Int?, NativeUIError>] = []
        ui.alert(AlertRequest(title: "A")) { results.append($0) }
        ui.alert(AlertRequest(title: "B")) { results.append($0) }
        ui.cancelAll()
        XCTAssertEqual(results, [.success(nil), .success(nil)])
        XCTAssertEqual(fake.dismissCount, 1)
        fake.completions[0](0)
        XCTAssertEqual(results.count, 2)
    }

    func testPerCallThemeIsMerged() {
        let fake = FakeAlert()
        let ui = makeUI(fake: fake)
        ui.theme = NativeUITheme(tintColor: RGBAColor(argb: 0xFFFF0000))
        ui.alert(AlertRequest(title: "A"), theme: NativeUITheme(appearance: .dark)) { _ in }
        XCTAssertEqual(fake.themes.first, NativeUITheme(tintColor: RGBAColor(argb: 0xFFFF0000), appearance: .dark))
    }

    func testAlertControllerMapsActions() {
        var chosen: [Int?] = []
        let alert = AlertPresenter().makeController(
            AlertRequest(title: "T", message: "M", actions: [
                DialogAction(title: "Cancel", style: .cancel), DialogAction(title: "Delete", style: .destructive),
            ]),
            completion: { chosen.append($0) }
        )
        XCTAssertEqual(alert.preferredStyle, .alert)
        XCTAssertEqual(alert.actions.map(\.title), ["Cancel", "Delete"])
        XCTAssertEqual(alert.actions.map(\.style), [.cancel, .destructive])
    }

    func testEmptyActionsShowOK() {
        let alert = AlertPresenter().makeController(AlertRequest(title: "T"), completion: { _ in })
        XCTAssertEqual(alert.actions.count, 1)
    }

    /// Returns a controller that UIKit never retains, like a refused or externally dismissed modal.
    final class VanishingAlert: AlertPresenting {
        var presented = 0
        func present(
            _ request: AlertRequest, theme: NativeUITheme, from host: UIViewController,
            completion: @escaping (Int?) -> Void
        ) -> Dismissible {
            presented += 1
            return PresentedController(UIViewController())
        }
    }

    func testReleasedModalCompletesWithNilAndFreesTheQueue() async {
        let vanishing = VanishingAlert()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 600))
        window.rootViewController = UIViewController()
        let ui = NativeUI(
            context: FixedContext(window: window), theme: NativeUITheme(), policy: .queue,
            presenters: Presenters(alert: vanishing), appState: { .active }
        )
        let first = expectation(description: "first")
        let second = expectation(description: "second")
        ui.alert(AlertRequest(title: "A")) { result in
            XCTAssertEqual(result, .success(nil))
            first.fulfill()
        }
        ui.alert(AlertRequest(title: "B")) { result in
            XCTAssertEqual(result, .success(nil))
            second.fulfill()
        }
        await fulfillment(of: [first, second], timeout: 2)
        XCTAssertEqual(vanishing.presented, 2)
    }
}
#endif
