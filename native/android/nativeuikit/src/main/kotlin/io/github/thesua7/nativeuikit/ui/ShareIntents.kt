package io.github.thesua7.nativeuikit.ui

import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.webkit.MimeTypeMap
import androidx.core.content.FileProvider
import io.github.thesua7.nativeuikit.model.ShareRequest
import java.io.File
import java.util.UUID

/** Builds share intents. Files outside the app's cache/files folders are copied into the cache first. */
internal object ShareIntents {
    private const val SHARE_DIR = "nativeuikit_share"

    fun build(
        context: Context,
        request: ShareRequest,
    ): Intent {
        val uris = request.files.map { uriFor(context, File(it)) }
        val text = listOfNotNull(request.text?.takeIf { it.isNotBlank() }, request.url?.takeIf { it.isNotBlank() }).joinToString("\n")
        val intent =
            when {
                uris.size > 1 -> Intent(Intent.ACTION_SEND_MULTIPLE).putParcelableArrayListExtra(Intent.EXTRA_STREAM, ArrayList(uris))
                uris.size == 1 -> Intent(Intent.ACTION_SEND).putExtra(Intent.EXTRA_STREAM, uris.first())
                else -> Intent(Intent.ACTION_SEND)
            }
        intent.type = if (uris.isEmpty()) "text/plain" else request.mimeType ?: mimeType(request.files)
        if (text.isNotEmpty()) intent.putExtra(Intent.EXTRA_TEXT, text)
        request.subject?.let { intent.putExtra(Intent.EXTRA_SUBJECT, it) }
        if (uris.isNotEmpty()) {
            val clip = ClipData.newRawUri(null, uris.first())
            uris.drop(1).forEach { clip.addItem(ClipData.Item(it)) }
            intent.clipData = clip
            intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        return intent
    }

    /** Removes copies made for earlier shares. */
    fun clearCopies(context: Context) {
        File(context.cacheDir, SHARE_DIR).deleteRecursively()
    }

    private fun uriFor(
        context: Context,
        file: File,
    ): Uri {
        val canonical = file.canonicalFile
        val shareable =
            if (isInside(canonical, context.cacheDir) ||
                isInside(canonical, context.filesDir)
            ) {
                canonical
            } else {
                copy(context, canonical)
            }
        return FileProvider.getUriForFile(context, "${context.packageName}.nativeuikit.fileprovider", shareable)
    }

    private fun isInside(
        file: File,
        dir: File,
    ): Boolean = file.path.startsWith(dir.canonicalPath + File.separator)

    private fun copy(
        context: Context,
        file: File,
    ): File {
        val target = File(File(File(context.cacheDir, SHARE_DIR), UUID.randomUUID().toString()), file.name)
        target.parentFile?.mkdirs()
        return file.copyTo(target)
    }

    private fun mimeType(paths: List<String>): String {
        val types = paths.map { MimeTypeMap.getSingleton().getMimeTypeFromExtension(File(it).extension.lowercase()) ?: "*/*" }.distinct()
        return when {
            types.size == 1 -> types.first()
            types.map { it.substringBefore('/') }.distinct().size == 1 -> types.first().substringBefore('/') + "/*"
            else -> "*/*"
        }
    }
}
