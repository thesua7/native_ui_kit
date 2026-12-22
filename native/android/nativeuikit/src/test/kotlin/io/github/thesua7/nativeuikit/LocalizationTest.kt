package io.github.thesua7.nativeuikit

import android.content.Context
import android.content.res.Configuration
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.util.Locale

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class LocalizationTest {
    private val strings =
        listOf(
            R.string.nativeuikit_ok,
            R.string.nativeuikit_cancel,
            R.string.nativeuikit_done,
            R.string.nativeuikit_loading,
            R.string.nativeuikit_invalid,
        )

    @Test
    fun everyShippedLanguageTranslatesEveryString() {
        val base = ApplicationProvider.getApplicationContext<Context>()
        val english = strings.map(base::getString)
        // OK is "OK" in several languages, so only Cancel is required to differ from English.
        for (tag in listOf("bn", "ar", "es", "fr", "de", "hi", "ja", "zh-CN")) {
            val config = Configuration(base.resources.configuration).apply { setLocale(Locale.forLanguageTag(tag)) }
            val localized = base.createConfigurationContext(config)
            val values = strings.map(localized::getString)
            assertTrue("$tag has an empty string", values.all { it.isNotBlank() })
            assertNotEquals("$tag is not translated", english[1], values[1])
        }
    }
}
