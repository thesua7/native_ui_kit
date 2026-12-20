# NativeUIKit uses no reflection. Keep the FileProvider and restorable DialogFragment, which the
# framework instantiates by class name.
-keep class io.github.thesua7.nativeuikit.ui.NativeUIFileProvider { <init>(); }
-keep class io.github.thesua7.nativeuikit.ui.NativeDialogFragment { <init>(); }
