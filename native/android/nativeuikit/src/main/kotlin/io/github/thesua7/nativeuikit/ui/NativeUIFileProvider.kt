package io.github.thesua7.nativeuikit.ui

import androidx.core.content.FileProvider

/** The library's own FileProvider, so it never clashes with the host app's provider. */
public class NativeUIFileProvider : FileProvider()
