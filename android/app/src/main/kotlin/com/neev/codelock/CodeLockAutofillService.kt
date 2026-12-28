package com.neev.codelock

import android.app.PendingIntent
import android.app.assist.AssistStructure
import android.content.Intent
import android.os.Build
import android.os.CancellationSignal
import android.service.autofill.AutofillService
import android.service.autofill.Dataset
import android.service.autofill.FillCallback
import android.service.autofill.FillRequest
import android.service.autofill.FillResponse
import android.service.autofill.SaveCallback
import android.service.autofill.SaveInfo
import android.service.autofill.SaveRequest
import android.text.InputType
import android.view.View
import android.view.autofill.AutofillId
import android.widget.RemoteViews
import androidx.annotation.RequiresApi

@RequiresApi(Build.VERSION_CODES.O)
class CodeLockAutofillService : AutofillService() {

    private data class ParsedForm(
        val usernameId: AutofillId?,
        val passwordId: AutofillId?,
        val usernameValue: String,
        val passwordValue: String,
        val webDomain: String?,
        val packageName: String?
    )

    override fun onFillRequest(
        request: FillRequest,
        cancellationSignal: CancellationSignal,
        callback: FillCallback
    ) {
        if (CodeLockAutofillRepository.isVaultLockedOutOrNotLoggedIn(this)) {
            callback.onSuccess(null)
            return
        }

        val structure = request.fillContexts.lastOrNull()?.structure
        if (structure == null) {
            callback.onSuccess(null)
            return
        }

        val form = parseStructure(structure)
        // Never offer to fill or save CodeLock's own passcode, or the screen lock of
        // the phone.
        if (form.packageName == packageName || asksForScreenLock(structure)) {
            callback.onSuccess(null)
            return
        }
        if (form.usernameId == null && form.passwordId == null) {
            callback.onSuccess(null)
            return
        }

        val responseBuilder = FillResponse.Builder()
        // The vault is not read before the user unlocks it, so the screen that
        // asks learns nothing about what is saved.
        val presentation = RemoteViews(packageName, R.layout.autofill_dataset_item).apply {
            setTextViewText(R.id.autofill_title, "Unlock CodeLock")
            setTextViewText(R.id.autofill_subtitle, "Tap to fill from your vault")
        }
        val authIntent = Intent(this, AutofillAuthActivity::class.java).apply {
            putExtra(AutofillAuthActivity.EXTRA_WEB_DOMAIN, form.webDomain)
            putExtra(AutofillAuthActivity.EXTRA_PACKAGE_NAME, form.packageName)
            form.usernameId?.let { putExtra(AutofillAuthActivity.EXTRA_USERNAME_ID, it) }
            form.passwordId?.let { putExtra(AutofillAuthActivity.EXTRA_PASSWORD_ID, it) }
        }
        val sender = PendingIntent.getActivity(
            this,
            4000,
            authIntent,
            PendingIntent.FLAG_CANCEL_CURRENT or PendingIntent.FLAG_IMMUTABLE
        ).intentSender
        val dataset = Dataset.Builder(presentation).setAuthentication(sender)
        // Empty values tell Android which fields this entry fills.
        form.usernameId?.let { dataset.setValue(it, null) }
        form.passwordId?.let { dataset.setValue(it, null) }
        responseBuilder.addDataset(dataset.build())

        val requiredIds = mutableListOf<AutofillId>()
        form.usernameId?.let { requiredIds.add(it) }
        form.passwordId?.let { requiredIds.add(it) }

        if (requiredIds.isNotEmpty()) {
            var saveTypes = 0
            if (form.usernameId != null) saveTypes = saveTypes or SaveInfo.SAVE_DATA_TYPE_USERNAME
            if (form.passwordId != null) saveTypes = saveTypes or SaveInfo.SAVE_DATA_TYPE_PASSWORD
            val saveInfo = SaveInfo.Builder(saveTypes, requiredIds.toTypedArray()).build()
            responseBuilder.setSaveInfo(saveInfo)
        }

        callback.onSuccess(responseBuilder.build())
    }

    override fun onSaveRequest(request: SaveRequest, callback: SaveCallback) {
        if (CodeLockAutofillRepository.isVaultLockedOutOrNotLoggedIn(this)) {
            callback.onFailure("CodeLock vault is not unlocked or configured.")
            return
        }

        val structure = request.fillContexts.lastOrNull()?.structure
        if (structure == null) {
            callback.onFailure("No form data found")
            return
        }

        val form = parseStructure(structure)
        val title = AutofillMatch.titleFor(form.webDomain, form.packageName)
        val saved = CodeLockAutofillRepository.saveCredential(
            context = this,
            title = title,
            username = form.usernameValue,
            password = form.passwordValue,
            website = form.webDomain,
            packageName = form.packageName
        )

        if (saved) {
            callback.onSuccess()
        } else {
            callback.onFailure("Unable to save credential to CodeLock")
        }
    }

