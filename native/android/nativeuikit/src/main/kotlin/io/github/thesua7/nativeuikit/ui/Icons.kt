package io.github.thesua7.nativeuikit.ui

import android.content.Context
import android.graphics.drawable.Drawable
import androidx.core.content.ContextCompat

/** Resolves an icon given by drawable resource name in the host app. */
internal object Icons {
    fun drawable(
        context: Context,
        name: String?,
    ): Drawable? {
        val id = if (name.isNullOrEmpty()) 0 else context.resources.getIdentifier(name, "drawable", context.packageName)
        return if (id == 0) null else ContextCompat.getDrawable(context, id)?.mutate()
    }
}
