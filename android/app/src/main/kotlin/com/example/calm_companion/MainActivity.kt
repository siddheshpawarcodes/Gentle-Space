package com.example.calm_companion

import android.os.Build
import android.os.Bundle
import android.speech.SpeechRecognizer
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // No screenshots, screen recording or app-switcher preview of private text.
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gentle/privacy").setMethodCallHandler { call, result ->
            when (call.method) {
                // Without this the speech plugin silently falls back to an online recogniser.
                "onDeviceSpeech" -> result.success(
                    Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                        SpeechRecognizer.isOnDeviceRecognitionAvailable(this)
                )
                "excludeFromBackup" -> result.success(null) // allowBackup="false" covers Android
                else -> result.notImplemented()
            }
        }
    }
}
