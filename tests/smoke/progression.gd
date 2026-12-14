extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("GameState")
	if game.create_character({"name": "First Scout", "class_id": "Warrior", "hair_color": "Silver"}) != OK:
		fail("First save slot was not created")
		return
	var first: int = game.active_slot
	game.travel_to(game.ARENA)
	await scene_changed
	var player := get_first_node_in_group("player")
	var progression := player.get_node("Progression")
	progression.gain_xp(5000)
	if progression.level != 10 or progression.experience != progression.xp_required() * 2 or game.rank_barrier(10).is_empty():
		fail("Wayfarer cap or limited XP bank failed")
		return
	if not game.accomplish("boss", "greenfold_warden", 0) or game.accomplish("boss", "greenfold_warden", 0):
		fail("Boss accomplishment was not unique")
		return
	if game.rank_definition().name != "Adventurer" or progression.level <= 10:
		fail("Boss milestone did not unlock and release banked XP")
		return
	player.health = 81
	player.energy = 64.0
	game.add_reputation("greenmere", 7)
	game.checkpoints["greenfold"] = 5
	game.travel_to(game.TRAVEL, "B")
	await scene_changed
	player = get_first_node_in_group("player")
	if get_nodes_in_group("player").size() != 1 or player.health != 81 or player.global_position != current_scene.cell_center(current_scene.gates[1]):
		fail("Travel did not restore player state or the paired spawn")
		return
	if game.save_playtest() != OK:
		fail("First character save failed")
		return
	if game.create_character({"name": "Second Scout", "class_id": "Ranger"}) != OK or game.active_slot == first:
		fail("New game overwrote an existing slot")
		return
	if game.load_playtest(first) != OK or game.character_data.name != "First Scout" or game.reputation.get("greenmere") != 7:
		fail("First slot did not restore its own records")
		return
	if game.resume_character() != OK:
		fail("Saved travel region could not resume")
		return
	await scene_changed
	player = get_first_node_in_group("player")
	if current_scene.scene_file_path != game.TRAVEL or player.health != 81 or game.rank_definition().name != "Adventurer" or game.checkpoints.greenfold != 5:
		fail("Save did not restore persistent progression or location")
		return
	print("PASS progression: rank cap, XP bank, milestone, paired spawn, separate slots and continue")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
