package com.neev.codelock

/** Decides which saved logins belong to the page or app that asks. */
object AutofillMatch {

    /** Browsers whose page address can be trusted. Any other app could claim one. */
    private val browsers = setOf(
        "com.android.chrome",
        "com.chrome.beta",
        "com.google.android.apps.chrome",
        "org.mozilla.firefox",
        "org.mozilla.firefox_beta",
        "com.brave.browser",
        "com.microsoft.emmx",
        "com.sec.android.app.sbrowser",
        "com.opera.browser",
        "com.opera.mini.native",
        "com.vivaldi.browser",
        "com.duckduckgo.mobile.android"
    )

    fun isBrowser(packageName: String?): Boolean = packageName in browsers

    /** "https://www.example.com/login" becomes "example.com". Empty when it is not an address. */
    fun hostOf(address: String?): String {
        val host = (address ?: "").trim().lowercase()
            .substringAfter("://")
            .substringBefore('/').substringBefore('?').substringBefore('#')
            .substringAfterLast('@').substringBefore(':')
            .removePrefix("www.").trimEnd('.')
        return if (host.contains('.') && !host.contains(' ')) host else ""
    }

    /** The same site, or a page under it: m.example.com for example.com. */
    fun isSameSite(savedHost: String, askedHost: String): Boolean =
        savedHost.isNotEmpty() && askedHost.isNotEmpty() &&
            (savedHost == askedHost || askedHost.endsWith(".$savedHost"))

    /** com.example or com.example.app for example.com. */
    fun isAppOfSite(savedHost: String, packageName: String): Boolean {
        if (savedHost.isEmpty()) return false
        val name = savedHost.split('.').reversed().joinToString(".")
        val asked = packageName.lowercase()
        return asked == name || asked.startsWith("$name.")
    }

    fun matches(
        website: String,
        title: String,
        webDomain: String?,
        packageName: String?,
        appTitle: String
    ): Boolean {
        val savedHost = hostOf(website)
        val askedHost = hostOf(webDomain)
        if (askedHost.isNotEmpty()) return isSameSite(savedHost, askedHost)
        if (packageName.isNullOrBlank() || isBrowser(packageName)) return false
        // A login that Autofill saved from an app has only the app's name.
        return isAppOfSite(savedHost, packageName) ||
            (website.isBlank() && title.trim().equals(appTitle.trim(), ignoreCase = true))
    }

    /** The name a login saved from this page or app gets. */
    fun titleFor(webDomain: String?, packageName: String?): String {
        if (!webDomain.isNullOrBlank()) {
            val base = webDomain.removePrefix("www.").substringBefore(".")
            if (base.isNotBlank()) return base
        }
        val part = packageName.orEmpty().split(".")
            .lastOrNull { it != "android" && it != "app" && it != "com" && it.length > 2 }
        return if (part.isNullOrBlank()) "Web Login" else part
    }
}
