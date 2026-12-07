import java.util.Properties
import java.net.URI

plugins {
    id("com.android.application")

    id("dev.flutter.flutter-gradle-plugin")
}

val envFile = rootProject.file("../.env")
val envValues = if (envFile.exists()) envFile.readLines().filter { it.contains("=") && !it.trim().startsWith("#") }.associate {
    val parts = it.split("=", limit = 2)
    parts[0].trim() to parts[1].trim().trim('"', '\'')
} else emptyMap()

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

val signingProperties = Properties()
val signingPropertiesFile = rootProject.file("key.properties")
if (signingPropertiesFile.exists()) {
    signingPropertiesFile.inputStream().use { signingProperties.load(it) }
}

android {
    namespace = "com.optix.dtodo"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {

        applicationId = "com.optix.dtodo"


        minSdk = 24
        manifestPlaceholders["GOOGLE_MAPS_API_KEY"] = envValues["GOOGLE_MAPS_API_KEY"] ?: ""
        targetSdk = 36




        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (signingPropertiesFile.exists()) {
                keyAlias = signingProperties.getProperty("keyAlias")
                keyPassword = signingProperties.getProperty("keyPassword")
                storeFile = file(signingProperties.getProperty("storeFile"))
                storePassword = signingProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {


            signingConfig = signingConfigs.getByName("release")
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
