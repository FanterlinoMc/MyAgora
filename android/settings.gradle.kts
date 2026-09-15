pluginManagement {
    val flutterSdkPath = run {
        val properties = java.util.Properties()
        file("local.properties").inputStream().use { properties.load(it) }
        val flutterSdkPath = properties.getProperty("flutter.sdk")
        require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
        flutterSdkPath
    }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.9.1" apply false
    // START: FlutterFire Configuration
    // 4.4.2, not 4.4.0: the Crashlytics Gradle plugin v3 needs 4.4.1+.
    id("com.google.gms.google-services") version "4.4.2" apply false
    // Crashlytics 3.x needs Gradle 8+, AGP 8.1+ and a JDK 17+ Gradle JVM.
    id("com.google.firebase.crashlytics") version "3.0.8" apply false
    // END: FlutterFire Configuration
    id("org.jetbrains.kotlin.android") version "2.1.10" apply false
}

include(":app")
