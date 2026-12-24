<div align="center">

![](https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/demo/assets/vision-android.png) &nbsp;&nbsp;&nbsp;&nbsp;&nbsp; ![](https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/demo/assets/vision-ios.png)

</div>

<div align="center">
	<a href="https://github.com/godot-mobile-plugins/godot-vision"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-vision?label=Stars&style=plastic" height="40"/></a>
	<img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-vision?label=Latest%20Release&style=plastic" height="40"/>
	<img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-vision/latest/total?label=Downloads&style=plastic" height="40"/>
	<img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-vision/total?label=Total%20Downloads&style=plastic" height="40"/>
</div>

<br>

<table>
	<tr>
		<td width="99999" align="center">Development of this project is entirely funded by the community. <b><a href="https://github.com/sponsors/cengiz-pz">Consider donating to support!</a></b></td>
	</tr>
</table>

<br>

# <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="24"> Godot Vision Plugin

A Godot plugin that provides a unified GDScript interface for **face mesh detection** and **hand landmark detection** on **Android** and **iOS**. Pass any `Image` to the `Vision` node and receive rich per-face data including 468 3-D landmark points, triangle mesh indices, and named facial contours, or per-hand data including 21 landmarks and handedness — all in a single async call.

**Key Features:**
- Detect one or more faces in any `Image` using ML Kit's Face Mesh API; configure the maximum number of faces reported per frame with `set_max_faces()` (iOS) or rely on the SDK default of 5 (Android)
- Receive **468 normalised 3-D landmark points** per face (`x`/`y` ∈ [0, 1], `z` = relative depth)
- Access the full **triangle mesh** (indices into the landmark array) for each detected face
- Query individual **named contours** — face oval, eyes, eyebrows, lips, and nose bridge — via `FaceMeshInfo` constants
- Built-in **wireframe drawing utilities**: overlay a mesh on an existing image or generate a transparent mesh layer for compositing
- Detect one or more **hands** with MediaPipe's Hand Landmarker: **21 landmarks** per hand in image and real-world (metre) coordinates, plus **handedness** (left/right) with a confidence score; set the hand limit with `set_max_hands()` on both platforms
- Built-in **hand skeleton drawing utilities**, mirroring the face mesh ones
- **Selective export**: choose per export preset whether face mesh detection, hand landmark detection or both are exported, leaving the other feature's libraries and model out of the app
- Typed result and error classes (`FaceScanResult`, `FaceMeshInfo`, `HandScanResult`, `HandInfo`, `ScanError`) for clean, idiomatic GDScript

<br>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="20"> Table of Contents

