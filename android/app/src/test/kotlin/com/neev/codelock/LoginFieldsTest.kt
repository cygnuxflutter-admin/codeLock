package com.neev.codelock

import org.junit.Assert.assertEquals
import org.junit.Test

class LoginFieldsTest {

    private fun user(id: String, domain: String?) = LoginField(id, false, "", domain)
    private fun pass(id: String, domain: String?) = LoginField(id, true, "", domain)

    private fun pick(page: String?, vararg fields: LoginField<String>) =
        LoginFields.ofOneSite(fields.toList(), page).map { it.id }

    @Test
    fun `takes the login of the page and leaves a frame of another site alone`() {
        assertEquals(
            listOf("user", "pass"),
            pick(
                "bank.example",
                pass("evil", "ads.evil"),
                user("user", "bank.example"),
                pass("pass", "bank.example")
            )
        )
    }

    @Test
    fun `a password box in a frame keeps the site of that frame`() {
        val fields = LoginFields.ofOneSite(
            listOf(user("search", "bank.example"), pass("evil", "ads.evil")),
            "bank.example"
        )
        assertEquals(listOf("evil"), fields.map { it.id })
        assertEquals("ads.evil", fields.first().domain)
    }

    @Test
    fun `works for apps, for a user name alone and for nothing`() {
        assertEquals(listOf("u", "p"), pick(null, user("u", null), pass("p", null)))
        assertEquals(
            listOf("u"),
            pick("a.com", user("other", "b.com"), user("u", "a.com"))
        )
        assertEquals(emptyList<String>(), pick("a.com"))
    }
}
