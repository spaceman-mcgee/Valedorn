extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("GameState")
	game.start_new_game({"name": "Fate Tester", "class_id": "Warrior"})
	var inventory: ValLootInventory = game.loot_inventory
	var table: ValLootTable = load("res://data/loot/woodland_chest.tres")
	var knot := ValLootService.make_knot(table, "rare", "Greenfold", 7, "test/knot", 77, true)
	if not inventory.add(knot):
		fail("Knot acquisition failed")
		return
	var before := inventory.snapshot()
	if not ValFateweaverService.unravel(inventory, knot.uid).has("error") or inventory.snapshot() != before:
		fail("Unaffordable identification changed inventory")
		return
	inventory.gold = 100
	before = inventory.snapshot()
	if not ValFateweaverService.unravel(inventory, knot.uid, "Invalid").has("error") or inventory.snapshot() != before:
		fail("Invalid guiding choice changed inventory")
		return
	inventory.capacity = 1
	var expected := ValLootService.realize(knot, "Melee weapons")
	if expected != ValLootService.realize(knot, "Melee weapons"):
		fail("Seeded item generation varied")
		return
	var result := ValFateweaverService.unravel(inventory, knot.uid, "Melee weapons")
	if result != expected or result.rarity != "rare" or not result.perfect or inventory.gold != 65 or inventory.items.size() != 1:
		fail("Guide Fate did not atomically replace the knot and charge the expected fee")
		return
	if not ValFateweaverService.unravel(inventory, knot.uid).has("error") or inventory.add(knot):
		fail("Knot yielded a duplicate reward")
		return
	var definition: Dictionary = ValLootService.CATALOG.equipment[result.id]
	for attribute in result.attributes:
		if result.attributes[attribute] != definition.attributes[attribute].y + 2:
			fail("Perfect Knot attribute was not maximum")
			return
	if inventory.equip(result.uid, "Ranger") or not inventory.equip(result.uid, "Warrior") or game.damage_bonus() <= 0:
		fail("Class equipment or stat application failed")
		return
	inventory.unequip("weapon")
	if game.damage_bonus() != 0:
		fail("Unequipping did not remove the effect")
		return
	inventory.equip(result.uid, "Warrior")
	inventory.capacity = 24
	var second := ValLootService.make_knot(table, "common", "Greenmere", 2, "test/second", 14, false)
	inventory.add(second)
	if game.save_playtest() != OK:
		fail("Saving inventory failed")
		return
	inventory.restore({})
	if game.load_playtest() != OK or game.damage_bonus() <= 0 or inventory.items[1] != second:
		fail("Save did not restore equipped gear and identification seed")
		return
	if ValFateweaverService.bulk(inventory).size() != 1 or inventory.gold != 58:
		fail("Bulk Trust Fate did not charge and replace the remaining knot")
		return

	change_scene_to_file("res://world/game_world/game_world.tscn")
	await scene_changed
	var arena := current_scene
	var player := get_first_node_in_group("player") as Node2D
	var opponent := arena.get_node("Hobgoblin")
	opponent.global_position = player.global_position + Vector2(42, 0)
	opponent.set_physics_process(false)
	await physics_frame
	await physics_frame
	player.set("aim_direction", Vector2.RIGHT)
	player.call("_start_attack")
	await create_timer(0.35).timeout
	if opponent.health != 70 - 10 - game.damage_bonus():
		fail("Warrior sword hit did not apply the equipped damage bonus")
		return
	opponent.global_position = Vector2(620, 350)
	player.global_position = arena.get_node("LootChest").global_position
	var interact := InputEventKey.new()
	interact.keycode = KEY_E
	interact.pressed = true
	arena._unhandled_key_input(interact)
	await create_timer(0.4).timeout
	var found_knot := false
	for item in inventory.items:
		if item.kind == "knot" and item.origin == "Training Arena":
			found_knot = true
	for drop in arena.world_loot.get_children():
		if drop.item.kind == "knot":
			found_knot = true
	if not found_knot:
		fail("Arena chest did not create physical Fateknot loot")
		return
	inventory.capacity = inventory.items.size()
	var drop_item := ValLootService.make_knot(table, "common", "Test", 1, "test/physical", 7, false)
	arena.world_loot.scatter([drop_item], player.global_position, 80.0, true)
	await create_timer(0.4).timeout
	var physical: Node2D
	for drop in arena.world_loot.get_children():
		if drop.item.uid == drop_item.uid:
			physical = drop
	if physical == null or physical.try_pickup(player, true):
		fail("Full inventory removed a physical drop")
		return
	inventory.capacity = 24
	if physical.try_pickup(player, false) or not physical.try_pickup(player, true):
		fail("Manual pickup did not respect pickup mode")
		return

	change_scene_to_file("res://world/dungeons/greenfold/greenfold.tscn")
	await scene_changed
	await physics_frame
	await process_frame
	var guardian := current_scene.get_node("Actors/Enemies").get_child(0)
	guardian.loot_table = load("res://data/loot/arena_chest.tres")
	var before_guardians: int = current_scene.remaining_enemies
	guardian.get_node("Hurtbox").take_damage(guardian.health)
	await process_frame
	var guardian_knots: Array = current_scene.world_loot.get_children().filter(
		func(drop: Node): return drop.item.kind == "knot")
	if current_scene.remaining_enemies != before_guardians - 1 or guardian_knots.size() != 1:
		fail("Greenfold's normal enemy damage receiver did not spawn loot and advance the objective")
		return
	if guardian_knots[0].item.origin != "Greenfold":
		fail("Dungeon Fateknot did not record its origin")
		return

	change_scene_to_file("res://ui/loot/loose_ends.tscn")
	await scene_changed
	var panel := current_scene.get_node("LootInventory")
	panel.open_shop("Loose Ends", "Every thread leads somewhere, traveler.")
	if not paused or not panel.panel.visible:
		fail("Fateweaver interface did not open")
		return
	inventory.restore({"gold": 5, "items": [
		{"uid": "sell/common", "kind": "equipment", "id": "briar_blade", "name": "Spare blade", "origin": "Test", "rarity": "common"},
		{"uid": "sell/rare", "kind": "equipment", "id": "briar_blade", "name": "Spare bow", "origin": "Test", "rarity": "rare"},
		{"uid": "keep/locked", "kind": "equipment", "id": "briar_blade", "name": "Locked gear", "origin": "Test", "rarity": "rare", "locked": true},
		{"uid": "keep/protected", "kind": "equipment", "id": "briar_blade", "name": "Starter gear", "origin": "Test", "rarity": "common", "protected": true},
		{"uid": "keep/equipped", "kind": "equipment", "id": "briar_blade", "name": "Equipped gear", "origin": "Test", "rarity": "rare"},
		{"uid": "keep/material", "kind": "material", "name": "Ore", "origin": "Test", "amount": 2}],
		"equipped": {"weapon": "keep/equipped"}})
	panel.item_filter.select(3)
	panel._refresh()
	panel.sell_all_button.pressed.emit()
	if not panel.sell_all_dialog.visible or inventory.gold != 5 or inventory.items.size() != 6:
		fail("Sell All altered the bag before confirmation")
		return
	panel.sell_all_dialog.hide()
	panel.sell_all_dialog.canceled.emit()
	if not panel.quoted_prices.is_empty() or inventory.gold != 5:
		fail("Canceling the bulk sale changed the inventory")
		return
	panel.sell_all_button.pressed.emit()
	inventory.toggle_lock("sell/common")
	panel.sell_all_dialog.hide()
	panel.sell_all_dialog.confirmed.emit()
	if inventory.gold != 5 or inventory.items.size() != 6:
		fail("Bulk sale accepted a stale quote")
		return
	inventory.toggle_lock("sell/common")
	panel.sell_all_button.pressed.emit()
	panel.sell_all_dialog.hide()
	panel.sell_all_dialog.confirmed.emit()
	if inventory.gold != 18 or inventory.items.size() != 4 or not panel.sell_all_button.disabled:
		fail("Bulk sale did not preserve exempt items and pay standard prices")
		return
	print("PASS Loose Ends: bulk sale confirmation, stale quote, filters and protected gear")
	for uid in ["keep/locked", "keep/protected", "keep/equipped"]:
		if inventory.discard(uid):
			fail("Discard removed protected gear")
			return
	inventory.capacity = inventory.items.size()
	if inventory.add({"uid": "test/new_loot", "kind": "material", "id": "new_loot", "name": "New loot", "origin": "Test", "amount": 1}):
		fail("Expected the inventory to be full before discarding")
		return
	panel.item_list.select(0)
	panel.item_list.item_selected.emit(0)
	panel.discard_button.pressed.emit()
	if not panel.discard_dialog.visible or inventory.items.size() != 4:
		fail("Discard did not prompt before removing a stack")
		return
	panel.discard_dialog.hide()
	panel.discard_dialog.confirmed.emit()
	if inventory.index_of("keep/material") >= 0 or not inventory.add({"uid": "test/new_loot", "kind": "material", "id": "new_loot", "name": "New loot", "origin": "Test", "amount": 1}):
		fail("Discard did not free a slot for new loot")
		return
	print("PASS inventory: confirmed discard frees a slot and preserves exempt gear")
	panel.close()
	print("PASS Fateknots: seeded rarity, Perfect rolls, transactions, stats, save, bulk, physical pickup, shop")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
