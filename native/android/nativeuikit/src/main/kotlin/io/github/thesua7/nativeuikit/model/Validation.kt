package io.github.thesua7.nativeuikit.model

import io.github.thesua7.nativeuikit.core.NativeUIException

internal object Validation {
    fun require(
        condition: Boolean,
        message: () -> String,
    ) {
        if (!condition) throw NativeUIException.invalid(message())
    }

    fun actions(actions: List<DialogAction>) {
        require(actions.none { it.title.isBlank() }) { "Action titles must not be empty." }
        require(actions.count { it.style == ActionStyle.CANCEL } <= 1) { "Only one cancel action is allowed." }
    }

    fun menuItems(items: List<MenuItem>) {
        require(items.isNotEmpty()) { "At least one item is required." }
        require(items.none { it.title.isBlank() }) { "Item titles must not be empty." }
    }
}
