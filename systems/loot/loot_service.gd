class_name ValLootService
extends RefCounted

const CATALOG: ValLootCatalog = preload("res://data/loot/woodland_catalog.tres")

static func pick_rarity(random: RandomNumberGenerator, pool: String, modifier := 1.0) -> String:
	var fallback := ""
	for tier: Dictionary in CATALOG.rarities:
		if CATALOG.eligible(pool, tier.id, []).is_empty():
			continue
		fallback = tier.id
		if ValChance.roll(random, tier.chance.x, tier.chance.y, modifier):
			return tier.id
	return fallback

static func generate(table: ValLootTable, origin: String, level: int, source: String, seed_value: int,
		discovery_modifier := 1.0, owner := "") -> Array[Dictionary]:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var result: Array[Dictionary] = []
	var total := 0
	for entry in table.entries:
		total += maxi(0, entry.weight)
	for index in (table.rolls if total > 0 else 0):
		if not ValChance.roll(random, table.drop_chance.x, table.drop_chance.y, discovery_modifier):
			continue
		var ticket := random.randi_range(1, total)
		for entry in table.entries:
			ticket -= maxi(0, entry.weight)
			if ticket > 0:
				continue
			var uid := "%s/%d/%d" % [source, seed_value, index]
			if entry.kind == "gear":
				var tier := pick_rarity(random, table.pool_id, discovery_modifier)
				if tier.is_empty():
					break
				var is_knot := ValChance.roll(random, table.knot_chance.x, table.knot_chance.y)
				var perfect := is_knot and table.allow_perfect and ValChance.roll(random,
					table.perfect_chance.x, table.perfect_chance.y)
				var recipe := make_knot(table, tier, origin, level, uid, random.randi(), perfect)
				result.append(recipe if is_knot else realize(recipe))
			else:
				var item: Dictionary = entry.duplicate(true)
				item.merge({"uid": uid, "origin": origin, "protected": entry.get("protected", false)})
				result.append(item)
			break
	if table.treasure_pool != null:
		var treasure := table.treasure_pool.roll(origin, owner if not owner.is_empty() else table.treasure_owner, source, seed_value)
		if not treasure.is_empty():
			result.append(treasure)
	var ranges := table.coin_quantities.duplicate()
	ranges.merge(table.regional_coin_quantities.get(origin, {}), true)
	var levels := table.level_coin_quantities.keys()
	levels.sort()
	for minimum_level in levels:
		if minimum_level is int and minimum_level <= level:
			ranges.merge(table.level_coin_quantities[minimum_level], true)
	for item in result:
		if item.kind == "gold":
			var overrides := ranges.duplicate()
			overrides.merge(item.get("coin_quantities", {}), true)
			ValCoins.configure_reward(item, seed_value, overrides, item.get("fixed_coin", table.fixed_coin))
			if item.get("cache_quality") == "rich" and table.treasure_pool != null:
				item.amount = mini(100000, item.amount * table.treasure_pool.rich_cache_multiplier)
	return result

static func make_knot(table: ValLootTable, tier: String, origin: String, level: int, uid: String,
		seed_value: int, perfect: bool) -> Dictionary:
	var categories: Array[String] = []
	for id in CATALOG.eligible(table.pool_id, tier, []):
		var category: String = CATALOG.equipment[id].category
		if category not in categories:
			categories.append(category)
	return {"uid": uid, "kind": "knot", "rarity": tier, "origin": origin,
		"pool": table.pool_id, "level": level, "categories": categories, "seed": seed_value,
		"perfect": perfect, "protected": table.protect_generated_equipment, "condition": "Fateweaver",
		"name": "%s%s %s Fateknot" % ["Perfect " if perfect else "", tier.capitalize(), table.knot_title],
		"description": "Tangled magical threads conceal equipment. A Fateweaver can unravel them."}

static func realize(knot: Dictionary, category := "") -> Dictionary:
	var categories: Array = knot.categories
	if categories.is_empty() or (not category.is_empty() and category not in categories):
		return {}
	var candidates := CATALOG.eligible(knot.pool, knot.rarity, categories if category.is_empty() else [category])
	var tier := CATALOG.rarity(knot.rarity)
	if candidates.is_empty() or tier.is_empty():
		return {}
	var random := RandomNumberGenerator.new()
	random.seed = hash([knot.seed, category])
	var id := candidates[random.randi_range(0, candidates.size() - 1)]
	var definition: Dictionary = CATALOG.equipment[id]
	var attributes := {}
	var available: Array = definition.get("attributes", {}).keys()
	for index in mini(tier.affixes, available.size()):
		var key: String = available.pop_at(random.randi_range(0, available.size() - 1))
		var bounds: Vector2i = definition.attributes[key]
		var range_modifier: Vector2i = tier.get("stat_range", Vector2i.ZERO)
		var maximum := bounds.y + range_modifier.y
		attributes[key] = maximum if knot.perfect else random.randi_range(mini(bounds.x + range_modifier.x, maximum), maximum)
	var stats: Dictionary = definition.stats.duplicate()
	if stats.has("damage"):
		stats.damage += floori((knot.level - 1) / 5.0)
	var effects: Array = []
	for effect in definition.get("effects", []):
		if effect in tier.get("traits", []):
			effects.append(effect)
	return {"uid": knot.uid + "/equipment", "kind": "equipment", "id": id,
		"name": definition.name, "rarity": knot.rarity, "level": knot.level, "origin": knot.origin,
		"stats": stats, "attributes": attributes, "effects": effects, "perfect": knot.perfect,
		"protected": knot.protected}
