extends SceneTree

const CHEST := preload("res://data/loot/woodland_chest.tres")

var errors: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(valid: bool, message: String) -> void:
	if not valid:
		errors.append(message)

func run() -> void:
	var game := root.get_node("GameState")
	var wallet := ValLootInventory.new()
	wallet.restore({"gold": 37})
	check(wallet.gold == 37 and wallet.bronze == 0 and wallet.silver == 0, "Legacy gold migrates 1:1")
	wallet.restore({"bronze": 2000})
	var item := ValTreasurePool.CATALOG.item("feather", 1, "test_purchase", "Lab")
	check(not wallet.add(item, {"gold": 20}) and wallet.equivalent_bronze() == 2000, "Cannot spend equivalent wealth")
	check(wallet.exchange("bronze", "silver", 200) and wallet.silver == 200 and wallet.bronze == 0, "Bronze to silver")
	check(wallet.exchange("silver", "gold", 20) and wallet.gold == 20 and wallet.equivalent_bronze() == 2000, "Silver to gold")
	check(wallet.add(item, {"gold": 20}) and wallet.gold == 0, "Manual exchange allows purchase")
	wallet.restore({"gold": 3, "silver": 4, "bronze": 237})
	var before := wallet.snapshot()
	check(not wallet.add(item, {"gold": 3, "silver": 5}) and not wallet.exchange("gold", "silver", 1)
		and not wallet.exchange("silver", "gold", -1) and wallet.snapshot() == before, "Failed operations are atomic")
	check(wallet.exchange("bronze", "silver", 23) and wallet.bronze == 7 and wallet.silver == 27, "Exchange keeps remainder")
	check(wallet.add(item, {"gold": 3, "silver": 5}) and wallet.silver == 22 and wallet.gold == 0, "Mixed price is exact")
	var random := RandomNumberGenerator.new()
	random.seed = 721
	var totals := {"bronze": 0, "silver": 0, "gold": 0}
	for index in 70000:
		totals[ValCoins.denomination(random)] += 1
	for id in totals:
		var target: int = {"bronze": 40000, "silver": 20000, "gold": 10000}[id]
		check(absi(totals[id] - target) < 650, "Seeded denomination distribution")
	print("CURRENCY ROLLS ", totals)
	var fixed := CHEST.duplicate() as ValLootTable
	fixed.fixed_coin = "gold"
	for seed_value in 100:
		var normal := ValLootService.generate(CHEST, "Lab", 3, "test", seed_value)
		var fixed_rewards := ValLootService.generate(fixed, "Lab", 3, "test", seed_value)
		check(normal.size() == fixed_rewards.size(), "Coin roll preserves reward count")
		for index in normal.size():
			var first := normal[index]
			var second := fixed_rewards[index]
			if first.kind == "coin":
				check(first.id in ValCoins.IDS and second.id == "gold" and first.uid == second.uid, "One denomination per coin reward")
			else:
				check(first == second, "Non-coin rewards unchanged by denomination processing")
	check(game.create_character({"name": "Currency Smoke", "class_id": "Warrior"}) == OK, "Create save")
	game.loot_inventory.change_coins({"gold": 8, "silver": 9, "bronze": 10})
	var slot: int = game.active_slot
	check(game.save_playtest() == OK and game.load_playtest(slot) == OK
		and game.loot_inventory.bronze == 10 and game.loot_inventory.silver == 9 and game.loot_inventory.gold == 8, "Save all balances")
	game.travel_to(game.SETTLEMENT)
	await scene_changed
	var town := current_scene
	town.speak(town.handcrafted[2])
	await process_frame
	var dialogue: Node = town.conversation
	for response in dialogue.last_line.responses:
		if response.get_tag_value("service") == "bank":
			dialogue._choose(response)
			break
	check(is_instance_valid(dialogue.bank) and dialogue.bank.visible and paused, "Bank opens through banker dialogue")
	if is_instance_valid(dialogue.bank):
		dialogue.bank._exchange(0, 1)
		check(game.loot_inventory.bronze == 0 and game.loot_inventory.silver == 10, "Bank session exchange")
		dialogue.bank.hide()
		dialogue.bank._release_pause()
	for id in ValCoins.IDS:
		var frames: SpriteFrames = ValTreasurePool.CATALOG.definitions[id].world_animation
		check(frames.get_frame_count(&"spin") == 8 and frames.get_animation_speed(&"spin") == 10.0, "Coin animation " + id)
		var drop: Node2D = load("res://systems/loot/world_drop.tscn").instantiate()
		drop.item = {"uid": "physical_" + id, "kind": "coin", "id": id, "amount": 7}
		drop.target = game.active_player.global_position
		drop.position = drop.target
		town.add_child(drop)
		check(is_equal_approx(drop.visual_scale, 0.5) and drop.pickup_radius == 28.0, "Independent pickup and visual scale")
		await create_timer(0.32).timeout
		var previous: int = game.loot_inventory.balance(id)
		check(drop.try_pickup(game.active_player, true) and game.loot_inventory.balance(id) == previous + 7, "Physical pickup " + id)
		check(not game.loot_inventory.add(drop.item), "Duplicate reward rejected")
		await process_frame
	var after_pickups: Dictionary = game.loot_inventory.snapshot()
	check(game.load_playtest(slot) == OK and game.loot_inventory.snapshot() == after_pickups,
		"Bank exchange and coin claims survive reload")
	check(not game.loot_inventory.add({"uid": "physical_bronze", "kind": "coin", "id": "bronze", "amount": 7}),
		"Reload cannot re-award a claimed coin")
	for error in errors:
		push_error(error)
	if errors.is_empty():
		print("PASS currency: distribution, coin art, independent prices, atomic exchange, banker, pickups and save migration")
	quit(0 if errors.is_empty() else 1)
