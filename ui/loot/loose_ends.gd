extends Node2D

const PLAYER = preload("res://world/class_entry/class_entry.tscn")

func _ready() -> void:
	var entry := PLAYER.instantiate()
	entry.position = Vector2(0, 45)
	entry.player_changed.connect($HUD.bind_player)
	add_child(entry)
	add_child(ValWorldLoot.new())
	if GameState.location.get("spawn") == "greenmere":
		ValWalkExit.add_exit(self, Vector2(0, 100), Vector2(128, 20), GameState.SETTLEMENT, "loom")

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		GameState.travel_to(GameState.SETTLEMENT if GameState.has_character() and GameState.location.get("spawn") != "arena" else GameState.ARENA, "loom")
