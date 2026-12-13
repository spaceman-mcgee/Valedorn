extends Node2D

const CELL := 32
const PLAYER = preload("res://world/class_entry/class_entry.tscn")
const GATE := "res://world/game_world/game_world.tscn"

@export var profile: ValRegionalProfile
## At the profile bounds origin: . wilderness, + roadside, # road, X blocked roadside,
## A/B road gates. Child nodes under Authored are permanent scene content.
@export_multiline var authored_mask: String
@export_file("*.tscn") var gate_a_destination: String = GATE
@export_file("*.tscn") var gate_b_destination: String = GATE
@export var gate_a_arrival := ""
@export var gate_b_arrival := ""
@export var gate_b_resume_checkpoint := false
@export var enable_debug_tools := false

var state := ValTravelState.new()
var generator := ValTravelGenerator.new()
var road: Array[Vector2i] = []
var verge := {}
var authored_blocks := {}
var gates: Array[Vector2i] = []
var permanent: Array[Dictionary] = []
var population: Array[Dictionary] = []
var interactables := {}
var actors := {}
var entry: ValClassEntry
const HARVEST_TABLE: ValLootTable = preload("res://data/loot/woodland_harvest.tres")
const QUEST_TABLE: ValLootTable = preload("res://data/loot/woodland_quest.tres")
var world_loot := ValWorldLoot.new()
var overlay := 0
var debug_open := false
var atlas_layer: TileMapLayer
var ground_layer: ValCornerGround
var scan_timer := 0.0
var wildlife_population: Node2D

@onready var features: Node2D = $Features
@onready var collision: StaticBody2D = $TerrainCollision
@onready var notice: Label = $HUD/Notice
@onready var debug: Label = $HUD/Debug

func _ready() -> void:
	_read_mask()
	if profile == null or gates.size() != 2 or not _road_connects_gates():
		push_error("Travel region needs a profile and a connected authored road between gates A and B.")
		set_process(false)
		set_process_unhandled_key_input(false)
		return
	if GameState.active_slot >= 0:
		state.restore(GameState.regions.get(String(profile.region_id), {}), profile)
		while state.day < GameState.world_day:
			state.advance_day(profile)
		GameState.regions[String(profile.region_id)] = state.snapshot()
		GameState.game_event.connect(_world_event)
	else:
		state.load_region(profile)
	world_loot.valid_position = _loot_position_valid
	add_child(world_loot)
	_build_geography()
	entry = PLAYER.instantiate() as ValClassEntry
	entry.position = cell_center(gates[1 if GameState.location.get("spawn") == "B" else 0])
	entry.player_changed.connect($HUD.bind_player)
	add_child(entry)
	ValWalkExit.add_exit(self, cell_center(gates[0]) - Vector2(32, 0), Vector2(16, 32), gate_a_destination, gate_a_arrival)
	ValWalkExit.add_exit(self, cell_center(gates[1]) + Vector2(32, 0), Vector2(16, 32), gate_b_destination,
		gate_b_arrival, gate_b_resume_checkpoint)
	GameState.accomplish("discover", String(profile.region_id), 21)
	notice.text = profile.region_name + "   •   E: interact   •   M: local map   •   Esc: arena"
	_refresh_debug()

func _read_mask() -> void:
	if profile == null:
		return
	var rows := authored_mask.strip_edges().split("\n")
	var east_gate: Vector2i
	var west_gate: Vector2i
	var has_east := false
	var has_west := false
	for y in rows.size():
		for x in rows[y].length():
			var cell := profile.bounds.position + Vector2i(x, y)
			if not profile.bounds.has_point(cell):
				continue
			match rows[y][x]:
				"#", "A", "B":
					road.append(cell)
					if rows[y][x] == "A":
						west_gate = cell
						has_west = true
					elif rows[y][x] == "B":
						east_gate = cell
						has_east = true
				"+", "X":
					verge[cell] = true
					if rows[y][x] == "X":
						authored_blocks[cell] = true
	if has_west and has_east:
		gates.assign([west_gate, east_gate])

