package com.neev.codelock

import android.content.Context
import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerStateListener

/** Asks Google Play which link this app was installed from. */
object InstallSource {

    /** Answers once: the text from Play, or null when Play could not tell. */
    fun read(context: Context, answer: (String?) -> Unit) {
        var isAnswered = false
        fun reply(text: String?) {
            if (isAnswered) return
            isAnswered = true
            answer(text)
        }
        try {
            val client = InstallReferrerClient.newBuilder(context.applicationContext).build()
            client.startConnection(object : InstallReferrerStateListener {
                override fun onInstallReferrerSetupFinished(code: Int) {
                    val text = try {
                        if (code == InstallReferrerClient.InstallReferrerResponse.OK) {
                            client.installReferrer.installReferrer.orEmpty()
                        } else {
                            null
                        }
                    } catch (_: Exception) {
                        null
                    }
                    try {
                        client.endConnection()
                    } catch (_: Exception) {
                    }
                    reply(text)
                }

                override fun onInstallReferrerServiceDisconnected() = reply(null)
            })
        } catch (_: Exception) {
            reply(null)
        }
    }
}
