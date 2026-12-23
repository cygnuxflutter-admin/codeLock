package com.neev.codelock

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.speech.RecognizerIntent
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Reads the text on a photo with a model inside the app, and asks the phone's own
 * speech window for text. Neither needs a permission: the camera app and the speech
 * window hold their own.
 */
class PhoneInput(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private var listening: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "readPhoto" -> readPhoto(call.argument<String>("path").orEmpty(), result)
            "listen" -> listen(result)
            else -> result.notImplemented()
        }
    }

    private fun readPhoto(path: String, result: MethodChannel.Result) {
        val image = try {
            InputImage.fromFilePath(activity, Uri.fromFile(File(path)))
        } catch (_: Exception) {
            result.error("BAD_PHOTO", "The photo could not be opened", null)
            return
        }
        // This model reads both Hindi and English letters.
        val reader = TextRecognition.getClient(DevanagariTextRecognizerOptions.Builder().build())
        reader.process(image)
            .addOnSuccessListener { text ->
                result.success(text.textBlocks.flatMap { it.lines }.map { line ->
                    val box = line.boundingBox
                    mapOf(
                        "text" to line.text,
                        "left" to (box?.left ?: 0),
                        "top" to (box?.top ?: 0),
                        "right" to (box?.right ?: 0),
                        "bottom" to (box?.bottom ?: 0)
                    )
                })
            }
            .addOnFailureListener {
                result.error("NOT_READ", "The photo could not be read", null)
            }
            .addOnCompleteListener { reader.close() }
    }

    private fun listen(result: MethodChannel.Result) {
        if (listening != null) {
            result.success(null)
            return
        }
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE, "en-IN")
            .putExtra(RecognizerIntent.EXTRA_PROMPT, "Ask Vault Assistant")
            .putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
            // A wish, not a promise: the phone's speech service decides.
            .putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
        listening = result
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQUEST_SPEECH)
        } catch (_: ActivityNotFoundException) {
            listening = null
            result.error("NO_SPEECH", "This phone has no speech service", null)
        }
    }

    /** True when the result was for this class. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_SPEECH) return false
        val words = if (resultCode == Activity.RESULT_OK) {
            data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()
        } else {
            null
        }
        listening?.success(words)
        listening = null
        return true
    }

    private companion object {
        const val REQUEST_SPEECH = 7301
    }
}