- [Demo](#demo)
- [Installation](#installation)
- [Usage](#usage)
- [Signals](#signals)
- [Methods](#methods)
  - [Vision node methods](#vision-node-methods)
  - [Vision constants](#vision-constants)
  - [Static drawing utilities](#static-drawing-utilities)
- [Classes](#classes)
- [Selective Export](#selective-export)
- [Platform-Specific Notes](#platform-specific-notes)
- [Links](#links)
- [All Plugins](#all-plugins)
- [Credits](#credits)
- [Contributing](#contributing)

<a name="demo"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="20"> Demo

Try the **demo app** located in the `demo` directory.

<p align="center">
	<img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/docs/assets/demo_screenshot_ios_111.png" width="234">
	<img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/docs/assets/demo_screenshot_ios_112.png" width="234">
	<img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/docs/assets/demo_screenshot_ios_113.png" width="234">
</p>

<a name="installation"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="20"> Installation
_Before installing this plugin, make sure to uninstall any previous versions of the same plugin._

_If installing both Android and iOS versions of the plugin in the same project, then make sure that both versions use the same addon interface version._

There are 3 ways to install the `Vision` plugin into your project:
- Through the GMP Menu (recommended)
- Manually by downloading archives from GitHub
- Through the Godot Asset Store, in Godot 4.7 and later

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="18"> Installing via GMP Menu (recommended)
GMP Menu lists the versions of the plugin with the Godot versions they support, and installs the one you select.

Steps:
- install [GMP Menu](https://github.com/godot-mobile-plugins/gmp-menu) if it isn't in your project yet: download its archive from [GitHub](https://github.com/godot-mobile-plugins/gmp-menu/releases) or the [Godot Asset Store](https://store.godotengine.org/asset/cengiz/gmp-menu), and copy the contents of its `res` folder into your project's root directory
- enable `GMP Menu` via the `Plugins` tab of `Project->Project Settings...` menu, in the Godot Editor, if not enabled
- select `Vision Plugin` from `Godot Editor`'s `GMP` menu
- select desired plugin version and archive type (`Android`, `iOS` or `Multi`)
- click `Download` button
- once the download has completed, click `Install` button
- enable `Vision` via the `Plugins` tab of `Project->Project Settings...` menu, in the Godot Editor

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="18"> Installing manually
Steps:
- download the Android, iOS or Multi (both platforms) archive of the release from [GitHub](https://github.com/godot-mobile-plugins/godot-vision/releases)
- unzip the release archive
- copy the contents of its `res` folder (`addons`, and `ios` in iOS and Multi archives) to your Godot project's root directory, merging them with any existing folders
- enable the plugin via the `Plugins` tab of `Project->Project Settings...` menu, in the Godot Editor

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="18"> Installing via Godot Asset Store
For Godot 4.7 and later.

Steps:
- search for `Vision` in the `Asset Store` tab of the Godot Editor and select the plugin
- select the Android, iOS or Multi version of the release, then click `Download` button
- on the installation dialog...
	- keep `Change Install Folder` setting pointing to your project's root directory
	- keep `Ignore asset root` checkbox checked
	- click `Install` button
- enable the plugin via the `Plugins` tab of `Project->Project Settings...` menu, in the Godot Editor

You can also download the archive from the plugin's [Asset Store page](https://store.godotengine.org/asset/cengiz/vision-plugin) and install it manually.

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="18"> Installing both Android and iOS versions of the plugin in the same project
The `Multi` archive contains both versions. If you install the Android and iOS versions one after the other via the Asset Store, the installer may display a warning that states "_[x number of]_ files conflict with your project and won't be installed." You can ignore this warning since both versions use the same addon code.

<a name="usage"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="20"> Usage
Add a `Vision` node to your main scene or an autoload global scene.

- connect `Vision` node signals before calling `scan_face()`
	- `face_mesh_ready(result: FaceScanResult)` — emitted when detection succeeds
	- `face_mesh_failed(error: ScanError)` — emitted when detection fails
- call `vision.scan_face(image)` with any `Image`; the image is automatically converted to `FORMAT_RGBA8` if needed
- in the `face_mesh_ready` callback, iterate over `result.get_faces()` to access per-face landmark data
- optionally use the static drawing helpers to render the mesh directly onto an image

**Basic face scan example:**
```gdscript
@onready var vision := $Vision

func _ready() -> void:
	vision.face_mesh_ready.connect(_on_face_mesh_ready)
	vision.face_mesh_failed.connect(_on_face_mesh_failed)

func scan(image: Image) -> void:
	vision.scan_face(image)

func _on_face_mesh_ready(result: FaceScanResult) -> void:
	print("Detected %d face(s)" % result.get_face_count())
	for face in result.get_faces():
		print("  Points: %d, Triangles: %d" % [face.get_points().size(), face.get_triangles().size()])

func _on_face_mesh_failed(error: ScanError) -> void:
	print("Scan failed [%s]: %s" % [error.get_code(), error.get_description()])
```

**Setting the maximum number of faces (iOS only):**
```gdscript
@onready var vision := $Vision

func _ready() -> void:
	vision.face_mesh_ready.connect(_on_face_mesh_ready)
	vision.face_mesh_failed.connect(_on_face_mesh_failed)
	# Detect up to 10 faces per frame.
	# On Android this call is accepted but has no effect;
	# ML Kit's face mesh detector always uses its SDK default (5).
	vision.set_max_faces(10)

func scan(image: Image) -> void:
	vision.scan_face(image)
```

**Drawing the mesh overlay onto an image:**
```gdscript
func _on_face_mesh_ready(result: FaceScanResult) -> void:
	# Returns a new Image with the wireframe painted on top
	var annotated: Image = Vision.draw_face_mesh_on_image(original_image, result, Color.CYAN)
	$TextureRect.texture = ImageTexture.create_from_image(annotated)
```

**Generating a transparent mesh layer for compositing:**
```gdscript
func _on_face_mesh_ready(result: FaceScanResult) -> void:
	var mesh_layer: Image = Vision.generate_face_mesh_image(
		result, result.get_image().get_width(), result.get_image().get_height(), Color.LIME)
	$MeshOverlay.texture = ImageTexture.create_from_image(mesh_layer)
```

**Detecting hands:**
```gdscript
@onready var vision := $Vision

func _ready() -> void:
	vision.hand_landmarks_ready.connect(_on_hand_landmarks_ready)
	vision.hand_landmarks_failed.connect(_on_hand_landmarks_failed)
	vision.set_max_hands(2)  # optional; 2 is the default

func scan(image: Image) -> void:
	vision.scan_hands(image)

func _on_hand_landmarks_ready(result: HandScanResult) -> void:
	for hand: HandInfo in result.get_hands():
		var tip: Vector3 = hand.get_landmark(HandInfo.Landmark.INDEX_FINGER_TIP)
		print("%s hand, index finger tip at %s" % [hand.get_handedness(), tip])
	var annotated: Image = Vision.draw_hand_landmarks_on_image(result.get_image().to_image(), result, Color.YELLOW)
	$TextureRect.texture = ImageTexture.create_from_image(annotated)

func _on_hand_landmarks_failed(error: ScanError) -> void:
	# NO_CODE_DETECTED when the image contains no hands
	print("Hand scan failed [%s]: %s" % [error.get_code(), error.get_description()])
```

**Accessing individual contours:**
```gdscript
func _on_face_mesh_ready(result: FaceScanResult) -> void:
	var face: FaceMeshInfo = result.get_face(0)
	if face:
		var oval: Array = face.get_contour(FaceMeshInfo.CONTOUR_FACE_OVAL)
		for point in oval:
			print("Oval point: ", point)  # Vector3 — x/y normalised, z = depth
```

<a name="signals"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="20"> Signals
Register listeners to the following signals of the `Vision` node:

| Signal | Description |
| :--- | :--- |
| `face_mesh_ready(result: FaceScanResult)` | Emitted when face mesh detection succeeds. `result` contains the full `ImageInfo` for the processed image and an array of `FaceMeshInfo` objects, one per detected face. |
| `face_mesh_failed(error: ScanError)` | Emitted when detection fails. `error` contains a `ScanError.Code` enum value and a human-readable description. |
| `hand_landmarks_ready(result: HandScanResult)` | Emitted when hand landmark detection succeeds. `result` contains the full `ImageInfo` for the processed image and an array of `HandInfo` objects, one per detected hand. |
| `hand_landmarks_failed(error: ScanError)` | Emitted when hand landmark detection fails, or with `NO_CODE_DETECTED` when the image contains no hands. |

<a name="methods"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="20"> Methods

### Vision node methods

| Method | Description |
| :--- | :--- |
| `scan_face(a_image: Image) -> void` | Sends `a_image` to the native plugin for ML Kit face mesh detection. The image is automatically converted to `FORMAT_RGBA8` internally. Results are delivered asynchronously via the `face_mesh_ready` or `face_mesh_failed` signals. |
| `set_max_faces(a_max_faces: int) -> void` | Sets the maximum number of faces the detector will report per frame. Accepts values in `[1, ABSOLUTE_MAX_FACES]`; values outside this range are clamped. Defaults to `DEFAULT_MAX_FACES` (5). **iOS:** fully supported — MediaPipe rebuilds the landmarker immediately with the new limit. **Android:** accepted without error but has no effect; ML Kit's `FaceMeshDetectorOptions.Builder` does not expose a max-faces setting and the SDK default of 5 is always used. The value is persisted and automatically re-applied if the plugin singleton is reconnected after an app-resume. |
| `scan_hands(a_image: Image) -> void` | Sends `a_image` to the native plugin for MediaPipe hand landmark detection. The image is automatically converted to `FORMAT_RGBA8` internally. Results are delivered asynchronously via the `hand_landmarks_ready` or `hand_landmarks_failed` signals. The hand model is loaded on the first call, so the first result takes longer. |
| `set_max_hands(a_max_hands: int) -> void` | Sets the maximum number of hands reported per scan, on both Android and iOS. Accepts values in `[1, ABSOLUTE_MAX_HANDS]`; values outside this range are clamped. Defaults to `DEFAULT_MAX_HANDS` (2). Takes effect on the next `scan_hands()` call and is re-applied automatically after an app-resume. |

### Vision constants

| Constant | Value | Description |
| :--- | :--- | :--- |
| `DEFAULT_MAX_FACES` | `5` | Default value used by `set_max_faces()` and both native plugins on startup. |
| `ABSOLUTE_MAX_FACES` | `20` | Hard upper bound accepted by `set_max_faces()`; values above this are clamped. Applies to iOS only (see above). |
| `DEFAULT_MAX_HANDS` | `2` | Default value used by `set_max_hands()` and both native plugins on startup. |
| `ABSOLUTE_MAX_HANDS` | `10` | Hard upper bound accepted by `set_max_hands()`; values above this are clamped. |

### Static drawing utilities

<a name="static-drawing-utilities"></a>

These are pure-GDScript helpers that operate on a `FaceScanResult` returned by the `face_mesh_ready` signal. They require no scene nodes or rendering server calls.

| Method | Description |
| :--- | :--- |
| `Vision.generate_face_mesh_image(a_result: FaceScanResult, a_width: int, a_height: int, a_color: Color) -> Image` | Creates a new `FORMAT_RGBA8` image of the given dimensions with a fully transparent background, then draws the face mesh wireframe in `a_color`. Use this to composite the mesh as a separate layer on top of your camera frame. |
| `Vision.draw_face_mesh_on_image(a_original: Image, a_result: FaceScanResult, a_color: Color) -> Image` | Returns a new `FORMAT_RGBA8` copy of `a_original` with the face mesh wireframe painted on top in `a_color`. The original image is not modified. |
| `Vision.generate_hand_landmarks_image(a_result: HandScanResult, a_width: int, a_height: int, a_color: Color) -> Image` | Creates a new `FORMAT_RGBA8` image of the given dimensions with a fully transparent background, then draws each hand's skeleton (the `HandInfo.CONNECTIONS` lines and a dot on every landmark) in `a_color`. |
| `Vision.draw_hand_landmarks_on_image(a_original: Image, a_result: HandScanResult, a_color: Color) -> Image` | Returns a new `FORMAT_RGBA8` copy of `a_original` with the hand skeletons painted on top in `a_color`. The original image is not modified. |

<a name="classes"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="20"> Classes

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="16"> FaceScanResult
Encapsulates the full result of a `scan_face()` call. Received via the `face_mesh_ready` signal.

| Method | Return type | Description |
| :--- | :--- | :--- |
| `get_image()` | `ImageInfo` | Returns the full `ImageInfo` for the image that was scanned. Use `get_image().get_width()`, `get_image().get_height()`, `get_image().get_buffer()`, etc. to access individual properties. Returns `null` if the result is malformed. |
| `get_face_count()` | `int` | Number of faces detected in the image. |
| `get_face(a_index: int)` | `FaceMeshInfo` | Returns the `FaceMeshInfo` at the given index, or `null` if out of range. |
| `get_faces()` | `Array` | Returns all detected faces as an `Array` of `FaceMeshInfo` objects. |
| `is_valid()` | `bool` | Returns `true` when all required fields are present in the result. |
| `get_raw_data()` | `Dictionary` | Returns the underlying raw data dictionary. |

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="16"> FaceMeshInfo
Encapsulates the mesh data for a single detected face.

| Method | Return type | Description |
| :--- | :--- | :--- |
| `get_points()` | `Array` | All 468 landmark points as `Vector3`. `x` and `y` are normalised to [0, 1]; `z` is relative depth. |
| `get_triangles()` | `Array` | All mesh triangles as `Vector3i`. Each component (`x`, `y`, `z`) is an index into the `get_points()` array. |
| `get_contours()` | `Dictionary` | Raw contours dictionary keyed by contour name. Values are arrays of `[x, y, z]` sub-arrays. |
| `get_contour(a_contour_name: String)` | `Array` | Points of a named contour as `Array` of `Vector3`. Use the `CONTOUR_*` constants as the name argument. |
| `is_valid()` | `bool` | Returns `true` when points, triangles, and contours are all present. |
| `get_raw_data()` | `Dictionary` | Returns the underlying raw data dictionary. |

**Contour name constants** (pass to `get_contour()`):

| Constant | Facial region |
| :--- | :--- |
| `CONTOUR_FACE_OVAL` | Outer boundary of the face |
| `CONTOUR_LEFT_EYE` | Left eye outline |
| `CONTOUR_LEFT_EYEBROW_BOTTOM` | Bottom edge of the left eyebrow |
| `CONTOUR_LEFT_EYEBROW_TOP` | Top edge of the left eyebrow |
| `CONTOUR_LOWER_LIP_BOTTOM` | Outer bottom edge of the lower lip |
| `CONTOUR_LOWER_LIP_TOP` | Inner top edge of the lower lip |
| `CONTOUR_NOSE_BRIDGE` | Bridge of the nose |
| `CONTOUR_RIGHT_EYE` | Right eye outline |
| `CONTOUR_RIGHT_EYEBROW_BOTTOM` | Bottom edge of the right eyebrow |
| `CONTOUR_RIGHT_EYEBROW_TOP` | Top edge of the right eyebrow |
| `CONTOUR_UPPER_LIP_BOTTOM` | Inner bottom edge of the upper lip |
| `CONTOUR_UPPER_LIP_TOP` | Outer top edge of the upper lip |

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="16"> HandScanResult
Encapsulates the full result of a `scan_hands()` call. Received via the `hand_landmarks_ready` signal.

| Method | Return type | Description |
| :--- | :--- | :--- |
| `get_image()` | `ImageInfo` | Returns the full `ImageInfo` for the image that was scanned, or `null` if the result is malformed. |
| `get_hand_count()` | `int` | Number of hands detected in the image. |
| `get_hand(a_index: int)` | `HandInfo` | Returns the `HandInfo` at the given index, or `null` if out of range. |
| `get_hands()` | `Array` | Returns all detected hands as an `Array` of `HandInfo` objects. |
| `is_valid()` | `bool` | Returns `true` when all required fields are present in the result. |
| `get_raw_data()` | `Dictionary` | Returns the underlying raw data dictionary. |

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="16"> HandInfo
Encapsulates the landmarks of a single detected hand.

| Method | Return type | Description |
| :--- | :--- | :--- |
| `get_landmarks()` | `Array` | All 21 landmarks as `Vector3`. `x` and `y` are normalised to [0, 1] by the image width and height; `z` is the depth relative to the wrist (smaller is closer to the camera). |
| `get_landmark(a_index: int)` | `Vector3` | The landmark at `a_index` (use the `HandInfo.Landmark` enum), or `Vector3.ZERO` if out of range. |
| `get_world_landmarks()` | `Array` | All 21 landmarks as `Vector3` in real-world coordinates, in metres, with the origin at the hand's approximate geometric centre. |
| `get_handedness()` | `String` | `"Left"` or `"Right"` (`HANDEDNESS_LEFT` / `HANDEDNESS_RIGHT`). MediaPipe assumes the image is mirrored, as front camera images usually are; for an unmirrored image the label is swapped. |
| `get_handedness_score()` | `float` | Confidence of `get_handedness()`, in [0, 1]. |
| `is_left()` / `is_right()` | `bool` | Shorthands for checking `get_handedness()`. |
| `is_valid()` | `bool` | Returns `true` when landmarks and handedness are present. |
| `get_raw_data()` | `Dictionary` | Returns the underlying raw data dictionary. |

**`HandInfo.Landmark` enum values** (indices into `get_landmarks()`): `WRIST`, `THUMB_CMC`, `THUMB_MCP`, `THUMB_IP`, `THUMB_TIP`, `INDEX_FINGER_MCP`, `INDEX_FINGER_PIP`, `INDEX_FINGER_DIP`, `INDEX_FINGER_TIP`, `MIDDLE_FINGER_MCP`, `MIDDLE_FINGER_PIP`, `MIDDLE_FINGER_DIP`, `MIDDLE_FINGER_TIP`, `RING_FINGER_MCP`, `RING_FINGER_PIP`, `RING_FINGER_DIP`, `RING_FINGER_TIP`, `PINKY_MCP`, `PINKY_PIP`, `PINKY_DIP`, `PINKY_TIP`.

`HandInfo.CONNECTIONS` lists the 21 landmark index pairs (as `Vector2i`) that make up the hand skeleton.

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="16"> ScanError
Encapsulates error information delivered via the `face_mesh_failed` and `hand_landmarks_failed` signals.

| Method | Return type | Description |
| :--- | :--- | :--- |
| `get_code()` | `ScanError.Code` | One of the `Code` enum values below. |
| `get_description()` | `String` | Human-readable description of the error. |

**`ScanError.Code` enum values:**

| Value | Meaning |
| :--- | :--- |
| `NONE` | No error. |
| `INVALID_IMAGE` | The supplied image could not be processed. |
| `NO_CODE_DETECTED` | No face (or, for `scan_hands()`, no hand) was detected in the image. |
| `SCANNER_FAILURE` | The underlying ML Kit scanner returned a failure. |
| `INTERNAL_ERROR` | An unexpected internal error occurred. |

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="16"> ImageInfo
Wraps a Godot `Image` as a serialisable dictionary for transfer to the native plugin. Used internally by `scan_face()` — you do not normally need to use this class directly.

| Method | Return type | Description |
| :--- | :--- | :--- |
| `ImageInfo.create_from_image(a_image: Image)` *(static)* | `ImageInfo` | Creates an `ImageInfo` from a Godot `Image`. |
| `get_buffer()` | `PackedByteArray` | Raw pixel bytes of the image. |
| `get_width()` | `int` | Image width in pixels. |
| `get_height()` | `int` | Image height in pixels. |
| `get_format()` | `Image.Format` | Pixel format of the image. |
| `has_mipmaps()` | `bool` | Whether the image has mipmaps. |
| `is_valid()` | `bool` | Returns `true` when width, height, and buffer are all present. |
| `get_raw_data()` | `Dictionary` | Returns the underlying raw data dictionary. |

<a name="selective-export"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="20"> Selective Export
Each Android and iOS export preset has two options, under **Options → Vision** in the Export dialog. Both are enabled by default; disable a feature your game doesn't use to make the app smaller.

| Option | What it exports |
| :--- | :--- |
| `vision/face_mesh` | Face mesh detection (`scan_face()`). **Android:** the ML Kit Face Mesh Detection library, which includes its model. **iOS:** the `face_landmarker.task` model. |
| `vision/hand_landmarks` | Hand landmark detection (`scan_hands()`). **Android:** the MediaPipe Tasks Vision library and the `hand_landmarker.task` model. **iOS:** the `hand_landmarker.task` model. |

- Calling the method of a feature that was not exported emits its `*_failed` signal with `ScanError.Code.INTERNAL_ERROR` and a description naming the option to enable.
- The models are kept in `res://assets/VisionPlugin/`. The export adds a model only when its feature is enabled, even if the preset's include filter matches `*.task` files.
- On iOS the MediaPipe library itself is always exported, as both features use it.
- The editor shows a warning when a preset disables both features.

<a name="platform-specific-notes"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="20"> Platform-Specific Notes

### Android
- Download Android export template and enable gradle build from export settings
- The face mesh detector uses [ML Kit Face Mesh Detection](https://developers.google.com/ml-kit/vision/face-mesh-detection/android). The underlying `FaceMeshDetectorOptions.Builder` does not expose a max-faces setting; the SDK default of **5 faces** is always used regardless of any `set_max_faces()` call.
- The hand landmark detector uses [MediaPipe Hand Landmarker](https://ai.google.dev/edge/mediapipe/solutions/vision/hand_landmarker/android). Its model (`hand_landmarker.task`, about 7.5 MB) is kept in `res://assets/VisionPlugin/`; `Vision.gd` passes it to the Android plugin on the first `scan_hands()` call. Detection runs on a background thread, so it does not block the game loop.
- **Troubleshooting:**
- Logs: `adb logcat | grep 'godot'` (Linux), `adb.exe logcat | select-string "godot"` (Windows)
- You may find the following resources helpful:
	- https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
	- https://developer.android.com/tools/adb
	- https://developer.android.com/studio/debug
	- https://developer.android.com/courses

### iOS
- Follow instructions on [Exporting for iOS](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html)
- The face mesh detector uses [MediaPipe Tasks Vision](https://ai.google.dev/edge/mediapipe/solutions/vision/face_landmarker/ios). The maximum number of faces is fully configurable via `set_max_faces()` at any time; the default is **5** and the hard ceiling is **20**.
- The hand landmark detector uses [MediaPipe Hand Landmarker](https://ai.google.dev/edge/mediapipe/solutions/vision/hand_landmarker/ios). Its model is exported from `res://assets/VisionPlugin/hand_landmarker.task` into the app bundle, next to the face model.
- View XCode logs while running the game for troubleshooting.
- See [Godot iOS Export Troubleshooting](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html#troubleshooting).

<br>

<a name="links"></a>

# <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="24"> Links

- [AssetLib Entry Android](https://godotengine.org/asset-library/asset/9999)
- [AssetLib Entry iOS](https://godotengine.org/asset-library/asset/8888)

<br>

<a name="all-plugins"></a>

# <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="24"> All Plugins

| ✦ | Plugin | Android | iOS | Latest Release | Downloads | Stars |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-admob/main/addon/src/main/icon.png" width="20"> | [Admob](https://github.com/godot-mobile-plugins/godot-admob) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-admob/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-admob?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-admob?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-admob/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-admob/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-admob/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-admob?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-connection-state/main/addon/src/main/icon.png" width="20"> | [Connection State](https://github.com/godot-mobile-plugins/godot-connection-state) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-connection-state/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-connection-state?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-connection-state?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-connection-state/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-connection-state/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-connection-state/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-connection-state?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-deeplink/main/addon/src/main/icon.png" width="20"> | [Deeplink](https://github.com/godot-mobile-plugins/godot-deeplink) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-deeplink/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-deeplink?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-deeplink?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-deeplink/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-deeplink/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-deeplink/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-deeplink?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="20"> | [Firebase](https://github.com/godot-mobile-plugins/godot-firebase) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-firebase/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-firebase?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-firebase?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-firebase/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-firebase/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-firebase/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-firebase?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-inapp-review/main/addon/src/main/icon.png" width="20"> | [In-App Review](https://github.com/godot-mobile-plugins/godot-inapp-review) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-inapp-review/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-inapp-review?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-inapp-review?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-inapp-review/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-inapp-review/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-inapp-review/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-inapp-review?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-native-camera/main/addon/src/main/icon.png" width="20"> | [Native Camera](https://github.com/godot-mobile-plugins/godot-native-camera) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-native-camera/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-native-camera?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-native-camera?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-native-camera/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-native-camera/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-native-camera/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-native-camera?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-notification-scheduler/main/addon/src/main/icon.png" width="20"> | [Notification Scheduler](https://github.com/godot-mobile-plugins/godot-notification-scheduler) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-notification-scheduler/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-notification-scheduler?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-notification-scheduler?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-notification-scheduler/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-notification-scheduler/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-notification-scheduler/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-notification-scheduler?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-oauth2/main/addon/src/main/icon.png" width="20"> | [OAuth 2.0](https://github.com/godot-mobile-plugins/godot-oauth2) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-oauth2/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-oauth2?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-oauth2?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-oauth2/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-oauth2/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-oauth2/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-oauth2?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-qr/main/addon/src/main/icon.png" width="20"> | [QR](https://github.com/godot-mobile-plugins/godot-qr) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-qr/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-qr?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-qr?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-qr/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-qr/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-qr/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-qr?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-share/main/addon/src/main/icon.png" width="20"> | [Share](https://github.com/godot-mobile-plugins/godot-share) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-share/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-share?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-share?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-share/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-share/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-share/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-share?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="20"> | [Vision](https://github.com/godot-mobile-plugins/godot-vision) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-vision/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-vision?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-vision?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-vision/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-vision/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-vision/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-vision?style=plastic&label=%20" /></a> |

<br>

<a name="credits"></a>

# <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="24"> Credits

Developed by [Cengiz](https://github.com/cengiz-pz)

Based on [Godot Mobile Plugin Template v9](https://github.com/godot-mobile-plugins/godot-plugin-template/tree/v9)

Original repository: [Godot Vision Plugin](https://github.com/godot-mobile-plugins/godot-vision)

<br>

<a name="contributing"></a>

# <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="24"> Contributing

Contributions are welcome. Please see the [contributing guide](https://github.com/godot-mobile-plugins/godot-vision?tab=contributing-ov-file) in the repository for details.

<br>

# 💖 Support the Project

If this plugin has helped you, consider supporting its development! Every bit of support helps keep the plugin updated and bug-free.

| ✦ | Ways to Help | How to do it |
| :--- | :--- | :--- |
|✨⭐| **Spread the Word** | [Star this repo](https://github.com/godot-mobile-plugins/godot-vision/stargazers) to help others find it. |
|💡✨| **Give Feedback** | [Open an issue](https://github.com/godot-mobile-plugins/godot-vision/issues) or [suggest a feature](https://github.com/godot-mobile-plugins/godot-vision/issues/new). |
|🧩| **Contribute** | [Submit a PR](https://github.com/godot-mobile-plugins/godot-vision?tab=contributing-ov-file) to help improve the codebase. |
|❤️| **Buy a Coffee** | Support the maintainers on GitHub Sponsors or other platforms. |

<br>

## ⭐ Star History

[![Star History Chart](https://api.star-history.com/svg?repos=godot-mobile-plugins/godot-vision&type=date&theme=dark&legend=top-left)](https://www.star-history.com/?repos=godot-mobile-plugins%2Fgodot-vision&type=date&theme=dark&legend=top-left)
