extends SceneTree

const POOL: ValTreasurePool = preload("res://data/economy/chest_treasure.tres")
const ROAD: ValMarket = preload("res://data/economy/road_market.tres")
const TOWN: ValMarket = preload("res://data/economy/square_market.tres")

var errors: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)

func run() -> void:
	var game := root.get_node("GameState")
	check(game.create_character({"name": "Treasure test", "class_id": "Warrior"}) == OK, "Create save")
	var bag: ValLootInventory = game.loot_inventory
	var catalog := ValTreasurePool.CATALOG
	var frames: SpriteFrames = catalog.definitions.gold.world_animation
	var coin := catalog.texture("gold") as AtlasTexture
	check(coin.region == Rect2(0, 0, 32, 32) and frames.get_frame_count(&"spin") == 8, "Coin artwork configuration")
	for index in 8:
		var frame := frames.get_frame_texture(&"spin", index) as AtlasTexture
		check(frame.atlas == coin.atlas and frame.region == Rect2(index * 32, 0, 32, 32), "Coin atlas frame order")
	check(not bag.change_gold(-1) and not bag.change_gold(9223372036854775807), "Reject invalid gold")
	check(bag.change_gold(147), "Grant gold")
	check(bag.add(catalog.item("ruby", 50, "ruby_a", "Test")), "Split into capped stacks")
	check(not bag.add(catalog.item("ruby", 50, "ruby_a", "Test")) and bag.gold == 147, "No duplicates or conversion")
	check(bag.items[1].amount == 49 and bag.items[2].amount == 1, "Stack limits")
	bag.capacity = bag.items.size()
	check(not bag.add(catalog.item("ruby", 49, "ruby_b", "Test"), 7) and bag.gold == 147
		and bag.items[2].amount == 1, "Full bag transaction must be atomic")
	bag.capacity = 24
	var markets := {}
	var road := ROAD.record(markets, 0)
	var town := TOWN.record(markets, 0)
	var ask: int = ROAD.quote("timber", road, false).ask
	var bid: int = TOWN.quote("timber", town, false).bid
	check(bid > ask and ROAD.quote("timber", road, true).ask > ROAD.quote("timber", road, true).bid, "Trade margins")
	check(ROAD.buy(bag, "timber", road, false) and TOWN.sell(bag, "market/greenmere_road/0/0", town, false), "Route transaction")
	check(bag.gold == 147 + bid - ask and town.budget == TOWN.budget - bid and road.stock.timber == 6, "Market stocks and budgets")
	check(not TOWN.sell(bag, "market/greenmere_road/0/0", town, false), "No sale of unowned goods")
	check(ROAD.record(markets, 6).stock.timber == 6 and ROAD.record(markets, 7).stock.timber == 7, "Seven-day restock")
	var counts := {}
	for owner in ["human", "goblin", "dwarf"]:
		var distribution := {}
		for i in 7000:
			var id: String = POOL.roll("Test", owner, "chest", i).get("id", "none")
			distribution[id] = distribution.get(id, 0) + 1
		counts[owner] = distribution
		check(distribution.size() == 5, "Every active treasure must be available to every culture")
	check(counts.human.gold > counts.human.ruby and counts.goblin.ruby > counts.goblin.emerald
		and counts.dwarf.emerald > counts.dwarf.ruby, "Cultural treasure weights")
	print("Cultural chest rolls: ", counts)
	bag.add(catalog.item("last_breath", 2, "breaths", "Test"))
	check(bag.set_fortune("breaths") and bag.items[bag.index_of("breaths")].amount == 1, "Reserve exactly one")
	check(ValFortune.prevent_death(bag, 0, 100) == 21 and ValFortune.prevent_death(bag, 0, 100) == 0, "One fatal guard")
	check(bag.items[bag.index_of("breaths")].amount == 1, "No auto refill")
	bag.add(catalog.item("fates_favor", 2, "favor", "Test"))
	check(bag.set_fortune("favor"), "Equip discovery item")
	game.economy.markets = markets
	var base: Vector2i = game.FORTUNE.chance(game.economy)
	check(base == Vector2i(1, 7), "Base chance")
	var cave: Dictionary = game.FORTUNE.discover(game.economy, bag, "cave", 42).duplicate()
	check(bag.fortune_slot.is_empty() and bag.items[bag.index_of("favor")].amount == 1, "Discovery consumes one item")
	for i in 25:
		game.record_fortune_encounter(str(i))
	game.record_fortune_encounter("0")
	check(game.economy.stagnation == 25 and game.FORTUNE.chance(game.economy, 70) == Vector2i(4, 7), "Count once; cap")
	bag.unequip("weapon")
	check(game.economy.stagnation == 25, "Unequipping cannot gain Fortune")
	check(bag.set_fortune("favor"), "Equip second copy")
	var saved := bag.snapshot()
	var slot: int = game.active_slot
	check(game.save_playtest() == OK and game.load_playtest(slot) == OK, "Save/load")
	check(bag.snapshot() == saved and game.economy.markets.greenmere_square.budget == TOWN.budget - bid, "Economy snapshot")
	check(game.FORTUNE.discover(game.economy, bag, "cave", 999) == cave and not bag.fortune_slot.is_empty(), "No rerolls or repeat perk consumption")
	game.record_gear({"kind": "equipment", "id": "thorn_axe", "stats": {"damage": 12}})
	check(game.economy.stagnation == 0, "A compatible upgrade resets Fortune")
	await _check_world(game)
	if errors.is_empty():
		print("ECONOMY SMOKE PASS")
	else:
		for message in errors:
			push_error(message)
	quit(0 if errors.is_empty() else 1)

