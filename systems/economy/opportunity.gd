class_name ValWealthOpportunity
extends Resource

@export var id := ""
@export var gold_cost := 7
@export var minimum_rank := 0
@export var reputation_required: Dictionary
@export var quests_required: Array[String]
@export var items_required: Dictionary
@export var region_required := ""
@export var destination: PackedScene

func purchase(game: Node, current_region: String) -> bool:
	var purchased: Dictionary = game.economy.get_or_add("opportunities", {})
	if id.is_empty() or purchased.has(id) or gold_cost < 0 or game.rank_index < minimum_rank:
		return false
	if not region_required.is_empty() and current_region != region_required:
		return false
	for scope in reputation_required:
		if game.reputation.get(scope, 0) < reputation_required[scope]:
			return false
	for quest in quests_required:
		if not game.quests.get(quest, {}).get("complete", false):
			return false
	for item_id in items_required:
		var quantity := 0
		for item in game.loot_inventory.items:
			if item.get("id") == item_id:
				quantity += item.get("amount", 1)
		if quantity < items_required[item_id]:
			return false
	if not game.loot_inventory.change_gold(-gold_cost, false):
		return false
	purchased[id] = true
	game.loot_inventory.changed.emit()
	game.autosave()
	return true
