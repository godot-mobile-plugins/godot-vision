#
# © 2026-present https://github.com/cengiz-pz
#

# Checks how the Vision node behaves when the mobile (Android/iOS) part of the plugin is
# missing, as on a desktop build: it must report the missing singleton and fail safely. The tests
# run on a Godot editor build, like a project run from the editor, so the missing singleton is
# reported as a warning; exported builds report it as an error.
extends IntegrationTest

const SINGLETON_NAME: String = "VisionPlugin"
const SINGLETON_WARNING: String = "VisionPlugin singleton not found on this platform!"

var _node: Vision


func before_each() -> void:
	_node = Vision.new()


func after_each() -> void:
	if is_instance_valid(_node):
		_node.free()
	_node = null


func test_native_singleton_is_not_available() -> void:
	assert_false(Engine.has_singleton(SINGLETON_NAME), "no native plugin is expected in headless desktop Godot")


func test_ready_warns_about_missing_singleton() -> void:
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING)


func test_scan_face_without_singleton_logs_error() -> void:
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING)
	_node.scan_face(Image.create(4, 4, false, Image.FORMAT_RGB8))
	expect_error("%s plugin not initialized" % SINGLETON_NAME)


func test_application_resumed_retries_singleton_lookup() -> void:
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING)
	_node.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	expect_warning(SINGLETON_WARNING)


func test_set_max_faces_clamps_without_singleton() -> void:
	assert_eq(_node._max_faces, Vision.DEFAULT_MAX_FACES)
	_node.set_max_faces(10)
	assert_eq(_node._max_faces, 10)
	_node.set_max_faces(0)
	assert_eq(_node._max_faces, 1, "values below 1 are clamped")
	_node.set_max_faces(Vision.ABSOLUTE_MAX_FACES + 5)
	assert_eq(_node._max_faces, Vision.ABSOLUTE_MAX_FACES, "values above the maximum are clamped")


func test_scan_hands_without_singleton_logs_error() -> void:
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING)
	_node.scan_hands(Image.create(4, 4, false, Image.FORMAT_RGB8))
	expect_error("%s plugin not initialized" % SINGLETON_NAME)


func test_set_max_hands_clamps_without_singleton() -> void:
	assert_eq(_node._max_hands, Vision.DEFAULT_MAX_HANDS)
	_node.set_max_hands(4)
	assert_eq(_node._max_hands, 4)
	_node.set_max_hands(0)
	assert_eq(_node._max_hands, 1, "values below 1 are clamped")
	_node.set_max_hands(Vision.ABSOLUTE_MAX_HANDS + 5)
	assert_eq(_node._max_hands, Vision.ABSOLUTE_MAX_HANDS, "values above the maximum are clamped")


func test_to_rgba8_image_info_converts_format() -> void:
	var __image: Image = Image.create(2, 2, false, Image.FORMAT_RGB8)
	__image.fill(Color.BLUE)
	var __info: ImageInfo = Vision._to_rgba8_image_info(__image)
	assert_eq(__info.get_format(), Image.FORMAT_RGBA8)
	assert_eq(__info.get_buffer().size(), 2 * 2 * 4)
	assert_eq(__image.get_format(), Image.FORMAT_RGB8, "the caller's image is not converted")


func test_signals_are_declared() -> void:
	for __name in ["face_mesh_ready", "face_mesh_failed", "hand_landmarks_ready", "hand_landmarks_failed"]:
		var __args: Array = []
		for __signal in _node.get_signal_list():
			if __signal.name == __name:
				__args = __signal.args
		assert_eq(__args.size(), 1, "%s must have one argument" % __name)
		if __args.size() == 1:
			assert_eq(__args[0].type, TYPE_OBJECT, "%s argument must be an object" % __name)


