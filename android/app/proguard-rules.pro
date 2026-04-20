# Flutter wrapper
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep secure storage
-keep class androidx.security.crypto.** { *; }

# Flutter references Play Core for deferred components but we don't use them.
# R8 complains about missing classes during minification — suppress the warnings.
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }
