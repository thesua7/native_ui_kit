package io.github.thesua7.nativeuikit.model

/**
 * A rectangle in the host window's coordinate space, in density-independent pixels (the same
 * unit as Flutter logical pixels). Used to anchor menus and popovers to a widget.
 */
public data class AnchorRect(
    public val x: Double,
    public val y: Double,
    public val width: Double,
    public val height: Double,
) {
    internal fun validate() {
        Validation.require(width >= 0 && height >= 0 && x.isFinite() && y.isFinite()) {
            "Anchor rectangles need finite coordinates and a non-negative size."
        }
    }
}

/**
 * A choice in an action sheet or menu.
 *
 * @property icon drawable resource name in the host app (Android) or SF Symbol name (iOS).
 */
public data class MenuItem(
    public val title: String,
    public val icon: String? = null,
    public val isDestructive: Boolean = false,
)

/** An action sheet. Completes with the chosen item's index, or `null` for cancel. */
public data class ActionSheetRequest(
    public val title: String? = null,
    public val message: String? = null,
    public val items: List<MenuItem>,
    /** Cancel button title; `null` uses the localized "Cancel". */
    public val cancelTitle: String? = null,
    /** Used for popover placement on iPad; ignored by the Android bottom sheet. */
    public val anchor: AnchorRect? = null,
) {
    /** Throws [io.github.thesua7.nativeuikit.core.NativeUIException] if the request is invalid. */
    public fun validate() {
        Validation.menuItems(items)
        anchor?.validate()
    }
}

/** A menu anchored to a rectangle. Completes with the chosen index, or `null` when dismissed. */
public data class ContextMenuRequest(
    public val items: List<MenuItem>,
    public val anchor: AnchorRect,
) {
    /** Throws [io.github.thesua7.nativeuikit.core.NativeUIException] if the request is invalid. */
    public fun validate() {
        Validation.menuItems(items)
        anchor.validate()
    }
}