func _check_world(game: Node) -> void:
	game.travel_to(game.ARENA)
	await scene_changed
	var arena := current_scene
	arena._open_chest()
	await process_frame
	var resolved: Dictionary = game.economy.treasure_sources
	check(resolved.has("arena/chest"), "Persist resolved chest")
	var chest: Array = resolved["arena/chest"].duplicate(true)
	var gold: Dictionary = chest.back()
	check(game.loot_inventory.add(gold), "Claim physical chest record")
	arena._open_chest()
	check(resolved["arena/chest"] == chest and not game.loot_inventory.add(gold), "Cannot duplicate chest rewards")
	game.travel_to(game.SETTLEMENT)
	await scene_changed
	var settlement := current_scene
	settlement.speak(settlement.handcrafted[1])
	await process_frame
	check(settlement.conversation.visible, "Merchant dialogue opens")
	var merchant: ValNpcProfile = settlement.merchant
	check(merchant.market == TOWN, "Merchant profile uses the regional market")
	settlement.conversation.close()
	game.travel_to(game.TRAVEL, "A")
	await scene_changed
	var region := current_scene
	var cave_record := {}
	var cave_node: Node2D
	for node in region.interactables:
		var record: Dictionary = region.interactables[node]
		if record.rule.fortune_cave:
			cave_node = node
			cave_record = record
			break
	check(cave_node != null, "Seed 42017 has a reachable Greenmere cave")
	if cave_node == null:
		return
	var cave_id: String = region._cave_id(cave_record)
	game.economy.caves[cave_id] = {"extraordinary": true, "seed": 77, "claimed": false}
	check(not region._inspect_cave(cave_record, cave_node.global_position), "Extraordinary cave requires defeating a guardian")
	var guardian: Node2D
	for actor in region.actors:
		if region.actors[actor] == cave_record:
			guardian = actor
			break
	check(guardian != null, "Cave wakes a guardian")
	if guardian != null:
		guardian.get_node("Hurtbox").take_damage(guardian.health)
		await process_frame
		check(region._inspect_cave(cave_record, cave_node.global_position), "Defeated guardian unlocks cave")
		check(game.economy.caves[cave_id].claimed, "Cave claim committed")
	await process_frame
	current_scene.queue_free()
	await process_frame
