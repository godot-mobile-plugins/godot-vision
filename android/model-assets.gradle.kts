//
// © 2026-present https://github.com/cengiz-pz
//

// Packages the MediaPipe hand landmarker model into the plugin AAR's assets, where
// MediaPipeHandDetector loads it from (BaseOptions.setModelAssetPath). The model files are
// kept once, in ios/assets, which the iOS build bundles as a whole; Android takes only the
// hand model, as it uses ML Kit (which brings its own model) for face meshes.

val repositoryRootDir: String by project.extra
val androidModelAssetsDir = layout.buildDirectory.dir("generated/modelAssets")

val copyAndroidModelAssets =
    tasks.register<Sync>("copyAndroidModelAssets") {
        description = "Copies the model assets that the Android plugin needs into its generated assets directory"
        from("$repositoryRootDir/ios/assets") { include("hand_landmarker.task") }
        into(androidModelAssetsDir)
    }

// This script is applied before the Android library plugin, so wait for it. Applied scripts
// can't see the Android Gradle Plugin's types, so the extension is configured dynamically:
// android.sourceSets.main.assets.srcDir(androidModelAssetsDir)
plugins.withId("com.android.library") {
    val sourceSets = extensions.getByName("android").withGroovyBuilder { getProperty("sourceSets") }
    val main = (sourceSets as NamedDomainObjectContainer<*>).getByName("main")
    main.withGroovyBuilder { getProperty("assets") }.withGroovyBuilder { "srcDir"(androidModelAssetsDir.get().asFile) }
}

tasks.matching { it.name == "preBuild" }.configureEach {
    dependsOn(copyAndroidModelAssets)
}
