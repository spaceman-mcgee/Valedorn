class_name ValDialogueRolodex
extends Resource

@export_file("*.dialogue") var dialogue_file: String
@export var default_cue := "start"
@export var fallback_cue := "fallback"
@export var recent_limit := 3
@export var entries: Array[Dictionary]

func choose(topic: String, identity: Dictionary, context: Dictionary, recent: Array,
		heard: Dictionary, random: RandomNumberGenerator) -> Dictionary:
	var eligible: Array[Dictionary] = []
	for row in entries:
		if row.topic != topic or identity.home not in row.get("regions", [identity.home]):
			continue
		if identity.occupation not in row.get("occupations", [identity.occupation]):
			continue
		if identity.personality not in row.get("personalities", [identity.personality]):
			continue
		if context.player_class not in row.get("classes", [context.player_class]) or context.rank_index < row.get("minimum_rank", 0):
			continue
		if context.local_points < row.get("minimum_reputation", 0) or context.renown < row.get("minimum_renown", 0):
			continue
		if row.has("requires") and not context.achievements.has(row.requires):
			continue
		if row.has("excludes") and context.achievements.has(row.excludes):
			continue
		if row.get("once", false) and heard.has(row.id):
			continue
		eligible.append(row)
	var fresh := eligible.filter(func(row: Dictionary): return row.id not in recent)
	if not fresh.is_empty():
		eligible.assign(fresh)
	var priority := -2147483648
	for row in eligible:
		priority = maxi(priority, int(row.get("priority", 0)))
	var preferred: Array[Dictionary] = []
	for row in eligible:
		if int(row.get("priority", 0)) == priority:
			preferred.append(row)
	return ValNpcSelection.weighted(preferred, random)
