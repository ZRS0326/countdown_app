package com.countdown.countdown_app

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Color
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import java.io.File

class CountdownWidgetReceiver : AppWidgetProvider() {
    companion object {
        private const val ACTION_OPEN_EVENT = "com.countdown.countdown_app.OPEN_EVENT"
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_OPEN_EVENT) {
            try {
                val eventId = intent.getStringExtra("event_id") ?: ""
                val openIntent = Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                    putExtra("event_id", eventId)
                }
                context.startActivity(openIntent)
            } catch (_: Exception) {
                // 点击跳转失败时静默处理
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun updateWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
        var views: RemoteViews? = null
        try {
            val widgetData = HomeWidgetPlugin.getData(context)
            val title = widgetData.getString("widget_title", "倒数日") ?: "倒数日"
            val days = widgetData.getString("widget_days", "--") ?: "--"
            val label = widgetData.getString("widget_label", "天后") ?: "天后"
            val date = widgetData.getString("widget_date", "") ?: ""
            val eventId = widgetData.getString("widget_event_id", "") ?: ""
            val themeColor = widgetData.getString("widget_theme_color", "#5C6BC0") ?: "#5C6BC0"
            val bgImagePath = widgetData.getString("widget_bg_image", "") ?: ""

            views = RemoteViews(context.packageName, R.layout.countdown_widget_layout)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_days, days)
            views.setTextViewText(R.id.widget_label, label)
            views.setTextViewText(R.id.widget_date, date)

            // 背景处理：优先显示图片，其次显示纯色
            if (bgImagePath.isNotEmpty()) {
                val bgImageFile = File(bgImagePath)
                if (bgImageFile.exists() && bgImageFile.isFile) {
                    try {
                        val bitmap = BitmapFactory.decodeFile(bgImageFile.absolutePath)
                        if (bitmap != null) {
                            views.setImageViewBitmap(R.id.widget_bg_image, bitmap)
                            views.setViewVisibility(R.id.widget_bg_image, android.view.View.VISIBLE)
                            views.setViewVisibility(R.id.widget_bg_overlay, android.view.View.VISIBLE)
                            views.setInt(R.id.widget_root, "setBackgroundColor", Color.TRANSPARENT)
                        } else {
                            applyColorBackground(views, themeColor)
                        }
                    } catch (_: Exception) {
                        applyColorBackground(views, themeColor)
                    }
                } else {
                    applyColorBackground(views, themeColor)
                }
            } else {
                applyColorBackground(views, themeColor)
            }

            // 点击整个卡片跳转到对应倒数日详情
            val clickIntent = Intent(context, CountdownWidgetReceiver::class.java).apply {
                action = ACTION_OPEN_EVENT
                putExtra("event_id", eventId)
            }
            val pendingIntent = android.app.PendingIntent.getBroadcast(
                context,
                appWidgetId,
                clickIntent,
                android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

        } catch (e: Exception) {
            // 任何异常都生成一个默认的 RemoteViews，避免系统报错
            try {
                views = createDefaultViews(context)
            } catch (_: Exception) {
                // 如果连默认视图都创建失败，彻底放弃
                return
            }
        }

        // 确保无论成功还是异常，都调用 updateAppWidget
        try {
            appWidgetManager.updateAppWidget(appWidgetId, views)
        } catch (_: Exception) {
            // 系统更新失败，静默处理
        }
    }

    private fun createDefaultViews(context: Context): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.countdown_widget_layout)
        views.setTextViewText(R.id.widget_title, "倒数日")
        views.setTextViewText(R.id.widget_days, "--")
        views.setTextViewText(R.id.widget_label, "天后")
        views.setTextViewText(R.id.widget_date, "")
        views.setViewVisibility(R.id.widget_bg_image, android.view.View.GONE)
        views.setViewVisibility(R.id.widget_bg_overlay, android.view.View.GONE)
        views.setInt(R.id.widget_root, "setBackgroundColor", Color.parseColor("#5C6BC0"))
        return views
    }

    private fun applyColorBackground(views: RemoteViews, themeColor: String) {
        try {
            val color = Color.parseColor(themeColor)
            views.setInt(R.id.widget_root, "setBackgroundColor", color)
            views.setViewVisibility(R.id.widget_bg_image, android.view.View.GONE)
            views.setViewVisibility(R.id.widget_bg_overlay, android.view.View.GONE)
        } catch (_: Exception) {
            try {
                views.setInt(R.id.widget_root, "setBackgroundColor", Color.parseColor("#5C6BC0"))
                views.setViewVisibility(R.id.widget_bg_image, android.view.View.GONE)
                views.setViewVisibility(R.id.widget_bg_overlay, android.view.View.GONE)
            } catch (_: Exception) {}
        }
    }
}
