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
	if profile != null and profile.market != null:
		result.merge(_market_snapshot(profile.market, result.trusted))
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
	if action.begins_with("buy_") or action.begins_with("sell_"):
		return _trade(action, profile)
	match action:
		"tonic":
			if not profile.offers_tonics:
				return "This shop does not sell tonics."
			var cost := GameState.REPUTATION.price(profile.base_tonic_price, GameState.reputation.get(profile.settlement, 0))
			var inventory: ValLootInventory = GameState.loot_inventory
			if inventory.gold < cost:
				return "Not enough gold."
			if not inventory.add({"uid": "merchant/%d" % randi(), "kind": "consumable",
					"id": "tonic", "name": "Healing Tonic", "amount": 1, "origin": profile.settlement, "protected": false}, cost):
				return "Inventory full."
			GameState.autosave()
			return "Tonic purchased."
	return ""


static func _market_snapshot(market: ValMarket, trusted: bool) -> Dictionary:
	var markets: Dictionary = GameState.economy.get_or_add("markets", {})
	var data := market.record(markets, GameState.world_day)
	var result := {}
	for id in market.goods:
		result[id] = market.quote(id, data, trusted)
		result[id]["owned"] = _sellable_uid(GameState.loot_inventory, id) != ""
	return result

static func _sellable_uid(inventory: ValLootInventory, id: String) -> String:
	for item in inventory.items:
		if item.get("id") == id and inventory.can_discard(item.uid):
			return item.uid
	return ""

static func _trade(action: String, profile: ValNpcProfile) -> String:
	var market := profile.market
	if market == null:
		return "This merchant does not trade commodities."
	var inventory: ValLootInventory = GameState.loot_inventory
	var trusted: bool = GameState.reputation.get(profile.settlement, 0) >= GameState.REPUTATION.discount_threshold
	var markets: Dictionary = GameState.economy.get_or_add("markets", {})
	var data := market.record(markets, GameState.world_day)
	var id := action.substr(action.find("_") + 1)
	if action.begins_with("buy_"):
		var price: Dictionary = market.quote(id, data, trusted).get("ask_coins", {})
		for currency in price:
			if inventory.balance(currency) < price[currency]:
				return "Requires %s. Exchange coins at the bank." % ValCoins.describe(price)
	var traded := market.buy(inventory, id, data, trusted) if action.begins_with("buy_") \
		else market.sell(inventory, _sellable_uid(inventory, id), data, trusted)
	if traded:
		GameState.autosave()
		return "Trade complete."
	return "Trade unavailable. Check your gold, inventory and the merchant’s offer."
