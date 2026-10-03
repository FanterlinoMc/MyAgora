# R8 rules for the Agora Android app (com.believers.myagoraz)
#
# Read this before adding a rule. A keep rule that is not needed is not free:
# it stops R8 shrinking and obfuscating everything it matches, and that lands in
# every reader's download. A keep rule that IS needed and missing does not fail
# the build - it crashes or silently misbehaves on a device, only in a minified
# release build. So every rule below says who asked for it.
#
# What R8 can and cannot reach in this app:
#   * There is almost no app-authored Java or Kotlin. MainActivity.kt is four
#     lines; everything else is Dart, compiled AOT into libapp.so, which R8 never
#     sees. So the usual "keep my model classes for reflection" rules do not
#     apply here: Supabase/gotrue/postgrest, qr_flutter, dartz, go_router and
#     riverpod are pure Dart packages with no Android code at all, and need no
#     rule. (Checked 2026-09-27 against every package in pubspec.yaml.)
#   * Plugin entry points are kept for us. Flutter's own
#     flutter_proguard_rules.pro keeps every class implementing FlutterPlugin,
#     and AGP generates keeps from the merged manifest (MainActivity, the FCM
#     service, UCropActivity, the file providers of share_plus, image_picker and
#     printing). Both are visible in
#     build/outputs/mapping/release/configuration.txt after a release build.
#   * Libraries that need rules ship their own. The 2026-09-15 release build
#     consumed consumer rules from, among others, play-services-maps,
#     firebase-auth, firebase-firestore, firebase-common, media3 (video_player),
#     okhttp3, kotlinx-serialization, androidx-datastore, egloo (video_compress)
#     and gson. Those are already in effect; do not copy them here.
#   * flutter_local_notifications needs no rule from v19 on: its README says the
#     ProGuard rules "are automatically provided by the GSON" since the plugin
#     moved to gson 2.12 (README "ProGuard rules", CHANGELOG 19.0.0), and
#     gson.pro is confirmed present in configuration.txt. What it DOES still
#     require is resource keeps for the notification icon - see
#     src/main/res/raw/keep.xml.
#
# Verify after a build: build/outputs/mapping/release/configuration.txt is the
# full rule set R8 actually used, usage.txt what it removed, mapping.txt what
# survived.

# --- Readable crash reports (Firebase Crashlytics docs) ---------------------
# Crashlytics' documented minimum for deobfuscated Java/Kotlin frames. The
# com.google.firebase.crashlytics Gradle plugin uploads mapping.txt during a
# minified release build, which is why that build needs network.
-keepattributes SourceFile,LineNumberTable
# Crashlytics' documented rule for keeping custom exception names in reports.
-keep public class * extends java.lang.Exception

# --- Reflection metadata used across the Firebase and gson stack ------------
# Signature is required for generic types read reflectively (gson's TypeToken,
# Firestore's POJO mapping); *Annotation* keeps @SerializedName, @Keep and the
# Firebase component annotations meaningful after shrinking.
-keepattributes Signature
-keepattributes *Annotation*
-keep class kotlin.Metadata { *; }

# --- Firebase, kept wholesale (deliberate, and measurable) ------------------
# This single rule keeps 2,180 of the 10,636 classes that survived R8 in the
# 2026-09-15 release build (counted in mapping.txt), i.e. roughly a fifth of the
# app's Java side, including parts of Firestore the app never calls.
#
# It stays for the first Play upload on purpose: loosening it is the one change
# here whose failure mode is a runtime crash on a reader's phone, and nothing in
# this checkout can test that. firebase_messaging is live (push), firebase_auth,
# cloud_firestore and firebase_storage are each still on the live path for a
# type or a single call (see the team map, Legacy Firebase).
#
# To tighten it AFTER the first release is out and stable: delete this rule,
# build an .aab, diff the class count in mapping.txt and the .aab size against
# the previous build, then exercise push, sign-in, a storefront and an order on
# a device. Firebase's own AARs already ship the rules its SDKs require, so the
# expectation is that nothing breaks - but it has to be proven on hardware, not
# here.
-keep class com.google.firebase.** { *; }
# Play Services Task/listener plumbing every Firebase call returns through.
-keep class com.google.android.gms.tasks.** { *; }

# Removed 2026-09-27, both proven to match nothing in the 2026-09-15 build:
#   -keep class com.firebase.** { *; }            (0 classes in mapping.txt;
#       that is the pre-2016 com.firebase.client SDK, which is not a dependency)
#   -keep class com.google.firebase.iid.** { *; } (redundant: already covered by
#       com.google.firebase.** above)

# --- FCM callbacks ----------------------------------------------------------
# The messaging service is kept by the manifest, but these two method names are
# called by the SDK on subclasses, so keep the members by signature.
-keepclassmembers class * {
    public void onMessageReceived(...);
    public void onNewToken(...);
}

# --- video_compress ---------------------------------------------------------
# NOT a leftover from the Android project template: video_compress 3.1.4 really
# does publish its classes under com.example.video_compress
# (com.example.video_compress.VideoCompressPlugin, .Utility, .ThumbnailUtility -
# all three are in mapping.txt). Its plugin class is kept by Flutter's
# FlutterPlugin rule; this keeps the members the plugin reaches by name.
# Delete only together with the package.
-keepclassmembers class com.example.** { *; }

# --- @Keep and R-class constants -------------------------------------------
# androidx.annotation.Keep, honoured explicitly rather than relying on the
# default proguard-android-optimize.txt to do it.
-keep @androidx.annotation.Keep class * { *; }
# Resource ids read through Resources.getIdentifier by libraries.
-keepclassmembers class **.R$* {
    public static final int *;
}
