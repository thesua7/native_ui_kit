group = "io.github.thesua7.nativeuikit.flutter"
version = "0.2.0"

buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath("com.android.tools.build:gradle:9.3.1")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

plugins {
    id("com.android.library")
}

// The UI logic lives in the standalone native core. Inside this repository it is compiled from
// source; a published copy of the plugin uses the core's Maven artifact instead.
val nativeCore = file("../../../native/android/nativeuikit")
val useLocalCore = nativeCore.resolve("src/main/kotlin").isDirectory

android {
    namespace = if (useLocalCore) "io.github.thesua7.nativeuikit" else "io.github.thesua7.nativeuikit.flutter"
    compileSdk = 36

    defaultConfig {
        minSdk = 24
        if (useLocalCore) consumerProguardFiles(nativeCore.resolve("consumer-rules.pro"))
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDir("src/main/kotlin")
            if (useLocalCore) {
                java.srcDir(nativeCore.resolve("src/main/kotlin").path)
                res.srcDir(nativeCore.resolve("src/main/res").path)
                manifest.srcFile(nativeCore.resolve("src/main/AndroidManifest.xml"))
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

if (useLocalCore) apply(from = nativeCore.resolve("dependencies.gradle.kts"))

dependencies {
    if (!useLocalCore) implementation("io.github.thesua7:nativeuikit:0.2.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")
}
