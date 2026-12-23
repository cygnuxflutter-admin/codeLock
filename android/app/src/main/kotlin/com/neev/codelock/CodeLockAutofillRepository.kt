package com.neev.codelock

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import java.io.File

data class AutofillCredential(
    val titleId: String,
    val title: String,
    val username: String,
    val password: String,
    val website: String,
    /** The row that holds the password, to update it. */
    val passwordValueId: String?
)

/**
 * Reads and writes encrypted credentials inside Flutter's Pocket.sqlite database
 * so Android Autofill works seamlessly with in-app records.
 */
object CodeLockAutofillRepository {

    private const val WEB_LOGINS_CAT_ID = "F_1504089660460107"
    private const val LOGINS_CAT_ID = "F_1504089248526616"

    private fun resolveDbFile(context: Context): File? {
        val dataDir = context.filesDir?.parentFile
        val flutterDb = if (dataDir != null) {
            File(dataDir, "app_flutter/app_data/Pocket.sqlite")
        } else {
            null
        }
        if (flutterDb != null && flutterDb.exists()) return flutterDb

        val localDb = File(context.filesDir, "app_data/Pocket.sqlite")
        if (localDb.exists()) return localDb
        return null
    }

    fun isVaultLockedOutOrNotLoggedIn(context: Context): Boolean {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val isLogin = prefs.getBoolean("flutter.isLogin", false)
        if (!isLogin) return true
        return PasscodeTries.isLockedOut(context)
    }

    /** Every login in the vault. Call only after the user has unlocked it. */
    fun loadLogins(context: Context): List<AutofillCredential> {
        val dbFile = resolveDbFile(context) ?: return emptyList()

        val db = try {
            SQLiteDatabase.openDatabase(dbFile.absolutePath, null, SQLiteDatabase.OPEN_READONLY)
        } catch (_: Exception) {
            return emptyList()
        }

        return try {
            val titles = mutableMapOf<String, Pair<String, String>>() // titleId -> (titleName, catId)
            db.rawQuery("SELECT TITLE_ID, TITLE_NAME, CAT_ID FROM TITLES", null).use { cursor ->
                while (cursor.moveToNext()) {
                    val id = cursor.getString(0) ?: continue
                    val name = cursor.getString(1) ?: "Saved Login"
                    val catId = cursor.getString(2) ?: ""
                    titles[id] = Pair(name, catId)
                }
            }

            data class MutableFields(
                var titleName: String,
                var username: String = "",
                var password: String = "",
                var passwordValueId: String? = null,
                var website: String = ""
            )

            val grouped = mutableMapOf<String, MutableFields>()
            db.rawQuery(
                "SELECT TITLE_ID, TITLE_NAME, SUB_NAME, SUB_FIELD_TYPE, VALUE, VALUE_ID FROM DESCRIPTIONS",
                null
            ).use { cursor ->
                while (cursor.moveToNext()) {
                    val titleId = cursor.getString(0) ?: continue
                    val rowTitle = cursor.getString(1)
                    val subName = (cursor.getString(2) ?: "").trim().lowercase()
                    val subType = (cursor.getString(3) ?: "").trim()
                    val decrypted = (CodeLockCrypto.decrypt(context, cursor.getString(4)) ?: "").trim()
                    if (decrypted.isEmpty()) continue

                    val entry = grouped.getOrPut(titleId) {
                        val fallbackTitle = titles[titleId]?.first ?: rowTitle ?: "Saved Login"
                        MutableFields(titleName = fallbackTitle)
                    }

                    when {
                        subType == "2" || subName.contains("password") || subName.contains("passcode") -> {
                            if (entry.password.isEmpty()) {
                                entry.password = decrypted
                                entry.passwordValueId = cursor.getString(5)
                            }
                        }
                        subType == "8" || subName.contains("user") || subName.contains("email") || subName.contains("login") -> {
                            if (entry.username.isEmpty()) entry.username = decrypted
                        }
                        subType == "9" || subName.contains("url") || subName.contains("website") || subName.contains("site") -> {
                            if (entry.website.isEmpty()) entry.website = decrypted
                        }
                    }
                }
            }

            grouped.entries
                .filter { (_, fields) -> fields.username.isNotEmpty() || fields.password.isNotEmpty() }
                .map { (titleId, fields) ->
                    AutofillCredential(
                        titleId = titleId,
                        title = fields.titleName,
                        username = fields.username,
                        password = fields.password,
                        website = fields.website,
                        passwordValueId = fields.passwordValueId
                    )
                }
                .sortedBy { it.title.lowercase() }
        } catch (_: Exception) {
            emptyList()
        } finally {
            try {
                db.close()
            } catch (_: Exception) {
            }
        }
    }

