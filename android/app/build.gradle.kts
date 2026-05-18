import java.util.Properties
import java.io.FileInputStream

// Load signing credentials from key.properties (kept outside version control)
val keyPropsFile = rootProject.file("key.properties")
val keyProps = Properties()
if (keyPropsFile.exists()) keyProps.load(FileInputStream(keyPropsFile))

// Load Maps API key from local.properties (gitignored — never in source control)
val localPropsFile = rootProject.file("local.properties")
val localProps = Properties()
if (localPropsFile.exists()) localProps.load(FileInputStream(localPropsFile))
val mapsApiKey = localProps["MAPS_API_KEY"] as String? ?: ""

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.buseasepk.app"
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
        applicationId = "com.buseasepk.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Inject Maps API key into AndroidManifest at build time
        manifestPlaceholders["MAPS_API_KEY"] = mapsApiKey
    }

    signingConfigs {
        create("release") {
            keyAlias     = keyProps["keyAlias"]     as String? ?: ""
            keyPassword  = keyProps["keyPassword"]  as String? ?: ""
            storeFile    = keyProps["storeFile"]?.let { file(it as String) }
            storePassword = keyProps["storePassword"] as String? ?: ""
        }
    }

    buildTypes {
        release {
            // Shrink + obfuscate Java/Kotlin code via R8
            isMinifyEnabled   = true
            isShrinkResources = true

            // Use the proper keystore when key.properties exists, else fall
            // back to debug key so the project still compiles without it.
            signingConfig = if (keyPropsFile.exists())
                signingConfigs.getByName("release")
            else
                signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
