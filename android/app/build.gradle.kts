import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing: the upload key is described by android/key.properties
// (gitignored), or by environment variables in CI. The keystore stays outside
// the repository. Without a key, a release APK is signed with the debug key,
// with a warning, and an app bundle is refused.
val keyPropertiesFile = rootProject.file("key.properties")
val keyProperties = Properties().apply {
    if (keyPropertiesFile.exists()) keyPropertiesFile.inputStream().use { load(it) }
}
// Property of key.properties to environment variable.
val keyVariables = mapOf(
    "storeFile" to "BUDGET_KEYSTORE",
    "storePassword" to "BUDGET_KEYSTORE_PASSWORD",
    "keyAlias" to "BUDGET_KEY_ALIAS",
    "keyPassword" to "BUDGET_KEY_PASSWORD",
)
val keyValues = keyVariables.mapValues { (property, variable) ->
    val value =
        if (keyPropertiesFile.exists()) keyProperties.getProperty(property)
        else providers.environmentVariable(variable).orNull
    value?.takeIf { it.isNotBlank() }
}
val keyConfigured = keyPropertiesFile.exists() || keyValues.values.any { it != null }
// Names only, never a value.
val keyProblem: String? = run {
    val missing = keyValues.filterValues { it == null }.keys
    val storeFile = keyValues["storeFile"]
    when {
        missing.isNotEmpty() && keyPropertiesFile.exists() ->
            "android/key.properties lacks: ${missing.joinToString()}"
        missing.isNotEmpty() ->
            "environment variables not set: ${missing.joinToString { keyVariables.getValue(it) }}"
        storeFile != null && !file(storeFile).isFile ->
            "the keystore named by ${if (keyPropertiesFile.exists()) "storeFile" else "BUDGET_KEYSTORE"} does not exist"
        else -> null
    }
}
val hasReleaseKey = keyProblem == null

// Fails before any task runs, so before the Dart code is compiled.
gradle.taskGraph.whenReady {
    val tasks = allTasks.filter { it.project == project }.map { it.name }.toSet()
    val bundle = listOf("bundleRelease", "packageReleaseBundle", "signReleaseBundle")
        .any { it in tasks }
    val apk = "packageRelease" in tasks
    if (!hasReleaseKey && (bundle || (apk && keyConfigured))) {
        val reason =
            if (keyConfigured) keyProblem
            else "no android/key.properties and no ${keyVariables.values.joinToString()}"
        throw GradleException("Release signing key unusable: $reason. See README.md, Signing.")
    }
    if (!hasReleaseKey && apk) {
        // quiet: flutter runs Gradle with -q, which hides warnings.
        logger.quiet("WARNING: no release key: release APK signed with the DEBUG key.")
    }
}

android {
    namespace = "dev.budget.budget"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "fr.heargo.budget"
        // 30: Keystore keys bound to biometrics or device credential (ADR 0004).
        minSdk = 30
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["appLabel"] = "Budget"
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(keyValues.getValue("storeFile")!!)
                storePassword = keyValues.getValue("storePassword")
                keyAlias = keyValues.getValue("keyAlias")
                keyPassword = keyValues.getValue("keyPassword")
            }
        }
    }

    buildTypes {
        // Installed next to the release app, with its own data.
        debug {
            applicationIdSuffix = ".debug"
            manifestPlaceholders["appLabel"] = "Budget debug"
        }
        release {
            signingConfig =
                if (hasReleaseKey) signingConfigs.getByName("release")
                else signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("androidx.biometric:biometric:1.1.0")
    implementation("com.google.android.gms:play-services-code-scanner:16.1.0")
}

flutter {
    source = "../.."
}
