package com.kito.kito_app_review

import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.test.Test
import kotlin.test.assertEquals

// Run from `example/android`: `./gradlew :kito_app_review:testDebugUnitTest`
internal class KitoAppReviewPluginTest {
    @Test
    fun onMethodCall_answersNotImplementedToAnyCall() {
        val result = RecordingResult()

        KitoAppReviewPlugin().onMethodCall(MethodCall("anything", null), result)

        assertEquals(listOf("notImplemented"), result.calls)
    }

    private class RecordingResult : MethodChannel.Result {
        val calls = mutableListOf<String>()

        override fun success(result: Any?) {
            calls += "success"
        }

        override fun error(
            errorCode: String,
            errorMessage: String?,
            errorDetails: Any?,
        ) {
            calls += "error"
        }

        override fun notImplemented() {
            calls += "notImplemented"
        }
    }
}
