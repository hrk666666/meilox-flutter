package com.meilox.meilox

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.pm.PackageManager
import android.os.Build
import android.provider.MediaStore
import android.provider.MediaStore.Audio.Media as AudioMedia
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

internal class LocalAudioScanner(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(messenger, "com.meilox.meilox/local_audio")
    private val worker = Executors.newSingleThreadExecutor()
    private var pending: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method != "scan") {
                result.notImplemented()
            } else if (pending != null) {
                result.error("busy", null, null)
            } else {
                pending = result
                val permission = if (Build.VERSION.SDK_INT >= 33) {
                    Manifest.permission.READ_MEDIA_AUDIO
                } else {
                    Manifest.permission.READ_EXTERNAL_STORAGE
                }
                if (activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) {
                    query()
                } else {
                    activity.requestPermissions(arrayOf(permission), requestCode)
                }
            }
        }
    }

    fun onPermissionResult(code: Int, grants: IntArray) {
        if (code != requestCode || pending == null) return
        if (grants.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            query()
        } else {
            pending?.error("permission_denied", null, null)
            pending = null
        }
    }

    private fun query() {
        worker.execute {
            try {
                val uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
                val columns = arrayOf(
                    AudioMedia._ID, AudioMedia.TITLE, AudioMedia.ARTIST, AudioMedia.ALBUM, AudioMedia.DURATION,
                )
                val tracks = mutableListOf<Map<String, Any>>()
                activity.contentResolver.query(
                    uri, columns, "${AudioMedia.IS_MUSIC} != 0", null, "${AudioMedia.TITLE} COLLATE NOCASE",
                )?.use { cursor ->
                    while (cursor.moveToNext()) {
                        val id = cursor.getLong(0)
                        tracks += mapOf(
                            "uri" to ContentUris.withAppendedId(uri, id).toString(),
                            "title" to (cursor.getString(1) ?: ""),
                            "artist" to (cursor.getString(2) ?: "").takeUnless { it == "<unknown>" }.orEmpty(),
                            "album" to (cursor.getString(3) ?: "").takeUnless { it == "<unknown>" }.orEmpty(),
                            "duration" to cursor.getLong(4),
                        )
                    }
                }
                activity.runOnUiThread {
                    pending?.success(tracks)
                    pending = null
                }
            } catch (_: SecurityException) {
                activity.runOnUiThread {
                    pending?.error("permission_denied", null, null)
                    pending = null
                }
            } catch (_: Exception) {
                activity.runOnUiThread {
                    pending?.error("scan_failed", null, null)
                    pending = null
                }
            }
        }
    }

    fun detach() {
        channel.setMethodCallHandler(null)
        pending?.error("cancelled", null, null)
        pending = null
        worker.shutdown()
    }

    companion object {
        private const val requestCode = 7431
    }
}
