#if canImport(UIKit)
import UIKit

/// Presents a ``ContextMenuRequest``.
@MainActor
public protocol ContextMenuPresenting {
    /// Shows the menu at the request's anchor and calls `completion` with the chosen index or `nil`.
    func present(
        _ request: ContextMenuRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (Int?) -> Void
    ) -> Dismissible
}

/// Shows a system menu anchored to a rectangle.
///
/// UIKit has no public API to open a `UIContextMenuInteraction` from code, so on iOS 16+ this
/// uses `UIEditMenuInteraction` (the system menu used for text selection), which can be
/// presented programmatically. On iOS 15 an action-sheet popover anchored to the rectangle is used.
public final class ContextMenuPresenter: ContextMenuPresenting {
    /// Creates the presenter.
    public init() {}

    public func present(
        _ request: ContextMenuRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (Int?) -> Void
    ) -> Dismissible {
        if #available(iOS 16, *) {
            return EditMenuSession(request: request, theme: theme, host: host, completion: completion)
        }
        let sheet = ActionSheetRequest(items: request.items, anchor: request.anchor)
        return ActionSheetPresenter().present(sheet, theme: theme, from: host, completion: completion)
    }
}

/// One edit-menu presentation. It retains itself through the interaction until the menu closes.
@available(iOS 16, *)
@MainActor
final class EditMenuSession: NSObject, @preconcurrency UIEditMenuInteractionDelegate, Dismissible {
    private let request: ContextMenuRequest
    private let completion: (Int?) -> Void
    private weak var view: UIView?
    private var interaction: UIEditMenuInteraction?
    private var chosen = false
    private let anchor: CGRect

    init(request: ContextMenuRequest, theme: NativeUITheme, host: UIViewController, completion: @escaping (Int?) -> Void) {
        self.request = request
        self.completion = completion
        self.view = host.view
        self.anchor = host.view.convert(request.anchor.cgRect, from: nil)
        super.init()
        let interaction = UIEditMenuInteraction(delegate: self)
        self.interaction = interaction
        host.view.addInteraction(interaction)
        let configuration = UIEditMenuConfiguration(identifier: nil, sourcePoint: CGPoint(x: anchor.midX, y: anchor.minY))
        configuration.preferredArrowDirection = .automatic
        interaction.presentEditMenu(with: configuration)
        // UIKit can decline to show the menu without telling the delegate; never wait forever.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self, !self.didPresent else { return }
            self.finish()
        }
    }

    private var didPresent = false

    func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        willPresentMenuFor configuration: UIEditMenuConfiguration,
        animator: UIEditMenuInteractionAnimating
    ) {
        didPresent = true
    }

    func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        menuFor configuration: UIEditMenuConfiguration,
        suggestedActions: [UIMenuElement]
    ) -> UIMenu? {
        let actions = request.items.enumerated().map { index, item in
            UIAction(
                title: item.title,
                image: item.icon.flatMap { UIImage(systemName: $0) },
                attributes: item.isDestructive ? .destructive : []
            ) { [weak self] _ in
                self?.chosen = true
                self?.completion(index)
            }
        }
        return UIMenu(children: actions)
    }

    func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        targetRectFor configuration: UIEditMenuConfiguration
    ) -> CGRect {
        anchor
    }

    func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        willDismissMenuFor configuration: UIEditMenuConfiguration,
        animator: UIEditMenuInteractionAnimating
    ) {
        animator.addCompletion { [weak self] in self?.finish() }
    }

    func dismiss() {
        chosen = true
        interaction?.dismissMenu()
        finish()
    }

    private func finish() {
        if !chosen { completion(nil) }
        chosen = true
        if let interaction { view?.removeInteraction(interaction) }
        interaction = nil
    }
}
#endif