func _road_connects_gates() -> bool:
	var reached: Array[Vector2i] = [gates[0]]
	var index := 0
	while index < reached.size():
		var cell := reached[index]
		index += 1
		for direction in ValTravelGenerator.CARDINAL:
			var next: Vector2i = cell + direction
			if road.has(next) and not reached.has(next):
				reached.append(next)
	return reached.has(gates[1])

func _build_geography() -> void:
	var protected := verge.duplicate()
	for cell in road:
		protected[cell] = true
	generator.build(profile, state.seed_value, road, protected, authored_blocks)
	_paint_ground()
	if profile.tile_set != null:
		if atlas_layer == null:
			atlas_layer = TileMapLayer.new()
			atlas_layer.show_behind_parent = true
			add_child(atlas_layer)
		atlas_layer.tile_set = profile.tile_set
		atlas_layer.clear()
		for cell in generator.terrain:
			var terrain_type: ValTravelTerrain = generator.terrain[cell]
			if terrain_type.atlas_source_id >= 0:
				atlas_layer.set_cell(cell, terrain_type.atlas_source_id, terrain_type.atlas_coords)
	for child in collision.get_children():
		collision.remove_child(child)
		child.queue_free()
	for cell in generator.blocks:
		_add_collision(cell_center(cell), Vector2(CELL, CELL))
	var bounds := Rect2(Vector2(profile.bounds.position * CELL), Vector2(profile.bounds.size * CELL))
	var edge := float(CELL)
	_add_collision(Vector2(bounds.get_center().x, bounds.position.y - edge / 2), Vector2(bounds.size.x, edge))
	_add_collision(Vector2(bounds.get_center().x, bounds.end.y + edge / 2), Vector2(bounds.size.x, edge))
	_add_collision(Vector2(bounds.position.x - edge / 2, bounds.get_center().y), Vector2(edge, bounds.size.y))
	_add_collision(Vector2(bounds.end.x + edge / 2, bounds.get_center().y), Vector2(edge, bounds.size.y))
	permanent = generator.placements(profile, state.seed_value, 0, true, [])
	_build_population()
	_build_wildlife()
	queue_redraw()

func _paint_ground() -> void:
	if profile.ground_palette == null:
		return
	if Vector2i.ONE * CELL != profile.ground_palette.tile_size:
		push_error("Travel ground palette size must match the region's logical cell size.")
		return
	if ground_layer == null:
		ground_layer = ValCornerGround.new()
		ground_layer.name = "GroundArt"
		ground_layer.show_behind_parent = true
		add_child(ground_layer)
	# The whole region shares one grass underlay. Blocking terrain draws above it.
	# Road visuals depend only on the authored mask, never on the wilderness seed.
	var surfaces := {}
	ValGroundPainter.fill_rect(surfaces, profile.bounds, 0)
	for cell: Vector2i in road:
		surfaces[cell] = 1
	if not ground_layer.paint(profile.ground_palette, surfaces, profile.ground_terrain_set,
			profile.grass_terrain, profile.path_terrain):
		ground_layer.queue_free()
		ground_layer = null