    fun saveCredential(
        context: Context,
        title: String,
        username: String,
        password: String,
        website: String?,
        packageName: String?
    ): Boolean {
        if (username.isBlank() && password.isBlank()) return false
        val dbFile = resolveDbFile(context) ?: return false
        val saved = findSaved(context, title, username, website, packageName)
        if (saved != null && password.isNotBlank()) {
            if (saved.password == password) return true
            return updatePassword(context, dbFile, saved, password)
        }

        val db = try {
            SQLiteDatabase.openDatabase(dbFile.absolutePath, null, SQLiteDatabase.OPEN_READWRITE)
        } catch (_: Exception) {
            return false
        }

        return try {
            val targetCatId = resolveLoginCategoryId(db)
            val subFields = mutableMapOf<String, String>() // normalized subName -> subId
            db.rawQuery(
                "SELECT SUB_ID, SUB_NAME FROM SUB_CAT WHERE CAT_ID = ?",
                arrayOf(targetCatId)
            ).use { c ->
                while (c.moveToNext()) {
                    val subId = c.getString(0) ?: continue
                    val subName = (c.getString(1) ?: "").trim().lowercase()
                    subFields[subName] = subId
                }
            }

            val nowMicros = System.currentTimeMillis() * 1000L
            val titleId = "F_$nowMicros"
            val cleanTitle = formatTitleCase(title.ifBlank { "Saved Login" })

            db.beginTransaction()
            try {
                val titleValues = ContentValues().apply {
                    put("CAT_ID", targetCatId)
                    put("TITLE_ID", titleId)
                    put("TITLE_NAME", cleanTitle)
                    put("OPENED_COUNT", "0")
                }
                db.insert("TITLES", null, titleValues)

                var idx = 0
                if (username.isNotBlank()) {
                    val userSubId = subFields.entries
                        .firstOrNull { it.key.contains("user") || it.key.contains("email") }
                        ?.value ?: "${titleId}_user"
                    val userValues = ContentValues().apply {
                        put("CAT_ID", targetCatId)
                        put("SUB_ID", userSubId)
                        put("SUB_NAME", "UserName")
                        put("SUB_FIELD_TYPE", "1")
                        put("TITLE_ID", titleId)
                        put("TITLE_NAME", cleanTitle)
                        put("VALUE_ID", "F_${nowMicros}_${idx++}")
                        put("VALUE", CodeLockCrypto.encrypt(context, username.trim()))
                    }
                    db.insert("DESCRIPTIONS", null, userValues)
                }

                if (password.isNotBlank()) {
                    val passSubId = subFields.entries
                        .firstOrNull { it.key.contains("password") }
                        ?.value ?: "${titleId}_pass"
                    val passValues = ContentValues().apply {
                        put("CAT_ID", targetCatId)
                        put("SUB_ID", passSubId)
                        put("SUB_NAME", "Password")
                        put("SUB_FIELD_TYPE", "2")
                        put("TITLE_ID", titleId)
                        put("TITLE_NAME", cleanTitle)
                        put("VALUE_ID", "F_${nowMicros}_${idx++}")
                        put("VALUE", CodeLockCrypto.encrypt(context, password))
                    }
                    db.insert("DESCRIPTIONS", null, passValues)
                }

                if (!website.isNullOrBlank()) {
                    val webSubId = subFields.entries
                        .firstOrNull { it.key.contains("url") || it.key.contains("web") }
                        ?.value ?: "${titleId}_web"
                    val webValues = ContentValues().apply {
                        put("CAT_ID", targetCatId)
                        put("SUB_ID", webSubId)
                        put("SUB_NAME", "Website")
                        put("SUB_FIELD_TYPE", "9")
                        put("TITLE_ID", titleId)
                        put("TITLE_NAME", cleanTitle)
                        put("VALUE_ID", "F_${nowMicros}_${idx++}")
                        put("VALUE", CodeLockCrypto.encrypt(context, website.trim()))
                    }
                    db.insert("DESCRIPTIONS", null, webValues)
                }

                db.setTransactionSuccessful()
                true
            } finally {
                db.endTransaction()
            }
        } catch (_: Exception) {
            false
        } finally {
            try {
                db.close()
            } catch (_: Exception) {
            }
        }
    }

