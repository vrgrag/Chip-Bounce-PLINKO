# ── Flutter engine ────────────────────────────────────────────
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.plugins.webviewflutter.** { *; }

# ── Firebase ──────────────────────────────────────────────────
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# ── AppsFlyer ─────────────────────────────────────────────────
-keep class com.appsflyer.** { *; }
-dontwarn com.appsflyer.**

# ── Play Core (deferred components / split installs) ──────────
-dontwarn com.google.android.play.core.**

# ── WebView / Chromium ────────────────────────────────────────
-keep class org.chromium.** { *; }
-dontwarn org.chromium.**

# ── Native methods + Parcelable ───────────────────────────────
-keepclasseswithmembernames class * {
    native <methods>;
}
-keep class * implements android.os.Parcelable {
    public static final android.os.Parcelable$Creator *;
}

# ── Strip verbose Android logging from release builds ─────────
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
