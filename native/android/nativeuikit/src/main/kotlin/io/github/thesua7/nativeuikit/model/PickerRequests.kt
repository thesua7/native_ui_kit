package io.github.thesua7.nativeuikit.model

/** A date picker. Completes with the chosen day, or `null` for cancel. */
public data class DatePickerRequest(
    public val title: String? = null,
    /** Initially selected day; `null` selects today (clamped to the bounds). */
    public val initial: CalendarDate? = null,
    public val minimum: CalendarDate? = null,
    public val maximum: CalendarDate? = null,
) {
    /** Throws [io.github.thesua7.nativeuikit.core.NativeUIException] if the request is invalid. */
    public fun validate() {
        Validation.dates(initial, minimum, maximum)
    }
}

/** A time picker. Completes with the chosen time, or `null` for cancel. */
public data class TimePickerRequest(
    public val title: String? = null,
    /** Initially selected time; `null` uses the current time. */
    public val initial: TimeOfDay? = null,
    /** `true` 24-hour, `false` 12-hour, `null` follows the device setting. */
    public val use24Hour: Boolean? = null,
) {
    /** Throws [io.github.thesua7.nativeuikit.core.NativeUIException] if the request is invalid. */
    public fun validate() {
        Validation.require(initial?.isValid ?: true) { "initial must be a valid time of day." }
    }
}

/** A date range picker. Completes with the chosen range, or `null` for cancel. */
public data class DateRangePickerRequest(
    public val title: String? = null,
    public val initial: DateRange? = null,
    public val minimum: CalendarDate? = null,
    public val maximum: CalendarDate? = null,
) {
    /** Throws [io.github.thesua7.nativeuikit.core.NativeUIException] if the request is invalid. */
    public fun validate() {
        Validation.dates(initial?.start, minimum, maximum)
        Validation.dates(initial?.end, minimum, maximum)
        initial?.let { Validation.require(it.start <= it.end) { "The range must not end before it starts." } }
    }
}
