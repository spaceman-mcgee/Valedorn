class_name ValTravelState
extends RefCounted
## Standalone prototype persistence and world-clock adapter.

const PATH := "user://valedorn_travel.cfg"
var seed_value: int
var day := 0
var discoveries := {}
var consumed := {}
var unclaimed_loot := {}
var explored := {}

func load_region(profile: ValRegionalProfile, path: String = PATH) -> void:
	var file := ConfigFile.new()
	file.load(path)
	var section := String(profile.region_id)
	seed_value = file.get_value(section, "seed", profile.default_seed)
	day = file.get_value(section, "day", 0)
	discoveries = file.get_value(section, "discoveries", {})
	consumed = file.get_value(section, "consumed", {})
	unclaimed_loot = file.get_value(section, "unclaimed_loot", {})
	explored = file.get_value(section, "explored", {})

func save_region(profile: ValRegionalProfile, path: String = PATH) -> Error:
	var file := ConfigFile.new()
	file.load(path)
	var section := String(profile.region_id)
	file.set_value(section, "seed", seed_value)
	file.set_value(section, "day", day)
	file.set_value(section, "discoveries", discoveries)
	file.set_value(section, "consumed", consumed)
	file.set_value(section, "unclaimed_loot", unclaimed_loot)
	file.set_value(section, "explored", explored)
	return file.save(path)

func epoch(profile: ValRegionalProfile) -> int:
	return floori(float(day) / profile.refresh_days)

func advance_day(profile: ValRegionalProfile) -> void:
	var previous := epoch(profile)
	day += 1
	if epoch(profile) != previous:
		consumed.clear()
		for id in unclaimed_loot.keys():
			if not unclaimed_loot[id].persistent:
				unclaimed_loot.erase(id)

func snapshot() -> Dictionary:
	return {"seed": seed_value, "day": day, "discoveries": discoveries,
		"consumed": consumed, "unclaimed_loot": unclaimed_loot, "explored": explored}.duplicate(true)

func restore(data: Dictionary, profile: ValRegionalProfile) -> void:
	seed_value = data.get("seed", profile.default_seed)
	day = data.get("day", 0)
	discoveries = data.get("discoveries", {}).duplicate(true)
	consumed = data.get("consumed", {}).duplicate(true)
	unclaimed_loot = data.get("unclaimed_loot", {}).duplicate(true)
	explored = data.get("explored", {}).duplicate(true)
