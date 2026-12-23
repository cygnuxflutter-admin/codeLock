package com.neev.codelock

import android.content.Context
import android.util.Base64
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.IvParameterSpec
import javax.crypto.spec.SecretKeySpec

/**
 * Cipher matching Dart's EncryptionHelper (`lib/custom/encryption_helper.dart`)
 * so Android Autofill can securely decrypt and encrypt records in Pocket.sqlite.
 */
object CodeLockCrypto {
    private const val PREFIX = "cdlk_enc:"
    private val keyBytes = "c0deL0ckV@ult!S3cur3K3y#2026A3S+".toByteArray(Charsets.UTF_8)
    private val ivBytes = "c0deL0ck!V@ult16".toByteArray(Charsets.UTF_8)

    /** Marks a value locked with this phone's own key, in AES-256-GCM. */
    private const val PHONE_PREFIX = "cdlk_v2:"
    private const val NONCE_LENGTH = 12

    fun encrypt(context: Context, plainText: String?): String? {
        if (plainText.isNullOrEmpty()) return plainText
        if (plainText.startsWith(PREFIX) || plainText.startsWith(PHONE_PREFIX)) return plainText
        // Throws when the key exists but cannot be opened, so nothing weaker is saved.
        val phoneKey = VaultKeyStore.load(context)
        if (phoneKey != null) {
            val nonce = ByteArray(NONCE_LENGTH).also { SecureRandom().nextBytes(it) }
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, SecretKeySpec(phoneKey, "AES"), GCMParameterSpec(128, nonce))
            val locked = cipher.doFinal(plainText.toByteArray(Charsets.UTF_8))
            return PHONE_PREFIX + Base64.encodeToString(nonce + locked, Base64.NO_WRAP)
        }
        // An error here must stop the save. Plain text is never stored instead.
        val cipher = Cipher.getInstance("AES/CBC/PKCS5Padding")
        cipher.init(
            Cipher.ENCRYPT_MODE,
            SecretKeySpec(keyBytes, "AES"),
            IvParameterSpec(ivBytes)
        )
        val encrypted = cipher.doFinal(plainText.toByteArray(Charsets.UTF_8))
        return PREFIX + Base64.encodeToString(encrypted, Base64.NO_WRAP)
    }

    fun decrypt(context: Context, encryptedText: String?): String? {
        if (encryptedText.isNullOrEmpty()) return encryptedText
        if (encryptedText.startsWith(PHONE_PREFIX)) {
            return try {
                val bytes = Base64.decode(encryptedText.substring(PHONE_PREFIX.length), Base64.NO_WRAP)
                val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                cipher.init(
                    Cipher.DECRYPT_MODE,
                    SecretKeySpec(VaultKeyStore.load(context)!!, "AES"),
                    GCMParameterSpec(128, bytes, 0, NONCE_LENGTH)
                )
                String(cipher.doFinal(bytes, NONCE_LENGTH, bytes.size - NONCE_LENGTH), Charsets.UTF_8)
            } catch (_: Exception) {
                null
            }
        }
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
