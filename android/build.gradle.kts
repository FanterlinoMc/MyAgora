import org.gradle.api.tasks.Delete

buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // 4.4.2, to agree with settings.gradle.kts. The plugin id is requested
        // in two places - here, on the root buildscript classpath, and in
        // settings.gradle.kts (`version "4.4.2" apply false`), which is what
        // app/build.gradle.kts's plugins {} block resolves. While the two
        // disagreed, which jar actually loaded depended on classloader order,
        // and com.google.firebase.crashlytics 3.0.8 documents a floor of
        // google-services 4.4.1. Both versions are in the Gradle cache, so this
        // needs no new download. This buildscript block is redundant with
        // settings.gradle.kts and should be deleted - but only in a pass that
        // can run a build to prove it.
        classpath("com.google.gms:google-services:4.4.2")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
