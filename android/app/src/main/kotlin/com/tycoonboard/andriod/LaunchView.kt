package com.tycoonboard.andriod

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.os.Build
import android.view.View
import android.view.WindowInsets
import kotlin.math.min

/** The first frame of `SplashPage` in Flutter; keep their layouts the same. */
@SuppressLint("ViewConstructor")
class LaunchView(context: Context, private val onDrawn: () -> Unit) : View(context) {
    private val scene = load(R.drawable.launch_scene)
    private val title = load(R.drawable.launch_title)
    private val board = load(R.drawable.launch_board)
    private val paint = Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG)

    private var insetTop = 0
    private var insetBottom = 0
    private var isDrawn = false

    private fun load(id: Int): Bitmap = BitmapFactory.decodeResource(resources, id)

    override fun onApplyWindowInsets(insets: WindowInsets): WindowInsets {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bars = insets.getInsets(
                WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout(),
            )
            insetTop = bars.top
            insetBottom = bars.bottom
        } else {
            @Suppress("DEPRECATION")
            insetTop = insets.systemWindowInsetTop
            @Suppress("DEPRECATION")
            insetBottom = insets.systemWindowInsetBottom
        }
        invalidate()
        return insets
    }

    override fun onDraw(canvas: Canvas) {
        val dp = resources.displayMetrics.density
        val w = width.toFloat()
        val h = height.toFloat()
        canvas.drawBitmap(scene, null, RectF(0f, 0f, w, h), paint)

        val contentWidth = min(w - 32 * dp, 520 * dp)
        val left = (w - contentWidth) / 2
        val titleTop = insetTop + h * 0.05f
        val titleBottom = titleTop + min(h * 0.23f, contentWidth * 0.46f)
        val barTop = h - insetBottom - h * 0.05f - 92 * dp
        drawInside(canvas, board, RectF(left, titleBottom + 8 * dp, left + contentWidth, barTop - 8 * dp))
        drawInside(canvas, title, RectF(left, titleTop, left + contentWidth, titleBottom))

        if (!isDrawn) {
            isDrawn = true
            // Starting Flutter keeps this thread busy, so show the picture first.
            postDelayed(onDrawn, 50)
        }
    }

    /** Draws [bitmap] as large as it fits, in the middle of [space]. */
    private fun drawInside(canvas: Canvas, bitmap: Bitmap, space: RectF) {
        if (space.width() <= 0 || space.height() <= 0) return
        val scale = min(space.width() / bitmap.width, space.height() / bitmap.height)
        val halfWidth = bitmap.width * scale / 2
        val halfHeight = bitmap.height * scale / 2
        canvas.drawBitmap(
            bitmap,
            null,
            RectF(
                space.centerX() - halfWidth,
                space.centerY() - halfHeight,
                space.centerX() + halfWidth,
                space.centerY() + halfHeight,
            ),
            paint,
        )
    }
}
