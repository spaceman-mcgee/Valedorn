class_name ValTravelState
extends RefCounted
## Standalone prototype persistence and world-clock adapter.

const PATH := "user://valedorn_travel.cfg"
var seed_value: int
var day := 0
var discoveries := {}
var consumed := {}

func load_region(profile: ValRegionalProfile, path: String = PATH) -> void:
	var file := ConfigFile.new()
	file.load(path)
	var section := String(profile.region_id)
	seed_value = file.get_value(section, "seed", profile.default_seed)
	day = file.get_value(section, "day", 0)
	discoveries = file.get_value(section, "discoveries", {})
	consumed = file.get_value(section, "consumed", {})

func save_region(profile: ValRegionalProfile, path: String = PATH) -> Error:
	var file := ConfigFile.new()
	file.load(path)
	var section := String(profile.region_id)
	file.set_value(section, "seed", seed_value)
	file.set_value(section, "day", day)
	file.set_value(section, "discoveries", discoveries)
	file.set_value(section, "consumed", consumed)
	return file.save(path)

func epoch(profile: ValRegionalProfile) -> int:
	return floori(float(day) / profile.refresh_days)

func advance_day(profile: ValRegionalProfile) -> void:
	var previous := epoch(profile)
	day += 1
	if epoch(profile) != previous:
		consumed.clear()
