package com.kito.kito_app_review

import android.app.Activity
import android.app.Application
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.os.Build
import android.os.Looper
import com.google.android.gms.tasks.Task
import com.google.android.gms.tasks.TaskCompletionSource
import com.google.android.gms.tasks.Tasks
import com.google.android.play.core.review.ReviewException
import com.google.android.play.core.review.ReviewInfo
import com.google.android.play.core.review.ReviewManager
import com.google.android.play.core.review.model.ReviewErrorCode
import com.google.android.play.core.review.testing.FakeReviewManager
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.async
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** Every test runs before and after API 30, where the install source API changed. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [29, 34])
internal class ReviewHandlerTest {
    private val app: Application = RuntimeEnvironment.getApplication()
    private val packageManager = shadowOf(app.packageManager)
    private val startedIntents = mutableListOf<Intent>()

    // region isAvailable

    @Test
    fun isAvailable_storePresentAndInstalledFromStore_isTrue() {
        installPlayStore()
        setInstaller(PLAY_STORE)

        assertTrue(handler().isAvailable())
    }

    @Test
    fun isAvailable_storePresentButOtherSource_isFalse() {
        installPlayStore()
        setInstaller("com.example.other.store")

        assertFalse(handler().isAvailable())
    }

    @Test
    fun isAvailable_storePresentButNoSource_isFalse() {
        installPlayStore()
        setInstaller(null)

        assertFalse(handler().isAvailable())
    }

    @Test
    fun isAvailable_storeAbsentButInstalledFromStore_isFalse() {
        setInstaller(PLAY_STORE)

        assertFalse(handler().isAvailable())
    }

    @Test
    fun isAvailable_storeAbsentAndOtherSource_isFalse() {
        setInstaller("com.example.other.store")

        assertFalse(handler().isAvailable())
    }

    @Test
    fun isAvailable_internalError_isFalse() {
        installPlayStore()

        assertFalse(handler(packageName = "com.example.missing").isAvailable())
    }

    // endregion

    // region getAppInfo

    @Test
    fun getAppInfo_followsTheContract() {
        packageManager.getInternalMutablePackageInfo(app.packageName).apply {
            versionName = "1.2.3"
            longVersionCode = 5_000_000_000
            firstInstallTime = 1_700_000_000_000
        }
        setInstaller(PLAY_STORE)

        assertEquals(
            mapOf<String, Any?>(
                "versionName" to "1.2.3",
                "versionCode" to 5_000_000_000L,
                "firstInstallTime" to 1_700_000_000_000L,
                "installerPackage" to PLAY_STORE,
            ),
            handler().getAppInfo(),
        )
    }

    @Test
    fun getAppInfo_withoutInstallerOrVersionName_keepsEveryKey() {
        packageManager.getInternalMutablePackageInfo(app.packageName).versionName = null
        setInstaller(null)

        val info = handler().getAppInfo()

        assertEquals(setOf("versionName", "versionCode", "firstInstallTime", "installerPackage"), info.keys)
        assertEquals("", info["versionName"])
        assertNull(info["installerPackage"])
    }

    @Test
    fun getAppInfo_unknownPackage_failsWithAppInfoFailed() {
        val error =
            assertFailsWith<ChannelException> {
                handler(packageName = "com.example.missing").getAppInfo()
            }

        assertEquals("app_info_failed", error.code)
        assertEquals(error.cause?.message, error.message)
    }

    // endregion

    // region requestReview

    @Test
    fun requestReview_withFakeReviewManager_succeeds() =
        runTest {
            handler(manager = FakeReviewManager(app)).requestReview()
        }

    @Test
    fun requestReview_launchesTheFlowOnTheCurrentActivity() =
        runTest {
            val manager = StubReviewManager(app)
            val activity = newActivity()

            handler(manager = manager, activity = activity).requestReview()

            assertEquals(listOf(activity), manager.launchedOn)
        }

    @Test
    fun requestReview_withoutActivity_failsWithNoActivity() =
        runTest {
            val manager = StubReviewManager(app)

            val error =
                assertFailsWith<ChannelException> {
                    handler(manager = manager, activity = null).requestReview()
                }

            assertEquals("no_activity", error.code)
            assertTrue(manager.launchedOn.isEmpty())
        }

    @Test
    @OptIn(ExperimentalCoroutinesApi::class) // runCurrent
    fun requestReview_whileAnotherRuns_failsWithAlreadyInProgress() =
        runTest {
            val pendingFlow = TaskCompletionSource<Void>()
            val manager = StubReviewManager(app, launch = { pendingFlow.task })
            val handler = handler(manager = manager)
            val first = async { handler.requestReview() }
            runCurrent()

            val error = assertFailsWith<ChannelException> { handler.requestReview() }
            assertEquals("already_in_progress", error.code)

            // The first flow still ends normally, and a new one can then start.
            pendingFlow.setResult(null)
            shadowOf(Looper.getMainLooper()).idle()
            first.await()
            handler.requestReview()
            assertEquals(2, manager.launchedOn.size)
        }

