import java.util.Properties

plugins {
    id("com.android.application")
    id("app.cash.sqldelight")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Llave propia, fuera del repo (ver tool/crear-llave.ps1). Sin ella se firma con la de depuración.
val llave = Properties().apply { rootProject.file("key.properties").takeIf { it.exists() }?.inputStream()?.use(::load) }

android {
    namespace = "io.github.tinnlaroli.mivaro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.tinnlaroli.mivaro"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    packaging {
        jniLibs {
            // Comprime las librerías de Flutter, que sin el NDK van con símbolos y pesan mucho.
            useLegacyPackaging = true
        }
    }

    signingConfigs {
        if (llave.isNotEmpty()) create("propia") {
            storeFile = file(llave.getProperty("archivo"))
            storePassword = llave.getProperty("clave")
            keyAlias = "mivaro"
            keyPassword = llave.getProperty("clave")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("propia") ?: signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// Genera una función de Kotlin por cada consulta de src/main/sqldelight y las revisa al compilar.
sqldelight {
    databases {
        create("Base") {
            packageName.set("io.github.tinnlaroli.mivaro.datos.sql")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("androidx.work:work-runtime:2.12.0")
    implementation("androidx.core:core-ktx:1.18.0")
    implementation("app.cash.sqldelight:android-driver:2.4.1")
    testImplementation("junit:junit:4.13.2")
    // En la computadora: SQLite real en memoria y el JSON que en el teléfono pone Android.
    testImplementation("app.cash.sqldelight:sqlite-driver:2.4.1")
    testImplementation("org.json:json:20261213")
}
