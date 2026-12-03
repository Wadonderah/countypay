plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android plugin.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.countypay"
    compileSdk = flutter.compileSdkVersion
    // Set ndkVersion to flutter.ndkVersion so the Flutter plugin doesn't treat it
    // as "unconfigured" and try to auto-install via sdkmanager.
    // If the NDK isn't installed you can remove this line and install NDK 28.2.13676358
    // from Android Studio → SDK Manager → SDK Tools → NDK (Side by side).
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.countypay"
        // mobile_scanner requires API 21+; Flutter 3.50 defaults to 24.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