func test_image_info_round_trip() -> void:
	var __image: Image = Image.create(3, 2, false, Image.FORMAT_RGBA8)
	__image.fill(Color.RED)
	var __info: ImageInfo = ImageInfo.create_from_image(__image)
	assert_true(__info.is_valid())
	assert_eq(__info.get_width(), 3)
	assert_eq(__info.get_height(), 2)
	assert_eq(__info.get_format(), Image.FORMAT_RGBA8)
	assert_eq(__info.to_image().get_pixel(2, 1), Color.RED)


func test_face_scan_result_parses_native_data() -> void:
	var __result: FaceScanResult = FaceScanResult.new(_face_data())
	assert_true(__result.is_valid())
	assert_eq(__result.get_face_count(), 1)
	assert_eq(__result.get_image().get_width(), 4)
	assert_eq(__result.get_face(1), null, "out-of-range index returns null")
	var __face: FaceMeshInfo = __result.get_face(0)
	assert_true(__face.is_valid())
	assert_eq(__face.get_points()[1], Vector3(0.75, 0.25, 0.0))
	assert_eq(__face.get_triangles(), [Vector3i(0, 1, 2)])
	assert_eq(__face.get_contour(FaceMeshInfo.CONTOUR_FACE_OVAL).size(), 3)
	assert_eq(__face.get_contour(FaceMeshInfo.CONTOUR_LEFT_EYE), [])


func test_empty_face_scan_result_is_invalid() -> void:
	var __result: FaceScanResult = FaceScanResult.new({})
	assert_false(__result.is_valid())
	assert_eq(__result.get_face_count(), 0)
	assert_eq(__result.get_image(), null)
	assert_eq(__result.get_faces(), [])


func test_scan_error_reads_native_data() -> void:
	var __error: ScanError = ScanError.new({"code": ScanError.Code.INVALID_IMAGE, "description": "bad image"})
	assert_eq(__error.get_code(), ScanError.Code.INVALID_IMAGE)
	assert_eq(__error.get_description(), "bad image")


func test_generate_face_mesh_image_draws_mesh() -> void:
	var __image: Image = Vision.generate_face_mesh_image(FaceScanResult.new(_face_data()), 4, 4, Color.GREEN)
	assert_eq(__image.get_size(), Vector2i(4, 4))
	assert_eq(__image.get_pixel(1, 1), Color.GREEN, "mesh edges are drawn")
	assert_eq(__image.get_pixel(0, 3).a, 0.0, "background stays transparent")


func test_draw_face_mesh_on_image_keeps_original() -> void:
	var __original: Image = Image.create(4, 4, false, Image.FORMAT_RGB8)
	__original.fill(Color.BLACK)
	var __drawn: Image = Vision.draw_face_mesh_on_image(__original, FaceScanResult.new(_face_data()), Color.WHITE)
	assert_eq(__drawn.get_format(), Image.FORMAT_RGBA8)
	assert_eq(__drawn.get_pixel(1, 1), Color.WHITE)
	assert_eq(__original.get_pixel(1, 1), Color.BLACK, "the original image is not modified")


func test_hand_scan_result_parses_native_data() -> void:
	var __result: HandScanResult = HandScanResult.new(_hand_data())
	assert_true(__result.is_valid())
	assert_eq(__result.get_hand_count(), 1)
	assert_eq(__result.get_image().get_width(), 8)
	assert_eq(__result.get_hand(1), null, "out-of-range index returns null")
	assert_eq(__result.get_hands().size(), 1)
	var __hand: HandInfo = __result.get_hand(0)
	assert_true(__hand.is_valid())
	assert_eq(__hand.get_landmarks().size(), HandInfo.LANDMARK_COUNT)
	assert_eq(__hand.get_landmark(HandInfo.Landmark.WRIST), Vector3(0.5, 0.875, 0.0))
	assert_eq(__hand.get_landmark(HandInfo.Landmark.PINKY_TIP), Vector3(0.75, 0.125, -0.25))
	assert_eq(__hand.get_landmark(HandInfo.LANDMARK_COUNT), Vector3.ZERO, "out-of-range index returns zero")
	assert_eq(__hand.get_world_landmarks()[1], Vector3(0.01, 0.02, 0.03))
	assert_eq(__hand.get_handedness(), HandInfo.HANDEDNESS_RIGHT)
	assert_true(__hand.is_right())
	assert_false(__hand.is_left())
	assert_true(is_equal_approx(__hand.get_handedness_score(), 0.9))


