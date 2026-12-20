#if canImport(UIKit)
import UIKit

extension NativeUI {
    /// Shows a date picker sheet. Completes with the chosen day, or `nil` for cancel.
    public func datePicker(
        _ request: DatePickerRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<CalendarDate?, NativeUIError>) -> Void
    ) {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.datePicker.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows a date picker sheet and returns the chosen day, or `nil` for cancel.
    public func datePicker(_ request: DatePickerRequest, theme: NativeUITheme? = nil) async throws -> CalendarDate? {
        try await awaiting { datePicker(request, theme: theme, completion: $0) }
    }

    /// Shows a time picker sheet. Completes with the chosen time, or `nil` for cancel.
    public func timePicker(
        _ request: TimePickerRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<TimeOfDay?, NativeUIError>) -> Void
    ) {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.timePicker.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows a time picker sheet and returns the chosen time, or `nil` for cancel.
    public func timePicker(_ request: TimePickerRequest, theme: NativeUITheme? = nil) async throws -> TimeOfDay? {
        try await awaiting { timePicker(request, theme: theme, completion: $0) }
    }

    /// Shows a date range sheet. Completes with the chosen range, or `nil` for cancel.
    public func dateRangePicker(
        _ request: DateRangePickerRequest,
        theme: NativeUITheme? = nil,
        completion: @escaping (Result<DateRange?, NativeUIError>) -> Void
    ) {
        presentModal(theme: theme, validate: request.validate, completion: completion) { host, theme, done in
            self.presenters.dateRangePicker.present(request, theme: theme, from: host, completion: done)
        }
    }

    /// Shows a date range sheet and returns the chosen range, or `nil` for cancel.
    public func dateRangePicker(_ request: DateRangePickerRequest, theme: NativeUITheme? = nil) async throws -> DateRange? {
        try await awaiting { dateRangePicker(request, theme: theme, completion: $0) }
    }
}
#endif
