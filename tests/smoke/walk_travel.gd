extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("GameState")
	if game.create_character({"name": "Road walker", "class_id": "Warrior"}) != OK or game.load_playtest() != OK:
		fail("Could not reload the opening save")
		return
	if game.resume_character() != OK:
		fail("Could not continue from the opening road")
		return
	await scene_changed
	if not await walk_to(game.APPROACH, game.SETTLEMENT, Vector2(0, 42), "move_up"):
		return
	if get_first_node_in_group("player").global_position.distance_to(Vector2(0, 155)) > 12:
		fail("South entrance did not place the player inside Greenmere")
		return
	await physics_frame
	var query := PhysicsRayQueryParameters2D.create(Vector2(-300, 100), Vector2(-400, 100), 1)
	if get_first_node_in_group("player").get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		fail("Greenmere tree line had no collision")
		return
	if not await walk_to(game.SETTLEMENT, game.TRAVEL, Vector2(320, 0), "move_right"):
		return
	var east_gate: Vector2 = current_scene.cell_center(current_scene.gates[1])
	if not await walk_to(game.TRAVEL, game.GREENFOLD, east_gate, "move_right"):
		return
	game.travel_to(game.TRAVEL, "B")
	await scene_changed
	for frame in 10:
		await physics_frame
	if current_scene.scene_file_path != game.TRAVEL:
		fail("Returning to the eastern gate immediately triggered another scene change")
		return
	var west_gate: Vector2 = current_scene.cell_center(current_scene.gates[0])
	if not await walk_to(game.TRAVEL, game.SETTLEMENT, west_gate, "move_left"):
		return
	if not await walk_to(game.SETTLEMENT, game.SHOP, Vector2(-169, 45), "move_up"):
		return
	if not await walk_to(game.SHOP, game.SETTLEMENT, Vector2(0, 55), "move_down"):
		return
	if not await walk_to(game.SETTLEMENT, game.APPROACH, Vector2(0, 163), "move_down"):
		return
	print("PASS walk travel: opening save, town, tree collision, both road gates and Loose Ends")
	quit()

func walk_to(source: String, destination: String, start: Vector2, action: String) -> bool:
	if current_scene.scene_file_path != source:
		fail("Unexpected starting scene for walk transition")
		return false
	get_first_node_in_group("player").global_position = start
	Input.action_press(action)
	for frame in 90:
		await physics_frame
		if current_scene != null and current_scene.scene_file_path == destination:
			Input.action_release(action)
			return true
	Input.action_release(action)
	fail("Walking did not reach " + destination)
	return false

func fail(message: String) -> void:
	push_error(message)
	quit(1)
