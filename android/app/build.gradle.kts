plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "space.koksha.koksha"
    // flutter_local_notifications and androidx.core 1.19 need SDK 37; targetSdk does not change.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Needed by flutter_local_notifications (notifications).
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "space.koksha.koksha"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // The permanent key comes from the secrets of the repository (.github/workflows/release.yml).
    // Android updates an app only if the new version is signed with the same key.
    val keystore = System.getenv("ANDROID_KEYSTORE")?.takeIf { it.isNotEmpty() }

    signingConfigs {
        if (keystore != null) {
            create("release") {
                storeFile = file(keystore)
                storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            }
        }
    }

    packaging {
        jniLibs {
            // Libraries lie compressed in the APK, which people download as a file: half the size.
            useLegacyPackaging = true
            // The way from Java to ONNX Runtime is not needed.
            excludes += "**/libonnxruntime4j_jni.so"
        }
    }

    buildTypes {
        release {
            // Without the key: signed for debugging.
            signingConfig = signingConfigs.getByName(if (keystore != null) "release" else "debug")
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // Runs the network that removes noise (rust/voice); the core opens the library itself.
    implementation("com.microsoft.onnxruntime:onnxruntime-android:1.29.0")
    // Comes with flutter_webrtc (the same version as in its build.gradle), needed here only to compile PhoneCamera.kt.
    compileOnly("io.github.webrtc-sdk:android:150.7871.09")
}
