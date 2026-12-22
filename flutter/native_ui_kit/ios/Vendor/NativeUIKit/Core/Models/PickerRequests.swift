import Foundation

/// A date picker. Completes with the chosen day, or `nil` for cancel.
public struct DatePickerRequest: Sendable {
    public var title: String?
    /// Initially selected day; `nil` selects today (clamped to the bounds).
    public var initial: CalendarDate?
    public var minimum: CalendarDate?
    public var maximum: CalendarDate?

    public init(title: String? = nil, initial: CalendarDate? = nil, minimum: CalendarDate? = nil, maximum: CalendarDate? = nil) {
        self.title = title
        self.initial = initial
        self.minimum = minimum
        self.maximum = maximum
    }

    /// Throws ``NativeUIError`` with `invalidArgument` if the request cannot be shown.
    public func validate() throws {
        try Validation.dates(initial, minimum: minimum, maximum: maximum)
    }
}

/// A time picker. Completes with the chosen time, or `nil` for cancel.
public struct TimePickerRequest: Sendable {
    public var title: String?
    /// Initially selected time; `nil` uses the current time.
    public var initial: TimeOfDay?
    /// `true` 24-hour, `false` 12-hour, `nil` follows the device setting.
    public var use24Hour: Bool?

    public init(title: String? = nil, initial: TimeOfDay? = nil, use24Hour: Bool? = nil) {
        self.title = title
        self.initial = initial
        self.use24Hour = use24Hour
    }

    /// Throws ``NativeUIError`` with `invalidArgument` if the request cannot be shown.
    public func validate() throws {
        if let initial, !initial.isValid { throw NativeUIError.invalid("initial must be a valid time of day.") }
    }
}

/// A date range picker. Completes with the chosen range, or `nil` for cancel.
public struct DateRangePickerRequest: Sendable {
    public var title: String?
    public var initial: DateRange?
    public var minimum: CalendarDate?
    public var maximum: CalendarDate?

    public init(title: String? = nil, initial: DateRange? = nil, minimum: CalendarDate? = nil, maximum: CalendarDate? = nil) {
        self.title = title
        self.initial = initial
        self.minimum = minimum
        self.maximum = maximum
    }

    /// Throws ``NativeUIError`` with `invalidArgument` if the request cannot be shown.
    public func validate() throws {
        try Validation.dates(initial?.start, minimum: minimum, maximum: maximum)
        try Validation.dates(initial?.end, minimum: minimum, maximum: maximum)
        if let initial, initial.end < initial.start {
            throw NativeUIError.invalid("The range must not end before it starts.")
        }
    }
}

extension Validation {
    static func dates(_ initial: CalendarDate?, minimum: CalendarDate?, maximum: CalendarDate?) throws {
        if [initial, minimum, maximum].contains(where: { $0.map { !$0.isValid } ?? false }) {
            throw NativeUIError.invalid("Dates must name real days.")
        }
        if let minimum, let maximum, maximum < minimum {
            throw NativeUIError.invalid("minimum must not be after maximum.")
        }
        if let initial, let minimum, initial < minimum { throw NativeUIError.invalid("initial is before minimum.") }
        if let initial, let maximum, maximum < initial { throw NativeUIError.invalid("initial is after maximum.") }
    }
}
