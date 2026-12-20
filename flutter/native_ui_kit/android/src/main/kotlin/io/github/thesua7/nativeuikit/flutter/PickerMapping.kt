package io.github.thesua7.nativeuikit.flutter

import io.github.thesua7.nativeuikit.model.CalendarDate
import io.github.thesua7.nativeuikit.model.DatePickerRequest
import io.github.thesua7.nativeuikit.model.DateRange
import io.github.thesua7.nativeuikit.model.DateRangePickerRequest
import io.github.thesua7.nativeuikit.model.TimeOfDay
import io.github.thesua7.nativeuikit.model.TimePickerRequest

/** Converts picker messages to and from the native core's models. */
internal object PickerMapping {
    fun datePicker(message: DatePickerMessage): DatePickerRequest =
        DatePickerRequest(message.title, message.initial?.let(::date), message.minimum?.let(::date), message.maximum?.let(::date))

    fun timePicker(message: TimePickerMessage): TimePickerRequest =
        TimePickerRequest(message.title, message.initial?.let { TimeOfDay(it.hour.toInt(), it.minute.toInt()) }, message.use24Hour)

    fun dateRangePicker(message: DateRangePickerMessage): DateRangePickerRequest =
        DateRangePickerRequest(
            message.title,
            message.initial?.let { DateRange(date(it.start), date(it.end)) },
            message.minimum?.let(::date),
            message.maximum?.let(::date),
        )

    fun message(date: CalendarDate): DateMessage = DateMessage(date.year.toLong(), date.month.toLong(), date.day.toLong())

    fun message(time: TimeOfDay): TimeMessage = TimeMessage(time.hour.toLong(), time.minute.toLong())

    fun message(range: DateRange): DateRangeMessage = DateRangeMessage(message(range.start), message(range.end))

    private fun date(message: DateMessage): CalendarDate = CalendarDate(message.year.toInt(), message.month.toInt(), message.day.toInt())
}
