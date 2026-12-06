class_name ValDialogueServices
extends RefCounted

static func snapshot(identity: Dictionary, profile: ValNpcProfile = null) -> Dictionary:
	var points: int = GameState.reputation.get(identity.get("home", "greenmere"), 0)
	var result := {
		"npc_name": identity.get("name", "Traveler"), "occupation": identity.get("occupation", "Traveler"),
		"personality": identity.get("personality", ""), "player_name": GameState.character_data.get("name", "traveler"),
		"player_class": GameState.active_equipment_class, "rank": GameState.rank_definition().name,
		"trusted": points >= GameState.REPUTATION.discount_threshold,
		"relationship": GameState.REPUTATION.relationship(points),
		"warden_defeated": GameState.achievements.has("boss:greenfold_warden"),
	}
	if profile != null:
		var quest_options := {}
		for id in profile.quest_ids:
			quest_options[id] = {"can_accept": GameState.QUEST_BOOK.can_accept(GameState, id),
				"can_complete": GameState.QUEST_BOOK.ready_to_turn_in(GameState, id)}
		result.merge({"greeting": profile.greeting, "trusted_greeting": profile.trusted_greeting,
			"tonic_price": GameState.REPUTATION.price(profile.base_tonic_price, points), "quest_options": quest_options})
	return result

static func quest(profile: ValNpcProfile, id: String, complete: bool) -> bool:
	if profile == null or id not in profile.quest_ids:
		return false
	if complete:
		return GameState.QUEST_BOOK.turn_in(GameState, id)
	if GameState.QUEST_BOOK.accept(GameState, id):
		GameState.autosave()
		return true
	return false

static func run(action: String, profile: ValNpcProfile) -> String:
	if profile == null:
		return ""
	match action:
		"tonic":
			if not profile.offers_tonics:
				return "This shop does not sell tonics."
			var cost := GameState.REPUTATION.price(profile.base_tonic_price, GameState.reputation.get(profile.settlement, 0))
			var inventory: ValLootInventory = GameState.loot_inventory
			if inventory.gold < cost:
				return "Not enough gold."
			if not inventory.add({"uid": "merchant/%d" % randi(), "kind": "consumable",
					"id": "tonic", "name": "Healing Tonic", "amount": 1, "origin": profile.settlement, "protected": false}):
				return "Inventory full."
			inventory.gold -= cost
			inventory.changed.emit()
			return "Tonic purchased."
	return ""