func _add_collision(center: Vector2, dimensions: Vector2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	var collider := CollisionShape2D.new()
	collider.position = center
	collider.shape = shape
	collision.add_child(collider)

func _build_wildlife() -> void:
	if is_instance_valid(wildlife_population):
		remove_child(wildlife_population)
		wildlife_population.queue_free()
	if profile.wildlife == null:
		return
	wildlife_population = Node2D.new()
	add_child(wildlife_population)
	var config := profile.wildlife
	var random := RandomNumberGenerator.new()
	random.seed = hash([state.seed_value, config.seed_offset])
	var sites: Array[Vector2i] = []
	for cell in generator.sites:
		if generator.distances[cell] >= config.minimum_road_distance:
			sites.append(cell)
	for index in mini(config.groups, sites.size()):
		var cell: Vector2i = sites.pop_at(random.randi_range(0, sites.size() - 1))
		var species := config.choose(random)
		if species == null:
			break
		var group := ValPassiveSpawner.new()
		group.species = species
		group.region_id = String(profile.region_id)
		group.placement_id = "wildlife_%d_%d" % [state.seed_value, index]
		group.count = config.animals_per_group
		group.seed_value = config.seed_offset
		group.position = cell_center(cell)
		group.walkable = _loot_position_valid
		if config.respawn_on_refresh:
			group.respawn_policy = 2
			group.refresh_epoch = func(): return state.epoch(profile)
		wildlife_population.add_child(group)

func _build_population(force_rare := false) -> void:
	world_loot.clear_drops()
	for pending in state.unclaimed_loot.values():
		world_loot.scatter(pending.items, pending.position, pending.radius, pending.manual)
	for child in features.get_children():
		features.remove_child(child)
		child.queue_free()
	actors.clear()
	interactables.clear()
	population = permanent + generator.placements(profile, state.seed_value, state.epoch(profile),
		false, permanent, force_rare)
	for record in population:
		var rule: ValTravelSpawnRule = record.rule
		if (state.discoveries if rule.persistent else state.consumed).has(record.id):
			if rule.kind != ValTravelSpawnRule.Kind.STRUCTURE and rule.kind != ValTravelSpawnRule.Kind.SECRET:
				continue
		_spawn(record)
	scan_timer = 0.0
	_refresh_debug()

func _spawn(record: Dictionary) -> void:
	var rule: ValTravelSpawnRule = record.rule
	var node: Node2D
	if rule.scene != null:
		var instance := rule.scene.instantiate()
		node = instance as Node2D
		if node == null:
			instance.free()
			push_warning("Travel feature scene needs a Node2D root: " + String(rule.id))
			return
	elif rule.is_actor():
		push_warning("Travel actor needs a scene: " + String(rule.id))
		return
	else:
		var sprite := Sprite2D.new()
		sprite.texture = rule.texture
		if rule.texture != null:
			sprite.scale = Vector2.ONE * minf(1.0, 28.0 / maxf(rule.texture.get_width(), rule.texture.get_height()))
		node = sprite
	node.position = cell_center(record.cell)
	if rule.is_actor():
		_configure_actor(node, record)
	else:
		_disable_scenery_collision(node)
	features.add_child(node)
	if rule.is_actor():
		node.set_physics_process(false)
	elif rule.kind != ValTravelSpawnRule.Kind.VEGETATION:
		interactables[node] = record
		if rule.fortune_cave:
			var cave: Dictionary = GameState.economy.get("caves", {}).get(_cave_id(record), {})
			if cave.get("guard_started", false) and not cave.get("guard_defeated", false):
				_spawn_cave_guard(record, cave)

## Passability is owned by terrain. A placed landmark may have interaction Areas,
## while its physics bodies must leave prevalidated routes open.
func _disable_scenery_collision(node: Node) -> void:
	if node is PhysicsBody2D:
		node.collision_layer = 0
		node.collision_mask = 0
	for child in node.get_children():
		_disable_scenery_collision(child)

func _configure_actor(node: Node2D, record: Dictionary) -> void:
	var bonus := maxi(0, int(record.difficulty) - 1)
	if "max_health" in node:
		node.set("max_health", int(node.get("max_health")) + bonus * profile.health_per_difficulty)
	if "attack_damage" in node:
		node.set("attack_damage", int(node.get("attack_damage")) + bonus * profile.damage_per_difficulty)
	if "reward_level" in node:
		node.set("reward_level", record.difficulty)
	if "respawn_for_testing" in node:
		node.set("respawn_for_testing", false)
	if node.has_signal("defeated"):
		node.connect("defeated", _actor_defeated.bind(node, record), CONNECT_ONE_SHOT)
	actors[node] = record

func _actor_defeated(node: Node2D, record: Dictionary) -> void:
	actors.erase(node)
	var player_level: int = entry.active_player.get_node("Progression").level
	if player_level <= record.difficulty + GameState.FORTUNE.overlevel_allowance:
		GameState.record_fortune_encounter("%s/%s" % [profile.region_id, record.id])
	_drop_reward(record, node.global_position, node.get("loot_table") if "loot_table" in node else null,
		node.get("bonus_loot_table") if "bonus_loot_table" in node else null)
	_record_consumption(record)
	_refresh_debug()

func _record_consumption(record: Dictionary) -> void:
	var rule: ValTravelSpawnRule = record.rule
	var journal := state.discoveries if rule.persistent else state.consumed
	journal[record.id] = true
	_save_state()

func _world_event(kind: String, payload: Dictionary) -> void:
	if kind != "day":
		return
	var last_epoch := state.epoch(profile)
	while state.day < payload.day:
		state.advance_day(profile)
	if state.epoch(profile) != last_epoch:
		_build_population()
	_save_state()

func _save_state() -> void:
	if GameState.active_slot >= 0:
		GameState.regions[String(profile.region_id)] = state.snapshot()
		GameState.world_day = state.day
		return
	var result := state.save_region(profile)
	if result != OK:
		push_warning("Travel region state could not be saved: " + error_string(result))

func _process(delta: float) -> void:
	if not is_instance_valid(entry) or not is_instance_valid(entry.active_player):
		return
	scan_timer -= delta
	if scan_timer > 0.0:
		return
	scan_timer = 0.25
	var player := entry.active_player.global_position
	_mark_explored(player)
	for node in actors.keys():
		if not is_instance_valid(node):
			actors.erase(node)
			continue
		var close: bool = node.global_position.distance_squared_to(player) <= profile.activation_radius ** 2
		if node.is_physics_processing() != close:
			node.set_physics_process(close)

func _mark_explored(point: Vector2) -> void:
	var center := Vector2i((to_local(point) / CELL).floor())
	var old_size := state.explored.size()
	for y in range(-2, 3):
		for x in range(-2, 3):
			var cell := center + Vector2i(x, y)
			if profile.bounds.has_point(cell):
				state.explored[cell] = true
	if old_size != state.explored.size() and GameState.active_slot >= 0:
		GameState.regions[String(profile.region_id)] = state.snapshot()

func make_local_map() -> Control:
	var view := preload("res://ui/HUD/local_map.gd").new()
	view.region = self
	view.custom_minimum_size = Vector2(440, 280)
	return view

func _interact() -> void:
	var origin := entry.active_player.global_position
	var closest: Node2D
	var distance := 48.0
	for node: Node2D in interactables:
		var current := origin.distance_to(node.global_position)
		if current < distance:
			distance = current
			closest = node
	if closest != null:
		var record: Dictionary = interactables[closest]
		var rule: ValTravelSpawnRule = record.rule
		var journal := state.discoveries if rule.persistent else state.consumed
		if journal.has(record.id):
			notice.text = rule.title + " already discovered"
			return
		if rule.fortune_cave and not _inspect_cave(record, closest.global_position):
			return
		if not rule.fortune_cave:
			_drop_reward(record, closest.global_position)
		if rule.kind == ValTravelSpawnRule.Kind.CHEST:
			ValFoundry.play(self, "ui/chest-open", closest.global_position, 0.65)
		_record_consumption(record)
		if rule.persistent and rule.kind in [ValTravelSpawnRule.Kind.STRUCTURE, ValTravelSpawnRule.Kind.SECRET]:
			GameState.accomplish("discover", "%s/%s" % [profile.region_id, rule.id], 14)
		notice.text = rule.title + "   •   Walk over loot or press G for manual pickup"
		if rule.kind not in [ValTravelSpawnRule.Kind.STRUCTURE, ValTravelSpawnRule.Kind.SECRET]:
			interactables.erase(closest)
			closest.queue_free()
		_refresh_debug()
		GameState.autosave()
		return
	notice.text = "E: interact with nearby objects · Walk through road exits to travel"

func _table(record: Dictionary) -> ValLootTable:
	var rule: ValTravelSpawnRule = record.rule
	if rule.loot_table != null:
		return rule.loot_table
	if rule.is_actor():
		return ValWorldLoot.ENEMY_TABLE
	if rule.kind == ValTravelSpawnRule.Kind.HARVEST:
		return HARVEST_TABLE
	if rule.kind in [ValTravelSpawnRule.Kind.STRUCTURE, ValTravelSpawnRule.Kind.SECRET]:
		return QUEST_TABLE
	return ValWorldLoot.CHEST_TABLE

func _drop_reward(record: Dictionary, origin: Vector2, override: ValLootTable = null,
		actor_bonus: ValLootTable = null) -> void:
	var table := override if override != null else _table(record)
	var rule: ValTravelSpawnRule = record.rule
	var tables: Array[ValLootTable] = [table]
	if rule.bonus_loot_table != null:
		tables.append(rule.bonus_loot_table)
	if actor_bonus != null:
		tables.append(actor_bonus)
	for index in tables.size():
		var reward_table := tables[index]
		var claim_key := "%s/%d" % [record.id, index]
		var source := "%s/%s" % [profile.region_id, claim_key]
		var modifier := ValEquipmentEffects.discovery(GameState.loot_inventory.equipment_for(GameState.active_equipment_class))
		var items := ValLootService.generate(reward_table, profile.region_name, record.difficulty, source,
			hash([state.seed_value, source]), modifier, rule.treasure_owner)
		if not items.is_empty():
			state.unclaimed_loot[claim_key] = {"items": items, "position": origin,
				"radius": reward_table.pickup_radius, "manual": reward_table.manual_pickup, "persistent": rule.persistent}
			world_loot.scatter(items, origin, reward_table.pickup_radius, reward_table.manual_pickup)

func _cave_id(record: Dictionary) -> String:
	return "%s/%d/%s" % [profile.region_id, state.seed_value, record.id]

func _spawn_cave_guard(record: Dictionary, cave: Dictionary) -> void:
	var rule: ValTravelSpawnRule = record.rule
	if rule.cave_guard == null:
		return
	var guardian := rule.cave_guard.instantiate() as Node2D
	guardian.position = cell_center(record.cell)
	if "respawn_for_testing" in guardian:
		guardian.set("respawn_for_testing", false)
	if guardian.has_signal("defeated"):
		guardian.defeated.connect(func():
			cave.guard_defeated = true
			actors.erase(guardian)
			GameState.autosave(), CONNECT_ONE_SHOT)
	features.add_child(guardian)
	actors[guardian] = record

func _inspect_cave(record: Dictionary, origin: Vector2) -> bool:
	var id := _cave_id(record)
	var caves: Dictionary = GameState.economy.get_or_add("caves", {})
	var previously_discovered := caves.has(id)
	var cave := GameState.FORTUNE.discover(GameState.economy, GameState.loot_inventory, id, state.seed_value)
	if not previously_discovered:
		notice.text = ("A sealed chamber shimmers inside." if cave.extraordinary else "You spot a patch of cave mushrooms.") \
			+ " Press E again to investigate."
		GameState.autosave()
		return false
	var rule: ValTravelSpawnRule = record.rule
	if cave.extraordinary and rule.cave_guard != null and not cave.get("guard_defeated", false):
		if not cave.get("guard_started", false):
			cave.guard_started = true
			_spawn_cave_guard(record, cave)
			GameState.autosave()
		notice.text = "Defeat the cave guardian before opening the cache."
		return false
	if not cave.claimed:
		var table: ValLootTable = preload("res://data/loot/woodland_harvest.tres")
		if cave.extraordinary:
			table = preload("res://data/loot/arena_chest.tres")
		_drop_reward(record, origin, table)
		cave.claimed = true
	return true

func _loot_position_valid(point: Vector2) -> bool:
	var cell := Vector2i((to_local(point) / CELL).floor())
	return generator.distances.has(cell)

func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell * CELL) + Vector2(16, 16)

