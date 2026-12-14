extends Control

const ROAD: ValMarket = preload("res://data/economy/road_market.tres")
const TOWN: ValMarket = preload("res://data/economy/square_market.tres")
const POOL: ValTreasurePool = preload("res://data/economy/chest_treasure.tres")

var report: Label
var buttons: VBoxContainer
var status := ""
var sequence := 0
var expedition := ValWealthOpportunity.new()

func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	expedition.id = "lab_excavation"
	# Use an isolated, unsaved character to protect existing saves.
	GameState.start_new_game({"name": "Economy Lab", "class_id": "Warrior"})
	var columns := HBoxContainer.new()
	columns.position = Vector2(16, 16)
	columns.add_theme_constant_override("separation", 24)
	add_child(columns)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(315, 475)
	columns.add_child(scroll)
	buttons = VBoxContainer.new()
	scroll.add_child(buttons)
	report = Label.new()
	report.custom_minimum_size.x = 560
	report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columns.add_child(report)
	for id in ValTreasurePool.CATALOG.definitions:
		_button("Grant " + id, _grant.bind(id))
	for owner in ["human", "goblin", "dwarf"]:
		_button("Open %s chest" % owner, _chest.bind(owner))
		_button("Simulate 7000 %s chests" % owner, _simulate.bind(owner))
	_button("Buy timber from Rowan", _buy)
	for id in ["timber", "ruby", "emerald", "sapphire"]:
		_button("Sell %s to Mera" % id, _sell.bind(id))
	_button("Advance 7 market days", func(): GameState.world_day += 7)
	_button("Equip Last Breath", _equip.bind("last_breath"))
	_button("Equip Fate’s Favor", _equip.bind("fates_favor"))
	_button("Clear Fortune Slot", func(): GameState.loot_inventory.clear_fortune())
	_button("Simulate fatal hit", _fatal)
	_button("Add seven qualifying encounters", func(): GameState.economy.stagnation = int(GameState.economy.get("stagnation", 0)) + 7)
	_button("Discover / revisit fixed cave", func(): _cave("fixed"))
	_button("Fund excavation (7 gold)", func(): status = "Dig funded." if expedition.purchase(GameState, "") else "Already funded or insufficient gold.")
	_button("Explore funded dig", func():
		if GameState.economy.get("opportunities", {}).has(expedition.id):
			_cave(expedition.id))
	_button("Round-trip snapshot", _round_trip)
	_refresh()

func _button(title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(func():
		action.call()
		_refresh())
	buttons.add_child(button)

func _grant(id: String) -> void:
	sequence += 1
	status = "Granted " + id if GameState.loot_inventory.add(
		ValTreasurePool.CATALOG.item(id, 7 if id == "gold" else 1, "lab/%d" % sequence, "Lab")) else "Bag full"

func _chest(owner: String) -> void:
	sequence += 1
	var item := POOL.roll("Lab", owner, "lab_chest/%d" % sequence, sequence)
	status = "No bonus treasure"
	if not item.is_empty():
		status = "%s ×%d" % [item.name, item.amount] if GameState.loot_inventory.add(item) else "Bag full"

func _simulate(owner: String) -> void:
	var counts := {}
	for seed_value in 7000:
		var id: String = POOL.roll("Lab", owner, "simulation", seed_value).get("id", "none")
		counts[id] = counts.get(id, 0) + 1
	status = "%s: %s" % [owner, counts]

func _market(market: ValMarket) -> Dictionary:
	return market.record(GameState.economy.get_or_add("markets", {}), GameState.world_day)

func _buy() -> void:
	status = "Purchased timber" if ROAD.buy(GameState.loot_inventory, "timber", _market(ROAD), false) else "Cannot buy timber"

func _sell(id: String) -> void:
	for item in GameState.loot_inventory.items:
		if item.get("id") == id and TOWN.sell(GameState.loot_inventory, item.uid, _market(TOWN), false):
			status = "Sold " + id
			return
	status = "Cannot sell " + id

func _equip(id: String) -> void:
	for item in GameState.loot_inventory.items:
		if item.get("id") == id and GameState.loot_inventory.set_fortune(item.uid):
			return
	status = "Grant a copy first or make room in the bag."

func _fatal() -> void:
	var health := ValFortune.prevent_death(GameState.loot_inventory, 0, 100)
	status = "Fatal hit leaves %.0f HP" % health

func _cave(id: String) -> void:
	status = "Cave %s · %s" % [id, GameState.FORTUNE.discover(GameState.economy, GameState.loot_inventory, id, 42017)]

func _round_trip() -> void:
	var config := ConfigFile.new()
	config.set_value("lab", "inventory", GameState.loot_inventory.snapshot())
	config.set_value("lab", "economy", GameState.economy)
	var restored := ConfigFile.new()
	if restored.parse(config.encode_to_text()) == OK:
		GameState.loot_inventory.restore(restored.get_value("lab", "inventory"))
		GameState.economy = restored.get_value("lab", "economy")
		status = "Restored inventory, slot and economy from serialized snapshot."

func _refresh() -> void:
	var odds := GameState.FORTUNE.chance(GameState.economy)
	var inventory: ValLootInventory = GameState.loot_inventory
	var inventory_lines := PackedStringArray()
	for item in inventory.items:
		inventory_lines.append("%s ×%d" % [item.name, item.amount])
	var lines := PackedStringArray([status, "Gold %d | Day %d" % [inventory.gold, GameState.world_day],
		"Fortune Slot: " + inventory.fortune_slot.get("name", "Empty"),
		"Cave odds %d/%d | Chest bonus odds %d/%d" % [odds.x, odds.y, POOL.chance.x, POOL.chance.y],
		"Base weights: %s" % [POOL.weights],
		"Rowan timber: %s" % [ROAD.quote("timber", _market(ROAD), false)]])
	for id in TOWN.goods:
		lines.append("Mera %s: %s" % [id, TOWN.quote(id, _market(TOWN), false)])
	lines.append("Inventory: " + ", ".join(inventory_lines))
	report.text = "\n".join(lines)
