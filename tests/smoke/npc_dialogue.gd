extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("GameState")
	if game.create_character({"name": "Dialogue Tester", "class_id": "Ranger", "hair_style": "Braided"}) != OK:
		fail("Could not create isolated dialogue save")
		return
	var appearance: Dictionary = game.character_data.duplicate(true)
	game.travel_to(game.SETTLEMENT)
	await scene_changed
	await physics_frame
	await physics_frame
	var town := current_scene
	var population: Node = town.population
	if town.handcrafted.size() != 3 or population.residents.is_empty() or game.character_data != appearance:
		fail("Missing authored or generated population, or NPC generation changed the player")
		return
	for actor in population.residents.values():
		if not actor.movement_bounds.has_point(actor.position) or actor.is_in_group("player") or actor.rig.body != actor.body:
			fail("NPC spawned outside approved ground or did not use a lightweight shared rig")
			return
		var query := PhysicsPointQueryParameters2D.new()
		query.position = actor.global_position
		query.collision_mask = 1
		if not actor.get_world_2d().direct_space_state.intersect_point(query, 1).is_empty():
			fail("Population spawned inside a solid")
			return

	var stable: Array = population.state.residents.duplicate(true)
	var visitors: Array = population.state.visitors.duplicate(true)
	var speaker: Node2D = population.residents.values()[0]
	var identity: Dictionary = speaker.identity
	var base: String = population.select_topic("rumor", identity)
	if base == "warden_defeated" or base.is_empty():
		fail("Uncompleted boss was leaked in ambient rumors")
		return
	game.achievements["boss:greenfold_warden"] = true
	if population.select_topic("rumor", identity) != "warden_defeated" or population.select_topic("rumor", identity) != "fallback":
		fail("Post-boss once-only rumor or fallback did not work")
		return
	game.reputation.greenmere = 14
	game.rank_index = 1
	if population.select_topic("rumor", identity) != "veteran":
		fail("Rank and reputation did not unlock contextual rumors")
		return
	town.speak(speaker)
	await process_frame
	var talk: Window = town.conversation
	if not paused or talk.last_line == null or not talk.last_line.text.contains("Dialogue Tester"):
		fail("Trusted dialogue did not resolve the dynamic player name")
		return
	if talk.begin(population.profile.rolodex.dialogue_file, "start", identity):
		fail("Concurrent dialogue opened")
		return
	talk.close()
	if paused:
		fail("Closing conversation left gameplay paused")
		return

	game.loot_inventory.gold = 20
	town.speak(town.handcrafted[1])
	await process_frame
	for response in town.conversation.last_line.responses:
		if response.get_tag_value("service") == "tonic":
			town.conversation._choose(response)
			break
	town.conversation.close()
	if game.loot_inventory.gold != 9:
		fail("Trusted merchant dialogue did not charge the existing discounted price")
		return

	var fallback_actor := load("res://world/npcs/ambient_npc.gd").new() as Node2D
	fallback_actor.identity = {"appearance": {"body": "res://missing_body.tres", "held": "res://missing_weapon.tres"}}
	town.add_child(fallback_actor)
	if fallback_actor.body.sprite_frames == null or fallback_actor.cosmetic != null:
		fail("Missing NPC assets did not fall back to the shared body and empty hands")
		return
	fallback_actor.queue_free()

	game.world_day = 7
	game.game_event.emit("day", {"day": 7})
	if population.state.residents != stable or population.state.visitors == visitors:
		fail("Visitor refresh reset permanent residents or did not replace visitors")
		return
	if game.save_playtest() != OK or game.load_playtest() != OK or game.resume_character() != OK:
		fail("NPC save reload failed")
		return
	await scene_changed
	await physics_frame
	await physics_frame
	population = current_scene.population
	if population.state.residents != stable or not population.state.heard.has("warden_news") or game.character_data != appearance:
		fail("Resident identities or rumor history changed after save/reentry")
		return

	for count in [10, 25, 50, 100]:
		population.refresh(-1, count)
		print("NPC generation target %d: placed %d in %.2f ms (headless)" % [
			count, population.residents.size(), population.generation_usec / 1000.0])
		if population.residents.size() != count:
			fail("Not enough safe spawn positions for the test target")
			return

	game.travel_to(game.SHOP)
	await scene_changed
	var merriwick := current_scene.get_node("Merriwick")
	var event := InputEventKey.new()
	event.keycode = KEY_E
	event.pressed = true
	merriwick._unhandled_key_input(event)
	await process_frame
	var menu: Window = merriwick.conversation
	for response in menu.last_line.responses:
		if response.get_tag_value("service") == "fateweaver":
			menu._choose(response)
			break
	if menu.visible or not current_scene.get_node("LootInventory").panel.visible:
		fail("Merriwick's dialogue did not hand off to the original Fateweaver UI")
		return
	current_scene.get_node("LootInventory").close()
	print("PASS NPCs: authored services, dynamic dialogue, persistence, rumors, safe spawn and pause ownership")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
