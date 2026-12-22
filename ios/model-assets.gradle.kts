//
// © 2026-present https://github.com/cengiz-pz
//

tasks {
    val repositoryRootDir: String by project.extra
    // Applied scripts can't see build-logic's loadPluginConfig(), so derive the plugin name
    // (pluginNodeName + "Plugin") from config/plugin.properties directly.
    val pluginName =
        java.util
            .Properties()
            .apply { file("$repositoryRootDir/common/config/plugin.properties").reader().use { load(it) } }
            .getProperty("pluginNodeName") + "Plugin"

    register<Delete>("cleanModelAssets") {
        val targetDir = file("$repositoryRootDir/common/build/plugin/ios/assets/$pluginName")
        delete(targetDir)
    }

    register<Delete>("cleanDemoModelAssets") {
        val targetDir = file("$repositoryRootDir/demo/assets/$pluginName")
        delete(targetDir)
    }

    register<Copy>("copyModelAssets") {
        description = "Copies the model assets to the plugin's assets directory"
        dependsOn("cleanModelAssets")

        val sourceDir = file("$repositoryRootDir/ios/assets")
        val targetDir = file("$repositoryRootDir/common/build/plugin/ios/assets/$pluginName")

        from(sourceDir)
        into(targetDir)
    }

    register<Copy>("installModelAssetsToDemo") {
        description = "Copies the model assets to the demo's assets directory"
        dependsOn("cleanModelAssets")

        val sourceDir = file("$repositoryRootDir/common/build/plugin/ios/assets/$pluginName")
        val targetDir = file("$repositoryRootDir/demo/assets/$pluginName")

        from(sourceDir)
        into(targetDir)
    }
}

gradle.projectsEvaluated {
    project(":addon").tasks.named("cleanOutput").configure {
        finalizedBy(project(":ios").tasks.named("cleanModelAssets"))
    }

    project(":ios").tasks.named("uninstalliOS").configure {
        finalizedBy("cleanDemoModelAssets")
    }

    project(":addon").tasks.named("generateGDScript").configure {
        finalizedBy(project(":ios").tasks.named("copyModelAssets"))
    }

    // copyiOSBuildArtifacts syncs the plugin's ios directory, deleting every file it did not copy
    // itself, so it must keep the models that copyModelAssets puts there
    project(":ios").tasks.named<Sync>("copyiOSBuildArtifacts").configure {
        preserve { include("assets/**") }
    }

    listOf(
        project(":ios").tasks.named("createiOSArchive"),
        rootProject.tasks.named("createMultiArchive"),
    ).forEach { provider ->
        provider.configure {
            dependsOn(project(":ios").tasks.named("copyModelAssets"))
        }
    }

    project(":ios").tasks.named("installToDemoiOS").configure {
        finalizedBy("installModelAssetsToDemo")
    }

    listOf(
        project(":ios").tasks.named("buildiOSDebug"),
        project(":ios").tasks.named("buildiOSDebugSimulator"),
        project(":ios").tasks.named("buildiOSRelease"),
        project(":ios").tasks.named("buildiOSReleaseSimulator"),
    ).forEach { provider ->
        provider.configure {
            mustRunAfter("copyModelAssets")
        }
    }
}
