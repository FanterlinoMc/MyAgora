import java.util.Properties
import java.io.FileInputStream

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) {
    localProperties.load(FileInputStream(localPropertiesFile))
}

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    // Uploads the R8 mapping file for minified release builds, so Java and
    // Kotlin frames in Crashlytics reports are readable.
    id("com.google.firebase.crashlytics")
}




android {
    namespace = "com.believers.myagoraz"
    // Pinned, not `flutter.compileSdkVersion` (2026-09-21, Play readiness).
    // These used to float with the Flutter SDK, so a `flutter upgrade` moved
    // the compile and target level of the artifact the CTO signs with no diff
    // in this repo. 36 is what Flutter 3.44.6 resolves to today, so this pin
    // changes nothing in the current build; it only makes the level a decision
    // instead of a side effect. Revisit deliberately after a Flutter upgrade.
    compileSdk = 36
    //ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        // Enable core library desugaring
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.believers.myagoraz"
        // Pinned for the same reason as compileSdk above. 24 and 36 are the
        // values Flutter 3.44.6 supplies, so the current build is unchanged.
        // targetSdk 36 is the newest stable API, so it clears Play's minimum
        // target for new apps and for updates by construction (confirm the
        // exact floor in the Play Console before the upload).
        minSdk = 24
        targetSdk = 36
        // Still from pubspec.yaml `version:` (1.0.0+1). versionCode is the
        // build number after the `+`; Play burns it permanently on the first
        // upload to ANY track, internal testing included, so every later
        // upload needs a strictly greater one.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Resolved from android/local.properties or the MAPS_API_KEY env var;
        // never commit the key to source. Empty value keeps the build working,
        // but Google Maps will not render until a key is provided.
        val mapsApiKey = localProperties.getProperty("MAPS_API_KEY")
            ?: System.getenv("MAPS_API_KEY")
            ?: ""
        if (mapsApiKey.isEmpty()) {
            logger.warn("MAPS_API_KEY is not set in local.properties or the environment; Google Maps will not work in this build.")
        }
        manifestPlaceholders["MAPS_API_KEY"] = mapsApiKey
    }
    // The release keystore is optional. Without android/key.properties the
    // `as String` casts below threw during Gradle configuration, which fails
    // every task, debug builds included. With no keystore a release build is
    // signed with the debug key: installable by sideloading for testing, not
    // uploadable to Google Play.
    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = keystoreProperties["storeFile"]?.let { file(it) }
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // Enable code shrinking and resource shrinking for release builds
            isMinifyEnabled = true
            isShrinkResources = true
            // Use the default Android optimize file + our app rules
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    // Restrict native libraries to arm64 at packaging time as an extra guard.
    // Use the current packaging DSL so Flutter/AGP can read it consistently.
    packaging {
        jniLibs {
            pickFirsts += listOf("**/lib/arm64-v8a/*.so")
            excludes += listOf(
                "**/lib/armeabi-v7a/*.so",
                "**/lib/x86/*.so",
                "**/lib/x86_64/*.so",
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Add core library desugaring dependency
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}


