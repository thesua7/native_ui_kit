package io.github.thesua7.nativeuikit.feedback

import android.app.Activity
import com.google.android.play.core.review.ReviewManagerFactory

/**
 * Starts the Play In-App Review flow. Completes with `true` when the flow ran (Google Play decides
 * whether a dialog is actually shown) and `false` when the flow is unavailable, e.g. without Play Store.
 */
internal object ReviewRequester {
    fun request(
        activity: Activity,
        done: (Boolean) -> Unit,
    ) {
        val manager = ReviewManagerFactory.create(activity)
        manager.requestReviewFlow().addOnCompleteListener { info ->
            if (!info.isSuccessful) {
                done(false)
                return@addOnCompleteListener
            }
            manager.launchReviewFlow(activity, info.result).addOnCompleteListener { done(it.isSuccessful) }
        }
    }
}
