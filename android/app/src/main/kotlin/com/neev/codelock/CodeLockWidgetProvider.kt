package com.neev.codelock

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews

class CodeLockWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidgetView(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        private const val PREFS_NAME = "CodeLockWidgetPrefs"
        private const val KEY_RECORDS = "total_records"
        private const val KEY_HEALTH = "health_score"
        private const val KEY_TOTP = "totp_count"

        fun saveStatsAndRefresh(
            context: Context,
            totalRecords: Int,
            healthScore: Int,
            totpCount: Int
        ) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putInt(KEY_RECORDS, totalRecords)
                .putInt(KEY_HEALTH, healthScore)
                .putInt(KEY_TOTP, totpCount)
                .apply()

            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, CodeLockWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            for (id in ids) {
                updateWidgetView(context, manager, id)
            }
        }

        private fun updateWidgetView(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val records = prefs.getInt(KEY_RECORDS, -1)
            val health = prefs.getInt(KEY_HEALTH, -1)
            val totp = prefs.getInt(KEY_TOTP, 0)

            val views = RemoteViews(context.packageName, R.layout.codelock_widget)
            val statsLabel = if (records >= 0 && health >= 0) {
                if (totp > 0) "$records Saved • $totp 2FA • $health%" else "$records Saved • $health% Health"
            } else {
                "Stored on this phone"
            }
            views.setTextViewText(R.id.widget_stats_text, statsLabel)

            views.setOnClickPendingIntent(
                R.id.widget_root,
                createActionIntent(context, null, 100)
            )
            views.setOnClickPendingIntent(
                R.id.widget_btn_add,
                createActionIntent(context, "quick_add", 101)
            )
            views.setOnClickPendingIntent(
                R.id.widget_btn_2fa,
                createActionIntent(context, "live_2fa", 102)
            )
            views.setOnClickPendingIntent(
                R.id.widget_btn_passgen,
                createActionIntent(context, "password_gen", 103)
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun createActionIntent(
            context: Context,
            shortcutAction: String?,
            requestCode: Int
        ): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                if (shortcutAction != null) {
                    action = Intent.ACTION_VIEW
                    data = Uri.parse("codelock://shortcut/$shortcutAction")
                    putExtra(MainActivity.EXTRA_SHORTCUT_ACTION, shortcutAction)
                }
            }
            return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
    }
}