func _draw() -> void:
	for cell in generator.terrain:
		var type: ValTravelTerrain = generator.terrain[cell]
		if (ground_layer == null or type.blocked) and type.texture != null and (atlas_layer == null or type.atlas_source_id < 0):
			draw_texture_rect(type.texture, Rect2(Vector2(cell * CELL), Vector2(CELL, CELL)), false)
	if ground_layer == null:
		for cell in verge:
			draw_texture_rect(profile.roadside_texture, Rect2(Vector2(cell * CELL), Vector2(CELL, CELL)), false)
		for cell in road:
			draw_texture_rect(profile.road_texture, Rect2(Vector2(cell * CELL), Vector2(CELL, CELL)), false)
	match overlay:
		1:
			for cell in verge:
				_draw_mask(cell, Color(0.2, 0.85, 0.5, 0.33))
			for cell in road:
				_draw_mask(cell, Color(1.0, 0.65, 0.2, 0.45))
		2:
			for cell in generator.distances:
				var difficulty := profile.difficulty(generator.distances[cell])
				_draw_mask(cell, Color.from_hsv(fposmod(0.59 + difficulty * 0.11, 1.0), 0.8, 0.95, 0.45))
		3:
			for cell in generator.sites:
				draw_circle(cell_center(cell), 4, Color.YELLOW)

