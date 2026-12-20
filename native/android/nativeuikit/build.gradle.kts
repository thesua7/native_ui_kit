plugins {
    id("com.android.library")
    id("org.jlleitschuh.gradle.ktlint")
    id("dev.detekt")
}

android {
    namespace = "io.github.thesua7.nativeuikit"
    compileSdk = 36

    defaultConfig {
        minSdk = 24
        consumerProguardFiles("consumer-rules.pro")
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
    }
}

kotlin {
    explicitApi()
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

detekt {
    buildUponDefaultConfig = true
    config.setFrom(files("detekt.yml"))
}

apply(from = "dependencies.gradle.kts")

// Robolectric's own downloader does not follow Maven Central redirects; let Gradle fetch the
// Android runtime jar and run Robolectric offline.
val robolectricRuntime: Configuration by configurations.creating
val robolectricJars =
    tasks.register<Sync>("robolectricJars") {
        from(robolectricRuntime)
        into(layout.buildDirectory.dir("robolectric-jars"))
    }

tasks.withType<Test>().configureEach {
    dependsOn(robolectricJars)
    systemProperty("robolectric.offline", "true")
    systemProperty(
        "robolectric.dependency.dir",
        layout.buildDirectory
            .dir("robolectric-jars")
            .get()
            .asFile.path,
    )
}

dependencies {
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.18.1")
    testImplementation("androidx.test:core-ktx:1.7.0")
    robolectricRuntime("org.robolectric:android-all-instrumented:15-robolectric-14663667-2-i7")
}
