#
# © 2026-present https://github.com/cengiz-pz
#

@tool
@icon("icon.png")
class_name Vision extends Node

signal face_mesh_ready(result: FaceScanResult)
signal face_mesh_failed(error: ScanError)
signal hand_landmarks_ready(result: HandScanResult)
signal hand_landmarks_failed(error: ScanError)

const PLUGIN_SINGLETON_NAME: String = "@pluginName@"

## Default maximum number of faces reported per scan_face() call.
## Mirrors VisionPlugin.java DEFAULT_MAX_FACES and FaceLandmarkerService.defaultMaxFaces.
const DEFAULT_MAX_FACES: int = 5

## Hard upper bound accepted by the underlying plugins on both platforms.
const ABSOLUTE_MAX_FACES: int = 20

## Default maximum number of hands reported per scan_hands() call.
## Mirrors VisionPlugin.java DEFAULT_MAX_HANDS and HandLandmarkerService.defaultMaxHands.
const DEFAULT_MAX_HANDS: int = 2

## Hard upper bound on the hand limit accepted by the underlying plugins on both platforms.
const ABSOLUTE_MAX_HANDS: int = 10

## The hand landmark model.  iOS exports bundle it with the app; on Android it is
## read from the project and passed to the plugin before the first scan_hands().
## The export plugin includes it only when the vision/hand_landmarks export
## option is enabled.
const HAND_MODEL_PATH: String = "res://assets/%s/hand_landmarker.task" % PLUGIN_SINGLETON_NAME

var _plugin_singleton: Object

## Current face limit.  Updated by set_max_faces(); re-applied whenever the
## plugin singleton is (re-)connected so that an app-resume does not silently
## reset the limit back to the plugin's own default.
var _max_faces: int = DEFAULT_MAX_FACES

## Current hand limit.  Updated by set_max_hands() and re-applied on reconnect,
## like _max_faces.
var _max_hands: int = DEFAULT_MAX_HANDS

## Whether the hand model has been read and passed to the Android plugin (done
## once, on the first scan_hands()).
var _hand_model_checked: bool = false


func _ready() -> void:
	_update_plugin()


func _notification(a_what: int) -> void:
	if a_what == NOTIFICATION_APPLICATION_RESUMED:
		_update_plugin()


func _update_plugin() -> void:
	if _plugin_singleton == null:
		if Engine.has_singleton(PLUGIN_SINGLETON_NAME):
			_plugin_singleton = Engine.get_singleton(PLUGIN_SINGLETON_NAME)
			_connect_signals()
		elif OS.has_feature("editor_runtime"):
			# Run from the Godot editor: the mobile plugin can't be present, so only warn
			GmpLogger.log_warn("%s singleton not found on this platform!" % PLUGIN_SINGLETON_NAME)
		elif not OS.has_feature("editor"):
			GmpLogger.log_error("%s singleton not found on this platform!" % PLUGIN_SINGLETON_NAME)


func _connect_signals() -> void:
	_plugin_singleton.connect("face_mesh_ready", _on_face_mesh_ready)
	_plugin_singleton.connect("face_mesh_failed", _on_face_mesh_failed)
	_plugin_singleton.connect("hand_landmarks_ready", _on_hand_landmarks_ready)
	_plugin_singleton.connect("hand_landmarks_failed", _on_hand_landmarks_failed)
	# Re-apply the stored limits in case the singleton was restarted
	# (e.g. after an app-resume) and reverted to its own defaults.
	_plugin_singleton.set_max_faces(_max_faces)
	_plugin_singleton.set_max_hands(_max_hands)


# ---------------------------------------------------------------------------
# set_max_faces
#
# Sets the maximum number of faces the detector will report per frame.
# Accepts values in [1, ABSOLUTE_MAX_FACES]; values outside this range
# are clamped by the underlying plugin.  Defaults to DEFAULT_MAX_FACES (5).
#
# May be called before or after the first scan_face(); the new limit takes
# effect on the next call.  The value is remembered and automatically
# re-applied if the plugin singleton is reconnected after an app-resume.
#
# Platform notes:
#   iOS   - fully supported; MediaPipe rebuilds the landmarker with the new
#            limit immediately.
#   Android - ML Kit's FaceMeshDetectorOptions.Builder does not expose a
#              max-faces setting, so this call is accepted but has no effect;
#              the SDK default of 2 faces is always used on Android.
#
# Example:
#   $Vision.set_max_faces(10)
#   $Vision.scan_face(image)
# ---------------------------------------------------------------------------
func set_max_faces(a_max_faces: int) -> void:
	_max_faces = clampi(a_max_faces, 1, ABSOLUTE_MAX_FACES)
	if _plugin_singleton:
		_plugin_singleton.set_max_faces(_max_faces)


