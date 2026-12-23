package com.neev.codelock

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AutofillMatchTest {

    private val chrome = "com.android.chrome"

    private fun login(
        user: String,
        password: String = "old",
        website: String = "https://example.com",
        title: String = "Example"
    ) = AutofillCredential("t_$user", title, user, password, website, "v_$user")

    private fun saved(
        logins: List<AutofillCredential>,
        user: String,
        password: String = "new",
        website: String? = "www.example.com",
        app: String = chrome,
        title: String = "example"
    ) = AutofillMatch.savedLogin(logins, title, user, password, website, app)

    @Test
    fun `reads the site from an address`() {
        assertEquals("example.com", AutofillMatch.hostOf("https://www.Example.com:443/login?a=b"))
        assertEquals("example.com", AutofillMatch.hostOf("https://bank.test@example.com/"))
        assertEquals("", AutofillMatch.hostOf("My bank"))
    }

    @Test
    fun `offers a login only to its own site`() {
        fun asks(site: String) = AutofillMatch.matches("example.com", "Example", site, chrome, "example")
        assertTrue(asks("example.com"))
        assertTrue(asks("m.example.com"))
        assertFalse(asks("example.com.evil.test"))
        assertFalse(asks("notexample.com"))
        assertFalse(asks("example.org"))
    }

    @Test
    fun `offers a login to the app of its site`() {
        fun asks(app: String) = AutofillMatch.matches("example.com", "Example", null, app, "other")
        assertTrue(asks("com.example"))
        assertTrue(asks("com.example.android"))
        assertFalse(asks("com.examples"))
        assertFalse(asks("evil.com.example"))
    }

    @Test
    fun `a changed password replaces only that user's login`() {
        val logins = listOf(login("asha"), login("ravi"))
        assertEquals("ravi", saved(logins, " Ravi ")?.username)
        assertNull(saved(logins, "meena"))
    }

    @Test
    fun `a page without a username never replaces a password`() {
        val logins = listOf(login("asha"))
        assertNull(saved(logins, ""))
        assertEquals("the same password is not saved twice", "asha", saved(logins, "", password = "old")?.username)
    }

    @Test
    fun `addresses without a dot are not the same site`() {
        assertNull(saved(listOf(login("admin", website = "router")), "admin", website = "nas"))
    }

    @Test
    fun `an app never replaces the password of another app`() {
        val shop = "com.shop.mobile"
        val bank = "com.bank.mobile"
        val title = AutofillMatch.titleFor(null, bank)
        assertEquals(title, AutofillMatch.titleFor(null, shop))
        val logins = listOf(login("asha", website = "", title = title))
        assertNull(saved(logins, "asha", website = null, app = bank, title = title))
        assertEquals("asha", saved(logins, "asha", "old", null, bank, title)?.username)
    }

    @Test
    fun `an app cannot replace the login of a website`() {
        val logins = listOf(login("asha"))
        assertNull(saved(logins, "asha", app = "com.evil.app"))
        assertNull(saved(logins, "asha", website = null, app = "com.evil.example"))
    }
}
