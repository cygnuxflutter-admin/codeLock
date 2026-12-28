package com.neev.codelock

import android.app.usage.NetworkStats
import android.app.usage.NetworkStatsManager
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Resources
import android.graphics.Rect
import android.net.ConnectivityManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import android.view.WindowManager
import android.view.autofill.AutofillManager
import androidx.biometric.BiometricManager
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin

class MainActivity: FlutterFragmentActivity() {
    companion object {
        const val EXTRA_SHORTCUT_ACTION = "extra_shortcut_action"
    }

    private val SECURITY_CHANNEL = "com.neev.codelock/security"
    private val SHORTCUTS_CHANNEL = "com.neev.codelock/shortcuts"
    private val AUTOFILL_CHANNEL = "com.neev.codelock/autofill"

    private var pendingShortcutAction: String? = null
    private var shortcutsMethodChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        AppVisibility.register(application)
        super.onCreate(savedInstanceState)
        extractShortcutAction(intent)?.let { pendingShortcutAction = it }
        WindowCompat.getInsetsController(window, window.decorView).apply {
            isAppearanceLightStatusBars = true
            isAppearanceLightNavigationBars = true
        }
        restoreSystemBarsAndInsets()
    }

    override fun onResume() {
        super.onResume()
        restoreSystemBarsAndInsets()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            restoreSystemBarsAndInsets()
        }
    }

    private fun restoreSystemBarsAndInsets() {
        WindowCompat.getInsetsController(window, window.decorView).show(
            WindowInsetsCompat.Type.systemBars()
        )
        ViewCompat.requestApplyInsets(window.decorView)
        window.decorView.post {
            if (!isFinishing && !isDestroyed) {
                ViewCompat.requestApplyInsets(window.decorView)
            }
        }
        window.decorView.postDelayed({
            if (!isFinishing && !isDestroyed) {
                ViewCompat.requestApplyInsets(window.decorView)
            }
        }, 180)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        extractShortcutAction(intent)?.let { action ->
            if (shortcutsMethodChannel != null) {
                shortcutsMethodChannel?.invokeMethod("onShortcutAction", action)
            } else {
                pendingShortcutAction = action
            }
        }
    }

    private fun extractShortcutAction(intent: Intent?): String? {
        if (intent == null) return null
        val fromExtra = intent.getStringExtra(EXTRA_SHORTCUT_ACTION)?.trim()
        if (!fromExtra.isNullOrEmpty()) return fromExtra
        val uri = intent.data ?: return null
        if (uri.scheme == "codelock" && uri.host == "shortcut") {
            return uri.lastPathSegment?.trim()?.takeIf { it.isNotEmpty() }
        }
        return null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine, 
            "listNativeAd", 
            CodeLockNativeAdFactory(this, R.layout.list_native_ad)
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine, 
            "largeNativeAd", 
            CodeLockNativeAdFactory(this, R.layout.large_native_ad)
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "compactNativeAd",
            CodeLockNativeAdFactory(this, R.layout.compact_native_ad)
        )

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURITY_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "enableSecureScreen" -> {
                    window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(true)
                }
                "disableSecureScreen" -> {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(true)
                }
                "keepBackGestureOff" -> {
                    val sides = call.arguments<List<Int>>().orEmpty()
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        window.decorView.systemGestureExclusionRects =
                            if (sides.size == 4) listOf(Rect(sides[0], sides[1], sides[2], sides[3])) else emptyList()
                    }
                    result.success(true)
                }
                "unlockTypes" -> result.success(unlockTypes())
                "steadyClock" -> result.success(
                    listOf(SystemClock.elapsedRealtime(), PasscodeTries.bootCount(this))
                )
                "copySecret" -> {
                    SecretClipboard.copy(
                        this,
                        call.argument<String>("text").orEmpty(),
                        call.argument<Number>("seconds")?.toLong() ?: 30L
                    )
                    result.success(true)
                }
                "clearSecret" -> {
                    SecretClipboard.clear(this)
                    result.success(true)
                }
                "installReferrer" -> InstallSource.read(this) { text ->
                    runOnUiThread { result.success(text) }
                }
                "takeTimeAway" -> result.success(AppVisibility.takeTimeAway())
                "hasVaultKey" -> result.success(VaultKeyStore.exists(this))
                "loadVaultKey" -> {
                    Thread {
                        val key = try {
                            VaultKeyStore.loadOrCreate(this)
                        } catch (_: Exception) {
                            null
                        }
                        runOnUiThread {
                            if (key != null) {
                                result.success(key)
                            } else {
                                result.error("KEY_UNAVAILABLE", "The vault key could not be opened", null)
                            }
                        }
                    }.start()
                }
                "ownDataUsage" -> {
                    val days = call.argument<Number>("days")?.toLong() ?: 7L
                    Thread {
                        val bytes = ownDataUsage(days)
                        runOnUiThread { result.success(bytes) }
                    }.start()
                }
                else -> result.notImplemented()
            }
        }

        val shortcutChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SHORTCUTS_CHANNEL)
        shortcutsMethodChannel = shortcutChannel
        shortcutChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialShortcutAction" -> {
                    val action = pendingShortcutAction
                    pendingShortcutAction = null
                    result.success(action)
                }
                "updateWidgetStats" -> {
                    val records = (call.argument<Number>("totalRecords"))?.toInt() ?: 0
                    val health = (call.argument<Number>("healthScore"))?.toInt() ?: 0
                    val totp = (call.argument<Number>("totpCount"))?.toInt() ?: 0
                    CodeLockWidgetProvider.saveStatsAndRefresh(this, records, health, totp)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUTOFILL_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isAutofillSupported" -> {
                    val supported = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        getSystemService(AutofillManager::class.java)?.isAutofillSupported == true
                    } else {
                        false
                    }
                    result.success(supported)
                }
                "isAutofillEnabled" -> {
                    val enabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        getSystemService(AutofillManager::class.java)?.hasEnabledAutofillServices() == true
                    } else {
                        false
                    }
                    result.success(enabled)
                }
                "openAutofillSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        try {
                            val intent = Intent(Settings.ACTION_REQUEST_SET_AUTOFILL_SERVICE).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    } else {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * What the phone's own unlock window will ask for: face, fingerprint or both.
     * "faceMaybe" means the phone has face unlock but does not offer it to this
     * app now. Only names things on screen; the window itself decides who gets in.
     */
    private fun unlockTypes(): List<String> {
        val hasFace = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_FACE)
        val hasFingerprint = packageManager.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT)
        val level = BiometricManager.Authenticators.BIOMETRIC_WEAK
        if (BiometricManager.from(this).canAuthenticate(level) != BiometricManager.BIOMETRIC_SUCCESS) {
            return emptyList()
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val label = try {
                getSystemService(android.hardware.biometrics.BiometricManager::class.java)
                    ?.getStrings(level)?.buttonLabel?.toString()
            } catch (_: Exception) {
                null
            }
            if (!label.isNullOrEmpty()) {
                when (label) {
                    systemText("face_app_setting_name") -> return listOf("face")
                    systemText("fingerprint_app_setting_name") ->
                        return if (hasFace) listOf("fingerprint", "faceMaybe") else listOf("fingerprint")
                    systemText("biometric_app_setting_name") ->
                        if (hasFace && hasFingerprint) return listOf("face", "fingerprint")
                }
            }
        }
        // Older phones do not say which one is set up, so only a phone with a
        // single kind gets a name.
        return when {
            hasFace && !hasFingerprint -> listOf("face")
            hasFingerprint && !hasFace -> listOf("fingerprint")
            else -> emptyList()
        }
    }

    private fun systemText(name: String): String? {
        val system = Resources.getSystem()
        val id = system.getIdentifier(name, "string", "android")
        return if (id == 0) null else system.getString(id)
    }

    /** This app's own traffic. Android lets an app read this without a permission. */
    private fun ownDataUsage(days: Long): Long? {
        val manager = getSystemService(NetworkStatsManager::class.java) ?: return null
        val end = System.currentTimeMillis()
        val start = end - days * 24 * 60 * 60 * 1000
        var total = 0L
        var isRead = false
        @Suppress("DEPRECATION")
        val networks = intArrayOf(ConnectivityManager.TYPE_WIFI, ConnectivityManager.TYPE_MOBILE)
        for (network in networks) {
            try {
                val stats = manager.queryDetailsForUid(network, null, start, end, Process.myUid())
                val bucket = NetworkStats.Bucket()
                while (stats.hasNextBucket()) {
                    stats.getNextBucket(bucket)
                    total += bucket.rxBytes + bucket.txBytes
                }
                stats.close()
                isRead = true
            } catch (_: Exception) {
                // This network type is not reported on this phone.
            }
        }
        return if (isRead) total else null
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        shortcutsMethodChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "listNativeAd")
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "largeNativeAd")
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "compactNativeAd")
    }
}
