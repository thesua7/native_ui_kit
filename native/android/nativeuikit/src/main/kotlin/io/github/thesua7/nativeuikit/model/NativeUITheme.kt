package io.github.thesua7.nativeuikit.model

/** Light / dark choice for presented UI. */
public enum class Appearance {
    /** Follow the host app (default). */
    SYSTEM,
    LIGHT,
    DARK,
}

/**
 * Visual overrides for presented UI. Every field is optional: `null` / [Appearance.SYSTEM]
 * inherit from the host app. The host app's own theme is never changed.
 *
 * @property tintColor accent color as ARGB, e.g. `0xFF6750A4.toInt()`.
 */
public data class NativeUITheme(
    public val tintColor: Int? = null,
    public val appearance: Appearance = Appearance.SYSTEM,
) {
    /** Returns this theme with non-default values from [override] applied on top. */
    public fun merged(override: NativeUITheme?): NativeUITheme =
        if (override == null) {
            this
        } else {
            NativeUITheme(
                tintColor = override.tintColor ?: tintColor,
                appearance = if (override.appearance == Appearance.SYSTEM) appearance else override.appearance,
            )
        }
}
