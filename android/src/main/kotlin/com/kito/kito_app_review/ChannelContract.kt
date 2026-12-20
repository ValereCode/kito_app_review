package com.kito.kito_app_review

/** Names shared with the Dart side. See `doc/CHANNEL.md`. */
internal object ChannelContract {
    const val CHANNEL_NAME = "kito_app_review"

    const val IS_AVAILABLE = "isAvailable"
    const val GET_APP_INFO = "getAppInfo"
    const val REQUEST_REVIEW = "requestReview"
    const val OPEN_STORE_LISTING = "openStoreListing"

    const val ERROR_NO_ACTIVITY = "no_activity"
    const val ERROR_ALREADY_IN_PROGRESS = "already_in_progress"
    const val ERROR_REVIEW_FLOW_FAILED = "review_flow_failed"
    const val ERROR_APP_INFO_FAILED = "app_info_failed"
}

/** A failure to report to Dart, with one of the error codes of [ChannelContract]. */
internal class ChannelException(
    val code: String,
    message: String,
    cause: Throwable? = null,
) : Exception(message, cause) {
    constructor(code: String, cause: Throwable) : this(code, cause.message ?: cause.toString(), cause)
}
