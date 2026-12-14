extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("GameState")
	if game.create_character({"name": "Moss Scout", "class_id": "Ranger"}) != OK:
		fail("Could not create the slice character")
		return
	if game.loot_inventory.equipped.get("weapon") != "starter/whisper_bow":
		fail("Ranger did not receive a compatible starter")
		return
	game.travel_to(game.SETTLEMENT)
	await scene_changed
	var town := current_scene
	town.speak(town.handcrafted[0])
	await process_frame
	if not paused or not town.conversation.visible:
		fail("Dialogue did not pause gameplay")
		return
	for requested in ["woodland_watch", "road_patrol"]:
		while town.conversation.last_line != null and town.conversation.last_line.responses.is_empty():
			town.conversation._advance(town.conversation.last_line.next_id)
			await process_frame
		for response in town.conversation.last_line.responses:
			if response.get_tag_value("accept") == requested:
				town.conversation._choose(response)
				break
		await process_frame
	town.conversation.close()
	if game.quests.size() != 2 or game.REPUTATION.price(14, 0) != 14:
		fail("Quest acceptance or baseline prices failed")
		return
	game.travel_to(game.TRAVEL, "A")
	await scene_changed
	var map: Control = current_scene.make_local_map()
	current_scene.get_node("HUD").add_child(map)
	await process_frame
	map.queue_free()
	if game.quests.woodland_watch.counts[0] != 1:
		fail("Discovery did not advance the quest")
		return
	game.checkpoints["greenfold"] = 5
	game.travel_to(game.GREENFOLD, "forest_gate", true)
	await scene_changed
	var dungeon := current_scene
	if dungeon.layer != 5 or dungeon.boss_bar == null:
		fail("Layer-five checkpoint did not offer the Warden")
		return
	for enemy in dungeon.enemies.get_children():
		enemy.take_damage(enemy.health)
	if not game.QUEST_BOOK.ready_to_turn_in(game, "woodland_watch") or not game.QUEST_BOOK.ready_to_turn_in(game, "road_patrol"):
		fail("Live enemy and boss effects did not advance both quests")
		return
	game.travel_to(game.SETTLEMENT, "road")
	await scene_changed
	town = current_scene
	town.speak(town.handcrafted[0])
	await process_frame
	while town.conversation.last_line != null and town.conversation.last_line.responses.is_empty():
		town.conversation._advance(town.conversation.last_line.next_id)
		await process_frame
	for response in town.conversation.last_line.responses:
		if response.get_tag_value("complete") == "woodland_watch":
			town.conversation._choose(response)
			break
	town.conversation.close()
	if not game.quests.woodland_watch.complete or game.QUEST_BOOK.turn_in(game, "woodland_watch"):
		fail("Dialogue quest payout could not be completed exactly once")
		return
	var points: int = game.reputation.greenmere
	if game.REPUTATION.relationship(points) != "Trusted" or game.REPUTATION.price(14, points) >= 14:
		fail("Reputation did not unlock Rowan's discounted price")
		return
	var gold: int = game.loot_inventory.gold
	if game.save_playtest() != OK or game.load_playtest() != OK:
		fail("Slice save/load failed")
		return
	if not game.quests.woodland_watch.complete or game.loot_inventory.gold != gold or not game.achievements.has("boss:greenfold_warden"):
		fail("Quest, boss or reward data was lost on save/load")
		return
	game.resume_character()
	await scene_changed
	var player := get_first_node_in_group("player")
	player.take_damage(99999, Vector2.RIGHT)
	if player.health <= 0 or player.dodge_invulnerability_remaining <= 0.0:
		fail("Shared class respawn lacked health restoration or protection")
		return
	print("PASS vertical slice: starter, modal NPC, simultaneous quests, road discovery, live Warden, reputation, save and respawn")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
