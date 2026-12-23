package com.neev.codelock

import android.app.Activity
import android.app.Application
import android.os.Bundle
import android.os.SystemClock

/**
 * Knows when the whole app, ads included, has left the screen. Flutter alone cannot tell
 * a full-screen ad from the user leaving, because both pause its own screen.
 */
object AppVisibility : Application.ActivityLifecycleCallbacks {
    private var isRegistered = false
    private var started = 0
    private var hiddenAt = 0L
    private var timeAway = 0L

    fun register(application: Application) {
        if (isRegistered) return
        isRegistered = true
        application.registerActivityLifecycleCallbacks(this)
    }

    /** Milliseconds the app was off the screen since the last call. */
    fun takeTimeAway(): Long = timeAway.also { timeAway = 0 }

    override fun onActivityStarted(activity: Activity) {
        if (started == 0 && hiddenAt > 0) {
            timeAway += SystemClock.elapsedRealtime() - hiddenAt
            hiddenAt = 0
        }
        started++
    }

    override fun onActivityStopped(activity: Activity) {
        if (started > 0) started--
        if (started == 0 && !activity.isChangingConfigurations) {
            hiddenAt = SystemClock.elapsedRealtime()
        }
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) = Unit
    override fun onActivityResumed(activity: Activity) = Unit
    override fun onActivityPaused(activity: Activity) = Unit
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit
    override fun onActivityDestroyed(activity: Activity) = Unit
}
