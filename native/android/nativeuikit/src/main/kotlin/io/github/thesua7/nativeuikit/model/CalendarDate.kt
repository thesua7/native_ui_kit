package io.github.thesua7.nativeuikit.model

import java.util.Calendar
import java.util.TimeZone

/** A day in the Gregorian calendar, free of time zones. [month] is 1-based. */
public data class CalendarDate(
    public val year: Int,
    public val month: Int,
    public val day: Int,
) : Comparable<CalendarDate> {
    override fun compareTo(other: CalendarDate): Int = compareValuesBy(this, other, { it.year }, { it.month }, { it.day })

    /** Whether this names a real day, e.g. not February 30. */
    public val isValid: Boolean
        get() =
            month in 1..MONTHS &&
                day >= 1 &&
                runCatching { utcCalendar().apply { set(year, month - 1, 1) }.getActualMaximum(Calendar.DAY_OF_MONTH) }
                    .getOrDefault(0) >= day

    /** Midnight UTC of this day, in milliseconds (the unit Material date pickers use). */
    public fun toUtcMillis(): Long =
        utcCalendar()
            .apply {
                clear()
                set(year, month - 1, day)
            }.timeInMillis

    public companion object {
        private const val MONTHS = 12

        /** The UTC day containing [millis]. */
        public fun fromUtcMillis(millis: Long): CalendarDate {
            val calendar = utcCalendar().apply { timeInMillis = millis }
            return CalendarDate(calendar.get(Calendar.YEAR), calendar.get(Calendar.MONTH) + 1, calendar.get(Calendar.DAY_OF_MONTH))
        }

        /** Today in the device time zone. */
        public fun today(): CalendarDate {
            val calendar = Calendar.getInstance()
            return CalendarDate(calendar.get(Calendar.YEAR), calendar.get(Calendar.MONTH) + 1, calendar.get(Calendar.DAY_OF_MONTH))
        }

        private fun utcCalendar(): Calendar = Calendar.getInstance(TimeZone.getTimeZone("UTC"))
    }
}

/** A time of day on a 24-hour clock. */
public data class TimeOfDay(
    public val hour: Int,
    public val minute: Int,
) {
    /** Whether hour is 0–23 and minute 0–59. */
    public val isValid: Boolean get() = hour in 0..LAST_HOUR && minute in 0..LAST_MINUTE

    private companion object {
        const val LAST_HOUR = 23
        const val LAST_MINUTE = 59
    }
}

/** An inclusive range of days. */
public data class DateRange(
    public val start: CalendarDate,
    public val end: CalendarDate,
)
