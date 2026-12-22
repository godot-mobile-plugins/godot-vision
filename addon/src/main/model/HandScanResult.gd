#
# © 2026-present https://github.com/cengiz-pz
#

## Result of Vision.scan_hands(), emitted by the hand_landmarks_ready signal.
class_name HandScanResult extends RefCounted

const IMAGE_PROPERTY := &"image"
const HANDS_PROPERTY := &"hands"

var _data: Dictionary


func _init(a_data: Dictionary):
	_data = a_data


## Returns the ImageInfo object for the image that was processed.
func get_image() -> ImageInfo:
	return ImageInfo.new(_data[IMAGE_PROPERTY]) if _data.has(IMAGE_PROPERTY) else null


func get_hand_count() -> int:
	return _data[HANDS_PROPERTY].size() if _data.has(HANDS_PROPERTY) else 0


## Returns the HandInfo at the given index, or null if out of range.
func get_hand(a_index: int) -> HandInfo:
	if not _data.has(HANDS_PROPERTY):
		return null
	var hands: Array = _data[HANDS_PROPERTY]
	if a_index < 0 or a_index >= hands.size():
		return null
	return HandInfo.new(hands[a_index])


## Returns all detected hands as an Array of HandInfo.
func get_hands() -> Array:
	if not _data.has(HANDS_PROPERTY):
		return []
	var result: Array = []
	for raw_hand in _data[HANDS_PROPERTY]:
		result.append(HandInfo.new(raw_hand))
	return result


func is_valid() -> bool:
	return _data.has(IMAGE_PROPERTY) and _data.has(HANDS_PROPERTY)


func get_raw_data() -> Dictionary:
	return _data
