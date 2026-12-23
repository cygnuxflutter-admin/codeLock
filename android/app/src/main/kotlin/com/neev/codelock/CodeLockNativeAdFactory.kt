package com.neev.codelock

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.view.LayoutInflater
import android.view.View
import android.widget.Button
import android.widget.ImageView
import android.widget.TextView
import androidx.annotation.LayoutRes
import androidx.core.graphics.ColorUtils
import com.google.android.gms.ads.nativead.AdChoicesView
import com.google.android.gms.ads.nativead.MediaView
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin.NativeAdFactory

class CodeLockNativeAdFactory(
    private val context: Context,
    @param:LayoutRes private val layoutResId: Int
) : NativeAdFactory {
    override fun createNativeAd(
        nativeAd: NativeAd,
        customOptions: MutableMap<String, Any>?
    ): NativeAdView {
        val nativeAdView = LayoutInflater.from(context)
            .inflate(layoutResId, null) as NativeAdView

        with(nativeAdView) {
            val headlineView = findViewById<TextView?>(R.id.ad_headline)
            val bodyView = findViewById<TextView?>(R.id.ad_body)
            val callToActionView = findViewById<Button?>(R.id.ad_call_to_action)
            val iconView = findViewById<ImageView?>(R.id.ad_icon)
            val mediaView = findViewById<MediaView?>(R.id.ad_media)
            val adChoicesView = findViewById<AdChoicesView?>(R.id.ad_choices)

            if (headlineView != null) {
                headlineView.text = nativeAd.headline
                this.headlineView = headlineView
            }

            if (bodyView != null) {
                val body = nativeAd.body
                if (body.isNullOrBlank()) {
                    bodyView.visibility = View.GONE
                } else {
                    bodyView.visibility = View.VISIBLE
                    bodyView.text = body
                }
                this.bodyView = bodyView
            }

            if (callToActionView != null) {
                callToActionView.clipToOutline = true
                val cta = nativeAd.callToAction
                if (cta.isNullOrBlank()) {
                    callToActionView.visibility = View.GONE
                } else {
                    callToActionView.visibility = View.VISIBLE
                    callToActionView.text = cta
                }
                this.callToActionView = callToActionView
            }

            if (iconView != null) {
                val drawable = nativeAd.icon?.drawable
                if (drawable == null) {
                    iconView.visibility = View.GONE
                } else {
                    iconView.setImageDrawable(drawable)
                    iconView.visibility = View.VISIBLE
                }
                this.iconView = iconView
            }

            if (mediaView != null) {
                this.mediaView = mediaView
            }

            if (adChoicesView != null) {
                this.adChoicesView = adChoicesView
            }

            applyTheme(customOptions, headlineView, bodyView, callToActionView)

            setNativeAd(nativeAd)
        }

        return nativeAdView
    }

    /** Matches the app theme. The Flutter card behind the ad draws the background. */
    private fun NativeAdView.applyTheme(
        options: Map<String, Any>?,
        headline: TextView?,
        body: TextView?,
        callToAction: Button?
    ) {
        fun color(key: String): Int? = (options?.get(key) as? Number)?.toInt()
        val headlineColor = color("headlineColor") ?: return

        background = null
        headline?.setTextColor(headlineColor)
        color("bodyColor")?.let { body?.setTextColor(it) }
        color("accentColor")?.let { accent ->
            val tint = ColorStateList.valueOf(accent)
            callToAction?.backgroundTintList = tint
            // Readable label on light accents as well as dark ones.
            callToAction?.setTextColor(
                if (ColorUtils.calculateLuminance(accent) > 0.45) Color.BLACK else Color.WHITE
            )
        }
    }
}
