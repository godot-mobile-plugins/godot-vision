#
# Copyright (c) 2026-present https://github.com/cengiz-pz
#

@tool
extends EditorPlugin

const PLUGIN_NAME: String = "@pluginName@"
const ANDROID_DEPENDENCIES: Array = [ @androidDependencies@ ]
const IOS_PLATFORM_VERSION: String = "@iosPlatformVersion@"
const IOS_FRAMEWORKS: Array = [ @iosFrameworks@ ]
const IOS_EMBEDDED_FRAMEWORKS: Array = [ @iosEmbeddedFrameworks@ ]
const IOS_LINKER_FLAGS: Array = [ @iosLinkerFlags@ ]
const IOS_BUNDLE_FILES: Array = [ @iosBundleFiles@ ]
const SPM_DEPENDENCIES: Array = [ @spmDependencies@ ]
const GMP_MENU_PLUGIN_CFG: String = "res://addons/GMPShared/menu/plugin.cfg"

## Export preset options that select which Vision features are exported. Both default to true.
const FACE_MESH_OPTION: String = "vision/face_mesh"
const HAND_LANDMARKS_OPTION: String = "vision/hand_landmarks"

## The MediaPipe models, kept in the project under res://assets/<plugin name>/.
const MODEL_DIR: String = "res://assets/%s" % PLUGIN_NAME
const FACE_MODEL_FILE: String = "face_landmarker.task"
const HAND_MODEL_FILE: String = "hand_landmarker.task"

## Android libraries that only one feature needs (group:artifact, without the version).
const FACE_MESH_ANDROID_LIBRARY: String = "com.google.mlkit:face-mesh-detection"
const HAND_LANDMARKS_ANDROID_LIBRARY: String = "com.google.mediapipe:tasks-vision"

var android_export_plugin: AndroidExportPlugin
var ios_export_plugin: IosExportPlugin


func _enter_tree() -> void:
	android_export_plugin = AndroidExportPlugin.new()
	add_export_plugin(android_export_plugin)
	ios_export_plugin = IosExportPlugin.new()
	add_export_plugin(ios_export_plugin)


func _enable_plugin() -> void:
	# Enable the bundled GMP Menu together with this plugin
	if FileAccess.file_exists(GMP_MENU_PLUGIN_CFG) and not EditorInterface.is_plugin_enabled(GMP_MENU_PLUGIN_CFG):
		EditorInterface.set_plugin_enabled(GMP_MENU_PLUGIN_CFG, true)


func _exit_tree() -> void:
	remove_export_plugin(android_export_plugin)
	android_export_plugin = null
	remove_export_plugin(ios_export_plugin)
	ios_export_plugin = null


# Selective export: which features an export preset includes, and what each feature adds to the export.
class ExportFeatures:
	var face_mesh: bool = true
	var hand_landmarks: bool = true


	func _init(a_face_mesh: bool = true, a_hand_landmarks: bool = true) -> void:
		face_mesh = a_face_mesh
		hand_landmarks = a_hand_landmarks


	## Reads the feature options of the preset being exported. A missing option counts as enabled.
	static func from_plugin(a_plugin: EditorExportPlugin) -> ExportFeatures:
		var __face: Variant = a_plugin.get_option(FACE_MESH_OPTION)
		var __hand: Variant = a_plugin.get_option(HAND_LANDMARKS_OPTION)
		return ExportFeatures.new(__face != false, __hand != false)


	static func get_export_options() -> Array[Dictionary]:
		return [
			{
				"option": {"name": FACE_MESH_OPTION, "type": TYPE_BOOL},
				"default_value": true,
			},
			{
				"option": {"name": HAND_LANDMARKS_OPTION, "type": TYPE_BOOL},
				"default_value": true,
			},
		]


	static func get_export_option_warning(a_option: String, a_face_mesh: Variant, a_hand_landmarks: Variant) -> String:
		# Reported once, on the first option, as Godot lists the warnings of all options together.
		if a_option == FACE_MESH_OPTION and a_face_mesh == false and a_hand_landmarks == false:
			return "%s exports no Vision features: enable %s or %s." % [PLUGIN_NAME, FACE_MESH_OPTION,
					HAND_LANDMARKS_OPTION]
		return ""


	## Removes the Android libraries of disabled features from a_dependencies.
	func filter_android_dependencies(a_dependencies: Array) -> PackedStringArray:
		var __result: PackedStringArray = []
		for __dependency: String in a_dependencies:
			if not face_mesh and __dependency.begins_with(FACE_MESH_ANDROID_LIBRARY + ":"):
				continue
			if not hand_landmarks and __dependency.begins_with(HAND_LANDMARKS_ANDROID_LIBRARY + ":"):
				continue
			__result.append(__dependency)
		return __result


	## Removes the model files of disabled features from a_bundle_files (iOS).
	func filter_bundle_files(a_bundle_files: Array) -> Array:
		var __result: Array = []
		for __file: String in a_bundle_files:
			if not face_mesh and __file.get_file() == FACE_MODEL_FILE:
				continue
			if not hand_landmarks and __file.get_file() == HAND_MODEL_FILE:
				continue
			__result.append(__file)
		return __result


	## The model files that the Android export must add to the project data. Android reads the hand
	## model from there; ML Kit, used for face meshes, brings its own model.
	func get_android_model_files() -> PackedStringArray:
		return PackedStringArray([MODEL_DIR.path_join(HAND_MODEL_FILE)]) if hand_landmarks else PackedStringArray()


	static func is_model_file(a_path: String) -> bool:
		return a_path.get_base_dir() == MODEL_DIR and a_path.get_file() in [FACE_MODEL_FILE, HAND_MODEL_FILE]


