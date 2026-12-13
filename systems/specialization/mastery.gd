class_name ValMastery
extends RefCounted

const DEFINITIONS: Array[ValSpecialization] = [
	preload("res://data/specializations/blade_dancer_definition.tres"),
	preload("res://data/specializations/bastion_definition.tres")
]

var active := ""
var records := {}

static func registry_valid() -> bool:
	var ids := {}
	for data in DEFINITIONS:
		if data.id.is_empty() or ids.has(data.id) or data.profile == null or not data.graph_valid():
			return false
		ids[data.id] = true
	return true

static func definition(id: String) -> ValSpecialization:
	for data in DEFINITIONS:
		if data.id == id:
			return data
	return null

func record(id: String) -> Dictionary:
	return records.get_or_add(id, {"level": 1, "xp": 0, "points": 0, "skills": {}, "unlocked": false})

func eligible(data: ValSpecialization, base_class: String, level: int, rank: int, achievements: Dictionary) -> bool:
	return data.base_class == base_class and (record(data.id).unlocked or (
		level >= data.minimum_level and rank >= data.minimum_rank
		and (data.required_achievement.is_empty() or achievements.has(data.required_achievement))))

func award(id: String, combat_xp: int) -> bool:
	var data := definition(id)
	if data == null or combat_xp <= 0:
		return false
	var progress := record(id)
	if not progress.unlocked or progress.level >= data.maximum_level:
		return false
	var old_level: int = progress.level
	progress.xp += maxi(0, floori(combat_xp * data.xp_multiplier))
	while progress.level < data.maximum_level and progress.xp >= data.xp_required(progress.level):
		progress.xp -= data.xp_required(progress.level)
		progress.level += 1
		progress.points += maxi(0, data.points_per_level)
	if progress.level >= data.maximum_level:
		progress.xp = 0
	return progress.level > old_level

func purchase_status(id: String, skill: String) -> String:
	var data := definition(id)
	if data == null or not data.skills.has(skill):
		return "Unknown skill"
	var node: Dictionary = data.skills[skill]
	var progress := record(id)
	if not node.get("available", false):
		return "Not yet implemented"
	if progress.skills.get(skill, 0) >= node.get("max_rank", 1):
		return "Purchased"
	if id != active or not progress.unlocked:
		return "Inactive specialization"
	if progress.level < node.get("level", 1):
		return "Requires mastery %d" % node.level
	var requirements: Dictionary = node.get("requires", {})
	for dependency in requirements:
		if progress.skills.get(dependency, 0) < requirements[dependency]:
			return "Requires %s (rank %d)" % [data.skills[dependency].name, requirements[dependency]]
	if progress.points < node.get("cost", 1):
		return "Insufficient points"
	return "Available"

func purchase(id: String, skill: String) -> bool:
	var data := definition(id)
	if data == null or not data.graph_valid() or purchase_status(id, skill) != "Available":
		return false
	var progress := record(id)
	progress.points -= data.skills[skill].get("cost", 1)
	progress.skills[skill] = progress.skills.get(skill, 0) + 1
	return true

func modifiers() -> Dictionary:
	var result := {}
	var data := definition(active)
	if data == null:
		return result
	var progress := record(active)
	for skill in progress.skills:
		var node: Dictionary = data.skills.get(skill, {})
		if not node.get("available", false):
			continue
		var effects: Dictionary = node.get("effects", {})
		for effect in effects:
			result[effect] = result.get(effect, 0.0) + effects[effect] * progress.skills[skill]
	return result

func snapshot() -> Dictionary:
	return {"active": active, "records": records.duplicate(true)}

func restore(saved: Variant, base_class: String) -> void:
	active = ""
	records.clear()
	if not saved is Dictionary or not saved.get("records", {}) is Dictionary:
		return
	var entries: Dictionary = saved.get("records", {})
	for data in DEFINITIONS:
		var entry: Variant = entries.get(data.id, {})
		if data.base_class != base_class or not entry is Dictionary or entry.is_empty():
			continue
		var progress := record(data.id)
		progress.level = clampi(entry.get("level", 1), 1, data.maximum_level)
		progress.xp = clampi(entry.get("xp", 0), 0, data.xp_required(progress.level) - 1)
		progress.points = maxi(0, entry.get("points", 0))
		progress.unlocked = entry.get("unlocked", false)
		var ranks: Variant = entry.get("skills", {})
		if ranks is Dictionary:
			for skill in ranks:
				if data.skills.has(skill) and ranks[skill] is int and ranks[skill] > 0:
					progress.skills[skill] = mini(ranks[skill], data.skills[skill].get("max_rank", 1))
	var selected: String = saved.get("active", "")
	if records.get(selected, {}).get("unlocked", false):
		active = selected
