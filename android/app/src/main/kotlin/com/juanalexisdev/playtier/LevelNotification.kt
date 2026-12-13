package com.juanalexisdev.playtier

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import io.flutter.plugin.common.MethodChannel

/**
 * The notification with the current track and its level (FR-22), like the
 * home screen widget: title, artists, cover and stars, with the buttons
 * Lower level, Raise level and Open PlayTier. Visible on the lock screen.
 *
 * Dart decides what it shows (LevelNotificationRepository) through
 * [CHANNEL]; the level buttons go back to Dart through
 * [LevelNotificationReceiver]. It is not a foreground service: when the
 * app's Flutter engine goes away, the notification is removed, because
 * nothing would update it or handle its buttons (FR-22.3).
 */
object LevelNotification {
    const val CHANNEL = "playtier/level_notification"
    const val ACTION_LOWER = "com.juanalexisdev.playtier.LEVEL_LOWER"
    const val ACTION_RAISE = "com.juanalexisdev.playtier.LEVEL_RAISE"

    private const val NOTIFICATION_CHANNEL = "level"
    private const val NOTIFICATION_ID = 2201

    /** Set while the app's Flutter engine runs (MainActivity). */
    var dart: MethodChannel? = null

    fun show(context: Context, args: Map<*, *>) {
        val title = args["title"] as? String ?: ""
        val artists = args["artists"] as? String ?: ""
        val stars = (args["stars"] as? Number)?.toInt() ?: 0
        val text = args["text"] as? String ?: ""
        val levelDescription = args["levelDescription"] as? String ?: text
        val color = (args["color"] as? Number)?.toInt() ?: 0
        val cover = CoverBitmap.decode(args["coverPath"] as? String ?: "")
        // "★★★★☆" in the notification's own text color (light or dark).
        val level = if (stars in 1..5) "★".repeat(stars) + "☆".repeat(5 - stars) else text

        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Creating it again only renames it (app language changes).
            val channel = NotificationChannel(
                NOTIFICATION_CHANNEL,
                args["channelName"] as? String ?: "PlayTier",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, NOTIFICATION_CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setPriority(Notification.PRIORITY_LOW)
        }
        builder
            .setSmallIcon(R.drawable.level_widget_star)
            .setColor(color)
            .setContentTitle(title)
            .setContentText(artists)
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomContentView(
                views(context, R.layout.level_notification, title, artists, null, level, levelDescription),
            )
            .setCustomBigContentView(
                views(context, R.layout.level_notification_big, title, artists, cover, level, levelDescription),
            )
            .setContentIntent(openApp(context))
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setCategory(Notification.CATEGORY_STATUS)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)

        // Only the buttons that change something: no "Lower" at 1 star.
        if (stars in 2..5) {
            builder.addAction(action(context, args["lowerLabel"], change(context, ACTION_LOWER, 1)))
        }
        if (stars in 1..4) {
            builder.addAction(action(context, args["raiseLabel"], change(context, ACTION_RAISE, 2)))
        }
        builder.addAction(action(context, args["openLabel"], openApp(context)))

        manager.notify(NOTIFICATION_ID, builder.build())
    }

    fun hide(context: Context) {
        context.getSystemService(NotificationManager::class.java).cancel(NOTIFICATION_ID)
    }

    /** Collapsed layout ([cover] null) or expanded layout. */
    private fun views(
        context: Context,
        layout: Int,
        title: String,
        artists: String,
        cover: Bitmap?,
        level: String,
        levelDescription: String,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, layout)
        views.setTextViewText(R.id.level_notification_title, title)
        views.setTextViewText(R.id.level_notification_artists, artists)
        views.setViewVisibility(
            R.id.level_notification_artists,
            if (artists.isEmpty()) View.GONE else View.VISIBLE,
        )
        views.setTextViewText(R.id.level_notification_level, level)
        views.setContentDescription(R.id.level_notification_level, levelDescription)
        if (layout == R.layout.level_notification_big) {
            if (cover != null) {
                views.setImageViewBitmap(R.id.level_notification_cover, cover)
                views.setViewVisibility(R.id.level_notification_cover, View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.level_notification_cover, View.GONE)
            }
        }
        return views
    }

    private fun action(context: Context, label: Any?, intent: PendingIntent): Notification.Action =
        Notification.Action.Builder(
            Icon.createWithResource(context, R.drawable.level_widget_star),
            label as? String ?: "",
            intent,
        ).build()

    private fun change(context: Context, action: String, requestCode: Int): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            requestCode,
            Intent(context, LevelNotificationReceiver::class.java).setAction(action),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    /** Same as a tap on the widget: the app on Now Playing. */
    private fun openApp(context: Context): PendingIntent =
        HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("playtier://widget/now-playing"),
        )
}
