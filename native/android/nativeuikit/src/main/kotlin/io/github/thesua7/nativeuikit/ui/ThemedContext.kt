package io.github.thesua7.nativeuikit.ui

import android.app.Activity
import android.content.Context
import android.content.res.Configuration
import android.util.TypedValue
import android.view.ContextThemeWrapper
import com.google.android.material.color.DynamicColors
import com.google.android.material.color.DynamicColorsOptions
import io.github.thesua7.nativeuikit.R
import io.github.thesua7.nativeuikit.model.Appearance
import io.github.thesua7.nativeuikit.model.NativeUITheme

/** Builds the context dialogs are inflated with. The activity's own theme is never mutated. */
internal object ThemedContext {
    fun wrap(
        activity: Activity,
        theme: NativeUITheme,
    ): Context {
        val useLibraryTheme = theme.appearance != Appearance.SYSTEM || !isMaterial3(activity)
        if (!useLibraryTheme) return withTint(activity, theme.tintColor)
        val wrapper = ContextThemeWrapper(activity, R.style.Theme_NativeUIKit)
        if (theme.appearance != Appearance.SYSTEM) {
            wrapper.applyOverrideConfiguration(nightConfiguration(activity, theme.appearance == Appearance.DARK))
        }
        return withTint(DynamicColors.wrapContextIfAvailable(wrapper), theme.tintColor)
    }

    fun isMaterial3(context: Context): Boolean {
        val value = TypedValue()
        val found = context.theme.resolveAttribute(com.google.android.material.R.attr.isMaterial3Theme, value, true)
        return found && value.data != 0
    }

    private fun withTint(
        context: Context,
        tint: Int?,
    ): Context {
        if (tint == null || !DynamicColors.isDynamicColorAvailable()) return context
        val options = DynamicColorsOptions.Builder().setContentBasedSource(tint).build()
        return DynamicColors.wrapContextIfAvailable(context, options)
    }

    private fun nightConfiguration(
        activity: Activity,
        dark: Boolean,
    ): Configuration {
        val current = activity.resources.configuration.uiMode
        val night = if (dark) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO
        return Configuration().apply {
            uiMode = (current and Configuration.UI_MODE_NIGHT_MASK.inv()) or night
        }
    }
}
