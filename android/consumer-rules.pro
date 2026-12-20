# Applied by R8 to every app that uses this plugin.

# review-ktx 2.0.2 refers to this annotation, but no Google library ships it. Without this rule,
# release builds fail with "Missing class". It has no effect at runtime.
-dontwarn com.google.android.gms.common.annotation.NoNullnessRewrite
