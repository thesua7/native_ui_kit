package io.github.thesua7.nativeuikit.presenters

import io.github.thesua7.nativeuikit.core.Dismissible
import io.github.thesua7.nativeuikit.model.AlertRequest

/** Shows alerts with `MaterialAlertDialogBuilder`. */
public class AlertPresenter : ModalPresenter<AlertRequest, Int> {
    override fun present(
        scope: PresentationScope,
        request: AlertRequest,
        done: (Int?) -> Unit,
    ): Dismissible =
        scope.dialogs.show(scope.activity, AlertContent.KIND, AlertContent.toBundle(request), scope.theme) {
            done(AlertContent.resultOf(it))
        }
}
