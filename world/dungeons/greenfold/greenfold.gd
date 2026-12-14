extends Node2D

const ROOM = preload("res://world/dungeons/dungeon_room.tscn")
const SUPPLY_CHEST = preload("res://world/travel/greenmere/chest.tscn")
const ENEMY = preload("res://actors/enemies/hobgoblin/hobgoblin.tscn")
const PLAYER = preload("res://world/class_entry/class_entry.tscn")
const TRAILS = preload("res://world/dungeons/greenfold/trail_layout.gd")
const TREE = preload("res://assets/tiles/tree.png")
const EXIT_RANGE := 46.0

@export var ground_palette: TileSet = preload("res://assets/tiles/greenmere/terrain_test_grass_dirt.tres")
@export var cave_presentation := false
@export var ground_terrain_set := 0
@export var grass_terrain := 0
@export var path_terrain := 1
@export var run_seed: int = 42017
@export_range(1, 50) var start_layer: int = 1
@export_range(1, 50) var warden_layer := 5
@export var warden_health_bonus := 70
@export var warden_milestone_xp := 1470
var boss_bar: ProgressBar
var ground := ValCornerGround.new()

var world_loot := ValWorldLoot.new()
var layer: int
var checkpoint_layer: int
var remaining_enemies: int
var completed := false
var entry: ValClassEntry
var trail_exit: Label
var checkpoint_chest: Node2D

@onready var rooms: Node2D = $Rooms
@onready var enemies: Node2D = $Actors/Enemies
@onready var status: Label = $HUD/Status

func _ready() -> void:
	ground.name = "GroundArt"
	ground.z_index = -2
	add_child(ground)
	add_child(world_loot)
	world_loot.valid_position = _loot_position_valid
	if GameState.active_slot > 0:
		run_seed = GameState.world_seed
		if not GameState.suppress_saved_checkpoint:
			start_layer = GameState.checkpoints.get("greenfold", start_layer)
	checkpoint_layer = start_layer
	_load_layer(start_layer)

func _load_layer(next_layer: int) -> void:
	world_loot.clear_drops()
	checkpoint_chest = null
	if is_instance_valid(boss_bar):
		boss_bar.queue_free()
		boss_bar = null
	layer = clampi(next_layer, 1, ValGreenfoldRules.MAX_LAYER)
	if ValGreenfoldRules.is_checkpoint(layer):
		checkpoint_layer = layer
		GameState.checkpoints["greenfold"] = layer
	completed = false
	for container in [rooms, enemies]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()

	var layout := ValBranchingLayout.generate(run_seed, layer, ValGreenfoldRules.area_count(layer))
	remaining_enemies = layout.cells.size() - 1
	var surfaces := {}
	var room_size := ValDungeonRoom.SIZE / ValDungeonRoom.CELL
	for cell in layout.cells:
		var room := ROOM.instantiate() as ValDungeonRoom
		room.position = Vector2(cell * ValDungeonRoom.SIZE)
		var doors := layout.doors_at(cell)
		var art_seed := hash([run_seed, layer, cell])
		var wall_color := Color("#453530") if cave_presentation else Color("#233d2d")
		room.build(doors, [], wall_color, art_seed, false)
		if cave_presentation:
			ValGroundPainter.fill_rect(surfaces, Rect2i(cell * room_size, room_size), 1)
		else:
			TRAILS.add_room(surfaces, cell * room_size, room_size, doors, art_seed)
			_add_forest_art(room)
		rooms.add_child(room)
		if cell == Vector2i.ZERO:
			_place_player(room.get_node("EntrySpawn").global_position)
		else:
			var enemy := ENEMY.instantiate()
			enemy.position = room.get_node("EncounterSpawn").global_position
			ValGreenfoldRules.configure_enemy(enemy, layer)
			enemy.reward_level = layer
			var is_warden: bool = layer == warden_layer and cell == layout.exit_cell and not GameState.achievements.has("boss:greenfold_warden")
			if is_warden:
				enemy.max_health += warden_health_bonus
				enemy.attack_damage += 5
				enemy.modulate = Color("#d6b1ff")
			enemy.defeated.connect(_on_enemy_defeated.bind(enemy), CONNECT_ONE_SHOT)
			enemies.add_child(enemy)
			if is_warden:
				_bind_warden(enemy)
		if cell == layout.exit_cell:
			trail_exit = _add_marker(room, "↓", Color("#ffd889"))
	ground.paint(ground_palette, surfaces, ground_terrain_set, grass_terrain, path_terrain)
	if ValGreenfoldRules.is_checkpoint(layer):
		var checkpoint_room := rooms.get_child(0)
		_add_marker(checkpoint_room, "◆", Color("#93ffbd"))
		checkpoint_chest = SUPPLY_CHEST.instantiate()
		checkpoint_chest.position = Vector2(248, 166)
		checkpoint_room.add_child(checkpoint_chest)
		if GameState.economy.get("treasure_sources", {}).has(_checkpoint_source()):
			_open_checkpoint_chest()
		if GameState.accomplish("checkpoint", "greenfold_%d" % layer, 35):
			ValFoundry.play(self, "ui/checkpoint-lit", checkpoint_room.global_position + Vector2(160, 160), 0.7)
			GameState.autosave()
	_refresh_status()

