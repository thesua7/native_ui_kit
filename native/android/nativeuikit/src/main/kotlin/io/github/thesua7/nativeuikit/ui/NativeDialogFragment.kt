package io.github.thesua7.nativeuikit.ui

import android.app.Dialog
import android.content.DialogInterface
import android.os.Bundle
import androidx.appcompat.app.AppCompatDialogFragment
import androidx.core.os.bundleOf
import io.github.thesua7.nativeuikit.model.Appearance
import io.github.thesua7.nativeuikit.model.NativeUITheme

/**
 * Hosts a [DialogContent] so the dialog survives configuration changes. The result goes back
 * through the Fragment Result API under the fragment's tag.
 */
internal class NativeDialogFragment : AppCompatDialogFragment() {
    private var delivered = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        delivered = savedInstanceState?.getBoolean(KEY_DELIVERED) ?: false
    }

    override fun onCreateDialog(savedInstanceState: Bundle?): Dialog {
        val args = requireArguments()
        val theme = readTheme(args)
        val context = ThemedContext.wrap(requireActivity(), theme)
        val request = args.getBundle(ARG_REQUEST) ?: Bundle.EMPTY
        return DialogContents.forKind(args.getString(ARG_KIND).orEmpty()).create(context, request, theme.tintColor, ::deliver)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBoolean(KEY_DELIVERED, delivered)
    }

    override fun onCancel(dialog: DialogInterface) {
        super.onCancel(dialog)
        deliver(null)
    }

    private fun deliver(result: Bundle?) {
        if (delivered) return
        delivered = true
        val key = tag ?: return
        parentFragmentManager.setFragmentResult(key, bundleOf(RESULT_VALUE to result))
        if (!isStateSaved) dismissAllowingStateLoss()
    }

    companion object {
        const val RESULT_VALUE = "value"
        private const val ARG_KIND = "kind"
        private const val ARG_REQUEST = "request"
        private const val ARG_TINT = "tint"
        private const val ARG_APPEARANCE = "appearance"
        private const val KEY_DELIVERED = "delivered"

        fun newInstance(
            kind: String,
            request: Bundle,
            theme: NativeUITheme,
        ): NativeDialogFragment =
            NativeDialogFragment().apply {
                arguments =
                    bundleOf(
                        ARG_KIND to kind,
                        ARG_REQUEST to request,
                        ARG_APPEARANCE to theme.appearance.name,
                    ).apply { theme.tintColor?.let { putInt(ARG_TINT, it) } }
            }

        private fun readTheme(args: Bundle): NativeUITheme {
            val tint = if (args.containsKey(ARG_TINT)) args.getInt(ARG_TINT) else null
            val appearance = Appearance.entries.firstOrNull { it.name == args.getString(ARG_APPEARANCE) } ?: Appearance.SYSTEM
            return NativeUITheme(tint, appearance)
        }
    }
}
