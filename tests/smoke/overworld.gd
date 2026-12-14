extends SceneTree

const GEOGRAPHY := preload("res://tests/overworld/sample_geography.tres")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var sampler := ValOverworldSampler.new()
	var standard := GEOGRAPHY.route("west", "north", GEOGRAPHY.world_size(1))
	if standard.get("settlements", []) != ["west", "east", "north"]:
		fail("Road graph did not follow the connecting roads")
		return
	for preset in [0, 1, 2]:
		sampler.configure(GEOGRAPHY, preset)
		var route := GEOGRAPHY.route("west", "north", sampler.size)
		var scale := sampler.size.x / GEOGRAPHY.standard_size.x
		if not is_equal_approx(route.pixels, standard.pixels * scale):
			fail("Preset changed normalized geography")
			return
		var bridge_cell := Vector2i.ZERO
		var bridges := 0
		for road in GEOGRAPHY.roads:
			var points := GEOGRAPHY.road_points(road, sampler.size)
			for index in range(1, points.size()):
				var steps := ceili(points[index - 1].distance_to(points[index]) / 16.0)
				for step in range(steps + 1):
					var point := points[index - 1].lerp(points[index], float(step) / steps)
					var material := sampler.sample(Vector2i((point / 32).floor()))
					if sampler.blocked(material):
						fail("Road center crosses a solid cell")
						return
					if material == "bridge":
						bridges += 1
						bridge_cell = Vector2i((point / 32).floor())
		if bridges == 0 or sampler.sample(Vector2i.ZERO) != "ocean":
			fail("Expected a bridge and an ocean boundary")
			return
		var restricted := GEOGRAPHY.duplicate(true) as ValOverworldGeography
		restricted.roads[0].erase("crossings")
		sampler.configure(restricted, preset)
		if sampler.sample(bridge_cell) != "blocked_river":
			fail("A road without crossing permission opened a river")
			return
		if GEOGRAPHY.region_at(GEOGRAPHY.anchor("west", sampler.size), sampler.size) != "Western Test Lowlands":
			fail("Settlement coordinates do not resolve to the expected region")
			return
		print("FIXTURE preset %d bounds %s, west–north %.1f px" % [preset, sampler.size, route.pixels])

	change_scene_to_file("res://tests/overworld/blockout_lab.tscn")
	await scene_changed
	var lab := current_scene
	var player: Node2D = lab.entry.active_player
	var stream: ValOverworldStreamer = lab.streamer
	var start: Vector2 = player.global_position
	var start_chunk := stream.chunk_at(start)
	var start_health: int = player.health
	var roads: PackedVector2Array = GEOGRAPHY.road_points(GEOGRAPHY.roads[0], stream.sampler.size)
	var goal := roads[0].lerp(roads[1], 0.65)
	var heading := start.direction_to(goal)
	Input.action_press("move_right", heading.x)
	Input.action_press("move_down", heading.y)
	var elapsed_ms := Time.get_ticks_msec()
	while player.global_position.x < goal.x and Time.get_ticks_msec() - elapsed_ms < 12000:
		await physics_frame
		if not stream.loaded.has(stream.chunk_at(player.global_position)):
			Input.action_release("move_right")
			Input.action_release("move_down")
			fail("Player reached unloaded terrain")
			return
	Input.action_release("move_right")
	Input.action_release("move_down")
	if current_scene != lab or stream.anchor != player or player.health != start_health \
			or stream.chunk_at(player.global_position) == start_chunk or player.global_position.x < goal.x:
		fail("Player failed to cross a chunk seam by walking")
		return
	var map_pixel: Vector2 = lab.map.map_point(player.global_position)
	if not (map_pixel / lab.map.size).is_equal_approx(player.global_position / stream.sampler.size):
		fail("Map position differs from actual coordinates")
		return
	print("PASS overworld: %.0f px walked in %.2f s, %d chunks, %.2f ms max chunk build, %d nodes, %.1f MiB static memory" % [
		start.distance_to(player.global_position), (Time.get_ticks_msec() - elapsed_ms) / 1000.0,
		stream.loaded.size(), stream.max_build_usec / 1000.0, get_node_count(),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	var edge := float(stream.chunk_tiles * 32)
	var seam := Vector2((stream.chunk_at(player.global_position).x + 1) * edge - 8.0, player.global_position.y)
	player.global_position = seam
	await physics_frame
	player.heavy_charge_elapsed = player.heavy_full_charge
	player._release_heavy_attack(Vector2.RIGHT)
	await create_timer(0.30).timeout
	if not stream.loaded.has(stream.chunk_at(player.global_position)) \
			or stream.chunk_at(player.global_position) == stream.chunk_at(seam) or stream.anchor != player:
		fail("Heavy attack could not cross a preloaded chunk seam")
		return
	print("PASS overworld: Warrior lunge crossed a loaded seam")
	lab.selected = lab.place_ids.find("east")
	lab.timer_started = Time.get_ticks_msec()
	lab.previous = player.global_position
	lab._track_arrival(GEOGRAPHY.anchor("east", stream.sampler.size), 0.1)
	var measured: float = lab.walking_distance
	lab._track_arrival(player.global_position, 1.0)
	if lab.timer_finished <= 0 or measured <= 0.0 or lab.walking_distance != measured:
		fail("Arrival did not stop the measured trip")
		return
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
