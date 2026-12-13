package com.juanalexisdev.playtier

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Shader
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.io.File
import java.util.Locale

/**
 * Home screen widget: the current track and its like level (FR-21), laid
 * out like the "Now playing" card at the top of Home.
 *
 * The app writes what to show with home_widget (LevelWidgetRepository),
 * including the cover as a file of its disk cache; this only draws it, so
 * it needs no network and keeps the last state if Android closes the app.
 * A tap opens the app on Now Playing.
 */
class LevelWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val label = widgetData.getString("track_label", null).orEmpty()
        val title = widgetData.getString("track_title", null).orEmpty()
        val artists = widgetData.getString("track_artists", null).orEmpty()
        val coverPath = widgetData.getString("cover_path", null).orEmpty()
        val stars = number(widgetData, "level_stars", 0)
        val text = widgetData.getString("level_text", null)
            ?: context.getString(R.string.level_widget_nothing_playing)
        val description = widgetData.getString("level_description", null) ?: text
        val gradientStart = number(widgetData, "color_gradient_start", 0xFF005230.toInt())
        val gradientEnd = number(widgetData, "color_gradient_end", 0xFF0F4D59.toInt())
        val starOn = number(widgetData, "color_star_on", 0xFF7DDBA4.toInt())
        val starOff = number(widgetData, "color_star_off", 0x4D9AF7BE)
        val textColor = number(widgetData, "color_text", 0xFF9AF7BE.toInt())

        val open = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("playtier://widget/now-playing"),
        )
        // Drawn once for all the widgets.
        val gradient = gradient(gradientStart, gradientEnd)
        val cover = cover(coverPath)

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.level_widget)
            views.setOnClickPendingIntent(R.id.level_widget_root, open)
            views.setContentDescription(R.id.level_widget_root, description)
            views.setImageViewBitmap(R.id.level_widget_gradient, gradient)

            // The cover, or a music note like the app's placeholder.
            if (cover != null) {
                views.setImageViewBitmap(R.id.level_widget_cover, cover)
                views.setInt(R.id.level_widget_cover, "setColorFilter", 0)
            } else {
                views.setImageViewResource(
                    R.id.level_widget_cover,
                    R.drawable.level_widget_music_note,
                )
                views.setInt(R.id.level_widget_cover, "setColorFilter", textColor)
            }

            showText(views, R.id.level_widget_label, label.uppercase(Locale.getDefault()), textColor)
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
                showText(views, R.id.level_widget_text, text, textColor)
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

    /**
     * Home's diagonal gradient (top left → bottom right). Small: the
     * ImageView stretches it to the widget's size.
     */
    private fun gradient(start: Int, end: Int): Bitmap {
        val bitmap = Bitmap.createBitmap(GRADIENT_WIDTH, GRADIENT_HEIGHT, Bitmap.Config.ARGB_8888)
        val width = GRADIENT_WIDTH.toFloat()
        val height = GRADIENT_HEIGHT.toFloat()
        val paint = Paint().apply {
            shader = LinearGradient(0f, 0f, width, height, start, end, Shader.TileMode.CLAMP)
        }
        Canvas(bitmap).drawRect(0f, 0f, width, height, paint)
        return bitmap
    }

    /**
     * The cover file, decoded at about [COVER_SIZE] px: widgets have a
     * small memory budget. Null without a file (not downloaded yet, or
     * already removed from the cache).
     */
    private fun cover(path: String): Bitmap? {
        if (path.isEmpty() || !File(path).exists()) return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        var sample = 1
        while (bounds.outWidth / (sample * 2) >= COVER_SIZE &&
            bounds.outHeight / (sample * 2) >= COVER_SIZE
        ) {
            sample *= 2
        }
        return BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample })
    }

    /** Ints over 2^31 (ARGB colors) arrive from Dart as Long. */
    private fun number(prefs: SharedPreferences, key: String, default: Int): Int =
        (prefs.all[key] as? Number)?.toInt() ?: default

    companion object {
        private const val GRADIENT_WIDTH = 200
        private const val GRADIENT_HEIGHT = 100
        private const val COVER_SIZE = 256

        private val STAR_IDS = intArrayOf(
            R.id.level_widget_star_1,
            R.id.level_widget_star_2,
            R.id.level_widget_star_3,
            R.id.level_widget_star_4,
            R.id.level_widget_star_5,
        )
    }
}
