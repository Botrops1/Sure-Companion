import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ---------------------------------------------------------------------------
// Release signing (docs/plan.md 12.3). The signing key exists ONLY as GitHub
// Actions secrets, passed in as environment variables. Nothing secret is in
// this repo. Without all four variables (for example on a fork or a laptop)
// the release build is NOT signed and CI builds an "-UNSIGNED-debug" APK instead.
// ---------------------------------------------------------------------------
val keystoreBase64: String? = System.getenv("ANDROID_KEYSTORE_BASE64")
val keystorePassword: String? = System.getenv("ANDROID_KEYSTORE_PASSWORD")
val releaseKeyAlias: String? = System.getenv("ANDROID_KEY_ALIAS")
val releaseKeyPassword: String? = System.getenv("ANDROID_KEY_PASSWORD")
val hasReleaseSigning = listOf(keystoreBase64, keystorePassword, releaseKeyAlias, releaseKeyPassword)
    .all { !it.isNullOrBlank() }
if (!hasReleaseSigning) {
    logger.warn("WARNING: signing secrets are missing. A release build will NOT be signed with the release key.")
}

android {
    namespace = "io.github.botrops1.surecompanion"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications (issue #17) needs Java library desugaring, even
        // though the app only shows plain notifications.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "io.github.botrops1.surecompanion"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                // The key is written next to the build output (git-ignored: *.jks) and never printed.
                val keystoreFile = layout.buildDirectory.file("signing/release.jks").get().asFile
                keystoreFile.parentFile.mkdirs()
                keystoreFile.writeBytes(Base64.getMimeDecoder().decode(keystoreBase64!!.trim()))
                storeFile = keystoreFile
                storePassword = keystorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // Never fall back to the debug key silently: without the secrets this stays unsigned.
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
