#
# Copyright (c) 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
#
# android/config/consumer-rules.pro - R8/ProGuard rules shipped inside the plugin AAR.
#
# Godot 4.8 adds the "gradle_build/minification" export option, which runs R8 on release
# Gradle builds. The engine's own rules already keep every GodotPlugin subclass and every
# member annotated with @UsedByGodot, so the plugin's methods and signals survive shrinking
# without any rules here. These consumer rules cover what the engine does not know about:
# anything this plugin reaches through reflection, JNI, or serialization beyond @UsedByGodot.
#

# Keep the plugin's own public API and its signal registration intact under obfuscation.
-keep class * extends org.godotengine.godot.plugin.GodotPlugin { *; }

# Keep @UsedByGodot members in any class, not only in GodotPlugin subclasses, so helper
# classes exposed to GDScript keep their names and signatures.
-keepattributes *Annotation*
-keepclassmembers class * {
	@org.godotengine.godot.plugin.UsedByGodot *;
}

# Keep native method names in this plugin (JNI looks them up by name).
-keepclasseswithmembernames class * {
	native <methods>;
}

# MediaPipe Tasks (hand landmarker) ships no consumer rules of its own. Its native code calls
# back into the Java framework classes by name and parses lite protobuf messages reflectively.
-keep class com.google.mediapipe.** { *; }
-keep class * extends com.google.protobuf.GeneratedMessageLite { *; }
-dontwarn com.google.mediapipe.**

# The vision/face_mesh and vision/hand_landmarks export options can leave ML Kit or MediaPipe out
# of the app. The plugin checks for them at runtime, so R8 must not fail on the missing classes.
-dontwarn com.google.mlkit.**
-dontwarn com.google.android.gms.tasks.**