    /**
     * Settings has its own screens for the PIN of the phone, apart from Wi-Fi. Phone
     * makers can name them differently.
     */
    private fun asksForScreenLock(structure: AssistStructure): Boolean {
        val screen = structure.activityComponent ?: return false
        if (screen.className.startsWith("com.android.settings.password.")) return true
        return screen.packageName.contains("settings") &&
            SCREEN_LOCK_NAMES.any { screen.className.contains(it) }
    }

    private fun parseStructure(structure: AssistStructure): ParsedForm {
        val found = mutableListOf<LoginField<AutofillId>>()
        val domains = mutableListOf<String>()
        for (i in 0 until structure.windowNodeCount) {
            traverseNode(structure.getWindowNodeAt(i).rootViewNode, null, found, domains)
        }
        val fields = LoginFields.ofOneSite(found, domains.firstOrNull())
        val (passwords, usernames) = fields.partition { it.isPassword }
        return ParsedForm(
            usernameId = usernames.firstOrNull()?.id,
            passwordId = passwords.firstOrNull()?.id,
            usernameValue = usernames.lastOrNull { it.value.isNotEmpty() }?.value ?: "",
            passwordValue = passwords.lastOrNull { it.value.isNotEmpty() }?.value ?: "",
            // The site of the fields, not of the page around them.
            webDomain = if (fields.isEmpty()) domains.firstOrNull() else fields.first().domain,
            packageName = structure.activityComponent?.packageName
        )
    }

    /** [frameDomain] is the site of the page or frame around this node. */
    private fun traverseNode(
        node: AssistStructure.ViewNode?,
        frameDomain: String?,
        found: MutableList<LoginField<AutofillId>>,
        domains: MutableList<String>
    ) {
        if (node == null) return

        val ownDomain = node.webDomain?.takeIf { it.isNotBlank() }
        if (ownDomain != null) domains.add(ownDomain)
        val domain = ownDomain ?: frameDomain

        val autofillId = node.autofillId
        if (autofillId != null) {
            val hints = node.autofillHints?.map { it.lowercase() } ?: emptyList()
            val idEntry = (node.idEntry ?: "").lowercase()
            val hintText = (node.hint ?: "").lowercase()
            val inputType = node.inputType
            val textValue = node.autofillValue?.let {
                if (it.isText) it.textValue?.toString() ?: "" else ""
            } ?: (node.text?.toString() ?: "")

            val isPasswordByHint = hints.any { it.contains("password") }
            val variation = inputType and InputType.TYPE_MASK_VARIATION
            val isPasswordByInputType =
                (inputType and InputType.TYPE_MASK_CLASS) == InputType.TYPE_CLASS_TEXT &&
                    (variation == InputType.TYPE_TEXT_VARIATION_PASSWORD ||
                        variation == InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD ||
                        variation == InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD)
            val isPasswordByMeta = idEntry.contains("pass") || idEntry.contains("pwd") ||
                hintText.contains("password")

            val isUsernameByHint = hints.any {
                it == View.AUTOFILL_HINT_USERNAME ||
                    it == View.AUTOFILL_HINT_EMAIL_ADDRESS ||
                    it.contains("user") ||
                    it.contains("email")
            }
            val isUsernameByInputType =
                variation == InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS ||
                    variation == InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS
            val isUsernameByMeta = idEntry.contains("user") ||
                idEntry.contains("email") ||
                idEntry.contains("login") ||
                hintText.contains("user") ||
                hintText.contains("email")

            when {
                isPasswordByHint || isPasswordByInputType || isPasswordByMeta ->
                    found.add(LoginField(autofillId, true, textValue, domain))
                isUsernameByHint || isUsernameByInputType || isUsernameByMeta ->
                    found.add(LoginField(autofillId, false, textValue, domain))
            }
        }

        for (i in 0 until node.childCount) {
            traverseNode(node.getChildAt(i), domain, found, domains)
        }
    }

    private companion object {
        val SCREEN_LOCK_NAMES = listOf(
            "LockPassword", "ChooseLock", "ConfirmLock", "UnlockPassword", "CommonPassword"
        )
    }
}
