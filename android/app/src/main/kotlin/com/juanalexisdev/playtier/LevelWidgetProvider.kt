package com.juanalexisdev.playtier

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.content.res.ColorStateList
import android.net.Uri
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Home screen widget: the current track and its like level (FR-21).
 *
 * The app writes what to show with home_widget (LevelWidgetRepository);
 * this only draws it, so it needs no network and keeps the last state if
 * Android closes the app. A tap opens the app on Now Playing.
 */
class LevelWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val title = widgetData.getString("track_title", null).orEmpty()
        val artists = widgetData.getString("track_artists", null).orEmpty()
        val stars = number(widgetData, "level_stars", 0)
        val text = widgetData.getString("level_text", null)
            ?: context.getString(R.string.level_widget_nothing_playing)
        val description = widgetData.getString("level_description", null) ?: text
        val background = number(widgetData, "color_background", 0xFF1E2421.toInt())
        val starOn = number(widgetData, "color_star_on", 0xFF7DDBA4.toInt())
        val starOff = number(widgetData, "color_star_off", 0xFF404943.toInt())
        val textColor = number(widgetData, "color_text", 0xFFDEE4DD.toInt())

        val open = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("playtier://widget/now-playing"),
        )

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.level_widget)
            views.setOnClickPendingIntent(R.id.level_widget_root, open)
            views.setContentDescription(R.id.level_widget_root, description)

            // Rounded background in the theme's color (tint from Android 12;
            // before, the default color of the drawable).
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                views.setColorStateList(
                    R.id.level_widget_root,
                    "setBackgroundTintList",
                    ColorStateList.valueOf(background),
                )
            }

            // The song playing, when there is one.
            showText(views, R.id.level_widget_title, title, textColor)
            showText(views, R.id.level_widget_artists, artists, textColor)

            if (stars in 1..5) {
                views.setViewVisibility(R.id.level_widget_stars, View.VISIBLE)
                views.setViewVisibility(R.id.level_widget_text, View.GONE)
                STAR_IDS.forEachIndexed { index, starId ->
                    views.setInt(
                        starId,
                        "setColorFilter",
                        if (index < stars) starOn else starOff,
                    )
                }
            } else {
                views.setViewVisibility(R.id.level_widget_stars, View.GONE)
                views.setViewVisibility(R.id.level_widget_text, View.VISIBLE)
                views.setTextViewText(R.id.level_widget_text, text)
                views.setTextColor(R.id.level_widget_text, textColor)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    /** Shows [text] in [viewId], or hides the view when it is empty. */
    private fun showText(views: RemoteViews, viewId: Int, text: String, color: Int) {
        if (text.isEmpty()) {
            views.setViewVisibility(viewId, View.GONE)
            return
        }
        views.setViewVisibility(viewId, View.VISIBLE)
        views.setTextViewText(viewId, text)
        views.setTextColor(viewId, color)
    }

    /** Ints over 2^31 (ARGB colors) arrive from Dart as Long. */
    private fun number(prefs: SharedPreferences, key: String, default: Int): Int =
        (prefs.all[key] as? Number)?.toInt() ?: default

    companion object {
        private val STAR_IDS = intArrayOf(
            R.id.level_widget_star_1,
            R.id.level_widget_star_2,
            R.id.level_widget_star_3,
            R.id.level_widget_star_4,
            R.id.level_widget_star_5,
        )
    }
}
