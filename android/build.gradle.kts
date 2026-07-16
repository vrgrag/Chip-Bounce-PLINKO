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

    // ─────────────────────────────────────────────────────────────
    // Force every Android library subproject to compile against a
    // recent compileSdk. Some plugins (file_picker <= 8.x,
    // flutter_plugin_android_lifecycle transitives) still declare
    // compileSdk = 34 while their runtime deps require 36 — Gradle's
    // CheckAarMetadata then aborts. See gray_part_pitfalls.md §2.
    //
    // The `afterEvaluate` MUST be registered BEFORE the
    // `evaluationDependsOn(":app")` block below — otherwise the
    // target projects are already evaluated and Gradle refuses to
    // attach the callback. See gray_part_pitfalls.md §7.
    // ─────────────────────────────────────────────────────────────
    afterEvaluate {
        extensions
            .findByType(com.android.build.gradle.LibraryExtension::class.java)
            ?.apply {
                if ((compileSdk ?: 0) < 36) {
                    compileSdk = 36
                }
            }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