func _draw_mask(cell: Vector2i, tint: Color) -> void:
	draw_rect(Rect2(Vector2(cell * CELL), Vector2(CELL, CELL)), tint)

func _refresh_debug() -> void:
	if not debug_open:
		return
	var chests := 0
	for record in interactables.values():
		if record.rule.kind == ValTravelSpawnRule.Kind.CHEST:
			chests += 1
	debug.visible = true
	debug.text = "Seed %d   Day %d   Enemies %d   Chests %d   Overlay %d\nF8 overlay · N new seed · T refresh · Y next day · U rare · L loot" % [
		state.seed_value, state.day, actors.size(), chests, overlay]

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			GameState.travel_to(GATE)
		KEY_E:
			_interact()
	if OS.is_debug_build() and enable_debug_tools:
		if event.keycode == KEY_F9:
			debug_open = not debug_open
			debug.visible = debug_open
			if not debug_open:
				overlay = 0
				queue_redraw()
			_refresh_debug()
		elif debug_open:
			_debug_input(event.keycode)

func _debug_input(key: int) -> void:
	match key:
		KEY_F8:
			overlay = (overlay + 1) % 4
			queue_redraw()
		KEY_N:
			state.seed_value = randi()
			state.day = 0
			state.discoveries.clear()
			state.consumed.clear()
			state.unclaimed_loot.clear()
			state.explored.clear()
			entry.move_to_spawn(to_global(cell_center(gates[0])))
			_build_geography()
		KEY_T:
			for day in profile.refresh_days:
				state.advance_day(profile)
			_build_population()
		KEY_Y:
			var previous := state.epoch(profile)
			state.advance_day(profile)
			if state.epoch(profile) != previous:
				_build_population()
		KEY_U:
			_build_population(true)
			notice.text = "Rare encounter forced at an eligible site, if available."
		KEY_L:
			var previews: PackedStringArray = []
			for record in interactables.values():
				for reward in _table(record).entries:
					var label: String = reward.get("name", "Woodland equipment or Fateknot")
					if not previews.has(label):
						previews.append(label)
			notice.text = "Assigned loot pools: " + ", ".join(previews)
	if key in [KEY_N, KEY_T, KEY_Y]:
		_save_state()
	_refresh_debug()
