plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "br.com.ygmcroches"
    // flutter_local_notifications e androidx.core exigem compilar contra a API 37 (não muda o targetSdk).
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications usa APIs de data do Java 8+ (desugaring para Android 8).
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // O MESMO applicationId do app Kotlin: a versão Flutter instala por cima e mantém os dados.
        applicationId = "br.com.ygmcroches"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // No CI: --build-number=100+<execução> (sempre crescente; o Android só atualiza para um número MAIOR)
        // e --build-name=<ygmVersaoBase>.<execução>.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Chave de assinatura própria do APK (ygm-release.p12, protegida por senha). Ela NUNCA fica no
    // repositório: YGM_KEYSTORE aponta para o arquivo (no CI, gravado a partir do segredo
    // YGM_KEYSTORE_BASE64) e YGM_KEYSTORE_PASSWORD traz a senha. Todo APK instalado precisa vir
    // desta MESMA chave para o Android aceitar atualizações sem desinstalar.
    val senhaChave = System.getenv("YGM_KEYSTORE_PASSWORD")?.takeIf { it.isNotBlank() }
    val arquivoChave = System.getenv("YGM_KEYSTORE")?.takeIf { it.isNotBlank() }?.let { file(it) }
    signingConfigs {
        if (senhaChave != null && arquivoChave != null && arquivoChave.exists()) create("ygm") {
            storeFile = arquivoChave
            storeType = "PKCS12"
            storePassword = senhaChave
            keyAlias = System.getenv("YGM_KEY_ALIAS") ?: "ygm"
            keyPassword = senhaChave
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("ygm") ?: signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
