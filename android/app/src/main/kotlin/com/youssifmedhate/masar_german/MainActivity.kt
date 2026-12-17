package com.youssifmedhate.masar_german

import android.media.MediaPlayer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Plays back the voice recording of the speaking task with the phone's own
 * MediaPlayer, so the app does not have to ship a whole media library for one
 * short clip.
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
