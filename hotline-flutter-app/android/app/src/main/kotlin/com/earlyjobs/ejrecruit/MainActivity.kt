package com.earlyjobs.ejrecruit

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.widget.Toast
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingTel: String? = null
    private var pendingResult: MethodChannel.Result? = null
    private var waitingForOverlay = false
    private var ignoreNextResume = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.earlyjobs.ejrecruit/dialer",
        )
        CallReturnWatcher.onHangup = { offHookAt, idleAt ->
            channel.invokeMethod(
                "callEnded",
                mapOf("offHookAt" to offHookAt, "idleAt" to idleAt),
            )
        }
        channel.setMethodCallHandler { call, result ->
            if (call.method != "dial") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val tel = call.argument<String>("tel")
            if (tel.isNullOrBlank() || !tel.startsWith("tel:")) {
                result.success("failed")
                return@setMethodCallHandler
            }
            beginDial(tel, result)
        }
    }

    override fun onResume() {
        super.onResume()
        CallReturnWatcher.cancelNotification(this)
        if (ignoreNextResume) {
            ignoreNextResume = false
            return
        }
        if (waitingForOverlay) {
            waitingForOverlay = false
            val tel = pendingTel
            val result = pendingResult
            if (tel != null && result != null) {
                launchDialer(tel, result)
            }
            return
        }
        if (!CallReturnWatcher.sawOffHook) {
            CallReturnWatcher.disarm(this)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_CALL_RETURN) return
        ignoreNextResume = true
        continueDial()
    }

    override fun onDestroy() {
        val result = pendingResult
        pendingResult = null
        pendingTel = null
        result?.success("failed")
        super.onDestroy()
    }

    private fun beginDial(tel: String, result: MethodChannel.Result) {
        pendingTel = tel
        pendingResult = result
        val missing = missingPermissions()
        if (missing.isNotEmpty()) {
            requestPermissions(missing, REQUEST_CALL_RETURN)
            return
        }
        continueDial()
    }

    private fun continueDial() {
        val tel = pendingTel ?: return
        val result = pendingResult ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
            waitingForOverlay = true
            Toast.makeText(
                this,
                "Allow display over other apps so GigKaro Recruit can reopen after the call.",
                Toast.LENGTH_LONG,
            ).show()
            startActivity(
                Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:$packageName"),
                ),
            )
            return
        }
        launchDialer(tel, result)
    }

    private fun launchDialer(tel: String, result: MethodChannel.Result) {
        pendingTel = null
        pendingResult = null
        waitingForOverlay = false
        val intent = Intent(Intent.ACTION_DIAL, Uri.parse(tel))
        if (intent.resolveActivity(packageManager) == null) {
            result.success("unavailable")
            return
        }
        startActivity(intent)
        CallReturnWatcher.arm(this)
        result.success("opened")
    }

    private fun missingPermissions(): Array<String> {
        val missing = mutableListOf<String>()
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_PHONE_STATE)
            != PackageManager.PERMISSION_GRANTED
        ) {
            missing.add(Manifest.permission.READ_PHONE_STATE)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
            != PackageManager.PERMISSION_GRANTED
        ) {
            missing.add(Manifest.permission.POST_NOTIFICATIONS)
        }
        return missing.toTypedArray()
    }

    companion object {
        private const val REQUEST_CALL_RETURN = 4901
    }
}
