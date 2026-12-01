extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var state := root.get_node("GameState")
	state.start_new_game({"name": "Dungeon Tester", "class_id": "Warrior", "hair_color": "Silver"})
	if change_scene_to_file("res://world/dungeons/dungeon.tscn") != OK:
		fail("Dungeon could not load")
		return
	await scene_changed
	var rooms := current_scene.get_node("Rooms")
	var actors := current_scene.get_node("Actors")
	if rooms.get_child_count() != 5 or actors.get_child_count() != 5:
		fail("Expected five rooms, four guardians, and one player entry")
		return
	var layout_generator := load("res://world/dungeons/dungeon_layout.gd")
	var cells: Array = layout_generator.generate(42017)
	if cells != layout_generator.generate(42017) or cells != layout_generator.generate(current_scene.dungeon_seed):
		fail("Dungeon layout is not deterministic")
		return
	var visited := [cells.front()]
	for cell in cells.slice(1):
		var connected := false
		for previous in visited:
			if abs(cell.x - previous.x) + abs(cell.y - previous.y) == 1:
				connected = true
				break
		if not connected or visited.has(cell):
			fail("Dungeon room is disconnected or reused")
			return
		visited.append(cell)
	for actor in actors.get_children():
		if actor.has_signal("defeated"):
			actor.take_damage(100)
	if not state.dungeon_completed or current_scene.remaining_guardians != 0:
		fail("Defeating all guardians did not complete the objective")
		return
	var equip := InputEventKey.new()
	equip.keycode = KEY_E
	equip.pressed = true
	current_scene._unhandled_key_input(equip)
	if state.damage_bonus() != 2:
		fail("Guardian Charm did not grant its equipped bonus")
		return
	if state.save_playtest() != OK:
		fail("Could not save test profile")
		return
	state.start_new_game({"name": "Reset", "class_id": "Ranger"})
	if state.load_playtest() != OK or state.damage_bonus() != 2 or state.character_data.hair_color != "Silver":
		fail("Save round trip did not restore equipment and appearance data")
		return
	print("PASS dungeon layout, objective, equipment, and save round trip")
	quit()

func fail(reason: String) -> void:
	push_error(reason)
	quit(1)
