package com.neev.codelock

import android.util.Base64
import javax.crypto.Cipher
import javax.crypto.spec.IvParameterSpec
import javax.crypto.spec.SecretKeySpec

/**
 * AES-256-CBC cipher matching Dart's EncryptionHelper (`lib/custom/encryption_helper.dart`)
 * so Android Autofill can securely decrypt and encrypt records in Pocket.sqlite.
 */
object CodeLockCrypto {
    private const val PREFIX = "cdlk_enc:"
    private val keyBytes = "c0deL0ckV@ult!S3cur3K3y#2026A3S+".toByteArray(Charsets.UTF_8)
    private val ivBytes = "c0deL0ck!V@ult16".toByteArray(Charsets.UTF_8)

    fun encrypt(plainText: String?): String? {
        if (plainText.isNullOrEmpty()) return plainText
        if (plainText.startsWith(PREFIX)) return plainText
        return try {
            val cipher = Cipher.getInstance("AES/CBC/PKCS5Padding")
            cipher.init(
                Cipher.ENCRYPT_MODE,
                SecretKeySpec(keyBytes, "AES"),
                IvParameterSpec(ivBytes)
            )
            val encrypted = cipher.doFinal(plainText.toByteArray(Charsets.UTF_8))
            PREFIX + Base64.encodeToString(encrypted, Base64.NO_WRAP)
        } catch (_: Exception) {
            plainText
        }
    }

    fun decrypt(encryptedText: String?): String? {
        if (encryptedText.isNullOrEmpty()) return encryptedText
        val raw = if (encryptedText.startsWith(PREFIX)) {
            encryptedText.substring(PREFIX.length)
        } else {
            encryptedText
        }
        return try {
            val cipher = Cipher.getInstance("AES/CBC/PKCS5Padding")
            cipher.init(
                Cipher.DECRYPT_MODE,
                SecretKeySpec(keyBytes, "AES"),
                IvParameterSpec(ivBytes)
            )
            val decoded = Base64.decode(raw, Base64.DEFAULT)
            String(cipher.doFinal(decoded), Charsets.UTF_8)
        } catch (_: Exception) {
            if (encryptedText.startsWith(PREFIX)) raw else encryptedText
        }
    }
}