# ---------------------------------------------------------------------------
# scan_face
# Sends an image to the plugin for face mesh detection.
# The image is automatically converted to FORMAT_RGBA8 when necessary.
# Listen to the face_mesh_ready / face_mesh_failed signals for results.
# ---------------------------------------------------------------------------
func scan_face(a_image: Image) -> void:
	if _plugin_singleton:
		_plugin_singleton.scan_face(_to_rgba8_image_info(a_image).get_raw_data())
	else:
		GmpLogger.log_error("%s plugin not initialized" % PLUGIN_SINGLETON_NAME)


# ---------------------------------------------------------------------------
# set_max_hands
#
# Sets the maximum number of hands the detector will report per scan.
# Accepts values in [1, ABSOLUTE_MAX_HANDS]; values outside this range are
# clamped.  Defaults to DEFAULT_MAX_HANDS (2).  Supported on both Android and
# iOS; the new limit takes effect on the next scan_hands() call and is
# re-applied automatically if the plugin singleton is reconnected.
# ---------------------------------------------------------------------------
func set_max_hands(a_max_hands: int) -> void:
	_max_hands = clampi(a_max_hands, 1, ABSOLUTE_MAX_HANDS)
	if _plugin_singleton:
		_plugin_singleton.set_max_hands(_max_hands)


# ---------------------------------------------------------------------------
# scan_hands
# Sends an image to the plugin for hand landmark detection (MediaPipe Hand
# Landmarker on both platforms).  The image is automatically converted to
# FORMAT_RGBA8 when necessary.  Listen to the hand_landmarks_ready /
# hand_landmarks_failed signals for results.  When the image contains no
# hands, hand_landmarks_failed is emitted with ScanError.Code.NO_CODE_DETECTED.
#
# The hand model is loaded on the first call, so the first result takes
# longer than the ones after it.
# ---------------------------------------------------------------------------
func scan_hands(a_image: Image) -> void:
	if _plugin_singleton:
		if OS.has_feature("android") and not _hand_model_checked:
			_hand_model_checked = true
			_load_hand_model()
		_plugin_singleton.scan_hands(_to_rgba8_image_info(a_image).get_raw_data())
	else:
		GmpLogger.log_error("%s plugin not initialized" % PLUGIN_SINGLETON_NAME)


# Passes the hand model to the Android plugin.  When the model is missing (hand
# landmarks not exported), the plugin reports the error through
# hand_landmarks_failed.
func _load_hand_model() -> void:
	var model: PackedByteArray = FileAccess.get_file_as_bytes(HAND_MODEL_PATH)
	if model.is_empty():
		GmpLogger.log_error(
			"%s not found; enable the vision/hand_landmarks export option to use scan_hands()" % HAND_MODEL_PATH
		)
		return
	_plugin_singleton.load_hand_model(model)


# ML Kit / MediaPipe expects RGBA8 raw bytes (matches Godot's FORMAT_RGBA8 layout).
static func _to_rgba8_image_info(a_image: Image) -> ImageInfo:
	var scan_image := a_image
	if scan_image.get_format() != Image.FORMAT_RGBA8:
		scan_image = Image.new()
		scan_image.copy_from(a_image)
		scan_image.convert(Image.FORMAT_RGBA8)
	return ImageInfo.create_from_image(scan_image)


func _on_face_mesh_ready(a_dict: Dictionary) -> void:
	face_mesh_ready.emit(FaceScanResult.new(a_dict))


func _on_face_mesh_failed(a_dict: Dictionary) -> void:
	face_mesh_failed.emit(ScanError.new(a_dict))


func _on_hand_landmarks_ready(a_dict: Dictionary) -> void:
	hand_landmarks_ready.emit(HandScanResult.new(a_dict))


