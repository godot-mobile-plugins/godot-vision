#
# © 2026-present https://github.com/cengiz-pz
#

## One hand detected by Vision.scan_hands(): 21 landmarks plus handedness.
class_name HandInfo extends RefCounted

const LANDMARKS_PROPERTY := &"landmarks"
const WORLD_LANDMARKS_PROPERTY := &"world_landmarks"
const HANDEDNESS_PROPERTY := &"handedness"
const HANDEDNESS_SCORE_PROPERTY := &"handedness_score"

const HANDEDNESS_LEFT := "Left"
const HANDEDNESS_RIGHT := "Right"

## Number of landmarks reported for each hand.
const LANDMARK_COUNT: int = 21

## Landmark indices, as defined by the MediaPipe hand landmark model.
enum Landmark {
	WRIST,
	THUMB_CMC,
	THUMB_MCP,
	THUMB_IP,
	THUMB_TIP,
	INDEX_FINGER_MCP,
	INDEX_FINGER_PIP,
	INDEX_FINGER_DIP,
	INDEX_FINGER_TIP,
	MIDDLE_FINGER_MCP,
	MIDDLE_FINGER_PIP,
	MIDDLE_FINGER_DIP,
	MIDDLE_FINGER_TIP,
	RING_FINGER_MCP,
	RING_FINGER_PIP,
	RING_FINGER_DIP,
	RING_FINGER_TIP,
	PINKY_MCP,
	PINKY_PIP,
	PINKY_DIP,
	PINKY_TIP,
}

## Pairs of landmark indices that form the hand skeleton (palm, then each finger from the
## thumb to the pinky). Used by Vision's hand drawing utilities.
const CONNECTIONS: Array[Vector2i] = [
	# Palm
	Vector2i(Landmark.WRIST, Landmark.THUMB_CMC),
	Vector2i(Landmark.WRIST, Landmark.INDEX_FINGER_MCP),
	Vector2i(Landmark.INDEX_FINGER_MCP, Landmark.MIDDLE_FINGER_MCP),
	Vector2i(Landmark.MIDDLE_FINGER_MCP, Landmark.RING_FINGER_MCP),
	Vector2i(Landmark.RING_FINGER_MCP, Landmark.PINKY_MCP),
	Vector2i(Landmark.WRIST, Landmark.PINKY_MCP),
	# Thumb
	Vector2i(Landmark.THUMB_CMC, Landmark.THUMB_MCP),
	Vector2i(Landmark.THUMB_MCP, Landmark.THUMB_IP),
	Vector2i(Landmark.THUMB_IP, Landmark.THUMB_TIP),
	# Index finger
	Vector2i(Landmark.INDEX_FINGER_MCP, Landmark.INDEX_FINGER_PIP),
	Vector2i(Landmark.INDEX_FINGER_PIP, Landmark.INDEX_FINGER_DIP),
	Vector2i(Landmark.INDEX_FINGER_DIP, Landmark.INDEX_FINGER_TIP),
	# Middle finger
	Vector2i(Landmark.MIDDLE_FINGER_MCP, Landmark.MIDDLE_FINGER_PIP),
	Vector2i(Landmark.MIDDLE_FINGER_PIP, Landmark.MIDDLE_FINGER_DIP),
	Vector2i(Landmark.MIDDLE_FINGER_DIP, Landmark.MIDDLE_FINGER_TIP),
	# Ring finger
	Vector2i(Landmark.RING_FINGER_MCP, Landmark.RING_FINGER_PIP),
	Vector2i(Landmark.RING_FINGER_PIP, Landmark.RING_FINGER_DIP),
	Vector2i(Landmark.RING_FINGER_DIP, Landmark.RING_FINGER_TIP),
	# Pinky
	Vector2i(Landmark.PINKY_MCP, Landmark.PINKY_PIP),
	Vector2i(Landmark.PINKY_PIP, Landmark.PINKY_DIP),
	Vector2i(Landmark.PINKY_DIP, Landmark.PINKY_TIP),
]

var _data: Dictionary


func _init(a_data: Dictionary):
	_data = a_data


## Returns the 21 landmarks as an Array of Vector3. x and y are normalised to [0, 1] by the
## image width and height; z is the depth relative to the wrist (smaller is closer to the
## camera), on roughly the same scale as x.
func get_landmarks() -> Array:
	return _to_vector3_array(_data.get(LANDMARKS_PROPERTY, []))


## Returns the landmark at a_index (use the Landmark enum), or Vector3.ZERO if out of range.
func get_landmark(a_index: int) -> Vector3:
	var landmarks: Array = _data.get(LANDMARKS_PROPERTY, [])
	if a_index < 0 or a_index >= landmarks.size():
		return Vector3.ZERO
	var raw: Array = landmarks[a_index]
	return Vector3(raw[0], raw[1], raw[2])


## Returns the 21 landmarks in real-world 3D coordinates, in metres, with the origin at the
## hand's approximate geometric centre.
func get_world_landmarks() -> Array:
	return _to_vector3_array(_data.get(WORLD_LANDMARKS_PROPERTY, []))


## Returns "Left" or "Right" (see HANDEDNESS_LEFT / HANDEDNESS_RIGHT). MediaPipe assumes the
## image is mirrored, as a front camera image usually is; for an unmirrored image the label
## is swapped.
func get_handedness() -> String:
	return _data.get(HANDEDNESS_PROPERTY, "")


## Returns the confidence of get_handedness(), in [0, 1].
func get_handedness_score() -> float:
	return _data.get(HANDEDNESS_SCORE_PROPERTY, 0.0)


func is_left() -> bool:
	return get_handedness() == HANDEDNESS_LEFT


func is_right() -> bool:
	return get_handedness() == HANDEDNESS_RIGHT


func is_valid() -> bool:
	return _data.has(LANDMARKS_PROPERTY) and _data.has(HANDEDNESS_PROPERTY)


func get_raw_data() -> Dictionary:
	return _data


static func _to_vector3_array(a_raw_points: Array) -> Array:
	var result: Array = []
	for raw in a_raw_points:
		result.append(Vector3(raw[0], raw[1], raw[2]))
	return result
