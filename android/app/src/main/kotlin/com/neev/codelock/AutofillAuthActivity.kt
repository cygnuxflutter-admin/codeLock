package com.neev.codelock

import android.app.Activity
import android.app.AlertDialog
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.service.autofill.Dataset
import android.text.InputType
import android.view.autofill.AutofillId
import android.view.autofill.AutofillManager
import android.view.autofill.AutofillValue
import android.widget.EditText
import android.widget.RemoteViews
import androidx.annotation.RequiresApi
import androidx.appcompat.app.AppCompatActivity
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat

@RequiresApi(Build.VERSION_CODES.O)
class AutofillAuthActivity : AppCompatActivity() {

    companion object {
        const val EXTRA_TITLE_ID = "extra_title_id"
        const val EXTRA_LABEL = "extra_label"
        const val EXTRA_SUBTITLE = "extra_subtitle"
        const val EXTRA_USERNAME_ID = "extra_username_id"
        const val EXTRA_PASSWORD_ID = "extra_password_id"
        const val EXTRA_WEB_DOMAIN = "extra_web_domain"
        const val EXTRA_PACKAGE_NAME = "extra_package_name"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setBackgroundDrawableResource(android.R.color.transparent)

        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val useBiometric = prefs.getBoolean("flutter.isBiometric", false)

        if (useBiometric && canUseBiometrics()) {
            showBiometricPrompt()
        } else {
            showMasterCodeDialog()
        }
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
                    completeWithAuthenticatedDataset()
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
            .setSubtitle(intent.getStringExtra(EXTRA_LABEL) ?: "Verify identity to autofill")
            .setNegativeButtonText("Use Master Code")
            .build()

        prompt.authenticate(info)
    }

    private fun showMasterCodeDialog() {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val expectedCode = prefs.getString("flutter.password", "") ?: ""
        val isPassMode = prefs.getBoolean("flutter.pass", false)

        if (expectedCode.isEmpty()) {
            cancelAuth()
            return
        }

        val input = EditText(this).apply {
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
                if (entered == expectedCode) {
                    dialog.dismiss()
                    completeWithAuthenticatedDataset()
                } else {
                    input.error = "Incorrect ${if (isPassMode) "password" else "passcode"}"
                }
            }
        }
        dialog.show()
    }

    private fun completeWithAuthenticatedDataset() {
        val titleId = intent.getStringExtra(EXTRA_TITLE_ID) ?: ""
        val webDomain = intent.getStringExtra(EXTRA_WEB_DOMAIN)
        val pkgName = intent.getStringExtra(EXTRA_PACKAGE_NAME)

        val usernameId: AutofillId? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(EXTRA_USERNAME_ID, AutofillId::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(EXTRA_USERNAME_ID)
        }
        val passwordId: AutofillId? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(EXTRA_PASSWORD_ID, AutofillId::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(EXTRA_PASSWORD_ID)
        }

        val cred = CodeLockAutofillRepository
            .findMatchingCredentials(this, webDomain, pkgName)
            .firstOrNull { it.titleId == titleId }

        if (cred == null) {
            cancelAuth()
            return
        }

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
