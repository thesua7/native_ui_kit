#if canImport(UIKit)
import UIKit

extension NativeUI {
    /// Shows a date picker sheet. Completes with the chosen day, or `nil` for cancel.
    @discardableResult
    public func datePicker(
        _ request: DatePickerRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<CalendarDate?, NativeUIError>) -> Void
    ) -> Cancellable {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.datePicker.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows a date picker sheet and returns the chosen day, or `nil` for cancel.
    public func datePicker(_ request: DatePickerRequest, theme: NativeUITheme? = nil) async throws -> CalendarDate? {
        try await awaitingModal { datePicker(request, theme: theme, completion: $0) }
    }

    /// Shows a time picker sheet. Completes with the chosen time, or `nil` for cancel.
    @discardableResult
    public func timePicker(
        _ request: TimePickerRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<TimeOfDay?, NativeUIError>) -> Void
    ) -> Cancellable {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.timePicker.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows a time picker sheet and returns the chosen time, or `nil` for cancel.
    public func timePicker(_ request: TimePickerRequest, theme: NativeUITheme? = nil) async throws -> TimeOfDay? {
        try await awaitingModal { timePicker(request, theme: theme, completion: $0) }
    }

    /// Shows a date range sheet. Completes with the chosen range, or `nil` for cancel.
    @discardableResult
    public func dateRangePicker(
        _ request: DateRangePickerRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<DateRange?, NativeUIError>) -> Void
    ) -> Cancellable {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.dateRangePicker.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows a date range sheet and returns the chosen range, or `nil` for cancel.
    public func dateRangePicker(_ request: DateRangePickerRequest, theme: NativeUITheme? = nil) async throws -> DateRange? {
        try await awaitingModal { dateRangePicker(request, theme: theme, completion: $0) }
    }
}
#endif
