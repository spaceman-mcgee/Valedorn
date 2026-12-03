extends Node2D

const ROOM = preload("res://world/dungeons/dungeon_room.tscn")
const ENEMY = preload("res://actors/enemies/hobgoblin/hobgoblin.tscn")
const PLAYER = preload("res://world/class_entry/class_entry.tscn")
const FLOOR_TEXTURES: Array[Texture2D] = [
	preload("res://assets/tiles/forest_floor.png"),
	preload("res://assets/tiles/forest_floor2.png"),
]
const TREE = preload("res://assets/tiles/tree.png")
const EXIT_RANGE := 46.0

@export var run_seed: int = 42017
@export_range(1, 50) var start_layer: int = 1

var layer: int
var checkpoint_layer: int
var remaining_enemies: int
var completed := false
var entry: ValClassEntry
var trail_exit: Label

@onready var rooms: Node2D = $Rooms
@onready var enemies: Node2D = $Actors/Enemies
@onready var status: Label = $HUD/Status

func _ready() -> void:
	checkpoint_layer = start_layer
	_load_layer(start_layer)

func _load_layer(next_layer: int) -> void:
	layer = clampi(next_layer, 1, ValGreenfoldRules.MAX_LAYER)
	if ValGreenfoldRules.is_checkpoint(layer):
		checkpoint_layer = layer
	completed = false
	for container in [rooms, enemies]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()

	var layout := ValBranchingLayout.generate(run_seed, layer, ValGreenfoldRules.area_count(layer))
	remaining_enemies = layout.cells.size() - 1
	for cell in layout.cells:
		var room := ROOM.instantiate() as ValDungeonRoom
		room.position = Vector2(cell * ValDungeonRoom.SIZE)
		room.build(layout.doors_at(cell), FLOOR_TEXTURES, Color("#233d2d"),
			hash([run_seed, layer, cell]))
		rooms.add_child(room)
		_add_forest_art(room)
		if cell == Vector2i.ZERO:
			_place_player(room.get_node("EntrySpawn").global_position)
		else:
			var enemy := ENEMY.instantiate()
			enemy.position = room.get_node("EncounterSpawn").global_position
			ValGreenfoldRules.configure_enemy(enemy, layer)
			enemy.defeated.connect(_on_enemy_defeated, CONNECT_ONE_SHOT)
			enemies.add_child(enemy)
		if cell == layout.exit_cell:
			trail_exit = _add_marker(room, "↓", Color("#ffd889"))
	if ValGreenfoldRules.is_checkpoint(layer):
		_add_marker(rooms.get_child(0), "◆", Color("#93ffbd"))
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

func _on_enemy_defeated() -> void:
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
	status.text = title + "\n" + objective + "   •   R: restart checkpoint   •   Esc: menu"

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			get_tree().change_scene_to_file("res://ui/menus/main_menu.tscn")
		KEY_R:
			_load_layer(checkpoint_layer)
		KEY_E:
			var exit_position := trail_exit.global_position + trail_exit.size / 2.0
			if completed or remaining_enemies > 0 or entry.active_player.global_position.distance_to(exit_position) > EXIT_RANGE:
				return
			if layer == ValGreenfoldRules.MAX_LAYER:
				completed = true
				_refresh_status()
			else:
				_load_layer(layer + 1)
