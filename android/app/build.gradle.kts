import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val localProperties = Properties().apply {
    val propsFile = rootProject.file("local.properties")
    if (propsFile.exists()) {
        propsFile.inputStream().use { load(it) }
    }
}

val keyProperties = Properties().apply {
    val propsFile = rootProject.file("key.properties")
    if (propsFile.exists()) {
        propsFile.inputStream().use { load(it) }
    }
}

fun signingProp(envName: String, propName: String): String? =
    System.getenv(envName)?.takeIf { it.isNotBlank() }
        ?: (project.findProperty(envName) as String?)?.takeIf { it.isNotBlank() }
        ?: keyProperties.getProperty(propName)?.takeIf { it.isNotBlank() }

val mapsAndroidApiKey: String =
    System.getenv("MAPS_ANDROID_API_KEY")?.takeIf { it.isNotBlank() }
        ?: (project.findProperty("MAPS_ANDROID_API_KEY") as String?)?.takeIf { it.isNotBlank() }
        ?: localProperties.getProperty("MAPS_ANDROID_API_KEY")?.takeIf { it.isNotBlank() }
        ?: ""

val releaseKeystorePath = signingProp("KEYSTORE_FILE", "storeFile")
val releaseKeyAlias = signingProp("ANDROID_KEY_ALIAS", "keyAlias")
val releaseStorePassword = signingProp("ANDROID_KEY_STORE_PASSWORD", "storePassword")
val releaseKeyPassword = signingProp("ANDROID_KEY_PASSWORD", "keyPassword")

val releaseKeystoreFile = releaseKeystorePath?.let { file(it) }
val hasReleaseKeystore = releaseKeystoreFile?.exists() == true &&
    !releaseKeyAlias.isNullOrBlank() &&
    !releaseStorePassword.isNullOrBlank() &&
    !releaseKeyPassword.isNullOrBlank()

android {
    namespace = "com.rafaelleonan.alertzone"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.rafaelleonan.alertzone"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["MAPS_ANDROID_API_KEY"] = mapsAndroidApiKey
    }

    signingConfigs {
        create("release") {
            if (hasReleaseKeystore) {
                storeFile = releaseKeystoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}
