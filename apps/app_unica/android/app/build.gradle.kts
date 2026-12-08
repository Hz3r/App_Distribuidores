import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Clave de firma que comparten los socios: `android/key.properties` y el
// archivo .jks que nombra. Ninguno va al repositorio; se pasan por fuera. Con
// la misma clave, un APK de cualquiera de las laptops actualiza al otro.
val claveDeFirma = Properties().apply {
    val archivo = rootProject.file("key.properties")
    if (archivo.exists()) archivo.inputStream().use { load(it) }
}

android {
    namespace = "pe.distribuidores.app_unica"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Se puede cambiar hasta publicar en Play Store; después, no.
        applicationId = "pe.distribuidores.app"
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
        if (!claveDeFirma.isEmpty) {
            create("compartida") {
                storeFile = rootProject.file(claveDeFirma.getProperty("storeFile"))
                storePassword = claveDeFirma.getProperty("storePassword")
                keyAlias = claveDeFirma.getProperty("keyAlias")
                keyPassword = claveDeFirma.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Sin la clave compartida se firma con la de depuración de esta
            // laptop: sirve para probar, pero no actualiza un APK de la otra.
            signingConfig =
                signingConfigs.findByName("compartida") ?: signingConfigs.getByName("debug")
        }
    }

    // El lint de AGP 9 pide Java 21; el proyecto compila con Java 17.
    lint {
        checkReleaseBuilds = false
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
