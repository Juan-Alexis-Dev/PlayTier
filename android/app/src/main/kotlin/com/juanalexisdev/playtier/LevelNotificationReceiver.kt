package com.juanalexisdev.playtier

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * "Lower level" and "Raise level" in the level notification (FR-22.1):
 * passed to Dart, which saves the level. If the app's Flutter engine is
 * gone (Android closed the app), the notification is stale: it is removed.
 */
class LevelNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val change = when (intent.action) {
            LevelNotification.ACTION_LOWER -> "lower"
            LevelNotification.ACTION_RAISE -> "raise"
            else -> return
        }
        val dart = LevelNotification.dart
        if (dart == null) {
            LevelNotification.hide(context)
            return
        }
        dart.invokeMethod("change", change)
    }
}
