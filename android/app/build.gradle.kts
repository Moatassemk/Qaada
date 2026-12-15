import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// توقيع الإطلاق: `android/key.properties` (ما يتدفعش للريبو) فيه
// storeFile/storePassword/keyAlias/keyPassword. بلا هذا الملف، بناء
// الإطلاق يستعمل مفاتيح الـdebug — وGoogle Play يرفضه.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseSigning = keystorePropertiesFile.exists()
if (hasReleaseSigning) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "tn.qaada.qaada"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "tn.qaada.qaada"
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
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // كان `key.properties` موجود: توقيع حقيقي. كان ما موجودش
            // (clone جديد، CI بلا أسرار): بناء الـrelease يتوقّف برسالة
            // واضحة بدل ما يطلع APK بمفاتيح debug يرفضوه المتاجر.
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

if (!hasReleaseSigning) {
    gradle.taskGraph.whenReady {
        val buildingRelease = allTasks.any {
            it.name.contains("Release") &&
                (it.name.startsWith("assemble") ||
                    it.name.startsWith("bundle") ||
                    it.name.startsWith("package"))
        }
        if (buildingRelease) {
            throw GradleException(
                "android/key.properties ما موجودش: توقيع الإطلاق ناقص.\n" +
                    "شوف docs/store/release_signing.md، وبعدها عاود البناء."
            )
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
