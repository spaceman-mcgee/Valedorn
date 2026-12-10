extends SceneTree

const REGION := "res://world/travel/greenmere/greenmere_road.tscn"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("GameState")
	for class_name_value in ["Warrior", "Ranger", "Magister", "Hierophant"]:
		game.start_new_game({"name": "Road Tester", "class_id": class_name_value})
		if change_scene_to_file(REGION) != OK:
			fail("Region could not load")
			return
		await scene_changed
		if current_scene.entry.active_class != class_name_value or get_nodes_in_group("player").size() != 1:
			fail("Travel region did not spawn the selected class")
			return
	var region := current_scene
	var protected: Dictionary = region.verge.duplicate()
	for cell in region.road:
		protected[cell] = true
	var generator: Variant = region.generator
	var original_terrain: Dictionary = generator.terrain.duplicate()
	var original_population: Array = region.population.duplicate()
	var unique: Dictionary
	var resource: Dictionary
	var occupied := {}
	var actors := 0
	for record in original_population:
		if occupied.has(record.cell) or protected.has(record.cell) or not generator.distances.has(record.cell):
			fail("Invalid, overlapping or inaccessible site")
			return
		occupied[record.cell] = record.id
		if record.rule.id == &"unique":
			unique = record
		if record.rule.id == &"herbs":
			resource = record
		if record.rule.is_actor():
			actors += 1
		for other in original_population:
			if other.id == record.id:
				continue
			var spacing := maxi(record.rule.spacing, other.rule.spacing)
			if record.cell.distance_squared_to(other.cell) < spacing * spacing:
				fail("Placement violated minimum spacing")
				return
	for cell in generator.terrain:
		if protected.has(cell):
			fail("Generated terrain overlaps authored mask")
			return
	if unique.is_empty() or resource.is_empty() or actors == 0 or generator.blocks.size() <= region.authored_blocks.size():
		fail("Prototype seed is missing treasure, harvestables, enemies or natural blockers")
		return
	await physics_frame
	await process_frame
	var road_middle: Vector2 = region.cell_center(region.road[region.road.size() / 2])
	var query := PhysicsPointQueryParameters2D.new()
	query.position = road_middle
	query.collision_mask = 1
	if not region.get_world_2d().direct_space_state.intersect_point(query).is_empty():
		fail("Expected an open road midpoint")
		return
	for node in region.actors:
		var record: Dictionary = region.actors[node]
		if node.max_health != 70 + (record.difficulty - 1) * region.profile.health_per_difficulty:
			fail("Enemy health did not follow regional difficulty")
			return
	for record in [unique, resource]:
		for node in region.interactables:
			if region.interactables[node].id == record.id:
				region.entry.active_player.global_position = node.global_position
				region._interact()
				break
	if not region.state.discoveries.has(unique.id) or not region.state.consumed.has(resource.id):
		fail("Acquisition was not recorded")
		return

	change_scene_to_file("res://world/game_world/game_world.tscn")
	await scene_changed
	var enter := InputEventKey.new()
	enter.keycode = KEY_F8
	enter.pressed = true
	current_scene._unhandled_key_input(enter)
	await scene_changed
	region = current_scene
	if region.generator.terrain != original_terrain or region.population != original_population:
		fail("Reentry changed the geography or spawn plan")
		return
	for record in region.interactables.values():
		if record.id in [unique.id, resource.id]:
			fail("Consumed item respawned on reentry")
			return
	await create_timer(0.35).timeout
	var collectible := false
	for drop in region.world_loot.get_children():
		if drop.item.get("id") == "woodland_relic":
			collectible = true
	if not collectible:
		fail("Unclaimed unique chest loot did not survive reentry")
		return
	if region.debug.visible:
		fail("Debug tools were visible by default")
		return
	var toggle := InputEventKey.new()
	toggle.keycode = KEY_F9
	toggle.pressed = true
	region._unhandled_key_input(toggle)
	if not region.debug.visible:
		fail("Debug tools did not open")
		return
	for day in range(6):
		region._debug_input(KEY_Y)
	if region.population != original_population or region.state.consumed.is_empty():
		fail("Population refreshed before seven days")
		return
	region._debug_input(KEY_Y)
	if region.generator.terrain != original_terrain or region.population == original_population or not region.state.consumed.is_empty() or not region.state.discoveries.has(unique.id):
		fail("Seven-day refresh did not preserve geography and unique treasure")
		return
	region._debug_input(KEY_U)
	var rare := false
	for record in region.actors.values():
		if record.rule.rare:
			rare = true
	if not rare:
		fail("No rare encounter was forced")
		return
	print("PASS travel: four classes, masks, eligible sites, loot, reentry, seven-day refresh, rare encounter")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
