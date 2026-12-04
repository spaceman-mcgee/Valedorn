extends Node2D

const PLAYER = preload("res://world/class_entry/class_entry.tscn")
const TERRAIN = preload("res://assets/tiles/greenmere/terrain_test_grass_dirt.tres")

func _ready() -> void:
	var surfaces := {}
	ValGroundPainter.fill_rect(surfaces, Rect2i(-5, -1, 10, 16), 0)
	ValGroundPainter.fill_rect(surfaces, Rect2i(-2, -1, 4, 16), 1)
	var ground := ValCornerGround.new()
	ground.z_index = -2
	add_child(ground)
	ground.paint(TERRAIN, surfaces)

	var entry := PLAYER.instantiate() as ValClassEntry
	var spawn: Marker2D = $TownReturn if GameState.location.get("spawn") == "town" else $PlayerSpawn
	entry.position = spawn.position
	entry.player_changed.connect($HUD.bind_player)
	add_child(entry)
	ValWalkExit.add_exit(self, Vector2(0, 4), Vector2(224, 16), GameState.SETTLEMENT, "south")
