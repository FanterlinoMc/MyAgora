# ProGuard / R8 rules for Myagoraz
# Keep essential attributes used by Firebase and Kotlin
-keepattributes Signature
-keepattributes *Annotation*

# Keep classes used by Firebase SDKs that rely on reflection or Android components
-keep class com.google.firebase.** { *; }
-keep class com.firebase.** { *; }

# Keep Firebase messaging services and related entry points
-keepclassmembers class * {
    public void onMessageReceived(...);
}
-keepclassmembers class * {
    public void onNewToken(...);
}

# Keep generated model classes (Firestore/JSON serialization) if used via reflection
# If you use `json_serializable` or manual models, prefer explicit keeps for those packages.
-keepclassmembers class com.example.** { *; }

# Keep Kotlin metadata required for reflection and some libraries
-keep class kotlin.Metadata { *; }

# Keep Google Play Services tasks and internal listeners used by Firebase
-keep class com.google.android.gms.tasks.** { *; }

# Keep FCM initializer entrypoints
-keep class com.google.firebase.iid.** { *; }

# Keep any classes annotated with @Keep
-keep @androidx.annotation.Keep class * { *; }

# Don't strip resource names used via reflection in libraries
-keepclassmembers class **.R$* {
    public static final int *;
}

# NOTE: These rules err on the side of safety for Firebase usage.
# If bundle size is still high, selectively tighten the -keep rules for Firebase packages used.