func _on_hand_landmarks_failed(a_dict: Dictionary) -> void:
	hand_landmarks_failed.emit(ScanError.new(a_dict))


# ===========================================================================
# FACE MESH DRAWING UTILITIES
#
# Both methods accept the FaceScanResult emitted by the face_mesh_ready signal.
# Its structure is:
#
#   FaceScanResult
#     get_image()        -> ImageInfo   # full info for the processed image
#       get_width()      -> int
#       get_height()     -> int
#       get_buffer()     -> PackedByteArray
#     get_faces()        -> Array[FaceMeshInfo]
#       FaceMeshInfo
#         get_points()    -> Array[Vector3]   # 468 landmarks, x/y ∈ [0,1]
#         get_triangles() -> Array[Vector3i]  # indices into points
# ===========================================================================


# ---------------------------------------------------------------------------
# generate_face_mesh_image
#
# Returns a new Image (FORMAT_RGBA8) of the given dimensions whose background
# is fully transparent and whose pixels show the face mesh wireframe in
# a_color.  The image can then be composited over the original camera frame
# as a separate layer.
#
# Parameters:
#   a_result - FaceScanResult from the face_mesh_ready signal
#   a_width  - pixel width of the output image (should match the source image)
#   a_height - pixel height of the output image
#   a_color  - Color for mesh edges (alpha is respected)
# ---------------------------------------------------------------------------
static func generate_face_mesh_image(a_result: FaceScanResult, a_width: int, a_height: int, a_color: Color) -> Image:
	var image := Image.create(a_width, a_height, false, Image.FORMAT_RGBA8)
	# fill() with a fully-transparent color gives us a clean canvas.
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	if not a_result.is_valid():
		return image

	for face in a_result.get_faces():
		_draw_face_mesh(image, face, a_width, a_height, a_color)

	return image


# ---------------------------------------------------------------------------
# draw_face_mesh_on_image
#
# Returns a NEW Image (FORMAT_RGBA8) that is a copy of a_original with the
# face mesh wireframe painted on top in a_color.  The original image is not
# modified.
#
# Parameters:
#   a_original - the source Image (any format; converted internally)
#   a_result   - FaceScanResult from the face_mesh_ready signal
#   a_color    - Color for mesh edges
# ---------------------------------------------------------------------------
static func draw_face_mesh_on_image(a_original: Image, a_result: FaceScanResult, a_color: Color) -> Image:
	var result := Image.new()
	result.copy_from(a_original)
	if result.get_format() != Image.FORMAT_RGBA8:
		result.convert(Image.FORMAT_RGBA8)

	if not a_result.is_valid():
		return result

	var img_w := result.get_width()
	var img_h := result.get_height()

	for face in a_result.get_faces():
		_draw_face_mesh(result, face, img_w, img_h, a_color)

	return result


# ---------------------------------------------------------------------------
# _draw_face_mesh  (private helper)
#
# Iterates over every triangle in a_face and draws its three edges onto
# a_image using Bresenham's line algorithm so that no external dependencies
# (CanvasItem, RenderingServer, etc.) are needed.
# ---------------------------------------------------------------------------
static func _draw_face_mesh(a_image: Image, a_face: FaceMeshInfo, a_width: int, a_height: int, a_color: Color) -> void:
	if not a_face.is_valid():
		return

	var points: Array = a_face.get_points()  # Array of Vector3, x/y normalised
	var triangles: Array = a_face.get_triangles()  # Array of Vector3i, xyz = point indices
	var n_points := points.size()

	for tri in triangles:
		var i0: int = tri.x
		var i1: int = tri.y
		var i2: int = tri.z

		# Guard against out-of-range indices from malformed data.
		if i0 >= n_points or i1 >= n_points or i2 >= n_points:
			continue

		# De-normalise landmark coordinates to pixel space.
		var p0 := Vector2i(int(points[i0].x * a_width), int(points[i0].y * a_height))
		var p1 := Vector2i(int(points[i1].x * a_width), int(points[i1].y * a_height))
		var p2 := Vector2i(int(points[i2].x * a_width), int(points[i2].y * a_height))

		_bresenham_line(a_image, p0, p1, a_width, a_height, a_color)
		_bresenham_line(a_image, p1, p2, a_width, a_height, a_color)
		_bresenham_line(a_image, p2, p0, a_width, a_height, a_color)


