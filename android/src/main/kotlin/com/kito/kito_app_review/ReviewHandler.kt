package com.kito.kito_app_review

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.core.content.pm.PackageInfoCompat
import com.google.android.play.core.ktx.launchReview
import com.google.android.play.core.ktx.requestReview
import com.google.android.play.core.review.ReviewManager
import kotlinx.coroutines.CancellationException

/** Implements the four channel methods. It must be called from the main thread. */
internal class ReviewHandler(
    private val packageManager: PackageManager,
    private val packageName: String,
    private val createReviewManager: () -> ReviewManager,
    private val currentActivity: () -> Activity?,
    private val startActivity: (Intent) -> Unit,
) {
    private var reviewInProgress = false

    /** Whether the Play Store is installed and is where this app was installed from. */
    fun isAvailable(): Boolean =
        try {
            // Throws when the Play Store is not installed.
            packageManager.getPackageInfo(PLAY_STORE_PACKAGE, 0)
            installerPackage() == PLAY_STORE_PACKAGE
        } catch (_: Exception) {
            false
        }

    fun getAppInfo(): Map<String, Any?> =
        try {
            val info = packageManager.getPackageInfo(packageName, 0)
            mapOf(
                "versionName" to info.versionName.orEmpty(),
                "versionCode" to PackageInfoCompat.getLongVersionCode(info),
                "firstInstallTime" to info.firstInstallTime,
                "installerPackage" to installerPackage(),
            )
        } catch (e: Exception) {
            throw ChannelException(ChannelContract.ERROR_APP_INFO_FAILED, e)
        }

    /**
     * Runs Google's review flow and returns when it ends.
     *
     * Google does not tell whether the card was shown or whether the user left a review.
     */
    suspend fun requestReview() {
        val activity =
            currentActivity()
                ?: throw ChannelException(
                    ChannelContract.ERROR_NO_ACTIVITY,
                    "The plugin is not attached to an activity.",
                )
        if (reviewInProgress) {
            throw ChannelException(
                ChannelContract.ERROR_ALREADY_IN_PROGRESS,
                "A review flow is already in progress.",
            )
        }

        reviewInProgress = true
        try {
            val manager = createReviewManager()
            manager.launchReview(activity, manager.requestReview())
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            throw ChannelException(ChannelContract.ERROR_REVIEW_FLOW_FAILED, e)
        } finally {
            reviewInProgress = false
        }
    }

    /** Opens the store listing, in the Play Store if possible, else through its web address. */
    fun openStoreListing(): Boolean =
        open("market://details?id=$packageName", PLAY_STORE_PACKAGE) ||
            open("https://play.google.com/store/apps/details?id=$packageName", null)

    private fun open(
        uri: String,
        targetPackage: String?,
    ): Boolean =
        try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(uri)).setPackage(targetPackage)
            if (currentActivity() == null) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }

    private fun installerPackage(): String? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            packageManager.getInstallSourceInfo(packageName).installingPackageName
        } else {
            @Suppress("DEPRECATION")
            packageManager.getInstallerPackageName(packageName)
        }

    private companion object {
        const val PLAY_STORE_PACKAGE = "com.android.vending"
    }
}