    /** The saved login this one replaces, or null when it is a new login. */
    private fun findSaved(
        context: Context,
        title: String,
        username: String,
        website: String?,
        packageName: String?
    ): AutofillCredential? {
        // Any app can claim a page address, so only a browser may change the
        // login of a website.
        if (!website.isNullOrBlank() && !AutofillMatch.isBrowser(packageName)) return null
        val sameSite = loadLogins(context).filter {
            it.passwordValueId != null &&
                if (website.isNullOrBlank()) {
                    it.website.isBlank() && it.title.trim().equals(title.trim(), ignoreCase = true)
                } else {
                    AutofillMatch.hostOf(it.website) == AutofillMatch.hostOf(website) &&
                        it.website.isNotBlank()
                }
        }
        // A sign-in split over two pages has no username on the second one.
        if (username.isBlank()) return sameSite.singleOrNull()
        return sameSite.firstOrNull { it.username.equals(username.trim(), ignoreCase = true) }
    }

    private fun updatePassword(
        context: Context,
        dbFile: File,
        saved: AutofillCredential,
        password: String
    ): Boolean = try {
        SQLiteDatabase.openDatabase(dbFile.absolutePath, null, SQLiteDatabase.OPEN_READWRITE).use { db ->
            val values = ContentValues().apply {
                put("VALUE", CodeLockCrypto.encrypt(context, password))
            }
            db.update(
                "DESCRIPTIONS",
                values,
                "VALUE_ID = ? AND TITLE_ID = ?",
                arrayOf(saved.passwordValueId, saved.titleId)
            ) == 1
        }
    } catch (_: Exception) {
        false
    }

    private fun resolveLoginCategoryId(db: SQLiteDatabase): String {
        val candidates = listOf(WEB_LOGINS_CAT_ID, LOGINS_CAT_ID)
        for (cid in candidates) {
            db.rawQuery("SELECT CAT_ID FROM CAT_MAIN WHERE CAT_ID = ?", arrayOf(cid)).use { c ->
                if (c.moveToFirst()) return cid
            }
        }
        db.rawQuery(
            "SELECT CAT_ID FROM CAT_MAIN WHERE LOWER(CAT_NAME) LIKE '%login%' LIMIT 1",
            null
        ).use { c ->
            if (c.moveToFirst()) return c.getString(0)
        }
        return WEB_LOGINS_CAT_ID
    }

    private fun formatTitleCase(raw: String): String {
        return raw.trim()
            .split(Regex("\\s+"))
            .filter { it.isNotEmpty() }
            .joinToString(" ") { word ->
                word.replaceFirstChar { ch ->
                    if (ch.isLowerCase()) ch.titlecase() else ch.toString()
                }
            }
    }
}
