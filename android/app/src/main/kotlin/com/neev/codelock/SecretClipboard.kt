package com.neev.codelock

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PersistableBundle
import android.os.SystemClock

/** Copies a secret, hides it from Android's preview and takes it back later. */
object SecretClipboard {
    private const val LABEL = "CodeLock"

    fun copy(context: Context, text: String, seconds: Long) {
        val clip = ClipData.newPlainText(LABEL, text)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            // ClipDescription.EXTRA_IS_SENSITIVE, which older phones do not name.
            clip.description.extras = PersistableBundle().apply {
                putBoolean("android.content.extra.IS_SENSITIVE", true)
            }
        }
        clipboard(context).setPrimaryClip(clip)
        // Android can freeze or close the app in the background. The alarm still
        // comes then, sometimes a little late.
        alarms(context).set(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + seconds * 1000,
            clearIntent(context)
        )
    }

    /**
     * In the background Android does not say what is on the clipboard, so it is
     * cleared. When it can be read, a text from elsewhere stays.
     */
    fun clear(context: Context) {
        alarms(context).cancel(clearIntent(context))
        val clipboard = clipboard(context)
        val label = clipboard.primaryClipDescription?.let { it.label?.toString() ?: "" }
        if (label != null && label != LABEL) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            clipboard.clearPrimaryClip()
        } else {
            clipboard.setPrimaryClip(ClipData.newPlainText("", ""))
        }
    }

    private fun clipboard(context: Context) =
        context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager

    private fun alarms(context: Context) =
        context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    private fun clearIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        4100,
        Intent(context, ClearClipboardReceiver::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )
}

class ClearClipboardReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = SecretClipboard.clear(context)
}
