package io.github.thesua7.nativeuikit.ui

import android.app.Activity
import java.lang.ref.WeakReference

/** Supplies the activity to present UI from, or `null` if none is attached. */
public fun interface ActivityProvider {
    /** The current activity. */
    public fun currentActivity(): Activity?
}

/** An [ActivityProvider] that holds the activity weakly, so it never leaks it. */
public class WeakActivityProvider : ActivityProvider {
    private var reference = WeakReference<Activity>(null)

    /** Sets the activity to present from. */
    public fun attach(activity: Activity) {
        reference = WeakReference(activity)
    }

    /** Clears the activity. */
    public fun detach() {
        reference.clear()
    }

    override fun currentActivity(): Activity? = reference.get()?.takeUnless { it.isFinishing || it.isDestroyed }
}
