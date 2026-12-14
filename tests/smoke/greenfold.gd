extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var generator := load("res://world/dungeons/branching_layout.gd")
	var rules := load("res://world/dungeons/greenfold/greenfold_rules.gd")
	for seed_value in [-17, 0, 42017, 934814]:
		for depth in range(1, 51):
			var count: int = rules.area_count(depth)
			var layout = generator.generate(seed_value, depth, count)
			var repeat_layout = generator.generate(seed_value, depth, count)
			if layout.cells != repeat_layout.cells or layout.exit_cell != repeat_layout.exit_cell:
				fail("Seeded layout varied between runs")
				return
			var visited: Array[Vector2i] = [Vector2i.ZERO]
			var cursor := 0
			while cursor < visited.size():
				var cell := visited[cursor]
				for door in layout.doors_at(cell):
					var neighbor: Vector2i = cell + door
					if not layout.doors_at(neighbor).has(-door):
						fail("Door has no matching opening")
						return
					if not visited.has(neighbor):
						visited.append(neighbor)
				cursor += 1
			if visited.size() != count or not visited.has(layout.exit_cell) or layout.exit_cell == Vector2i.ZERO:
				fail("Layer has overlapping or unreachable areas")
				return

	if generator.generate(42017, 1, 4).cells == generator.generate(934814, 1, 4).cells:
		fail("Expected the two sample seeds to generate different layouts")
		return

	root.get_node("GameState").start_new_game({"name": "Greenfold Tester", "class_id": "Warrior"})
	if change_scene_to_file("res://world/dungeons/greenfold/greenfold.tscn") != OK:
		fail("Greenfold could not load")
		return
	await scene_changed
	var dungeon := current_scene
	await physics_frame
	await process_frame
	var space: PhysicsDirectSpaceState2D = dungeon.get_world_2d().direct_space_state
	var first_layout = generator.generate(dungeon.run_seed, 1, 4)
	for direction in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		var center := Vector2(192, 128)
		var seam := center + center * Vector2(direction)
		var offset := Vector2(direction) * 12.0
		var crossing := PhysicsRayQueryParameters2D.create(seam - offset, seam + offset, 1)
		if space.intersect_ray(crossing).is_empty() != first_layout.doors_at(Vector2i.ZERO).has(direction):
			fail("Physical walls do not match the generated connections")
			return
	var player := get_first_node_in_group("player")
	var previous_hp := 0
	var previous_damage := 0
	var interact := InputEventKey.new()
	interact.keycode = KEY_E
	interact.pressed = true
	for depth in range(1, 51):
		if dungeon.layer != depth or dungeon.checkpoint_layer != maxi(1, depth - depth % 5):
			fail("Unexpected layer or checkpoint")
			return
		if player != get_first_node_in_group("player") or player.get("spawn_position") != player.global_position:
			fail("Player was replaced or respawn anchor was lost")
			return
		var enemies := dungeon.get_node("Actors/Enemies").get_children()
		if enemies[0].health <= previous_hp or enemies[0].attack_damage < previous_damage:
			fail("Enemy difficulty regressed")
			return
		previous_hp = enemies[0].health
		previous_damage = enemies[0].attack_damage
		var exit_marker: Label = dungeon.trail_exit
		player.global_position = exit_marker.global_position + exit_marker.size / 2.0
		dungeon._unhandled_key_input(interact)
		if dungeon.layer != depth or dungeon.completed:
			fail("Progression unlocked before clearing the layer")
			return
		for enemy in enemies:
			enemy.take_damage(enemy.health)
		dungeon._unhandled_key_input(interact)
		await process_frame
	if not dungeon.completed or dungeon.layer != 50:
		fail("Final layer did not complete the dungeon")
		return
	var retry := InputEventKey.new()
	retry.keycode = KEY_R
	retry.pressed = true
	dungeon._unhandled_key_input(retry)
	if dungeon.completed or dungeon.layer != 50 or dungeon.remaining_enemies != 7:
		fail("Checkpoint restart did not restore encounters")
		return
	print("PASS Greenfold: 200 layouts, 50 live layers, checkpoints, scaling, and completion")
	quit()

func fail(reason: String) -> void:
	push_error(reason)
	quit(1)
