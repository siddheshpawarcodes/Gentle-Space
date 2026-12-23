package com.example.calm_companion

import android.app.KeyguardManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.hardware.biometrics.BiometricManager.Authenticators
import android.hardware.biometrics.BiometricPrompt
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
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
                "keepAwake" -> {
                    if (call.arguments == true) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    result.success(null)
                }
                // Only fills in the number; the person presses call.
                "dial" -> try {
                    startActivity(Intent(Intent.ACTION_DIAL, Uri.parse("tel:${call.arguments}")))
                    result.success(null)
                } catch (e: ActivityNotFoundException) {
                    result.error("no-dialler", null, null)
                }
                "share" -> {
                    // shortcut: an intent holds about 500 KB of text; write a file if journals outgrow that.
                    val send = Intent(Intent.ACTION_SEND).setType("text/plain")
                        .putExtra(Intent.EXTRA_TEXT, call.arguments as String)
                    startActivity(Intent.createChooser(send, "Save a copy"))
                    result.success(null)
                }
                "canLock" -> result.success(getSystemService(KeyguardManager::class.java).isDeviceSecure)
                "unlock" -> unlock(result)
                else -> result.notImplemented()
            }
        }
    }

    private fun unlock(result: MethodChannel.Result) {
        BiometricPrompt.Builder(this)
            .setTitle("Unlock Gentle Space")
            .setAllowedAuthenticators(Authenticators.BIOMETRIC_WEAK or Authenticators.DEVICE_CREDENTIAL)
            .build()
            .authenticate(CancellationSignal(), mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult) = result.success(true)
                override fun onAuthenticationError(code: Int, message: CharSequence) = result.success(false)
            })
    }
}
