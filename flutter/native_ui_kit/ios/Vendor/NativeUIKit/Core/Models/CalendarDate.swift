import Foundation

/// A day in the Gregorian calendar, free of time zones. `month` is 1-based.
public struct CalendarDate: Hashable, Comparable, Sendable {
    public var year: Int
    public var month: Int
    public var day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// The day containing `date` in `calendar`'s time zone.
    public init(_ date: Date, calendar: Calendar = .gregorianCurrent) {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 1, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    /// Today in the device time zone.
    public static var today: CalendarDate { CalendarDate(Date()) }

    /// Whether this names a real day, e.g. not February 30.
    public var isValid: Bool {
        guard let date = date() else { return false }
        return CalendarDate(date) == self
    }

    /// Noon of this day in `calendar`'s time zone (noon avoids daylight-saving edge cases).
    public func date(calendar: Calendar = .gregorianCurrent) -> Date? {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))
    }

    public static func < (lhs: CalendarDate, rhs: CalendarDate) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}

/// A time of day on a 24-hour clock.
public struct TimeOfDay: Hashable, Sendable {
    public var hour: Int
    public var minute: Int

    public init(hour: Int, minute: Int) {
        self.hour = hour
        self.minute = minute
    }

    /// Whether hour is 0–23 and minute 0–59.
    public var isValid: Bool { (0...23).contains(hour) && (0...59).contains(minute) }
}

/// An inclusive range of days.
public struct DateRange: Hashable, Sendable {
    public var start: CalendarDate
    public var end: CalendarDate

    public init(start: CalendarDate, end: CalendarDate) {
        self.start = start
        self.end = end
    }
}

extension Calendar {
    /// The Gregorian calendar in the device time zone.
    public static var gregorianCurrent: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }
}
