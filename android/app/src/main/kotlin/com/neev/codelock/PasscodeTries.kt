package com.neev.codelock

import android.content.Context
import android.os.SystemClock
import android.provider.Settings

/**
 * Wrong passcode tries in Autofill. They count together with the ones in the
 * app: LocalData.addFailedAttempt in Dart reads and writes the same values.
 */
object PasscodeTries {
    private const val MAX = 3
    private const val WAIT_MILLIS = 2 * 60 * 1000L
    private const val COUNT = "flutter.failedPinAttempts"
    private const val LOCKED_UNTIL = "flutter.lockoutUntilTimestamp"
    private const val LOCKED_BOOT = "flutter.lockoutBootCount"

    private fun prefs(context: Context) =
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

    /** Goes up with every start of the phone. */
    fun bootCount(context: Context): Long =
        Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT, 0).toLong()

    /**
     * The wait is measured from the start of the phone, because the clock can be
     * moved in the settings. After a restart the whole wait begins again.
     */
    fun isLockedOut(context: Context): Boolean {
        val until = prefs(context).getLong(LOCKED_UNTIL, 0L)
        if (until <= 0L) return false
        val now = SystemClock.elapsedRealtime()
        val isSameBoot = prefs(context).getLong(LOCKED_BOOT, 0L) == bootCount(context)
        if (isSameBoot && until - now <= WAIT_MILLIS) return until > now
        startWait(context)
        return true
    }

    private fun startWait(context: Context) {
        prefs(context).edit()
            .putLong(LOCKED_UNTIL, SystemClock.elapsedRealtime() + WAIT_MILLIS)
            .putLong(LOCKED_BOOT, bootCount(context))
            .commit()
    }

    /** Counts a wrong try and returns how many are left. */
    fun addWrong(context: Context): Int {
        val before = prefs(context).getLong(COUNT, 0L)
        // A finished wait starts a new count.
        val count = if (before >= MAX) 1L else before + 1
        prefs(context).edit().putLong(COUNT, count).commit()
        if (count >= MAX) startWait(context)
        return (MAX - count).toInt()
    }

    fun clear(context: Context) {
        prefs(context).edit().putLong(COUNT, 0L).putLong(LOCKED_UNTIL, 0L).commit()
    }
}
