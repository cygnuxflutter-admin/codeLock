package com.neev.codelock

import android.app.Activity
import android.app.AlertDialog
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.service.autofill.Dataset
import android.text.InputType
import android.view.View
import android.view.WindowManager
import android.view.autofill.AutofillId
import android.view.autofill.AutofillManager
import android.view.autofill.AutofillValue
import android.widget.EditText
import android.widget.RemoteViews
import android.widget.Toast
import androidx.annotation.RequiresApi
import androidx.appcompat.app.AppCompatActivity
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat

/** Unlocks the vault for Autofill, then fills the login that fits or lets the user pick one. */
@RequiresApi(Build.VERSION_CODES.O)
class AutofillAuthActivity : AppCompatActivity() {

    companion object {
        const val EXTRA_USERNAME_ID = "extra_username_id"
        const val EXTRA_PASSWORD_ID = "extra_password_id"
        const val EXTRA_WEB_DOMAIN = "extra_web_domain"
        const val EXTRA_PACKAGE_NAME = "extra_package_name"
    }

    private val webDomain: String? by lazy { intent.getStringExtra(EXTRA_WEB_DOMAIN) }
    private val askingPackage: String? by lazy { intent.getStringExtra(EXTRA_PACKAGE_NAME) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setBackgroundDrawableResource(android.R.color.transparent)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)

        if (stopIfLockedOut()) return
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val useBiometric = prefs.getBoolean("flutter.isBiometric", false)

