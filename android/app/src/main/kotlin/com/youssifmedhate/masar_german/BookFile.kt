package com.youssifmedhate.masar_german

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.ParcelFileDescriptor
import java.io.ByteArrayOutputStream

/**
 * The level's printed book, as the phone holds it.
 *
 * The app does not ship the PDFs: he already has the delivered books. He points
 * the app at one file per level, once, and this reads the pages of the lesson he
 * is in straight out of that file.
 */
object BookFile {
    private const val STORE = "masar_book"

    fun chosen(context: Context, level: String): String? =
        context.getSharedPreferences(STORE, Context.MODE_PRIVATE).getString(level.uppercase(), null)

    fun remember(context: Context, level: String, uri: Uri, name: String) {
        context.contentResolver.takePersistableUriPermission(
            uri,
            android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION,
        )
        context.getSharedPreferences(STORE, Context.MODE_PRIVATE)
            .edit()
            .putString(level.uppercase(), uri.toString())
            .apply()
        context.getSharedPreferences(STORE, Context.MODE_PRIVATE)
            .edit()
            .putString("${level.uppercase()}_name", name)
            .apply()
    }

    fun name(context: Context, level: String): String? =
        context.getSharedPreferences(STORE, Context.MODE_PRIVATE)
            .getString("${level.uppercase()}_name", null)

    /** Renders pages [start]..[end], counted the way the printed book counts. */
    fun pages(context: Context, level: String, start: Int, end: Int): List<Map<String, Any>> {
        val saved = chosen(context, level) ?: return emptyList()
        val uri = Uri.parse(saved)
        val descriptor: ParcelFileDescriptor = context.contentResolver.openFileDescriptor(uri, "r")
            ?: return emptyList()
        val out = mutableListOf<Map<String, Any>>()
        descriptor.use { file ->
            PdfRenderer(file).use { renderer ->
                val last = minOf(end, renderer.pageCount)
                for (number in maxOf(1, start)..last) {
                    renderer.openPage(number - 1).use { page ->
                        val width = 1100
                        val height = (width.toFloat() * page.height / page.width).toInt()
                        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                        bitmap.eraseColor(Color.WHITE)
                        page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                        val bytes = ByteArrayOutputStream()
                        bitmap.compress(Bitmap.CompressFormat.PNG, 90, bytes)
                        bitmap.recycle()
                        out.add(mapOf("number" to number, "png" to bytes.toByteArray()))
                    }
                }
            }
        }
        return out
    }
}
