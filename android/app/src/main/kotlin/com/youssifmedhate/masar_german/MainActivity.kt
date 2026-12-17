package com.youssifmedhate.masar_german

import android.content.ContentValues
import android.media.MediaPlayer
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Two small bridges the app needs and does not want a whole plugin for:
 * playing back the voice recording, and saving the progress file where the
 * phone's file manager can see it.
 */
class MainActivity : FlutterActivity() {
    private var player: MediaPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "masar/player")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("no_path", "No file path given", null)
                            return@setMethodCallHandler
                        }
                        try {
                            player?.release()
                            player = MediaPlayer().apply {
                                setDataSource(path)
                                setOnCompletionListener { it.release() }
                                prepare()
                                start()
                            }
                            result.success(true)
                        } catch (error: Exception) {
                            player = null
                            result.error("play_failed", error.message, null)
                        }
                    }
                    "stop" -> {
                        try {
                            player?.release()
                        } catch (_: Exception) {
                        }
                        player = null
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "masar/files")
            .setMethodCallHandler { call, result ->
                if (call.method != "saveProgress") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val name = call.argument<String>("name")
                val text = call.argument<String>("text")
                if (name == null || text == null) {
                    result.error("no_content", "Nothing to save", null)
                    return@setMethodCallHandler
                }
                try {
                    result.success(saveToDownloads(name, text))
                } catch (error: Exception) {
                    result.error("save_failed", error.message, null)
                }
            }
    }

    /** Saves [text] into the phone's Downloads folder and returns where it went. */
    private fun saveToDownloads(name: String, text: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, name)
                put(MediaStore.Downloads.MIME_TYPE, "application/json")
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val resolver = applicationContext.contentResolver
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Could not create the file")
            resolver.openOutputStream(uri)?.use { it.write(text.toByteArray()) }
            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            return "Downloads/$name"
        }
        val dir = Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_DOWNLOADS,
        )
        if (!dir.exists()) dir.mkdirs()
        val file = File(dir, name)
        file.writeText(text)
        return file.absolutePath
    }

    override fun onDestroy() {
        try {
            player?.release()
        } catch (_: Exception) {
        }
        player = null
        super.onDestroy()
    }
}
