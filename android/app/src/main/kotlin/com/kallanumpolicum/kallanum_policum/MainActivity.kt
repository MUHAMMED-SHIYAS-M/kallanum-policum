package com.kallanumpolicum.kallanum_policum

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var hotspotBridge: HotspotBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val bridge = HotspotBridge(this)
        hotspotBridge = bridge

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HotspotBridge.METHOD_CHANNEL
        ).setMethodCallHandler(bridge)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HotspotBridge.NSD_EVENT_CHANNEL
        ).setStreamHandler(bridge)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (hotspotBridge?.onRequestPermissionsResult(requestCode, grantResults) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onDestroy() {
        hotspotBridge?.dispose()
        hotspotBridge = null
        super.onDestroy()
    }
}
