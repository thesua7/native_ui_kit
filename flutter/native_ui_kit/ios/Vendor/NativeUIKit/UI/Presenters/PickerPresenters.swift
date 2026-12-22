#if canImport(UIKit)
import SwiftUI
import UIKit

/// Presents a ``DatePickerRequest``.
@MainActor
public protocol DatePickerPresenting {
    func present(
        _ request: DatePickerRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (CalendarDate?) -> Void
    ) -> Dismissible
}

/// Presents a ``TimePickerRequest``.
@MainActor
public protocol TimePickerPresenting {
    func present(
        _ request: TimePickerRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (TimeOfDay?) -> Void
    ) -> Dismissible
}

/// Presents a ``DateRangePickerRequest``.
@MainActor
public protocol DateRangePickerPresenting {
    func present(
        _ request: DateRangePickerRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (DateRange?) -> Void
    ) -> Dismissible
}

/// Shows a graphical SwiftUI `DatePicker` in a sheet.
public final class DatePickerPresenter: DatePickerPresenting {
    public init() {}

    public func present(
        _ request: DatePickerRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (CalendarDate?) -> Void
    ) -> Dismissible {
        let start = clamp(request.initial ?? .today, request.minimum, request.maximum)
        let selection = Selection(start.date() ?? Date())
        let range = selectableRange(request.minimum, request.maximum)
        return presentSheet(title: request.title, theme: theme, host: host, height: Self.height, selection: selection,
                            result: { CalendarDate($0) },
                            completion: completion, content: {
            DatePicker(request.title ?? Strings.done, selection: Binding(get: { selection.value }, set: { selection.value = $0 }),
                       in: range, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .padding(.horizontal)
            Spacer(minLength: 0)
        })
    }

    private static let height: CGFloat = 500
}

/// Shows a wheel SwiftUI `DatePicker` for hours and minutes in a sheet.
public final class TimePickerPresenter: TimePickerPresenting {
    public init() {}

    public func present(
        _ request: TimePickerRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (TimeOfDay?) -> Void
    ) -> Dismissible {
        let calendar = Calendar.gregorianCurrent
        let now = calendar.dateComponents([.hour, .minute], from: Date())
        let initial = request.initial ?? TimeOfDay(hour: now.hour ?? 0, minute: now.minute ?? 0)
        // A fixed day with no daylight-saving change, so every hour and minute exists (today may
        // skip 02:00–03:00).
        let reference = calendar.date(from: DateComponents(year: 2001, month: 1, day: 15, hour: 12)) ?? Date()
        let date = calendar.date(bySettingHour: initial.hour, minute: initial.minute, second: 0, of: reference) ?? reference
        let selection = Selection(date)
        return presentSheet(title: request.title, theme: theme, host: host, height: Self.height, selection: selection,
                            result: { value in
                                let parts = calendar.dateComponents([.hour, .minute], from: value)
                                return TimeOfDay(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
                            },
                            completion: completion, content: {
            DatePicker(request.title ?? Strings.done, selection: Binding(get: { selection.value }, set: { selection.value = $0 }),
                       displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .environment(\.locale, Self.locale(use24Hour: request.use24Hour))
            Spacer(minLength: 0)
        })
    }

    /// The current locale with its hour cycle forced when `use24Hour` is set.
    static func locale(use24Hour: Bool?) -> Locale {
        guard let use24Hour else { return .current }
        let keyword = use24Hour ? "hours=h23" : "hours=h12"
        let identifier = Locale.current.identifier
        // ICU keywords: the first after "@", later ones after ";" (e.g. "en_GB@rg=uszzzz;hours=h23").
        return Locale(identifier: identifier + (identifier.contains("@") ? ";" : "@") + keyword)
    }

    private static let height: CGFloat = 320
}

/// Shows start and end `DatePicker`s in a form sheet.
public final class DateRangePickerPresenter: DateRangePickerPresenting {
    public init() {}

    public func present(
        _ request: DateRangePickerRequest,
        theme: NativeUITheme,
        from host: UIViewController,
        completion: @escaping (DateRange?) -> Void
    ) -> Dismissible {
        let start = clamp(request.initial?.start ?? .today, request.minimum, request.maximum)
        let end = request.initial?.end ?? start
        let selection = Selection((start.date() ?? Date(), end.date() ?? Date()))
        let range = selectableRange(request.minimum, request.maximum)
        return presentSheet(title: request.title, theme: theme, host: host, height: Self.height, selection: selection,
                            result: { DateRange(start: CalendarDate($0.0), end: CalendarDate($0.1)) },
                            completion: completion, content: {
            RangeForm(selection: selection, range: range)
        })
    }

    private static let height: CGFloat = 300
}

private struct RangeForm: View {
    @ObservedObject var selection: Selection<(Date, Date)>
    let range: ClosedRange<Date>

    var body: some View {
        Form {
            DatePicker(Strings.start, selection: $selection.value.0, in: range, displayedComponents: .date)
            DatePicker(Strings.end, selection: $selection.value.1,
                       in: max(selection.value.0, range.lowerBound)...range.upperBound,
                       displayedComponents: .date)
        }
        .onChange(of: selection.value.0) { newStart in
            if selection.value.1 < newStart { selection.value.1 = newStart }
        }
    }
}

// Every argument is a distinct part of the sheet; grouping them would only add a wrapper type.
// swiftlint:disable function_parameter_count
/// Builds the sheet, wires Cancel / Done / swipe-down, and presents it.
@MainActor
private func presentSheet<Value, Result, Content: View>(
    title: String?,
    theme: NativeUITheme,
    host: UIViewController,
    height: CGFloat?,
    selection: Selection<Value>,
    result: @escaping (Value) -> Result,
    completion: @escaping (Result?) -> Void,
    @ViewBuilder content: @escaping () -> Content
) -> Dismissible {
    // swiftlint:enable function_parameter_count
    weak var weakController: PickerSheetController?
    let sheet = PickerSheet(
        title: title,
        tint: theme.swiftUITint,
        onCancel: { finish(weakController) { completion(nil) } },
        onDone: { finish(weakController) { completion(result(selection.value)) } },
        content: { VStack(spacing: 0, content: content) }
    )
    let controller = PickerSheetController(sheet)
    weakController = controller
    controller.onSwipeDismiss = { completion(nil) }
    // Once the user changed the selection, swipe-down asks before discarding it.
    controller.watch(selection)
    return controller.presentAsSheet(from: host, theme: theme, height: height)
}
#endif
