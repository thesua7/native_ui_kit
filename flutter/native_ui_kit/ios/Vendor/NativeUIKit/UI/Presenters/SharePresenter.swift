#if canImport(UIKit)
import UIKit

/// Presents a ``ShareRequest``.
@MainActor
public protocol SharePresenting {
    func present(
        _ request: ShareRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (String?) -> Void
    ) -> Dismissible
}

/// Shows `UIActivityViewController`; on iPad as a popover at the request's anchor.
public final class SharePresenter: SharePresenting {
    public init() {}

    public func present(
        _ request: ShareRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (String?) -> Void
    ) -> Dismissible {
        let controller = makeController(request, completion: completion)
        if let popover = controller.popoverPresentationController {
            popover.sourceView = host.view
            if let anchor = request.anchor {
                popover.sourceRect = host.view.convert(anchor.cgRect, from: nil)
            } else {
                popover.sourceRect = CGRect(x: host.view.bounds.midX, y: host.view.bounds.midY, width: 0, height: 0)
                popover.permittedArrowDirections = []
            }
        }
        ThemeApplier.apply(theme, to: controller, host: host)
        host.present(controller, animated: true)
        return PresentedController(controller)
    }

    func makeController(_ request: ShareRequest, completion: @escaping (String?) -> Void) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: Self.items(request), applicationActivities: nil)
        controller.completionWithItemsHandler = { type, completed, _, _ in
            completion(completed ? (type?.rawValue ?? "unknown") : nil)
        }
        return controller
    }

    static func items(_ request: ShareRequest) -> [Any] {
        var items: [Any] = []
        if let text = request.text, !text.isBlank { items.append(SubjectItem(text, subject: request.subject)) }
        if let link = request.url, let url = URL(string: link) { items.append(SubjectItem(url, subject: request.subject)) }
        items += request.files.map { URL(fileURLWithPath: $0) }
        return items
    }
}

/// An activity item that also supplies a subject (used by Mail and similar targets).
final class SubjectItem: NSObject, UIActivityItemSource {
    let item: Any
    let subject: String?

    init(_ item: Any, subject: String?) {
        self.item = item
        self.subject = subject
    }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any { item }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        itemForActivityType activityType: UIActivity.ActivityType?
    ) -> Any? { item }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        subjectForActivityType activityType: UIActivity.ActivityType?
    ) -> String { subject ?? "" }
}
#endif