func _place_player(spawn: Vector2) -> void:
	if is_instance_valid(entry):
		entry.move_to_spawn(spawn)
		return
	entry = PLAYER.instantiate() as ValClassEntry
	entry.position = $Actors.to_local(spawn)
	entry.player_changed.connect($HUD.bind_player)
	$Actors.add_child(entry)

func _add_forest_art(room: Node2D) -> void:
	for corner in [Vector2(36, 36), Vector2(348, 36), Vector2(36, 220), Vector2(348, 220)]:
		var tree := Sprite2D.new()
		tree.texture = TREE
		tree.position = corner
		tree.scale = Vector2(0.48, 0.48)
		room.add_child(tree)

func _add_marker(room: Node2D, glyph: String, tint: Color) -> Label:
	var marker := Label.new()
	marker.text = glyph
	marker.position = room.get_node("EntrySpawn").position - Vector2(16, 18)
	marker.size = Vector2(32, 36)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.add_theme_font_size_override("font_size", 26)
	marker.modulate = tint
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(marker)
	return marker

func _loot_position_valid(point: Vector2) -> bool:
	for room in rooms.get_children():
		var local: Vector2 = room.to_local(point)
		if Rect2(Vector2(8, 8), Vector2(ValDungeonRoom.SIZE) - Vector2(16, 16)).has_point(local):
			return true
	return false

func _bind_warden(enemy: Node2D) -> void:
	boss_bar = preload("res://ui/HUD/boss_bar.tscn").instantiate()
	$HUD.add_child(boss_bar)
	boss_bar.max_value = enemy.max_health
	boss_bar.value = enemy.health
	enemy.health_changed.connect(boss_bar.set_value)
	enemy.defeated.connect(_warden_defeated, CONNECT_ONE_SHOT)

func _warden_defeated() -> void:
	boss_bar.hide()
	if GameState.accomplish("boss", "greenfold_warden", warden_milestone_xp):
		GameState.add_reputation("greenmere", 7)
		GameState.add_reputation("world", 7)
		GameState.autosave()

func _checkpoint_source() -> String:
	return "greenfold/checkpoint/%d/%d" % [run_seed, layer]

func _open_checkpoint_chest() -> void:
	world_loot.rewards(ValWorldLoot.CHEST_TABLE, checkpoint_chest.global_position, "Greenfold", layer,
		_checkpoint_source(), hash([run_seed, layer]), [], true)
	checkpoint_chest.hide()

func _on_enemy_defeated(enemy: Node2D) -> void:
	var table: ValLootTable = enemy.loot_table if enemy.loot_table != null else ValWorldLoot.ENEMY_TABLE
	world_loot.rewards(table, enemy.global_position, "Greenfold", layer, "greenfold/guardian", randi())
	if enemy.bonus_loot_table != null:
		world_loot.rewards(enemy.bonus_loot_table, enemy.global_position, "Greenfold", layer, "greenfold/bonus", randi())
	remaining_enemies -= 1
	_refresh_status()

func _refresh_status() -> void:
	var title := "Greenfold   •   Layer %d/%d   •   Seed %d   •   Checkpoint %d" % [
		layer, ValGreenfoldRules.MAX_LAYER, run_seed, checkpoint_layer
	]
	var objective := "Defeat %d guardians, then find ↓" % remaining_enemies
	if completed:
		objective = "Greenfold cleared"
	elif remaining_enemies == 0:
		objective = "Press E at ↓ to %s" % ("finish" if layer == ValGreenfoldRules.MAX_LAYER else "descend")
	status.text = title + "\n" + objective + "   •   R: restart checkpoint   •   Esc: arena"

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			GameState.travel_to(GameState.TRAVEL, "B") if GameState.location.get("spawn") == "forest_gate" else GameState.travel_to(GameState.ARENA)
		KEY_R:
			_load_layer(checkpoint_layer)
		KEY_E:
			if is_instance_valid(checkpoint_chest) and checkpoint_chest.visible and entry.active_player.global_position.distance_to(checkpoint_chest.global_position) <= EXIT_RANGE:
				ValFoundry.play(self, "ui/chest-open", checkpoint_chest.global_position, 0.65)
				_open_checkpoint_chest()
				return
			var exit_position := trail_exit.global_position + trail_exit.size / 2.0
			if completed or remaining_enemies > 0 or entry.active_player.global_position.distance_to(exit_position) > EXIT_RANGE:
				return
			if layer == ValGreenfoldRules.MAX_LAYER:
				completed = true
				GameState.accomplish("milestone", "greenfold_clear", 343)
				_refresh_status()
			else:
				_load_layer(layer + 1)
