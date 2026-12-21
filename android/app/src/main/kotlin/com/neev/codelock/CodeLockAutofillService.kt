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
        var usernameId: AutofillId? = null,
        var passwordId: AutofillId? = null,
        var usernameValue: String = "",
        var passwordValue: String = "",
        var webDomain: String? = null,
        var packageName: String? = null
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
        if (form.usernameId == null && form.passwordId == null) {
            callback.onSuccess(null)
            return
        }

        val responseBuilder = FillResponse.Builder()
        val credentials = CodeLockAutofillRepository.findMatchingCredentials(
            this,
            form.webDomain,
            form.packageName
        )

        var addedDataset = false
        credentials.forEachIndexed { index, cred ->
            val canFillUser = form.usernameId != null && cred.username.isNotEmpty()
            val canFillPass = form.passwordId != null && cred.password.isNotEmpty()
            if (!canFillUser && !canFillPass) return@forEachIndexed

            val presentation = RemoteViews(packageName, R.layout.autofill_dataset_item).apply {
                setTextViewText(R.id.autofill_title, cred.title)
                setTextViewText(
                    R.id.autofill_subtitle,
                    cred.username.ifEmpty { "Tap to verify & autofill" }
                )
            }

            val authIntent = Intent(this, AutofillAuthActivity::class.java).apply {
                putExtra(AutofillAuthActivity.EXTRA_TITLE_ID, cred.titleId)
                putExtra(AutofillAuthActivity.EXTRA_LABEL, cred.title)
                putExtra(AutofillAuthActivity.EXTRA_SUBTITLE, cred.username)
                putExtra(AutofillAuthActivity.EXTRA_WEB_DOMAIN, form.webDomain)
                putExtra(AutofillAuthActivity.EXTRA_PACKAGE_NAME, form.packageName)
                form.usernameId?.let { putExtra(AutofillAuthActivity.EXTRA_USERNAME_ID, it) }
                form.passwordId?.let { putExtra(AutofillAuthActivity.EXTRA_PASSWORD_ID, it) }
            }

            val sender = PendingIntent.getActivity(
                this,
                4000 + index,
                authIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            ).intentSender

            val datasetBuilder = Dataset.Builder(presentation)
                .setAuthentication(sender)
            // Placeholder values required so Android knows which fields this Dataset targets.
            if (canFillUser) {
                datasetBuilder.setValue(form.usernameId!!, null)
            }
            if (canFillPass) {
                datasetBuilder.setValue(form.passwordId!!, null)
            }
            responseBuilder.addDataset(datasetBuilder.build())
            addedDataset = true
        }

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

        if (!addedDataset && requiredIds.isEmpty()) {
            callback.onSuccess(null)
            return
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
        val title = resolveDisplayTitle(form.webDomain, form.packageName)
        val saved = CodeLockAutofillRepository.saveCredential(
            context = this,
            title = title,
            username = form.usernameValue,
            password = form.passwordValue,
            website = form.webDomain
        )

        if (saved) {
            callback.onSuccess()
        } else {
            callback.onFailure("Unable to save credential to CodeLock")
        }
    }

    private fun parseStructure(structure: AssistStructure): ParsedForm {
        val form = ParsedForm(
            packageName = structure.activityComponent?.packageName
        )
        for (i in 0 until structure.windowNodeCount) {
            val root = structure.getWindowNodeAt(i).rootViewNode
            traverseNode(root, form)
        }
        return form
    }

    private fun traverseNode(node: AssistStructure.ViewNode?, form: ParsedForm) {
        if (node == null) return

        val domain = node.webDomain
        if (!domain.isNullOrBlank() && form.webDomain.isNullOrBlank()) {
            form.webDomain = domain
        }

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
                isPasswordByHint || isPasswordByInputType || isPasswordByMeta -> {
                    if (form.passwordId == null) form.passwordId = autofillId
                    if (textValue.isNotEmpty()) form.passwordValue = textValue
                }
                isUsernameByHint || isUsernameByInputType || isUsernameByMeta -> {
                    if (form.usernameId == null) form.usernameId = autofillId
                    if (textValue.isNotEmpty()) form.usernameValue = textValue
                }
            }
        }

        for (i in 0 until node.childCount) {
            traverseNode(node.getChildAt(i), form)
        }
    }

    private fun resolveDisplayTitle(webDomain: String?, pkgName: String?): String {
        if (!webDomain.isNullOrBlank()) {
            val clean = webDomain.removePrefix("www.")
            val base = clean.substringBefore(".")
            if (base.isNotBlank()) return base
        }
        if (!pkgName.isNullOrBlank()) {
            val parts = pkgName.split(".")
            val label = parts.lastOrNull { it != "android" && it != "app" && it != "com" && it.length > 2 }
            if (!label.isNullOrBlank()) return label
        }
        return "Web Login"
    }
}