func test_empty_hand_scan_result_is_invalid() -> void:
	var __result: HandScanResult = HandScanResult.new({})
	assert_false(__result.is_valid())
	assert_eq(__result.get_hand_count(), 0)
	assert_eq(__result.get_image(), null)
	assert_eq(__result.get_hands(), [])
	var __hand: HandInfo = HandInfo.new({})
	assert_false(__hand.is_valid())
	assert_eq(__hand.get_landmarks(), [])
	assert_eq(__hand.get_handedness(), "")


func test_hand_connections_reference_valid_landmarks() -> void:
	assert_eq(HandInfo.CONNECTIONS.size(), 21)
	for __connection in HandInfo.CONNECTIONS:
		assert_true(__connection.x >= 0 and __connection.x < HandInfo.LANDMARK_COUNT)
		assert_true(__connection.y >= 0 and __connection.y < HandInfo.LANDMARK_COUNT)


func test_generate_hand_landmarks_image_draws_skeleton() -> void:
	var __image: Image = Vision.generate_hand_landmarks_image(HandScanResult.new(_hand_data()), 8, 8, Color.GREEN)
	assert_eq(__image.get_size(), Vector2i(8, 8))
	assert_eq(__image.get_pixel(4, 7), Color.GREEN, "the wrist landmark is drawn")
	assert_eq(__image.get_pixel(4, 4), Color.GREEN, "connections between landmarks are drawn")
	assert_eq(__image.get_pixel(0, 0).a, 0.0, "background stays transparent")


func test_draw_hand_landmarks_on_image_keeps_original() -> void:
	var __original: Image = Image.create(8, 8, false, Image.FORMAT_RGB8)
	__original.fill(Color.BLACK)
	var __drawn: Image = Vision.draw_hand_landmarks_on_image(__original, HandScanResult.new(_hand_data()), Color.WHITE)
	assert_eq(__drawn.get_format(), Image.FORMAT_RGBA8)
	assert_eq(__drawn.get_pixel(4, 7), Color.WHITE)
	assert_eq(__original.get_pixel(4, 7), Color.BLACK, "the original image is not modified")


func test_hand_drawing_ignores_invalid_result() -> void:
	var __image: Image = Vision.generate_hand_landmarks_image(HandScanResult.new({}), 4, 4, Color.GREEN)
	assert_eq(__image.get_pixel(2, 2).a, 0.0)


# One right hand: the wrist at (0.5, 0.875), every other landmark on a vertical line above it
# at x = 0.5, except the pinky tip at (0.75, 0.125).
func _hand_data() -> Dictionary:
	var __landmarks: Array = []
	var __world: Array = []
	for __i in HandInfo.LANDMARK_COUNT:
		__landmarks.append([0.5, 0.875 - __i * 0.03, 0.0])
		__world.append([__i * 0.01, __i * 0.02, __i * 0.03])
	__landmarks[HandInfo.Landmark.PINKY_TIP] = [0.75, 0.125, -0.25]
	var __hand: Dictionary = {
		"landmarks": __landmarks, "world_landmarks": __world, "handedness": "Right", "handedness_score": 0.9
	}
	return {
		"image": {"buffer": PackedByteArray(), "width": 8, "height": 8, "format": Image.FORMAT_RGBA8},
		"hands": [__hand],
	}


func _face_data() -> Dictionary:
	var __points: Array = [[0.25, 0.25, 0.0], [0.75, 0.25, 0.0], [0.25, 0.5, 0.0]]
	return {
		"image": {"buffer": PackedByteArray(), "width": 4, "height": 4, "format": Image.FORMAT_RGBA8},
		"faces": [{"points": __points, "triangles": [[0, 1, 2]], "contours": {"face_oval": __points}}],
	}