    @Test
    fun requestReview_requestFails_failsWithReviewFlowFailed() =
        runTest {
            val cause = ReviewException(ReviewErrorCode.PLAY_STORE_NOT_FOUND)

            val error =
                assertFailsWith<ChannelException> {
                    handler(manager = StubReviewManager(app, request = { Tasks.forException(cause) })).requestReview()
                }

            assertEquals("review_flow_failed", error.code)
            assertEquals(cause.message, error.message)
        }

    @Test
    fun requestReview_launchFails_failsWithReviewFlowFailedAndCanBeRetried() =
        runTest {
            var fail = true
            val manager =
                StubReviewManager(
                    app,
                    launch = { if (fail) Tasks.forException(IllegalStateException("boom")) else Tasks.forResult(null) },
                )
            val handler = handler(manager = manager)

            val error = assertFailsWith<ChannelException> { handler.requestReview() }
            assertEquals("review_flow_failed", error.code)
            assertEquals("boom", error.message)

            fail = false
            handler.requestReview()
        }

    // endregion

    // region openStoreListing

    @Test
    fun openStoreListing_opensThePlayStoreApp() {
        assertTrue(handler().openStoreListing())

        val intent = startedIntents.single()
        assertEquals(Intent.ACTION_VIEW, intent.action)
        assertEquals("market://details?id=${app.packageName}", intent.dataString)
        assertEquals(PLAY_STORE, intent.`package`)
        assertEquals(0, intent.flags and Intent.FLAG_ACTIVITY_NEW_TASK)
    }

    @Test
    fun openStoreListing_withoutPlayStoreApp_fallsBackToTheWebAddress() {
        val handler = handler(startActivity = { if (it.scheme == "market") throw ActivityNotFoundException() })

        assertTrue(handler.openStoreListing())

        assertEquals(listOf("market", "https"), startedIntents.map { it.scheme })
        val fallback = startedIntents.last()
        assertEquals("https://play.google.com/store/apps/details?id=${app.packageName}", fallback.dataString)
        assertNull(fallback.`package`)
    }

    @Test
    fun openStoreListing_nothingCanOpenIt_isFalse() {
        assertFalse(handler(startActivity = { throw ActivityNotFoundException() }).openStoreListing())
    }

    @Test
    fun openStoreListing_withoutActivity_startsANewTask() {
        assertTrue(handler(activity = null).openStoreListing())

        assertEquals(
            Intent.FLAG_ACTIVITY_NEW_TASK,
            startedIntents.single().flags and Intent.FLAG_ACTIVITY_NEW_TASK,
        )
    }

    // endregion

    private fun handler(
        packageName: String = app.packageName,
        manager: ReviewManager = FakeReviewManager(app),
        activity: Activity? = newActivity(),
        startActivity: (Intent) -> Unit = {},
    ) = ReviewHandler(
        packageManager = app.packageManager,
        packageName = packageName,
        createReviewManager = { manager },
        currentActivity = { activity },
        startActivity = {
            startedIntents += it
            startActivity(it)
        },
    )

    private fun newActivity(): Activity = Robolectric.buildActivity(Activity::class.java).get()

    private fun installPlayStore() {
        packageManager.installPackage(
            PackageInfo().apply {
                packageName = PLAY_STORE
                applicationInfo = ApplicationInfo().apply { packageName = PLAY_STORE }
            },
        )
    }

    private fun setInstaller(installer: String?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            packageManager.setInstallSourceInfo(app.packageName, installer, installer)
        } else {
            app.packageManager.setInstallerPackageName(app.packageName, installer)
        }
    }

    private companion object {
        const val PLAY_STORE = "com.android.vending"
    }
}

/** A [ReviewManager] whose two steps can be made to fail or to wait. */
internal class StubReviewManager(
    app: Application,
    private val request: (() -> Task<ReviewInfo>)? = null,
    private val launch: () -> Task<Void> = { Tasks.forResult(null) },
) : ReviewManager {
    private val fake = FakeReviewManager(app)

    val launchedOn = mutableListOf<Activity>()

    override fun requestReviewFlow(): Task<ReviewInfo> = request?.invoke() ?: fake.requestReviewFlow()

    override fun launchReviewFlow(
        activity: Activity,
        info: ReviewInfo,
    ): Task<Void> {
        launchedOn += activity
        return launch()
    }
}
