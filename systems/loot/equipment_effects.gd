class_name ValEquipmentEffects
extends RefCounted

## Existing combat calls this through GameState.damage_bonus().
static func damage(items: Array[Dictionary]) -> int:
	var result := 0
	for item in items:
		result += item.stats.get("damage", 0) + item.attributes.get("damage", 0)
		if "briar_edge" in item.effects:
			result += 1
	return result

static func discovery(items: Array[Dictionary]) -> float:
	var result := 1.0
	for item in items:
		if "wandering" in item.effects:
			result += 1.0 / 7.0
	return result
