allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
// Some plugins (coinbase_wallet_sdk, pulled in by reown_appkit) are still
// compiled against Android API 31, but their AndroidX dependencies need 34+.
// Debug builds do not check this; release builds do and fail. Compile every
// Android library module against 36 (same API level as the app).
subprojects {
    afterEvaluate {
        if (plugins.hasPlugin("com.android.library")) {
            extensions.configure<com.android.build.gradle.BaseExtension>("android") {
                compileSdkVersion(36)
            }
        }
    }
}
// coinbase_wallet_sdk 1.0.10 declares a consumer-rules.pro that its package
// does not contain, which fails every release build. The file is missing, so
// there is nothing to merge: skip that one task for that one module.
subprojects {
    if (project.name == "coinbase_wallet_sdk") {
        tasks.configureEach {
            if (name == "mergeReleaseConsumerProguardFiles") enabled = false
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
