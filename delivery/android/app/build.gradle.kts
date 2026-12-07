import java.net.URI
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val envValues = rootProject.file("../.env").takeIf { it.exists() }?.readLines()?.filter { it.contains("=") && !it.trim().startsWith("#") }?.associate {
    val parts = it.split("=", limit = 2)
    parts[0].trim() to parts[1].trim().trim('"', '\'')
} ?: emptyMap()

val generateNetworkPolicy by tasks.registering {
    inputs.file(rootProject.file("../.env"))
    val policy = file("src/main/res/xml/network_security_config.xml")
    outputs.file(policy)
    doLast {
        val domains = listOf("API_URL", "SITE_URL").mapNotNull { key ->
            val uri = URI(envValues[key] ?: "")
            uri.host?.takeIf { uri.scheme == "http" }
        }.distinct().joinToString("") { "<domain includeSubdomains=\"false\">$it</domain>" }
        policy.parentFile.mkdirs()
        val rule = if (domains.isEmpty()) "" else "<domain-config cleartextTrafficPermitted=\"true\">$domains</domain-config>"
        policy.writeText("<network-security-config><base-config cleartextTrafficPermitted=\"false\"/>$rule</network-security-config>")
    }
}
tasks.named("preBuild") { dependsOn(generateNetworkPolicy) }

val signingFile = rootProject.file("key.properties")
val signingValues = Properties()
if (signingFile.exists()) signingFile.inputStream().use { signingValues.load(it) }
if (gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) } && !signingFile.exists()) {
    throw GradleException("Configura android/key.properties con la clave de publicación. Usa Debug para desarrollo.")
}

android {
    namespace = "com.optix.dtodo.repartidor"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.optix.dtodo.repartidor"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = 36
        manifestPlaceholders["GOOGLE_MAPS_API_KEY"] = envValues["GOOGLE_MAPS_API_KEY"] ?: ""
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (signingFile.exists()) {
            create("release") {
                keyAlias = signingValues.getProperty("keyAlias")
                keyPassword = signingValues.getProperty("keyPassword")
                storeFile = file(signingValues.getProperty("storeFile"))
                storePassword = signingValues.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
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
