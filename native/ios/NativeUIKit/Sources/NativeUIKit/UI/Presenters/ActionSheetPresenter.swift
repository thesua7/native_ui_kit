#if canImport(UIKit)
import UIKit

/// Presents an ``ActionSheetRequest``.
@MainActor
public protocol ActionSheetPresenting {
    /// Shows the sheet from `host` and calls `completion` with the chosen index or `nil`.
    func present(
        _ request: ActionSheetRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (Int?) -> Void
    ) -> Dismissible
}

/// Shows action sheets with `UIAlertController(.actionSheet)`, as a popover on iPad.
public final class ActionSheetPresenter: ActionSheetPresenting {
    /// Creates the presenter.
    public init() {}

    public func present(
        _ request: ActionSheetRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (Int?) -> Void
    ) -> Dismissible {
        let sheet = makeController(request, completion: completion)
        if let popover = sheet.popoverPresentationController {
            popover.sourceView = host.view
            if let anchor = request.anchor {
                popover.sourceRect = host.view.convert(anchor.cgRect, from: nil)
            } else {
                popover.sourceRect = CGRect(x: host.view.bounds.midX, y: host.view.bounds.maxY, width: 0, height: 0)
                popover.permittedArrowDirections = []
            }
        }
        ThemeApplier.apply(theme, to: sheet, host: host)
        host.present(sheet, animated: true)
        return PresentedController(sheet)
    }

    func makeController(_ request: ActionSheetRequest, completion: @escaping (Int?) -> Void) -> UIAlertController {
        let sheet = UIAlertController(title: request.title, message: request.message, preferredStyle: .actionSheet)
        for (index, item) in request.items.enumerated() {
            let style: UIAlertAction.Style = item.isDestructive ? .destructive : .default
            sheet.addAction(UIAlertAction(title: item.title, style: style) { [weak sheet] _ in
                finish(sheet) { completion(index) }
            })
        }
        sheet.addAction(UIAlertAction(title: request.cancelTitle ?? Strings.cancel, style: .cancel) { [weak sheet] _ in
            finish(sheet) { completion(nil) }
        })
        return sheet
    }
}

extension AnchorRect {
    var cgRect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
}
#endif