# ===========================================================================
# HAND LANDMARK DRAWING UTILITIES
#
# Both methods accept the HandScanResult emitted by the hand_landmarks_ready
# signal and draw each hand's skeleton: a line for every pair in
# HandInfo.CONNECTIONS and a small square on each of the 21 landmarks.
# ===========================================================================


# ---------------------------------------------------------------------------
# generate_hand_landmarks_image
#
# Returns a new Image (FORMAT_RGBA8) of the given dimensions whose background
# is fully transparent and whose pixels show the hand skeletons in a_color,
# to be composited over the original camera frame as a separate layer.
# ---------------------------------------------------------------------------
static func generate_hand_landmarks_image(
	a_result: HandScanResult, a_width: int, a_height: int, a_color: Color
) -> Image:
	var image := Image.create(a_width, a_height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	if not a_result.is_valid():
		return image

	for hand in a_result.get_hands():
		_draw_hand(image, hand, a_width, a_height, a_color)

	return image


# ---------------------------------------------------------------------------
# draw_hand_landmarks_on_image
#
# Returns a NEW Image (FORMAT_RGBA8) that is a copy of a_original with the
# hand skeletons painted on top in a_color.  The original is not modified.
# ---------------------------------------------------------------------------
static func draw_hand_landmarks_on_image(a_original: Image, a_result: HandScanResult, a_color: Color) -> Image:
	var result := Image.new()
	result.copy_from(a_original)
	if result.get_format() != Image.FORMAT_RGBA8:
		result.convert(Image.FORMAT_RGBA8)

	if not a_result.is_valid():
		return result

	for hand in a_result.get_hands():
		_draw_hand(result, hand, result.get_width(), result.get_height(), a_color)

	return result


# ---------------------------------------------------------------------------
# _draw_hand  (private helper)
# ---------------------------------------------------------------------------
static func _draw_hand(a_image: Image, a_hand: HandInfo, a_width: int, a_height: int, a_color: Color) -> void:
	if not a_hand.is_valid():
		return

	var pixels: Array[Vector2i] = []
	for landmark in a_hand.get_landmarks():
		pixels.append(Vector2i(int(landmark.x * a_width), int(landmark.y * a_height)))
	var n_points := pixels.size()

	for connection in HandInfo.CONNECTIONS:
		if connection.x < n_points and connection.y < n_points:
			_bresenham_line(a_image, pixels[connection.x], pixels[connection.y], a_width, a_height, a_color)

	# Mark each landmark with a square that scales with the image size.
	var radius: int = maxi(1, int(mini(a_width, a_height) / 200.0))
	for pixel in pixels:
		var rect := Rect2i(pixel - Vector2i(radius, radius), Vector2i(radius * 2 + 1, radius * 2 + 1))
		rect = rect.intersection(Rect2i(0, 0, a_width, a_height))
		if rect.has_area():
			a_image.fill_rect(rect, a_color)


# ---------------------------------------------------------------------------
# _bresenham_line  (private helper)
#
# Draws a single-pixel-wide line between two integer pixel coordinates using
# Bresenham's classic algorithm.  Pixels outside the image bounds are silently
# skipped so no clamping is required by the caller.
# ---------------------------------------------------------------------------
static func _bresenham_line(
	a_image: Image, a_from: Vector2i, a_to: Vector2i, a_width: int, a_height: int, a_color: Color
) -> void:
	var x0 := a_from.x
	var y0 := a_from.y
	var x1 := a_to.x
	var y1 := a_to.y

	var dx := abs(x1 - x0)
	var dy = -abs(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err = dx + dy  # Note: dy is already negative

	while true:
		if x0 >= 0 and x0 < a_width and y0 >= 0 and y0 < a_height:
			a_image.set_pixel(x0, y0, a_color)

		if x0 == x1 and y0 == y1:
			break

		var e2 = 2 * err
		if e2 >= dy:
			if x0 == x1:
				break
			err += dy
			x0 += sx
		if e2 <= dx:
			if y0 == y1:
				break
			err += dx
			y0 += sy
