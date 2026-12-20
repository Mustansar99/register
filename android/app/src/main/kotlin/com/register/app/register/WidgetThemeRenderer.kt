package com.register.app.register

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.Paint
import android.graphics.RectF

/**
 * Renders theme-authentic widget backgrounds (Saddle Leather stitches,
 * Brushed Steel rivets, Maroon ruled lines, Archival dot-grid, Military hatch).
 */
object WidgetThemeRenderer {
    fun renderCardBackground(
        themeId: String,
        cardBg: Int,
        borderColor: Int,
        inkSecondary: Int
    ): Bitmap {
        val w = 640
        val h = 320
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val radius = when (themeId) {
            "military_log" -> 12f
            "brushed_steel" -> 18f
            else -> 36f
        }

        val rect = RectF(4f, 4f, w - 4f, h - 4f)
        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = cardBg }
        canvas.drawRoundRect(rect, radius, radius, bgPaint)

        // Surface pattern
        val patPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = inkSecondary
            alpha = 26
            strokeWidth = 2f
        }
        when (themeId) {
            "maroon_folio" -> {
                var y = 40f
                while (y < h - 20f) {
                    canvas.drawLine(20f, y, w - 20f, y, patPaint)
                    y += 38f
                }
            }
            "military_log" -> {
                var x = -h.toFloat()
                while (x < w + h) {
                    canvas.drawLine(x, 0f, x + h, h.toFloat(), patPaint)
                    x += 36f
                }
            }
            "brushed_steel" -> {
                val rivetPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = borderColor
                    alpha = 180
                }
                val r = 7f
                canvas.drawCircle(24f, 24f, r, rivetPaint)
                canvas.drawCircle(w - 24f, 24f, r, rivetPaint)
                canvas.drawCircle(24f, h - 24f, r, rivetPaint)
                canvas.drawCircle(w - 24f, h - 24f, r, rivetPaint)
            }
            else -> {
                var y = 28f
                while (y < h - 20f) {
                    var x = 28f
                    while (x < w - 20f) {
                        canvas.drawCircle(x, y, 2.2f, patPaint)
                        x += 28f
                    }
                    y += 28f
                }
            }
        }

        // Outer border
        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = borderColor
            style = Paint.Style.STROKE
            strokeWidth = 5f
        }
        canvas.drawRoundRect(rect, radius, radius, borderPaint)

        // Saddle Leather dashed inner stitch
        if (themeId == "saddle_leather") {
            val stitchRect = RectF(16f, 16f, w - 16f, h - 16f)
            val stitchPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = borderColor
                alpha = 200
                style = Paint.Style.STROKE
                strokeWidth = 3f
                pathEffect = DashPathEffect(floatArrayOf(14f, 10f), 0f)
            }
            canvas.drawRoundRect(stitchRect, (radius - 10f).coerceAtLeast(8f), (radius - 10f).coerceAtLeast(8f), stitchPaint)
        }

        return bmp
    }
}
