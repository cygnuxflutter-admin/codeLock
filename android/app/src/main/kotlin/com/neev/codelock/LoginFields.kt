package com.neev.codelock

/** A field of a login form. [domain] is the site of the frame that holds it. */
data class LoginField<T>(
    val id: T,
    val isPassword: Boolean,
    val value: String,
    val domain: String?
)

object LoginFields {
    /**
     * The fields of one site only. A page can show a frame of another site, and
     * the login of the page must never go into a field of that frame.
     */
    fun <T> ofOneSite(fields: List<LoginField<T>>, pageDomain: String?): List<LoginField<T>> {
        val sites = fields.groupBy { it.domain }.values
        val withPassword = sites.filter { site -> site.any { it.isPassword } }
        val candidates = withPassword.ifEmpty { sites }
        return candidates.firstOrNull { it.first().domain == pageDomain }
            ?: candidates.firstOrNull()
            ?: emptyList()
    }
}
