package com.neev.codelock

import android.content.Context

/**
 * Wrong passcode tries in Autofill. They count together with the ones in the
 * app: LocalData.addFailedAttempt in Dart reads and writes the same values.
 */
object PasscodeTries {
    private const val MAX = 3
    private const val WAIT_MILLIS = 2 * 60 * 1000L
    private const val COUNT = "flutter.failedPinAttempts"
    private const val LOCKED_UNTIL = "flutter.lockoutUntilTimestamp"

    private fun prefs(context: Context) =
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

    fun isLockedOut(context: Context): Boolean =
        prefs(context).getLong(LOCKED_UNTIL, 0L) > System.currentTimeMillis()

    /** Counts a wrong try and returns how many are left. */
    fun addWrong(context: Context): Int {
        val before = prefs(context).getLong(COUNT, 0L)
        // A finished wait starts a new count.
        val count = if (before >= MAX) 1L else before + 1
        val editor = prefs(context).edit().putLong(COUNT, count)
        if (count >= MAX) {
            editor.putLong(LOCKED_UNTIL, System.currentTimeMillis() + WAIT_MILLIS)
        }
        editor.commit()
        return (MAX - count).toInt()
    }

    fun clear(context: Context) {
        prefs(context).edit().putLong(COUNT, 0L).putLong(LOCKED_UNTIL, 0L).commit()
    }
}
