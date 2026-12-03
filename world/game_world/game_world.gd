extends Node2D

@export var player_scene: PackedScene
@onready var player_spawn: Marker2D = $PlayerSpawn

func _ready() -> void:
	if player_scene == null:
		push_error("GameWorld needs a ClassEntry scene.")
		return

	var entry := player_scene.instantiate() as ValClassEntry
	entry.position = to_local(player_spawn.global_position)
	entry.player_changed.connect($HUD.bind_player)
	add_child(entry)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F6:
			get_tree().change_scene_to_file("res://world/dungeons/dungeon.tscn")
		KEY_F7:
			get_tree().change_scene_to_file("res://world/dungeons/greenfold/greenfold.tscn")
		KEY_F8:
			get_tree().change_scene_to_file("res://world/travel/greenmere/greenmere_road.tscn")
