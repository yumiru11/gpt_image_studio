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
subprojects {
    project.evaluationDependsOn(":app")
}

// AGP 9 会为 externalNativeBuild 遍历包含已废弃 armeabi 在内的 ABI 列表，
// 而 NDK r28 已移除该 ABI；path_provider_android / shared_preferences_android
// 依赖的 package:jni 未声明 abiFilters，会导致 CMake 配置失败。
// 默认限定为现代 ABI；用 -PtargetAbi=arm64-v8a（或 TARGET_ABI 环境变量，逗号分隔）
// 配合 --target-platform 可只构建一个架构，得到最小 APK。
val abiOverride: String =
    (project.findProperty("targetAbi") as? String)?.takeIf { it.isNotBlank() }
        ?: (System.getenv("TARGET_ABI") ?: "")
val buildAbis: List<String> = abiOverride
    .split(',')
    .map { it.trim() }
    .filter { it.isNotEmpty() }
    .ifEmpty { listOf("armeabi-v7a", "arm64-v8a", "x86_64") }
subprojects {
    listOf("com.android.application", "com.android.library").forEach { pluginId ->
        plugins.withId(pluginId) {
            extensions.configure<com.android.build.gradle.BaseExtension>("android") {
                defaultConfig.ndk.abiFilters += buildAbis
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
