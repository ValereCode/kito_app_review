package com.kito.kito_app_review

import android.app.Activity
import android.app.Application
import android.os.Looper
import com.google.android.gms.tasks.TaskCompletionSource
import com.google.android.gms.tasks.Tasks
import com.google.android.play.core.review.ReviewManager
import com.google.android.play.core.review.testing.FakeReviewManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.mockk.every
import io.mockk.mockk
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import kotlin.test.Test
import kotlin.test.assertEquals

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
internal class KitoAppReviewPluginTest {
    private val app: Application = RuntimeEnvironment.getApplication()
    private val engineBinding =
        mockk<FlutterPlugin.FlutterPluginBinding> {
            every { applicationContext } returns app
            every { binaryMessenger } returns mockk(relaxed = true)
        }
    private val activityBinding =
        mockk<ActivityPluginBinding> {
            every { activity } returns Robolectric.buildActivity(Activity::class.java).get()
        }

    @Test
    fun unknownMethod_answersNotImplemented() {
        assertEquals(listOf<Any?>("notImplemented"), attachedPlugin().call("anything"))
    }

    @Test
    fun isAvailable_answersABoolean() {
        assertEquals(listOf<Any?>(false), attachedPlugin().call("isAvailable"))
    }

    @Test
    fun getAppInfo_answersAMap() {
        // Unlike a device, Robolectric has no install source until one is set.
        shadowOf(app.packageManager).setInstallSourceInfo(app.packageName, null, null)

        val info = attachedPlugin().call("getAppInfo").single() as Map<*, *>

        assertEquals(setOf<Any?>("versionName", "versionCode", "firstInstallTime", "installerPackage"), info.keys)
    }

    @Test
    fun getAppInfo_failure_answersItsCode() {
        shadowOf(app.packageManager).deletePackage(app.packageName)

        assertEquals(listOf<Any?>("error:app_info_failed"), attachedPlugin().call("getAppInfo"))
    }

    @Test
    fun openStoreListing_startsAnActivity() {
        assertEquals(listOf<Any?>(true), attachedPlugin().call("openStoreListing"))
        assertEquals("market", shadowOf(app).nextStartedActivity.scheme)
    }

    @Test
    fun requestReview_followsTheActivityLifecycle() {
        val plugin = attachedPlugin()
        assertEquals(listOf<Any?>("error:no_activity"), plugin.call("requestReview"))

        plugin.onAttachedToActivity(activityBinding)
        assertEquals(listOf<Any?>(null), plugin.call("requestReview"))

        plugin.onDetachedFromActivityForConfigChanges()
        assertEquals(listOf<Any?>("error:no_activity"), plugin.call("requestReview"))

        plugin.onReattachedToActivityForConfigChanges(activityBinding)
        assertEquals(listOf<Any?>(null), plugin.call("requestReview"))

        plugin.onDetachedFromActivity()
        assertEquals(listOf<Any?>("error:no_activity"), plugin.call("requestReview"))
    }

    @Test
    fun requestReview_failure_answersItsCode() {
        val manager = StubReviewManager(app, launch = { Tasks.forException(IllegalStateException("boom")) })
        val plugin = attachedPlugin(manager).apply { onAttachedToActivity(activityBinding) }

        assertEquals(listOf<Any?>("error:review_flow_failed"), plugin.call("requestReview"))
    }

    @Test
    fun requestReview_twiceAtOnce_rejectsTheSecondCall() {
        val pendingFlow = TaskCompletionSource<Void>()
        val manager = StubReviewManager(app, launch = { pendingFlow.task })
        val plugin = attachedPlugin(manager).apply { onAttachedToActivity(activityBinding) }

        val first = plugin.call("requestReview")
        assertEquals(listOf<Any?>("error:already_in_progress"), plugin.call("requestReview"))
        assertEquals(emptyList(), first)

        pendingFlow.setResult(null)
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf<Any?>(null), first)
    }

    @Test
    fun detachingFromTheEngine_cancelsThePendingFlow() {
        val pendingFlow = TaskCompletionSource<Void>()
        val manager = StubReviewManager(app, launch = { pendingFlow.task })
        val plugin = attachedPlugin(manager).apply { onAttachedToActivity(activityBinding) }
        val answers = plugin.call("requestReview")

        plugin.onDetachedFromEngine(engineBinding)
        pendingFlow.setResult(null)
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals(emptyList(), answers)
        assertEquals(listOf<Any?>("notImplemented"), plugin.call("isAvailable"))
    }

    private fun attachedPlugin(manager: ReviewManager = FakeReviewManager(app)) =
        KitoAppReviewPlugin { manager }.apply { onAttachedToEngine(engineBinding) }

    /** Calls [method] and returns the live list of its answers: one value once it has answered. */
    private fun KitoAppReviewPlugin.call(method: String): List<Any?> {
        val answers = mutableListOf<Any?>()
        onMethodCall(
            MethodCall(method, null),
            object : MethodChannel.Result {
                override fun success(result: Any?) {
                    answers += result
                }

                override fun error(
                    errorCode: String,
                    errorMessage: String?,
                    errorDetails: Any?,
                ) {
                    answers += "error:$errorCode"
                }

                override fun notImplemented() {
                    answers += "notImplemented"
                }
            },
        )
        shadowOf(Looper.getMainLooper()).idle()
        return answers
    }
}
