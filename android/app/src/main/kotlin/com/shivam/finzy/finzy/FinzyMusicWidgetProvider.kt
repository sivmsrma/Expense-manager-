package com.shivam.finzy.finzy

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class FinzyMusicWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        updateAll(context, appWidgetManager, appWidgetIds)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_PREV -> {
                FinzyMediaListenerService.dispatchMediaAction(context, "prev")
                refresh(context)
            }
            ACTION_PLAY_PAUSE -> {
                FinzyMediaListenerService.dispatchMediaAction(context, "play_pause")
                refresh(context)
            }
            ACTION_NEXT -> {
                FinzyMediaListenerService.dispatchMediaAction(context, "next")
                refresh(context)
            }
        }
    }

    companion object {
        const val ACTION_PREV = "com.shivam.finzy.finzy.MUSIC_PREV"
        const val ACTION_PLAY_PAUSE = "com.shivam.finzy.finzy.MUSIC_PLAY_PAUSE"
        const val ACTION_NEXT = "com.shivam.finzy.finzy.MUSIC_NEXT"

        private fun actionIntent(context: Context, action: String, reqCode: Int): PendingIntent {
            val intent = Intent(context, FinzyMusicWidgetProvider::class.java).apply {
                this.action = action
            }
            return PendingIntent.getBroadcast(
                context, reqCode, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        fun updateAll(context: Context, manager: AppWidgetManager, ids: IntArray) {
            val bmp = FinzyWidgetRenderer.renderMusicWidget(context)
            for (id in ids) {
                val rv = RemoteViews(context.packageName, R.layout.finzy_music_widget_layout)
                rv.setImageViewBitmap(R.id.widget_image, bmp)
                rv.setOnClickPendingIntent(R.id.btn_music_prev, actionIntent(context, ACTION_PREV, 301))
                rv.setOnClickPendingIntent(R.id.btn_music_play, actionIntent(context, ACTION_PLAY_PAUSE, 302))
                rv.setOnClickPendingIntent(R.id.btn_music_next, actionIntent(context, ACTION_NEXT, 303))
                manager.updateAppWidget(id, rv)
            }
        }

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, FinzyMusicWidgetProvider::class.java))
            if (ids.isNotEmpty()) updateAll(context, manager, ids)
        }
    }
}
