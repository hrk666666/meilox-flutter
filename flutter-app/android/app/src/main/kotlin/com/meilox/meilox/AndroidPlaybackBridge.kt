package com.meilox.meilox

import android.content.ComponentName
import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import com.google.common.util.concurrent.ListenableFuture
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

internal class AndroidPlaybackBridge(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, Player.Listener {
    private val channel = MethodChannel(messenger, "com.meilox.meilox/playback")
    private val handler = Handler(Looper.getMainLooper())
    private var future: ListenableFuture<MediaController>? = null
    private var controller: MediaController? = null
    private var detached = false

    private val tick = object : Runnable {
        override fun run() {
            sendState()
            if (controller?.isPlaying == true) handler.postDelayed(this, 250L)
        }
    }

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "connect") {
            connect(result)
            return
        }
        val player = controller
        if (player == null) {
            result.error("disconnected", "Android media session is unavailable", null)
            return
        }
        when (call.method) {
            "load" -> load(player, call, result)
            "play" -> {
                player.play()
                result.success(null)
            }
            "pause" -> {
                player.pause()
                result.success(null)
            }
            "seek" -> {
                player.seekTo((call.argument<Number>("milliseconds")?.toLong() ?: 0L).coerceAtLeast(0L))
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun connect(result: MethodChannel.Result) {
        if (controller?.isConnected == true) {
            result.success(true)
            return
        }
        val pending = future ?: MediaController.Builder(
            context,
            SessionToken(context, ComponentName(context, PlaybackService::class.java)),
        ).setListener(object : MediaController.Listener {
            override fun onDisconnected(disconnected: MediaController) {
                if (controller === disconnected) {
                    disconnected.removeListener(this@AndroidPlaybackBridge)
                    controller = null
                    future = null
                    handler.removeCallbacks(tick)
                    channel.invokeMethod("disconnected", null)
                }
            }
        }).buildAsync().also { future = it }

        pending.addListener({
            if (detached) {
                result.success(false)
            } else {
                try {
                    val connection = pending.get()
                    if (controller !== connection) {
                        controller = connection
                        connection.addListener(this)
                    }
                    result.success(connection.isConnected)
                    sendState()
                } catch (_: Exception) {
                    if (future === pending) future = null
                    result.success(false)
                }
            }
        }, ContextCompat.getMainExecutor(context))
    }

    private fun load(player: MediaController, call: MethodCall, result: MethodChannel.Result) {
        val url = call.argument<String>("url")?.let(Uri::parse)
        val token = call.argument<Number>("token")
        if (url == null || url.scheme !in listOf("https", "http", "content", "file") || token == null) {
            result.success(false)
            return
        }
        val metadata = MediaMetadata.Builder()
            .setTitle(call.argument<String>("title"))
            .setArtist(call.argument<String>("artist"))
            .setAlbumTitle(call.argument<String>("album"))
            .setArtworkUri(call.argument<String>("artworkUrl")?.let(Uri::parse))
            .build()
        val item = MediaItem.Builder().setUri(url).setMediaId(token.toString())
            .setMediaMetadata(metadata).build()
        player.playWhenReady = call.argument<Boolean>("autoplay") == true
        player.setMediaItem(item)
        player.prepare()
        result.success(true)
    }

    override fun onEvents(player: Player, events: Player.Events) {
        handler.removeCallbacks(tick)
        tick.run()
    }

    override fun onPlaybackStateChanged(playbackState: Int) {
        if (playbackState == Player.STATE_ENDED) {
            channel.invokeMethod("ended", controller?.currentMediaItem?.mediaId)
        }
    }

    override fun onPlayerError(error: PlaybackException) {
        channel.invokeMethod("failed", controller?.currentMediaItem?.mediaId)
    }

    private fun sendState() {
        val player = controller ?: return
        channel.invokeMethod(
            "state",
            mapOf(
                "token" to player.currentMediaItem?.mediaId,
                "position" to player.currentPosition,
                "duration" to player.duration.takeIf { it != C.TIME_UNSET && it >= 0 },
                "playing" to (player.playWhenReady && player.playbackState != Player.STATE_ENDED),
            ),
        )
    }

    fun detach() {
        detached = true
        handler.removeCallbacks(tick)
        channel.setMethodCallHandler(null)
        controller?.removeListener(this)
        future?.let(MediaController::releaseFuture)
        controller = null
        future = null
    }
}
