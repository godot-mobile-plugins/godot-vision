//
// © 2026-present https://github.com/cengiz-pz
//

// Adds the MediaPipe hand landmarker model to the Android plugin build, under
// res://assets/<plugin name>/ like the iOS build does. It is not packaged in the AAR: the
// export plugin (VisionPlugin.gd) adds it to the exported project only when the
// vision/hand_landmarks export option is enabled, and Vision.gd passes it to the Android plugin.
// The model files are kept once, in ios/assets; Android takes only the hand model, as it uses
// ML Kit (which brings its own model) for face meshes.

val repositoryRootDir: String by project.extra

// Applied scripts can't see build-logic's loadPluginConfig(), so derive the plugin name
// (pluginNodeName + "Plugin") from config/plugin.properties directly.
val pluginName =
    java.util
        .Properties()
        .apply { file("$repositoryRootDir/common/config/plugin.properties").reader().use { load(it) } }
        .getProperty("pluginNodeName") + "Plugin"

// buildAndroidDebug / buildAndroidRelease are registered after this script is applied.
tasks.matching { it.name == "buildAndroidDebug" || it.name == "buildAndroidRelease" }.configureEach {
    (this as Copy).from("$repositoryRootDir/ios/assets") {
        include("hand_landmarker.task")
        into("assets/$pluginName")
    }
}

val demoDir: String by project.extra

tasks.matching { it.name == "uninstallAndroid" }.configureEach {
    (this as Delete).delete("$demoDir/assets/$pluginName/hand_landmarker.task")
}
