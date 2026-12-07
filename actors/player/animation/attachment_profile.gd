class_name ValAttachmentProfile
extends Resource
## Keys are animation family, or family_direction for an authored directional override.
@export var tracks: Dictionary
@export var interpolate_positions := false
@export var baked_weapon_animations: Array[StringName] = []

func sample(family: String, direction: String, progress: float) -> Dictionary:
	var mirrored := direction in ["w", "nw", "sw"]
	var east: String = {"w": "e", "nw": "ne", "sw": "se"}.get(direction, direction)
	var exact_key := family + "_" + direction
	var east_key := family + "_" + east
	var has_exact := tracks.has(exact_key)
	var frames: Array = tracks.get(exact_key, tracks.get(east_key, tracks.get(family, [])))
	if frames.is_empty():
		return {}
	var time := clampf(progress, 0.0, 0.99999) * frames.size()
	var index := floori(time)
	var pose: Dictionary = frames[index].duplicate()
	if interpolate_positions and index + 1 < frames.size():
		for key in ["main", "off"]:
			var start: Vector2 = pose.get(key, Vector2.ZERO)
			pose[key] = start.lerp(frames[index + 1].get(key, start), fposmod(time, 1.0))
	pose.mirror = mirrored and not has_exact
	pose.index = index
	return pose
