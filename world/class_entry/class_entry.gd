class_name ValClassEntry
extends Node2D

signal player_changed(player: Node2D)
## A scene-level factory. Existing GameWorld can instantiate this as its player_scene.
## Its real CharacterBody2D player is a child and can change classes while testing.
@export var warrior_scene: PackedScene
@export var shared_other_classes_scene: PackedScene = preload("res://actors/player/class_player.tscn")
@export_enum("Warrior", "Ranger", "Magister", "Hierophant") var editor_test_class: String = "Warrior"
@export var use_game_state: bool = true
@export var enable_debug_switching: bool = true

var active_player: Node2D
var active_class: String = ""
var character_data: Dictionary = {}

func _ready() -> void:
	var chosen := editor_test_class
	var game_state: Node = get_node_or_null("/root/GameState")
	if use_game_state and game_state != null:
		var value: Variant = game_state.get("character_data")
		if value is Dictionary:
			character_data = value.duplicate(true)
			chosen = str(value.get("class_id", editor_test_class))
	spawn_class(chosen)

func apply_character_setup(data: Dictionary) -> void:
	# Called by the existing GameWorld script after it positions this ClassEntry.
	character_data = data.duplicate(true)
	if use_game_state and data.has("class_id"):
		var requested := str(data.get("class_id", editor_test_class))
		if active_player == null or requested != active_class:
			spawn_class(requested)

func spawn_class(requested: String) -> void:
	if requested not in GameState.PLAYABLE_CLASSES:
		push_warning("ClassEntry: unknown class: " + requested)
		return
	var scene_to_use: PackedScene = warrior_scene if requested == "Warrior" else shared_other_classes_scene
	if scene_to_use == null:
		push_error("ClassEntry: assign your REAL Warrior to the Warrior Scene property.")
		return

	var new_node: Node = scene_to_use.instantiate()
	var new_player: Node2D = new_node as Node2D
	if new_player == null:
		push_error("ClassEntry: selected player root must extend Node2D.")
		new_node.queue_free()
		return
	# Set the class before the scene enters the tree and _ready() chooses its loadout.
	if new_player.has_method("configure_class"):
		new_player.call("configure_class", requested)

	if active_player != null and is_instance_valid(active_player):
		for projectile in get_tree().get_nodes_in_group("class_projectiles"):
			if projectile.get_meta("caster", 0) == active_player.get_instance_id():
				projectile.set_physics_process(false)
				projectile.queue_free()
		GameState.capture_player()
		active_player.remove_from_group("player")
		remove_child(active_player)
		active_player.queue_free()

	add_child(new_player)
	new_player.position = Vector2.ZERO
	active_player = new_player
	active_class = requested
	GameState.active_equipment_class = requested

	if new_player.has_method("apply_character_setup"):
		var setup := character_data.duplicate(true)
		setup["class_id"] = requested
		new_player.call("apply_character_setup", setup)

	var camera: Camera2D = new_player.get_node_or_null("Camera2D") as Camera2D
	if camera != null:
		camera.make_current()
	GameState.bind_player(new_player)
	player_changed.emit(new_player)

## Move the existing actor and update both player implementations' respawn anchors.
func move_to_spawn(spawn: Vector2) -> void:
	global_position = spawn
	if is_instance_valid(active_player):
		active_player.position = Vector2.ZERO
		if "spawn_position" in active_player:
			active_player.set("spawn_position", spawn)
		var camera := active_player.get_node_or_null("Camera2D") as Camera2D
		if camera != null:
			camera.reset_smoothing()

func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not enable_debug_switching or not event is InputEventKey:
		return
	if not event.pressed or event.echo:
		return
	var choice := ""
	match event.keycode:
		KEY_F1: choice = "Warrior"
		KEY_F2: choice = "Ranger"
		KEY_F3: choice = "Magister"
		KEY_F4: choice = "Hierophant"
	if choice != "":
		spawn_class(choice)
		get_viewport().set_input_as_handled()
