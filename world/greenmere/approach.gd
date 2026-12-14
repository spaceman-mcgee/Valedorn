extends Node2D

const PLAYER = preload("res://world/class_entry/class_entry.tscn")
const TERRAIN = preload("res://assets/tiles/greenmere/terrain_test_grass_dirt.tres")

const TRAINING = preload("res://world/training/training_grounds.tscn")
const TRAINING_Y := 2368

func _enter_tree() -> void:
	if OS.is_debug_build():
		var lines: Array[Rect2] = [Rect2(-152, -8, 32, TRAINING_Y - 135), Rect2(120, -8, 32, TRAINING_Y - 135)]
		$Trees.rows = lines

func _ready() -> void:
	var surfaces := {}
	ValGroundPainter.fill_rect(surfaces, Rect2i(-5, -1, 10, 16), 0)
	ValGroundPainter.fill_rect(surfaces, Rect2i(-2, -1, 4, 16), 1)
	if OS.is_debug_build():
		ValGroundPainter.fill_rect(surfaces, Rect2i(-5, 15, 10, 56), 0)
		ValGroundPainter.fill_rect(surfaces, Rect2i(-2, 15, 4, 56), 1)
	var ground := ValCornerGround.new()
	ground.z_index = -2
	add_child(ground)
	ground.paint(TERRAIN, surfaces)

	var entry := PLAYER.instantiate() as ValClassEntry
	var spawn: Marker2D = $TownReturn if GameState.location.get("spawn") == "town" else $PlayerSpawn
	entry.position = spawn.position
	entry.enable_debug_switching = false
	entry.player_changed.connect($HUD.bind_player)
	add_child(entry)
	if OS.is_debug_build():
		$HUD/Notice.text += " · Training Grounds south"
		var grounds := TRAINING.instantiate()
		grounds.position.y = TRAINING_Y
		grounds.entry = entry
		add_child(grounds)
	ValWalkExit.add_exit(self, Vector2(0, 4), Vector2(224, 16), GameState.SETTLEMENT, "south")
