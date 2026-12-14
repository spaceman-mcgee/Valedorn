class_name ValLootCatalog
extends Resource

## Highest to lowest. The last eligible tier is the fallback.
@export var rarities: Array[Dictionary]
## Definitions are keyed by stable ID. Pools list definition IDs.
@export var equipment: Dictionary
@export var pools: Dictionary
@export var guide_fee := 14

func rarity(id: String) -> Dictionary:
	for tier in rarities:
		if tier.id == id:
			return tier
	return {}

func eligible(pool: String, tier: String, categories: Array) -> Array[String]:
	var result: Array[String] = []
	for id: String in pools.get(pool, []):
		var definition: Dictionary = equipment.get(id, {})
		if definition.is_empty() or (not categories.is_empty() and definition.category not in categories):
			continue
		if tier in definition.get("rarities", []):
			result.append(id)
	return result
