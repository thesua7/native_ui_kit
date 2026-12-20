package io.github.thesua7.nativeuikit.presenters

import io.github.thesua7.nativeuikit.core.Dismissible
import io.github.thesua7.nativeuikit.model.ActionSheetRequest
import io.github.thesua7.nativeuikit.model.TextInputRequest

/** Shows action sheets as a Material 3 `BottomSheetDialog`. */
public class ActionSheetPresenter : ModalPresenter<ActionSheetRequest, Int> {
    override fun present(
        scope: PresentationScope,
        request: ActionSheetRequest,
        done: (Int?) -> Unit,
    ): Dismissible =
        scope.dialogs.show(scope.activity, ActionSheetContent.KIND, ActionSheetContent.toBundle(request), scope.theme) {
            done(ActionSheetContent.resultOf(it))
        }
}

/** Shows text input with `MaterialAlertDialogBuilder` and a `TextInputLayout`. */
public class TextInputPresenter : ModalPresenter<TextInputRequest, String> {
    override fun present(
        scope: PresentationScope,
        request: TextInputRequest,
        done: (String?) -> Unit,
    ): Dismissible =
        scope.dialogs.show(scope.activity, TextInputContent.KIND, TextInputContent.toBundle(request), scope.theme) {
            done(TextInputContent.resultOf(it))
        }
}
