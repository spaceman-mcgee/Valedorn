extends Node2D

const PLAYER = preload("res://world/class_entry/class_entry.tscn")

func _ready() -> void:
	var entry := PLAYER.instantiate()
	entry.position = Vector2(0, 45)
	entry.player_changed.connect($HUD.bind_player)
	add_child(entry)
	add_child(ValWorldLoot.new())

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://world/game_world/game_world.tscn")
