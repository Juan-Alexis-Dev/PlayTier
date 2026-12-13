package com.juanalexisdev.playtier

import android.Manifest
import android.app.NotificationManager
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    /** The pending "requestPermission" call while Android's dialog is open. */
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Level notification (FR-22).
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LevelNotification.CHANNEL)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "show" -> {
                    LevelNotification.show(this, call.arguments as Map<*, *>)
                    result.success(null)
                }
                "hide" -> {
                    LevelNotification.hide(this)
                    result.success(null)
                }
                "requestPermission" -> requestNotificationPermission(result)
                else -> result.notImplemented()
            }
        }
        LevelNotification.dart = channel
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        // Nothing would update the notification or handle its buttons.
        LevelNotification.dart = null
        LevelNotification.hide(this)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        ) {
            // Before Android 13 there is no dialog; the user may still have
            // turned off the app's notifications.
            result.success(getSystemService(NotificationManager::class.java).areNotificationsEnabled())
            return
        }
        permissionResult?.success(false)
        permissionResult = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), NOTIFICATION_PERMISSION)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != NOTIFICATION_PERMISSION) return
        permissionResult?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        permissionResult = null
    }

    companion object {
        private const val NOTIFICATION_PERMISSION = 2201
    }
}
