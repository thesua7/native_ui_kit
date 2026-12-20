package io.github.thesua7.nativeuikit.feedback

import android.os.Build
import android.view.HapticFeedbackConstants
import android.view.View
import io.github.thesua7.nativeuikit.model.Haptic

/** Plays haptics through `View.performHapticFeedback`, which honours the user's haptics setting. */
internal object Haptics {
    fun perform(
        view: View,
        haptic: Haptic,
    ): Boolean = view.performHapticFeedback(constant(haptic))

    fun constant(haptic: Haptic): Int {
        val api30 = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R
        return when (haptic) {
            Haptic.LIGHT -> HapticFeedbackConstants.CLOCK_TICK
            Haptic.MEDIUM -> HapticFeedbackConstants.VIRTUAL_KEY
            Haptic.HEAVY -> HapticFeedbackConstants.LONG_PRESS
            Haptic.SELECTION -> HapticFeedbackConstants.TEXT_HANDLE_MOVE
            Haptic.SUCCESS -> if (api30) HapticFeedbackConstants.CONFIRM else HapticFeedbackConstants.VIRTUAL_KEY
            Haptic.WARNING -> HapticFeedbackConstants.CONTEXT_CLICK
            Haptic.ERROR -> if (api30) HapticFeedbackConstants.REJECT else HapticFeedbackConstants.LONG_PRESS
        }
    }
}
