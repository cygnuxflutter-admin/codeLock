package com.neev.codelock

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * Keeps this phone's vault key. The key is random, and is stored only after Android's
 * Keystore has locked it, so a copy of the app's files is not enough to read the vault.
 */
object VaultKeyStore {
    private const val PROVIDER = "AndroidKeyStore"
    private const val ALIAS = "codelock_vault_key"
    private const val PREFS = "codelock_vault_key"
    private const val FIELD = "locked_key"
    private const val TRANSFORMATION = "AES/GCM/NoPadding"
    private const val IV_LENGTH = 12

    @Volatile
    private var cached: ByteArray? = null

    fun exists(context: Context): Boolean = lockedKey(context) != null

    /** The vault key, or null when none was made yet. Throws when it cannot be opened. */
    @Synchronized
    fun load(context: Context): ByteArray? {
        cached?.let { return it }
        val locked = lockedKey(context) ?: return null
        var failure: Exception? = null
        // The Keystore can fail for a moment, for example right after the phone starts.
        repeat(3) { attempt ->
            try {
                return unlock(locked).also { cached = it }
            } catch (e: Exception) {
                failure = e
                Thread.sleep(150L * (attempt + 1))
            }
        }
        throw failure!!
    }

    /** Makes the key once. An existing key is never replaced. */
    @Synchronized
    fun loadOrCreate(context: Context): ByteArray {
        load(context)?.let { return it }
        val key = ByteArray(32).also { SecureRandom().nextBytes(it) }
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, createWrappingKey())
        val locked = Base64.encodeToString(cipher.iv + cipher.doFinal(key), Base64.NO_WRAP)
        check(unlock(locked).contentEquals(key)) { "The stored key does not match" }
        val saved = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putString(FIELD, locked).commit()
        check(saved) { "The key could not be saved" }
        cached = key
        return key
    }

    private fun lockedKey(context: Context): String? =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(FIELD, null)

    private fun unlock(locked: String): ByteArray {
        val bytes = Base64.decode(locked, Base64.NO_WRAP)
        val store = KeyStore.getInstance(PROVIDER).apply { load(null) }
        val wrappingKey = store.getKey(ALIAS, null) as? SecretKey
            ?: throw IllegalStateException("The Keystore key is missing")
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, wrappingKey, GCMParameterSpec(128, bytes, 0, IV_LENGTH))
        return cipher.doFinal(bytes, IV_LENGTH, bytes.size - IV_LENGTH)
    }

    private fun createWrappingKey(): SecretKey {
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, PROVIDER)
        generator.init(
            KeyGenParameterSpec.Builder(
                ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build()
        )
        return generator.generateKey()
    }
}
