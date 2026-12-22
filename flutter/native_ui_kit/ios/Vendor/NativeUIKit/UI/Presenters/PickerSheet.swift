#if canImport(UIKit)
import Combine
import SwiftUI
import UIKit

/// Holds the current selection of a picker sheet.
@MainActor
final class Selection<Value>: ObservableObject {
    @Published var value: Value

    init(_ value: Value) {
        self.value = value
    }
}

/// A sheet with Cancel / Done in a navigation bar around a system picker.
struct PickerSheet<Content: View>: View {
    let title: String?
    let tint: Color?
    let onCancel: () -> Void
    let onDone: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        NavigationView {
            content()
                .navigationTitle(title ?? "")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(Strings.cancel, action: onCancel) }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(Strings.done, action: onDone).font(.body.weight(.semibold))
                    }
                }
        }
        .navigationViewStyle(.stack)
        .accentColor(tint)
    }
}

/// Hosts a picker sheet and reports a swipe-down dismissal.
final class PickerSheetController: UIHostingController<AnyView>, UIAdaptivePresentationControllerDelegate {
    var onSwipeDismiss: (() -> Void)?

    init(_ view: some View) {
        super.init(rootView: AnyView(view))
    }

    @available(*, unavailable)
    @MainActor required dynamic init?(coder aDecoder: NSCoder) {
        nil
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        onSwipeDismiss?()
    }

    private var watcher: AnyCancellable?

    /// Blocks a plain swipe-down once `selection` changed; the swipe then asks before discarding.
    func watch<Value>(_ selection: Selection<Value>) {
        // Compared by description: SwiftUI may write back an equal value when the picker appears.
        let initial = String(describing: selection.value)
        watcher = selection.$value.dropFirst().sink { [weak self] value in
            guard String(describing: value) != initial else { return }
            self?.isModalInPresentation = true
            self?.watcher = nil
        }
    }

    func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
        let confirm = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        confirm.addAction(UIAlertAction(title: Strings.discardChanges, style: .destructive) { [weak self] _ in
            guard let self else { return }
            self.dismiss(animated: true) { self.onSwipeDismiss?() }
        })
        confirm.addAction(UIAlertAction(title: Strings.keepEditing, style: .cancel))
        if let popover = confirm.popoverPresentationController {
            popover.sourceView = view
            popover.sourceRect = CGRect(x: view.bounds.midX, y: 0, width: 1, height: 1)
            popover.permittedArrowDirections = .up
        }
        present(confirm, animated: true)
    }

    /// Configures the sheet and presents it from `host`.
    func presentAsSheet(from host: UIViewController, theme: NativeUITheme, height: CGFloat?) -> Dismissible {
        modalPresentationStyle = .pageSheet
        if let sheet = sheetPresentationController {
            if #available(iOS 16.0, *), let height {
                // Grows with Dynamic Type so large text is not clipped; capped at the large detent.
                let scaled = UIFontMetrics.default.scaledValue(for: height, compatibleWith: host.traitCollection)
                sheet.detents = [.custom { context in min(scaled, context.maximumDetentValue) }, .large()]
            } else {
                sheet.detents = height == nil ? [.large()] : [.medium(), .large()]
            }
            sheet.prefersGrabberVisible = true
        }
        presentationController?.delegate = self
        ThemeApplier.apply(theme, to: self, host: host)
        host.present(self, animated: true)
        return PresentedController(self)
    }
}

extension NativeUITheme {
    var swiftUITint: Color? { tintColor.map { Color($0.uiColor) } }
}

/// Clamps `day` into the optional bounds.
func clamp(_ day: CalendarDate, _ minimum: CalendarDate?, _ maximum: CalendarDate?) -> CalendarDate {
    if let minimum, day < minimum { return minimum }
    if let maximum, maximum < day { return maximum }
    return day
}

/// The closed range of selectable dates for SwiftUI's `DatePicker`.
func selectableRange(_ minimum: CalendarDate?, _ maximum: CalendarDate?) -> ClosedRange<Date> {
    let lower = minimum?.date() ?? .distantPast
    let upper = maximum?.date() ?? .distantFuture
    return lower...max(lower, upper)
}
#endif
