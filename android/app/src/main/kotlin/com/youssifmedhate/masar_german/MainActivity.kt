package com.youssifmedhate.masar_german

import android.content.ContentValues
import android.content.Intent
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.content.FileProvider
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
    private var notificationChannel: MethodChannel? = null
    private var pendingPermission: MethodChannel.Result? = null
    private var pendingOpen: MethodChannel.Result? = null
    private var pendingBook: MethodChannel.Result? = null
    private var pendingShare: MethodChannel.Result? = null
    private var pendingBookLevel: String = "A1"

    /** What a notification tap asked the app to open, handed to Dart once. */
    private var launchTarget: String? = null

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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "masar/notifications")
            .also { notificationChannel = it }
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(status())
                    "takeTarget" -> {
                        val target = launchTarget
                        launchTarget = null
                        result.success(target)
                    }
                    "enable" -> {
                        val hour = call.argument<Int>("hour") ?: 20
                        val minute = call.argument<Int>("minute") ?: 0
                        result.success(Reminder.enable(this, hour, minute))
                    }
                    "setTime" -> {
                        val hour = call.argument<Int>("hour") ?: 20
                        val minute = call.argument<Int>("minute") ?: 0
                        Reminder.setTime(this, hour, minute)
                        result.success(Reminder.mode(this))
                    }
                    "disable" -> {
                        Reminder.disable(this)
                        result.success("off")
                    }
                    "fireNow" -> {
                        Reminder.show(this)
                        result.success(true)
                    }
                    "requestPermission" -> askForNotifications(result)
                    "requestExact" -> {
                        if (Build.VERSION.SDK_INT >= 31) {
                            try {
                                startActivity(
                                    Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
                                        .setData(Uri.parse("package:$packageName"))
                                )
                            } catch (_: Exception) {
                            }
                        }
                        result.success(true)
                    }
                    "requestBattery" -> {
                        if (Build.VERSION.SDK_INT >= 23) {
                            try {
                                startActivity(
                                    Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                                        .setData(Uri.parse("package:$packageName"))
                                )
                            } catch (_: Exception) {
                            }
                        }
                        result.success(true)
                    }
                    "openSettings" -> {
                        try {
                            startActivity(
                                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            )
                        } catch (_: Exception) {
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "masar/book")
            .setMethodCallHandler { call, result ->
                val level = call.argument<String>("level") ?: ""
                when (call.method) {
                    "chosen" -> result.success(BookFile.name(this, level))
                    "pick" -> {
                        if (pendingBook != null) {
                            result.error("busy", "A picker is already open", null)
                            return@setMethodCallHandler
                        }
                        pendingBook = result
                        pendingBookLevel = level
                        try {
                            startActivityForResult(
                                Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                    addCategory(Intent.CATEGORY_OPENABLE)
                                    type = "application/pdf"
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                                },
                                9003
                            )
                        } catch (error: Exception) {
                            pendingBook = null
                            result.error("no_picker", error.message, null)
                        }
                    }
                    "pages" -> {
                        val start = call.argument<Int>("start") ?: 1
                        val end = call.argument<Int>("end") ?: start
                        try {
                            result.success(BookFile.pages(this, level, start, end))
                        } catch (error: Exception) {
                            result.error("render_failed", error.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "masar/files")
            .setMethodCallHandler { call, result ->
                if (call.method == "openProgress") {
                    if (pendingOpen != null) {
                        result.error("busy", "A picker is already open", null)
                        return@setMethodCallHandler
                    }
                    pendingOpen = result
                    try {
                        startActivityForResult(
                            Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "*/*"
                            },
                            9002
                        )
                    } catch (error: Exception) {
                        pendingOpen = null
                        result.error("no_picker", error.message, null)
                    }
                    return@setMethodCallHandler
                }
                if (call.method == "shareBackup") {
                    val name = call.argument<String>("name")
                    val text = call.argument<String>("text")
                    if (name == null || text == null) {
                        result.error("no_content", "Nothing to share", null)
                        return@setMethodCallHandler
                    }
                    if (pendingShare != null) {
                        result.error("busy", "A share sheet is already open", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val dir = File(cacheDir, "masar").apply { mkdirs() }
                        val file = File(dir, name)
                        file.writeText(text)
                        val uri = FileProvider.getUriForFile(
                            this,
                            "$packageName.backups",
                            file,
                        )
                        pendingShare = result
                        startActivityForResult(
                            Intent.createChooser(
                                Intent(Intent.ACTION_SEND).apply {
                                    type = "application/json"
                                    putExtra(Intent.EXTRA_STREAM, uri)
                                    putExtra(Intent.EXTRA_SUBJECT, name)
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                },
                                "نسخة احتياطية",
                            ),
                            9004,
                        )
                    } catch (error: Exception) {
                        pendingShare = null
                        result.error("share_failed", error.message, null)
                    }
                    return@setMethodCallHandler
                }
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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "masar/backup")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Whether the phone's own Google backup is switched on,
                    // read from the system setting. The app can see the switch
                    // but cannot start a backup or say when the last one ran,
                    // so it never claims either.
                    "status" -> {
                        val enabled = try {
                            Settings.Secure.getInt(
                                contentResolver,
                                "backup_enabled",
                                0,
                            ) == 1
                        } catch (_: Exception) {
                            false
                        }
                        result.success(
                            mapOf(
                                "auto" to enabled,
                                "sdk" to Build.VERSION.SDK_INT,
                            )
                        )
                    }
                    else -> result.notImplemented()
                }
            }

    }

    /** The reminder's real state, so the settings screen never guesses. */

    /** The file's own name, so the app can say which book it is holding. */
    private fun displayName(uri: Uri): String {
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val index = cursor.getColumnIndex(android.provider.OpenableColumns.DISPLAY_NAME)
            if (index >= 0 && cursor.moveToFirst()) {
                return cursor.getString(index)
            }
        }
        return uri.lastPathSegment ?: "book.pdf"
    }

    private fun status(): Map<String, Any> = mapOf(
        "enabled" to Reminder.enabled(this),
        "mode" to Reminder.mode(this),
        "hour" to Reminder.hour(this),
        "minute" to Reminder.minute(this),
        "permission" to Reminder.canPost(this),
        "exact" to Reminder.canExact(this),
        "battery" to Reminder.ignoringBattery(this),
        "sdk" to Build.VERSION.SDK_INT,
    )

    private fun askForNotifications(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 33 || Reminder.canPost(this)) {
            result.success(Reminder.canPost(this))
            return
        }
        if (pendingPermission != null) {
            result.success(false)
            return
        }
        pendingPermission = result
        requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"), 9001)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 9001) return
        val granted = Reminder.canPost(this)
        pendingPermission?.success(granted)
        pendingPermission = null
        if (granted && Reminder.enabled(this)) Reminder.apply(this)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == 9003) {
            val result = pendingBook
            pendingBook = null
            val uri = data?.data
            if (result == null) {
                super.onActivityResult(requestCode, resultCode, data)
                return
            }
            if (resultCode != RESULT_OK || uri == null) {
                result.success(null)
                return
            }
            try {
                val level = pendingBookLevel
                val name = displayName(uri)
                BookFile.remember(this, level, uri, name)
                result.success(name)
            } catch (error: Exception) {
                result.error("save_failed", error.message, null)
            }
            return
        }
        if (requestCode == 9004) {
            val result = pendingShare
            pendingShare = null
            if (result == null) {
                super.onActivityResult(requestCode, resultCode, data)
                return
            }
            // RESULT_OK means the app he picked took the file. Anything else
            // means he backed out, and then no copy left the phone.
            result.success(resultCode == RESULT_OK)
            return
        }
        if (requestCode == 9002) {
            val result = pendingOpen
            pendingOpen = null
            val uri = data?.data
            if (result == null) {
                super.onActivityResult(requestCode, resultCode, data)
                return
            }
            if (resultCode != RESULT_OK || uri == null) {
                result.success(null)
                return
            }
            try {
                val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                if (bytes == null) {
                    result.error("read_failed", "The file could not be read", null)
                } else if (bytes.size > 4_000_000) {
                    result.error("too_big", "That file is too large", null)
                } else {
                    result.success(String(bytes, Charsets.UTF_8))
                }
            } catch (error: Exception) {
                result.error("read_failed", error.message, null)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        readTarget(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        readTarget(intent)
        notificationChannel?.invokeMethod("openTarget", launchTarget)
    }

    private fun readTarget(intent: Intent?) {
        val target = intent?.getStringExtra("masar_target")
        if (target != null) launchTarget = target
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
