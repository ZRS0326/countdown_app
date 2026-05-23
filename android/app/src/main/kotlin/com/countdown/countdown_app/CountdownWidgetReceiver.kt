package com.countdown.countdown_app

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.net.Uri
import android.os.Bundle
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import java.io.File
import java.time.LocalDate
import java.time.temporal.ChronoUnit

class CountdownWidgetReceiver : AppWidgetProvider() {

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        val widgetData = try { HomeWidgetPlugin.getData(context) } catch (_: Exception) { null }
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId, widgetData)
        }
    }

    /** 用户调整 widget 大小时系统会回调这里 */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?
    ) {
        val widgetData = try { HomeWidgetPlugin.getData(context) } catch (_: Exception) { null }
        updateWidget(context, appWidgetManager, appWidgetId, widgetData)
    }

    private fun updateWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        widgetData: android.content.SharedPreferences?
    ) {
        val views = RemoteViews(context.packageName, R.layout.countdown_widget_layout)

        try {
            val density = context.resources.displayMetrics.density

            // 读取系统分配给 widget 的实际尺寸（dp → px）
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            var targetWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 180)
            var targetHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 110)
            targetWidth = (targetWidth * density).toInt().coerceIn(100, 1200)
            targetHeight = (targetHeight * density).toInt().coerceIn(60, 1200)

            val title = widgetData?.getString("widget_title", "倒数日") ?: "倒数日"
            val date = widgetData?.getString("widget_date", "") ?: ""
            val eventId = widgetData?.getString("widget_event_id", "") ?: ""
            val themeColor = widgetData?.getString("widget_theme_color", "#5C6BC0") ?: "#5C6BC0"
            val bgImagePath = widgetData?.getString("widget_bg_image", "") ?: ""

            // 实时计算天数：从 widget_target_date 计算，不用 Flutter 缓存的静态值
            val targetDateStr = widgetData?.getString("widget_target_date", "") ?: ""
            var days: String = widgetData?.getString("widget_days", "--") ?: "--"
            var label: String = widgetData?.getString("widget_label", "天后") ?: "天后"
            if (targetDateStr.isNotEmpty()) {
                try {
                    val targetDate = LocalDate.parse(targetDateStr)
                    val today = LocalDate.now()
                    val diff = ChronoUnit.DAYS.between(today, targetDate).toInt()
                    when {
                        diff == 0 -> { days = "今天"; label = "" }
                        diff > 0 -> { days = "$diff"; label = "天后" }
                        else -> { days = "${-diff}"; label = "天前" }
                    }
                } catch (_: Exception) {
                    // 解析失败，保持默认值
                }
            }

            val radiusPx = 16f * density

            // 点击跳转
            val uri = if (eventId.isNotEmpty()) Uri.parse("countdown://event?event_id=$eventId") else null
            val pendingIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                uri
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            // 把整张 widget 渲染成一张 Bitmap（背景+文字全部在内）
            val widgetBitmap = renderWidgetBitmap(
                context,
                targetWidth,
                targetHeight,
                radiusPx,
                title,
                days,
                label,
                date,
                themeColor,
                bgImagePath,
                density
            )
            views.setImageViewBitmap(R.id.widget_canvas, widgetBitmap)

        } catch (_: Exception) {
            // 兜底：万一渲染失败，显示一张纯色圆角背景
            val density = context.resources.displayMetrics.density
            val w = (180 * density).toInt().coerceIn(100, 500)
            val h = (110 * density).toInt().coerceIn(60, 320)
            val fallback = createRoundedColorBitmap(w, h, Color.parseColor("#5C6BC0"), 16f * density)
            views.setImageViewBitmap(R.id.widget_canvas, fallback)
        }

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    /** 将整张 widget 渲染为 Bitmap：背景（照片/主题色）+ 文字，一次性画好 */
    private fun renderWidgetBitmap(
        context: Context,
        width: Int,
        height: Int,
        radiusPx: Float,
        title: String,
        days: String,
        label: String,
        date: String,
        themeColor: String,
        bgImagePath: String,
        density: Float
    ): Bitmap {
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val rect = RectF(0f, 0f, width.toFloat(), height.toFloat())

        // 1. 绘制背景（照片优先，否则主题色）
        var usedPhoto = false
        if (bgImagePath.isNotEmpty() && !bgImagePath.startsWith("content:")) {
            try {
                val file = File(bgImagePath)
                if (file.exists() && file.canRead() && file.length() > 0) {
                    val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                    BitmapFactory.decodeFile(bgImagePath, opts)
                    if (opts.outWidth > 0 && opts.outHeight > 0) {
                        opts.inSampleSize = calculateInSampleSize(opts, width, height)
                        opts.inJustDecodeBounds = false
                        opts.inPreferredConfig = Bitmap.Config.ARGB_8888
                        val src = BitmapFactory.decodeFile(bgImagePath, opts)
                        if (src != null) {
                            drawRoundedPhoto(canvas, src, width, height, radiusPx)
                            if (src != bitmap) src.recycle()
                            usedPhoto = true
                        }
                    }
                }
            } catch (_: Exception) {
                // 照片失败，回退纯色
            }
        }

        if (!usedPhoto) {
            val color = try { Color.parseColor(themeColor) } catch (_: Exception) { Color.parseColor("#5C6BC0") }
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
            canvas.drawRoundRect(rect, radiusPx, radiusPx, paint)
        }

        // 2. 绘制文字（垂直居中，分层排布）
        val padding = (16 * density)
        val centerX = width / 2f

        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textAlign = Paint.Align.CENTER
        }

        // 标题（上方）
        paint.textSize = 16f * density
        paint.isFakeBoldText = false
        val titleY = padding + paint.textSize
        canvas.drawText(title, centerX, titleY, paint)

        // 天数（中间主视觉）
        paint.textSize = 52f * density
        paint.isFakeBoldText = true
        val daysBounds = Rect()
        paint.getTextBounds(days, 0, days.length, daysBounds)
        val daysHeight = daysBounds.height()
        val daysY = height / 2f + daysHeight / 2f - paint.descent() * 0.3f
        canvas.drawText(days, centerX, daysY, paint)

        // 标签（天数下方）
        paint.textSize = 18f * density
        paint.isFakeBoldText = false
        val labelY = daysY + paint.textSize * 1.6f
        canvas.drawText(label, centerX, labelY, paint)

        // 日期（底部）
        paint.textSize = 16f * density
        val dateY = height - padding
        canvas.drawText(date, centerX, dateY, paint)

        return bitmap
    }

    /** 把照片以 centerCrop 方式填满，并裁剪为圆角 */
    private fun drawRoundedPhoto(
        canvas: Canvas,
        src: Bitmap,
        width: Int,
        height: Int,
        radiusPx: Float
    ) {
        val rect = RectF(0f, 0f, width.toFloat(), height.toFloat())
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG or Paint.DITHER_FLAG)

        // 先画圆角矩形遮罩
        paint.color = Color.WHITE
        canvas.drawRoundRect(rect, radiusPx, radiusPx, paint)

        // 再用 SRC_IN 只保留遮罩范围内的照片内容
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)

        val scale: Float
        val dx: Float
        val dy: Float
        if (src.width * height > width * src.height) {
            scale = height.toFloat() / src.height.toFloat()
            dx = (width - src.width * scale) * 0.5f
            dy = 0f
        } else {
            scale = width.toFloat() / src.width.toFloat()
            dx = 0f
            dy = (height - src.height * scale) * 0.5f
        }
        val matrix = Matrix().apply {
            setScale(scale, scale)
            postTranslate(dx, dy)
        }
        canvas.drawBitmap(src, matrix, paint)
        paint.xfermode = null
    }

    private fun createRoundedColorBitmap(width: Int, height: Int, color: Int, radiusPx: Float): Bitmap {
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
        val rect = RectF(0f, 0f, width.toFloat(), height.toFloat())
        canvas.drawRoundRect(rect, radiusPx, radiusPx, paint)
        return bitmap
    }

    private fun calculateInSampleSize(options: BitmapFactory.Options, reqWidth: Int, reqHeight: Int): Int {
        val height = options.outHeight
        val width = options.outWidth
        var inSampleSize = 1
        if (height > reqHeight || width > reqWidth) {
            val halfHeight = height / 2
            val halfWidth = width / 2
            while ((halfHeight / inSampleSize) >= reqHeight && (halfWidth / inSampleSize) >= reqWidth) {
                inSampleSize *= 2
            }
        }
        return inSampleSize
    }
}
