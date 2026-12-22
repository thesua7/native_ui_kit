#if canImport(NativeUIKit)
import NativeUIKit // Swift Package Manager; CocoaPods compiles the core into this module.
#endif

/// Converts picker messages to and from the native core's models.
enum PickerMapping {
    static func datePicker(_ message: DatePickerMessage) -> DatePickerRequest {
        DatePickerRequest(title: message.title, initial: message.initial.map(date), minimum: message.minimum.map(date),
                          maximum: message.maximum.map(date))
    }

    static func timePicker(_ message: TimePickerMessage) -> TimePickerRequest {
        TimePickerRequest(
            title: message.title,
            initial: message.initial.map { TimeOfDay(hour: Int($0.hour), minute: Int($0.minute)) },
            use24Hour: message.use24Hour
        )
    }

    static func dateRangePicker(_ message: DateRangePickerMessage) -> DateRangePickerRequest {
        DateRangePickerRequest(
            title: message.title,
            initial: message.initial.map { DateRange(start: date($0.start), end: date($0.end)) },
            minimum: message.minimum.map(date),
            maximum: message.maximum.map(date)
        )
    }

    static func message(_ date: CalendarDate) -> DateMessage {
        DateMessage(year: Int64(date.year), month: Int64(date.month), day: Int64(date.day))
    }

    static func message(_ time: TimeOfDay) -> TimeMessage {
        TimeMessage(hour: Int64(time.hour), minute: Int64(time.minute))
    }

    static func message(_ range: DateRange) -> DateRangeMessage {
        DateRangeMessage(start: message(range.start), end: message(range.end))
    }

    private static func date(_ message: DateMessage) -> CalendarDate {
        CalendarDate(year: Int(message.year), month: Int(message.month), day: Int(message.day))
    }
}
