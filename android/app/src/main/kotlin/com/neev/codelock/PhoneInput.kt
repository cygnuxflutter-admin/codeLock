package com.neev.codelock

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.speech.RecognizerIntent
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread
import kotlin.math.max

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
        // Opening a large photo takes a while, so the screen must not wait for it.
        thread {
            val photo = openPhoto(path)
            activity.runOnUiThread {
                if (photo == null) {
                    result.error("BAD_PHOTO", "The photo could not be opened", null)
                } else {
                    readText(photo, result)
                }
            }
        }
    }

    /** The photo the right way up, made smaller until it fits in memory. */
    private fun openPhoto(path: String): Bitmap? {
        val size = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, size)
        val longSide = max(size.outWidth, size.outHeight)
        if (longSide <= 0) return null
        var shrink = 1
        while (longSide / shrink > MAX_SIDE) shrink *= 2
        while (longSide / shrink >= MIN_SIDE || shrink == 1) {
            try {
                val options = BitmapFactory.Options().apply { inSampleSize = shrink }
                val photo = BitmapFactory.decodeFile(path, options) ?: return null
                val angle = angleOf(path)
                if (angle == 0f) return photo
                val turned = Bitmap.createBitmap(
                    photo, 0, 0, photo.width, photo.height,
                    Matrix().apply { postRotate(angle) }, true
                )
                if (turned !== photo) photo.recycle()
                return turned
            } catch (_: OutOfMemoryError) {
                shrink *= 2
            } catch (_: Exception) {
                return null
            }
        }
        return null
    }

    private fun angleOf(path: String): Float = try {
        when (ExifInterface(path).getAttributeInt(ExifInterface.TAG_ORIENTATION, 0)) {
            ExifInterface.ORIENTATION_ROTATE_90 -> 90f
            ExifInterface.ORIENTATION_ROTATE_180 -> 180f
            ExifInterface.ORIENTATION_ROTATE_270 -> 270f
            else -> 0f
        }
    } catch (_: Exception) {
        0f
    }

    private fun readText(photo: Bitmap, result: MethodChannel.Result) {
        // This model reads both Hindi and English letters.
        val reader = TextRecognition.getClient(DevanagariTextRecognizerOptions.Builder().build())
        reader.process(InputImage.fromBitmap(photo, 0))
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
            .addOnCompleteListener {
                reader.close()
                photo.recycle()
            }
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

        // Enough for the small print of a whole page.
        const val MAX_SIDE = 4096
        const val MIN_SIDE = 500
    }
}
