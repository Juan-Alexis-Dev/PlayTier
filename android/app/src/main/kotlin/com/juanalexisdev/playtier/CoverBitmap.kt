package com.juanalexisdev.playtier

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import java.io.File

/** Covers from the app's disk cache, for the widget and the notification. */
object CoverBitmap {
    private const val SIZE = 256

    /**
     * The cover file, decoded at about [SIZE] px: widgets and notifications
     * have a small memory budget. Null without a file (not downloaded yet,
     * or already removed from the cache).
     */
    fun decode(path: String): Bitmap? {
        if (path.isEmpty() || !File(path).exists()) return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        var sample = 1
        while (bounds.outWidth / (sample * 2) >= SIZE &&
            bounds.outHeight / (sample * 2) >= SIZE
        ) {
            sample *= 2
        }
        return BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample })
    }
}
