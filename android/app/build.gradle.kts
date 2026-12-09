import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ---------------------------------------------------------------------------
// Signing release. Kunci dibaca dari android/key.properties (TIDAK di-commit: lihat .gitignore).
// Bila file itu tidak ada (mis. orang lain meng-clone repo ini), build release memakai kunci DEBUG
// supaya `flutter run --release` tetap jalan. APK seperti itu tidak boleh dipublikasikan.
// ---------------------------------------------------------------------------
val keystorePropertiesFile = rootProject.file("key.properties")
val punyaKeystore = keystorePropertiesFile.exists()
val keystoreProperties = Properties()
if (punyaKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
    listOf("storeFile", "storePassword", "keyAlias", "keyPassword").forEach { kunci ->
        val nilai = keystoreProperties.getProperty(kunci)
        require(!nilai.isNullOrBlank()) {
            "android/key.properties: nilai '$kunci' belum diisi"
        }
        require(nilai == nilai.trim()) {
            "android/key.properties: nilai '$kunci' memiliki spasi di awal/akhir. Hapus spasinya."
        }
    }
    require(file(keystoreProperties.getProperty("storeFile")).exists()) {
        "android/key.properties: file keystore tidak ditemukan di '${keystoreProperties.getProperty("storeFile")}'. " +
            "Di Windows tulis path dengan garis miring (C:/Users/...), bukan backslash."
    }
} else {
    logger.warn("PERINGATAN: android/key.properties tidak ditemukan. Build release ditandatangani dengan kunci DEBUG (jangan dipublikasikan).")
}

android {
    // namespace = paket kode Kotlin/R (bukan identitas aplikasi). Sengaja tidak diubah agar MainActivity.kt tidak perlu dipindah.
    namespace = "com.example.flutter_kodecatatankeuangan"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Identitas unik aplikasi (dipakai Android & Play Store). JANGAN diubah lagi setelah dipublikasikan.
        applicationId = "io.github.disroverity.finflow"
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

    signingConfigs {
        if (punyaKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (punyaKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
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
