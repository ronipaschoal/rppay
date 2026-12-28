import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Chave de upload do Google Play (gerada pelo dono do app, nunca versionada):
// android/key.properties com storeFile, storePassword, keyAlias e keyPassword.
// Sem o arquivo, o release é assinado com a chave de debug (testes locais e
// CI), e esse AAB/APK não serve para a Play Store.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        FileInputStream(keystorePropertiesFile).use { load(it) }
    }
}
val hasReleaseKey = keystorePropertiesFile.exists()

android {
    namespace = "br.com.ronipaschoal.rppay"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Identificador na Play Store: não pode mudar depois da publicação.
        applicationId = "br.com.ronipaschoal.rppay"
        // Valores do Flutter 3.44: minSdk 24, targetSdk 36 (exigido pelo
        // Google Play desde 31/08/2026). versionName/versionCode vêm do
        // `version:` do pubspec.yaml (1.0.0+1 → "1.0.0" / 1); cada envio à
        // Play Store precisa de um versionCode maior.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Produção e desenvolvimento lado a lado no mesmo aparelho: o dev ganha
    // o sufixo ".dev" no applicationId, outro nome (${appName} no
    // AndroidManifest.xml) e o ícone com o selo DEV (src/dev/res). O
    // namespace (pacote do código) não muda.
    // `--flavor` é obrigatório no Android (o `default-flavor` do pubspec
    // quebraria iOS/macOS, que não têm esquemas Xcode por flavor).
    flavorDimensions += "env"
    productFlavors {
        create("prod") {
            dimension = "env"
            manifestPlaceholders["appName"] = "RP Pay"
        }
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "RP Pay Dev"
        }
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                // storeFile é relativo a android/app (ex.: ../upload-keystore.jks).
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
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