        if (useBiometric && canUseBiometrics()) {
            showBiometricPrompt()
        } else {
            showMasterCodeDialog()
        }
    }

    private fun stopIfLockedOut(): Boolean {
        if (!PasscodeTries.isLockedOut(this)) return false
        Toast.makeText(this, "Too many wrong tries. CodeLock is locked for 2 minutes.", Toast.LENGTH_LONG).show()
        cancelAuth()
        return true
    }

    private fun canUseBiometrics(): Boolean {
        val manager = BiometricManager.from(this)
        val result = manager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG or BiometricManager.Authenticators.BIOMETRIC_WEAK)
        return result == BiometricManager.BIOMETRIC_SUCCESS
    }

    private fun showBiometricPrompt() {
        val executor = ContextCompat.getMainExecutor(this)
        val prompt = BiometricPrompt(
            this,
            executor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                    onUnlocked()
                }

                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                    if (errorCode == BiometricPrompt.ERROR_NEGATIVE_BUTTON ||
                        errorCode == BiometricPrompt.ERROR_USER_CANCELED
                    ) {
                        showMasterCodeDialog()
                    } else {
                        cancelAuth()
                    }
                }

                override fun onAuthenticationFailed() {
                    // BiometricPrompt handles retries natively.
                }
            }
        )

        val info = BiometricPrompt.PromptInfo.Builder()
            .setTitle("Unlock CodeLock Autofill")
            .setSubtitle("Verify identity to autofill")
            .setNegativeButtonText("Use Master Code")
            .build()

        prompt.authenticate(info)
    }

    private fun showMasterCodeDialog() {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val savedCode = prefs.getString("flutter.password", "") ?: ""
        // Older versions saved the passcode without encrypting it.
        val expectedCode = if (savedCode.startsWith("cdlk_")) {
            CodeLockCrypto.decrypt(this, savedCode) ?: ""
        } else {
            savedCode
        }
        val isPassMode = prefs.getBoolean("flutter.pass", false)

        if (expectedCode.isEmpty()) {
            cancelAuth()
            return
        }

        val input = EditText(this).apply {
            importantForAutofill = View.IMPORTANT_FOR_AUTOFILL_NO
            hint = if (isPassMode) "Master Password" else "4-Digit Passcode"
            inputType = if (isPassMode) {
                InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD
            } else {
                InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD
            }
        }

        val dialog = AlertDialog.Builder(this)
            .setTitle("CodeLock Verification")
            .setMessage("Enter your ${if (isPassMode) "master password" else "passcode"} to autofill")
            .setView(input)
            .setPositiveButton("Unlock", null)
            .setNegativeButton("Cancel") { _, _ -> cancelAuth() }
            .setOnCancelListener { cancelAuth() }
            .create()

        dialog.setOnShowListener {
            val unlockBtn = dialog.getButton(AlertDialog.BUTTON_POSITIVE)
            unlockBtn.setOnClickListener {
                val entered = input.text?.toString() ?: ""
                if (entered.isEmpty()) return@setOnClickListener
                if (PasscodeTries.isLockedOut(this)) {
                    dialog.dismiss()
                    stopIfLockedOut()
                } else if (entered == expectedCode) {
                    PasscodeTries.clear(this)
                    dialog.dismiss()
                    onUnlocked()
                } else if (PasscodeTries.addWrong(this) <= 0) {
                    dialog.dismiss()
                    stopIfLockedOut()
                } else {
                    input.text?.clear()
                    input.error = "Incorrect ${if (isPassMode) "password" else "passcode"}"
                }
            }
        }
        dialog.window?.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        dialog.show()
    }

    /** What asks for the login: "example.com" or the app's name. */
    private fun askedBy(): String {
        val pkg = askingPackage.orEmpty()
        val app = try {
            packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
        } catch (_: Exception) {
            pkg
        }
        val host = AutofillMatch.hostOf(webDomain)
        return when {
            host.isEmpty() -> app
            AutofillMatch.isBrowser(pkg) -> host
            else -> "$host in $app"
        }
    }

    private fun onUnlocked() {
        val logins = CodeLockAutofillRepository.loadLogins(this)
        val matching = logins.filter {
            AutofillMatch.matches(
                website = it.website,
                title = it.title,
                webDomain = webDomain,
                packageName = askingPackage,
                appTitle = AutofillMatch.titleFor(webDomain, askingPackage)
            )
        }
        // Only a browser's page address is certain. In every other case the
        // user sees who asks before anything is filled.
        val isCertain = AutofillMatch.isBrowser(askingPackage) &&
            AutofillMatch.hostOf(webDomain).isNotEmpty()
        when {
            logins.isEmpty() -> {
                Toast.makeText(this, "No logins saved in CodeLock yet.", Toast.LENGTH_LONG).show()
                cancelAuth()
            }
            matching.size == 1 && isCertain -> fill(matching.first())
            matching.isNotEmpty() -> choose("Fill a login for ${askedBy()}?", matching, logins)
            else -> choose(
                "No login saved for ${askedBy()}. Pick one only if you trust it.",
                logins,
                null
            )
        }
    }

    private fun choose(
        title: String,
        logins: List<AutofillCredential>,
        all: List<AutofillCredential>?
    ) {
        val names = logins.map {
            if (it.username.isEmpty()) it.title else "${it.title}\n${it.username}"
        }
        val builder = AlertDialog.Builder(this)
            .setTitle(title)
            .setItems(names.toTypedArray()) { _, index -> fill(logins[index]) }
            .setNegativeButton("Cancel") { _, _ -> cancelAuth() }
            .setOnCancelListener { cancelAuth() }
        if (all != null && all.size > logins.size) {
            builder.setNeutralButton("All logins") { _, _ ->
                choose("Pick a login for ${askedBy()} only if you trust it.", all, null)
            }
        }
        val dialog = builder.create()
        dialog.window?.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        dialog.show()
    }

    private fun autofillId(name: String): AutofillId? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(name, AutofillId::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(name)
        }

    private fun fill(cred: AutofillCredential) {
        val usernameId = autofillId(EXTRA_USERNAME_ID)
        val passwordId = autofillId(EXTRA_PASSWORD_ID)

        val presentation = RemoteViews(packageName, R.layout.autofill_dataset_item).apply {
            setTextViewText(R.id.autofill_title, cred.title)
            setTextViewText(R.id.autofill_subtitle, cred.username.ifEmpty { "CodeLock Vault" })
        }

        val datasetBuilder = Dataset.Builder(presentation)
        var hasField = false
        if (usernameId != null && cred.username.isNotEmpty()) {
            datasetBuilder.setValue(usernameId, AutofillValue.forText(cred.username))
            hasField = true
        }
        if (passwordId != null && cred.password.isNotEmpty()) {
            datasetBuilder.setValue(passwordId, AutofillValue.forText(cred.password))
            hasField = true
        }

        if (!hasField) {
            cancelAuth()
            return
        }

        val reply = Intent().apply {
            putExtra(AutofillManager.EXTRA_AUTHENTICATION_RESULT, datasetBuilder.build())
        }
        setResult(Activity.RESULT_OK, reply)
        finish()
    }

    private fun cancelAuth() {
        setResult(Activity.RESULT_CANCELED)
        finish()
    }
}
