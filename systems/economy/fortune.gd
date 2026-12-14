class_name ValFortune
extends Resource

@export var base := Vector2i(1, 7)
@export var encounter_thresholds := PackedInt32Array([7, 14, 21])
@export var cap := 4
@export var minimum_improvement := 2
@export var overlevel_allowance := 3

func chance(state: Dictionary, bonus := 0) -> Vector2i:
	var numerator := base.x
	for threshold in encounter_thresholds:
		if state.get("stagnation", 0) >= threshold:
			numerator += 1
	return Vector2i(clampi(numerator + bonus, 0, mini(maxi(0, cap), maxi(1, base.y))), maxi(1, base.y))

func record_equipment(state: Dictionary, item: Dictionary, player_class: String, level: int) -> void:
	if item.get("kind") != "equipment":
		return
	var definition: Dictionary = ValLootService.CATALOG.equipment.get(item.get("id", ""), {})
	if definition.is_empty() or level < definition.get("minimum_level", 1) \
			or (not definition.classes.is_empty() and player_class not in definition.classes):
		return
	var best: Dictionary = state.get_or_add("best_gear", {})
	var score := float(item.get("stats", {}).get("damage", 0)) + float(item.get("attributes", {}).get("damage", 0))
	if "briar_edge" in item.get("effects", []):
		score += 1.0
	if "wandering" in item.get("effects", []):
		score += minimum_improvement
	if score >= float(best.get(definition.slot, 0.0)) + minimum_improvement:
		best[definition.slot] = score
		state.stagnation = 0

func discover(state: Dictionary, inventory: ValLootInventory, id: String, seed_value: int) -> Dictionary:
	var caves: Dictionary = state.get_or_add("caves", {})
	if not caves.has(id):
		var effect := {}
		if chance(state).x < mini(cap, base.y):
			effect = inventory.take_fortune("discovery")
		var odds := chance(state, effect.get("bonus", 0))
		var random := RandomNumberGenerator.new()
		random.seed = hash([seed_value, id, "cave"])
		caves[id] = {"extraordinary": ValChance.roll(random, odds.x, odds.y),
			"seed": random.randi(), "claimed": false}
	return caves[id]

static func prevent_death(inventory: ValLootInventory, remaining: float, maximum: float) -> float:
	if remaining > 0.0:
		return remaining
	var effect := inventory.take_fortune("fatal_guard")
	return remaining if effect.is_empty() else clampf(effect.get("health", 21), 1.0, maximum)
