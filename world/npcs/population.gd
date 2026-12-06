class_name ValNpcPopulation
extends Node2D

@export var profile: ValPopulationProfile
var state := {}
var residents := {}
var scan_remaining := 0.0
var active_count := 0
var generation_usec := 0

func _ready() -> void:
	if profile == null:
		set_process(false)
		return
	_use_region_state()
	GameState.game_event.connect(_on_event)
	_initialize.call_deferred()

func _use_region_state() -> void:
	if not GameState.populations.has(profile.region):
		GameState.populations[profile.region] = {"recent": {}, "heard": {}, "epoch": -1, "residents": [], "visitors": []}
	state = GameState.populations[profile.region]

func select_profile(replacement: ValPopulationProfile) -> void:
	if replacement == profile:
		return
	for actor in residents.values():
		actor.queue_free()
	residents.clear()
	profile = replacement
	_use_region_state()

func _initialize() -> void:
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	if is_inside_tree():
		refresh()

func _on_event(kind: String, _payload: Dictionary) -> void:
	if kind == "day":
		refresh()

func refresh(visitor_debug_epoch := -1, target_override := -1) -> void:
	var start := Time.get_ticks_usec()
	var count := profile.population_size() if target_override < 0 else target_override
	var resident_count := roundi(count * profile.resident_fraction)
	var epoch := floori(float(GameState.world_day) / maxi(1, profile.refresh_days))
	if visitor_debug_epoch >= 0:
		epoch = visitor_debug_epoch
	if state.residents.size() != resident_count:
		state.residents = _identities(resident_count, true, 0)
	if state.epoch != epoch or state.visitors.size() != count - resident_count:
		state.epoch = epoch
		state.visitors = _identities(count - resident_count, false, epoch)
	var desired := {}
	for record: Dictionary in state.residents + state.visitors:
		desired[record.id] = true
		if not residents.has(record.id):
			_spawn(record)
	for id in residents.keys():
		if not desired.has(id):
			residents[id].queue_free()
			residents.erase(id)
	generation_usec = Time.get_ticks_usec() - start

func _identities(count: int, permanent: bool, epoch: int) -> Array[Dictionary]:
	var batch: Array[Dictionary] = []
	if profile.movement_regions.is_empty():
		return batch
	for index in count:
		var id := "%s:%s:%d:%d" % [profile.region, "resident" if permanent else "visitor", epoch, index]
		var random := RandomNumberGenerator.new()
		random.seed = hash([GameState.world_seed, id])
		var occupation := str(ValNpcSelection.weighted(profile.occupations, random).get("name", "Traveler"))
		var name_value := _pick(profile.first_names, random, "Traveler") + " " + _pick(profile.surnames, random, "")
		batch.append({"id": id, "name": name_value.strip_edges(), "home": profile.region,
			"occupation": occupation, "personality": _pick(profile.personalities, random, "Quiet"),
			"appearance": profile.appearance_pool.generate(random, occupation, profile.region) if profile.appearance_pool != null else {},
			"permanent": permanent, "category": "Ambient", "seed": random.seed, "region_index": random.randi_range(0, profile.movement_regions.size() - 1),
			"dialogue": profile.rolodex.default_cue if profile.rolodex != null else "start"})
	return batch

func _pick(options: Array[String], random: RandomNumberGenerator, fallback: String) -> String:
	return options[random.randi_range(0, options.size() - 1)] if not options.is_empty() else fallback

func _spawn(data: Dictionary) -> void:
	if profile.movement_regions.is_empty():
		return
	var bounds := profile.movement_regions[posmod(data.region_index, profile.movement_regions.size())]
	var random := RandomNumberGenerator.new()
	random.seed = data.seed
	var point := Vector2.INF
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.collision_mask = 1
	for attempt in 16:
		var candidate := bounds.position + bounds.size * Vector2(random.randf(), random.randf())
		if attempt == 0 and data.has("spawn") and bounds.has_point(data.spawn):
			candidate = data.spawn
		query.transform = Transform2D(0.0, to_global(candidate))
		if not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			continue
		var clear := true
		for other: Node2D in residents.values():
			if other.position.distance_squared_to(candidate) < 12.0 ** 2:
				clear = false
				break
		if clear:
			point = candidate
			break
	if not point.is_finite():
		return
	var actor := ValAmbientNpc.new()
	data["spawn"] = point
	actor.identity = data
	actor.movement_bounds = bounds
	for idle in profile.idle_points:
		if bounds.has_point(idle):
			actor.idle_points.append(idle)
	for route in profile.walking_routes:
		var valid := not route.is_empty()
		for waypoint in route:
			valid = valid and bounds.has_point(waypoint)
		if valid:
			actor.route = route
			break
	actor.position = point
	add_child(actor)
	residents[data.id] = actor

func _process(delta: float) -> void:
	scan_remaining -= delta
	if scan_remaining > 0.0:
		return
	scan_remaining = 0.25
	var player := GameState.active_player as Node2D
	if not is_instance_valid(player):
		return
	active_count = 0
	for actor: ValAmbientNpc in residents.values():
		var active := actor.global_position.distance_squared_to(player.global_position) <= profile.activation_distance ** 2
		actor.set_physics_process(active)
		if active:
			active_count += 1
			if actor.body.sprite_frames.has_animation(actor.body.animation) and not actor.body.is_playing():
				actor.body.play()
		else:
			actor.body.pause()

func nearest(point: Vector2, maximum: float) -> ValAmbientNpc:
	var closest: ValAmbientNpc
	for actor: ValAmbientNpc in residents.values():
		var distance := point.distance_to(actor.global_position)
		if distance <= maximum:
			maximum = distance
			closest = actor
	return closest

func select_topic(topic: String, identity: Dictionary) -> String:
	var recent: Array = state.recent.get(identity.id, [])
	var random := RandomNumberGenerator.new()
	random.seed = hash([identity.seed, topic, recent, GameState.world_day])
	var context := {"rank_index": GameState.rank_index, "player_class": GameState.active_equipment_class,
		"local_points": GameState.reputation.get(profile.region, 0), "renown": GameState.reputation.get("world", 0),
		"achievements": GameState.achievements}
	var choice := profile.rolodex.choose(topic, identity, context, recent, state.heard, random)
	if choice.is_empty():
		return profile.rolodex.fallback_cue
	recent.append(choice.id)
	while recent.size() > maxi(0, profile.rolodex.recent_limit):
		recent.pop_front()
	state.recent[identity.id] = recent
	if topic == "rumor":
		state.heard[choice.id] = true
	return choice.cue
