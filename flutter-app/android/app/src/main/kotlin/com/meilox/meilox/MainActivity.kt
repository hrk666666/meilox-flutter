package com.meilox.meilox

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var playbackBridge: AndroidPlaybackBridge? = null
    private var localScanner: LocalAudioScanner? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        playbackBridge = AndroidPlaybackBridge(applicationContext, messenger)
        localScanner = LocalAudioScanner(this, messenger)
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, grants: IntArray) {
        super.onRequestPermissionsResult(code, permissions, grants)
        localScanner?.onPermissionResult(code, grants)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        localScanner?.detach()
        localScanner = null
        playbackBridge?.detach()
        playbackBridge = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
