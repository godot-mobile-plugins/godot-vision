#
# © 2026-present https://github.com/cengiz-pz
#

# Checks the selective-export logic of the editor plugin (VisionPlugin.gd): the vision/face_mesh and
# vision/hand_landmarks export options, and what each one removes from an export.
extends IntegrationTest

const PLUGIN_SCRIPT: String = "res://addons/VisionPlugin/VisionPlugin.gd"
const MLKIT: String = "com.google.mlkit:face-mesh-detection:16.0.0-beta3"
const MEDIAPIPE: String = "com.google.mediapipe:tasks-vision:0.10.32"
const APPCOMPAT: String = "androidx.appcompat:appcompat:1.7.1"
const FACE_MODEL: String = "res://assets/VisionPlugin/face_landmarker.task"
const HAND_MODEL: String = "res://assets/VisionPlugin/hand_landmarker.task"

var _plugin_script: GDScript
var _export_features: GDScript


func before_each() -> void:
	_plugin_script = load(PLUGIN_SCRIPT)
	_export_features = _plugin_script.get_script_constant_map().get("ExportFeatures")


func _features(a_face_mesh: bool, a_hand_landmarks: bool) -> Object:
	return _export_features.new(a_face_mesh, a_hand_landmarks)


func test_export_features_class_exists() -> void:
	assert_not_null(_export_features, "VisionPlugin.gd must define the ExportFeatures inner class")


func test_export_options_default_to_enabled() -> void:
	var __options: Array = _export_features.get_export_options()
	var __names: Array = []
	for __option: Dictionary in __options:
		__names.append(__option["option"]["name"])
		assert_eq(__option["option"]["type"], TYPE_BOOL)
		assert_eq(__option["default_value"], true, "%s must default to true" % __option["option"]["name"])
	assert_eq(__names, ["vision/face_mesh", "vision/hand_landmarks"])


func test_all_features_keep_every_dependency() -> void:
	var __deps: PackedStringArray = _features(true, true).filter_android_dependencies([APPCOMPAT, MEDIAPIPE, MLKIT])
	assert_eq(__deps, PackedStringArray([APPCOMPAT, MEDIAPIPE, MLKIT]))


func test_face_mesh_disabled_drops_mlkit() -> void:
	var __deps: PackedStringArray = _features(false, true).filter_android_dependencies([APPCOMPAT, MEDIAPIPE, MLKIT])
	assert_eq(__deps, PackedStringArray([APPCOMPAT, MEDIAPIPE]))


func test_hand_landmarks_disabled_drops_mediapipe() -> void:
	var __deps: PackedStringArray = _features(true, false).filter_android_dependencies([APPCOMPAT, MEDIAPIPE, MLKIT])
	assert_eq(__deps, PackedStringArray([APPCOMPAT, MLKIT]))


func test_dependency_filter_matches_whole_artifact_names() -> void:
	var __similar: String = "com.google.mlkit:face-mesh-detection-extra:1.0"
	var __deps: PackedStringArray = _features(false, false).filter_android_dependencies([__similar])
	assert_eq(__deps, PackedStringArray([__similar]), "only the exact group:artifact is removed")


func test_generated_dependencies_contain_both_feature_libraries() -> void:
	var __all: Array = _plugin_script.get_script_constant_map().get("ANDROID_DEPENDENCIES")
	var __none: PackedStringArray = _features(false, false).filter_android_dependencies(__all)
	assert_eq(__all.size() - __none.size(), 2, "ML Kit and MediaPipe are both in ANDROID_DEPENDENCIES")


func test_ios_bundle_files_follow_features() -> void:
	var __files: Array = [FACE_MODEL, HAND_MODEL, "res://other.txt"]
	assert_eq(_features(true, true).filter_bundle_files(__files), __files)
	assert_eq(_features(false, true).filter_bundle_files(__files), [HAND_MODEL, "res://other.txt"])
	assert_eq(_features(true, false).filter_bundle_files(__files), [FACE_MODEL, "res://other.txt"])


func test_generated_ios_bundle_files_contain_both_models() -> void:
	var __bundle_files: Array = _plugin_script.get_script_constant_map().get("IOS_BUNDLE_FILES")
	assert_true(FACE_MODEL in __bundle_files, "face model must be bundled by default")
	assert_true(HAND_MODEL in __bundle_files, "hand model must be bundled by default")


func test_android_model_files_follow_hand_feature() -> void:
	assert_eq(_features(true, true).get_android_model_files(), PackedStringArray([HAND_MODEL]))
	assert_eq(_features(true, false).get_android_model_files(), PackedStringArray())


func test_model_file_detection() -> void:
	assert_true(_export_features.is_model_file(FACE_MODEL))
	assert_true(_export_features.is_model_file(HAND_MODEL))
	assert_false(_export_features.is_model_file("res://other/hand_landmarker.task"))
	assert_false(_export_features.is_model_file("res://assets/VisionPlugin/other.task"))


func test_warning_when_no_feature_is_exported() -> void:
	var __warning: String = _export_features.get_export_option_warning("vision/face_mesh", false, false)
	assert_false(__warning.is_empty(), "exporting no features must warn")
	assert_eq(
		_export_features.get_export_option_warning("vision/hand_landmarks", false, false),
		"",
		"the warning is reported once"
	)
	assert_eq(_export_features.get_export_option_warning("vision/face_mesh", true, false), "")
	assert_eq(_export_features.get_export_option_warning("vision/face_mesh", null, null), "")


func test_vision_node_hand_model_path_matches_export_plugin() -> void:
	assert_eq(Vision.HAND_MODEL_PATH, HAND_MODEL)
