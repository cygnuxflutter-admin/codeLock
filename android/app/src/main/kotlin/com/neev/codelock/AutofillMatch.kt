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

    /** The saved login that a new one replaces, or null when it is a new login. */
    fun savedLogin(
        logins: List<AutofillCredential>,
        title: String,
        username: String,
        password: String,
        website: String?,
        packageName: String?
    ): AutofillCredential? {
        // Any app can claim a page address, so only a browser may change the
        // login of a website.
        if (!website.isNullOrBlank() && !isBrowser(packageName)) return null
        val sameSite = logins.filter {
            it.passwordValueId != null &&
                if (website.isNullOrBlank()) {
                    it.website.isBlank() && it.title.trim().equals(title.trim(), ignoreCase = true)
                } else {
                    hostOf(website).isNotEmpty() && hostOf(it.website) == hostOf(website)
                }
        }
        val sameUser = sameSite.filter {
            username.isBlank() || it.username.equals(username.trim(), ignoreCase = true)
        }
        // Without a username the password may belong to another account. Without
        // a page address it may belong to another app: com.shop.mobile and
        // com.bank.mobile are both "mobile" here. Then nothing is replaced.
        if (username.isBlank() || website.isNullOrBlank()) {
            return sameUser.firstOrNull { it.password == password }
        }
        return sameUser.firstOrNull()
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
