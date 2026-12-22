package com.example.true_travels

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MAPS_CONFIG_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                METHOD_GET_PLACES_API_KEY -> result.success(BuildConfig.MAPS_PLACES_API_KEY)
                else -> result.notImplemented()
            }
        }
    }

    companion object {
        private const val MAPS_CONFIG_CHANNEL = "true_bus/maps_config"
        private const val METHOD_GET_PLACES_API_KEY = "getPlacesApiKey"
    }
}