class AndroidExportPlugin extends EditorExportPlugin:
	var _features: ExportFeatures = ExportFeatures.new()


	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid


	func _get_export_options(platform: EditorExportPlatform) -> Array[Dictionary]:
		return ExportFeatures.get_export_options() if _supports_platform(platform) else []


	func _get_export_option_warning(platform: EditorExportPlatform, option: String) -> String:
		if not _supports_platform(platform):
			return ""
		return ExportFeatures.get_export_option_warning(option, get_option(FACE_MESH_OPTION),
				get_option(HAND_LANDMARKS_OPTION))


	func _export_begin(_features_in: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		if not _supports_platform(get_export_platform()):
			return
		_features = ExportFeatures.from_plugin(self)
		GmpLogger.log_info("%s Android export - face mesh: %s, hand landmarks: %s"
				% [PLUGIN_NAME, _features.face_mesh, _features.hand_landmarks])
		for __model in _features.get_android_model_files():
			var __bytes: PackedByteArray = FileAccess.get_file_as_bytes(__model)
			if __bytes.is_empty():
				GmpLogger.log_error("%s model %s is missing; hand landmark detection will fail." % [PLUGIN_NAME,
						__model])
			else:
				add_file(__model, __bytes, false)


	func _export_file(path: String, _type: String, _features_in: PackedStringArray) -> void:
		# Models are only exported where a feature needs them (see _export_begin), even if an include
		# filter matches them.
		if ExportFeatures.is_model_file(path):
			skip()


	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		if debug:
			return PackedStringArray(["%s/bin/debug/%s-debug.aar" % [PLUGIN_NAME, PLUGIN_NAME]])

		return PackedStringArray(["%s/bin/release/%s-release.aar" % [PLUGIN_NAME, PLUGIN_NAME]])


	func _get_name() -> String:
		return PLUGIN_NAME


	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		# Called after _export_begin, during the same export.
		return _features.filter_android_dependencies(ANDROID_DEPENDENCIES)


class IosExportPlugin extends EditorExportPlugin:
	var _spm_dependencies: Array[SpmDependency] = []


	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformIOS


	func _get_export_options(platform: EditorExportPlatform) -> Array[Dictionary]:
		return ExportFeatures.get_export_options() if _supports_platform(platform) else []


	func _get_export_option_warning(platform: EditorExportPlatform, option: String) -> String:
		if not _supports_platform(platform):
			return ""
		return ExportFeatures.get_export_option_warning(option, get_option(FACE_MESH_OPTION),
				get_option(HAND_LANDMARKS_OPTION))


	func _export_file(path: String, _type: String, _features_in: PackedStringArray) -> void:
		# The models go into the app bundle (IOS_BUNDLE_FILES), not the pack, even if an include filter
		# matches them.
		if ExportFeatures.is_model_file(path):
			skip()


	func _get_name() -> String:
		return PLUGIN_NAME


	func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String,
			_flags: int) -> void:
		if _supports_platform(get_export_platform()):
			var __features: ExportFeatures = ExportFeatures.from_plugin(self)
			GmpLogger.log_info("%s iOS export - face mesh: %s, hand landmarks: %s"
					% [PLUGIN_NAME, __features.face_mesh, __features.hand_landmarks])

			for __framework in IOS_FRAMEWORKS:
				add_apple_embedded_platform_framework(__framework)

			for __framework in IOS_EMBEDDED_FRAMEWORKS:
				add_apple_embedded_platform_embedded_framework(__framework)

			for __flag in IOS_LINKER_FLAGS:
				add_apple_embedded_platform_linker_flags(__flag)

			for __bundle_file in __features.filter_bundle_files(IOS_BUNDLE_FILES):
				add_apple_embedded_platform_bundle_file(__bundle_file)

			_spm_dependencies.clear()
			for __spm_dep in SPM_DEPENDENCIES:
				_spm_dependencies.append(SpmDependency.new(__spm_dep))
			_spm_dependencies.append_array(_get_extra_dependencies())

			if _spm_dependencies.is_empty():
				GmpLogger.log_info("No SPM dependencies to add. Skipping.")
			else:
				GmpLogger.log_info("Adding %d SPM dependencies." % _spm_dependencies.size())
				for __spm_dep: SpmDependency in _spm_dependencies:
					add_apple_embedded_platform_spm_package(__spm_dep.get_url(),
							__spm_dep.get_version(),
							PackedStringArray(__spm_dep.get_products()))
					GmpLogger.log_info("Added SPM dependency %s" % __spm_dep.format_to_string())


	func _end_generate_apple_embedded_project(path: String, will_build_archive: bool) -> void:
		GmpLogger.log_info("Apple export project generated at: %s. Will build archive: %s"
				% [path, str(will_build_archive)])


	func _get_extra_dependencies() -> Array[SpmDependency]:
		var __extra_dependencies:= [] as Array[SpmDependency]

		# Add any extra SPM dependencies here.

		return __extra_dependencies

