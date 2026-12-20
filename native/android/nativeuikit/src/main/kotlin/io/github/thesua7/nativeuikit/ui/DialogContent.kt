package io.github.thesua7.nativeuikit.ui

import android.app.Dialog
import android.content.Context
import android.os.Bundle
import io.github.thesua7.nativeuikit.presenters.ActionSheetContent
import io.github.thesua7.nativeuikit.presenters.AlertContent
import io.github.thesua7.nativeuikit.presenters.TextInputContent

/**
 * Builds one kind of dialog from a [Bundle], so a [NativeDialogFragment] can rebuild it after
 * the activity is recreated. Implementations are stateless objects.
 */
internal interface DialogContent {
    /** Creates the dialog. [deliver] receives the result bundle, or `null` for cancel. */
    fun create(
        context: Context,
        request: Bundle,
        tint: Int?,
        deliver: (Bundle?) -> Unit,
    ): Dialog
}

internal object DialogContents {
    fun forKind(kind: String): DialogContent =
        when (kind) {
            AlertContent.KIND -> AlertContent
            ActionSheetContent.KIND -> ActionSheetContent
            TextInputContent.KIND -> TextInputContent
            else -> error("Unknown dialog kind: $kind")
        }
}
