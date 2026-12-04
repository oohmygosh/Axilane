plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.compose)
}

val axilaneIdentity = groovy.json.JsonSlurper().parse(rootProject.file("../Axilane/Identity/app-identity.json")) as Map<*, *>
val axilaneVersions = groovy.json.JsonSlurper().parse(rootProject.file("../Axilane/Release/version-baselines.json")) as Map<*, *>
val axilaneId = axilaneIdentity["applicationId"] as String
val axilaneVersion = providers.gradleProperty("axilaneVersion").orElse(axilaneVersions["android"] as String).get()
require(Regex("[0-9]+(?:[.][0-9]+){2}[.][1-9][0-9]*").matches(axilaneVersion))
val axilaneBuild = axilaneVersion.substringAfterLast('.').toInt()
require(providers.gradleProperty("axilaneBuild").orElse(axilaneBuild.toString()).get().toInt() == axilaneBuild)

android {
    namespace = axilaneId
    compileSdk {
        version = release(37)
    }

    defaultConfig {
        applicationId = axilaneId
        minSdk = 26
        targetSdk = 36
        versionCode = axilaneBuild
        versionName = axilaneVersion

        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    buildTypes {
        release {
            optimization {
                enable = false
            }
        }
    }
    packaging {
        resources.excludes += "org/bouncycastle/pqc/crypto/picnic/*.bin.properties"
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    buildFeatures {
        compose = true
        buildConfig = true
    }
}

dependencies {
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.compose.material3)
    implementation("androidx.compose.animation:animation")
    implementation("androidx.compose.material:material-icons-core:1.7.8")
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.ui.graphics)
    implementation(libs.androidx.compose.ui.tooling.preview)
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime.ktx)
    implementation("org.bouncycastle:bcprov-jdk18on:1.79")
    testImplementation(libs.junit)
    androidTestImplementation(platform(libs.androidx.compose.bom))
    androidTestImplementation(libs.androidx.compose.ui.test.junit4)
    androidTestImplementation(libs.androidx.espresso.core)
    androidTestImplementation(libs.androidx.junit)
    debugImplementation(libs.androidx.compose.ui.test.manifest)
    debugImplementation(libs.androidx.compose.ui.tooling)
}
