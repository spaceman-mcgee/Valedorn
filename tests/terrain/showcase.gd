extends Node2D

const PLAYER = preload("res://world/class_entry/class_entry.tscn")
const DIRT := preload("res://assets/tiles/greenmere/terrain_test_grass_dirt.tres")
const COBBLE := preload("res://assets/tiles/greenmere/grass_cobblestone.tres")

func _ready() -> void:
	if not OS.is_debug_build():
		return
	_paint_sample($DirtPreview/Dirt, DIRT)
	_paint_sample($Cobblestone, COBBLE)
	var player := PLAYER.instantiate()
	player.use_game_state = false
	player.position = Vector2(222, 177)
	add_child(player)

func _paint_sample(layer: TileMapLayer, palette: TileSet) -> void:
	var mask := {}
	ValGroundPainter.fill_rect(mask, Rect2i(0, 0, 12, 7), 0)
	ValGroundPainter.fill_rect(mask, Rect2i(1, 3, 10, 2), 1)
	ValGroundPainter.fill_rect(mask, Rect2i(4, 1, 2, 5), 1)
	ValGroundPainter.fill_rect(mask, Rect2i(8, 4, 2, 2), 1)
	ValGroundPainter.fill_rect(mask, Rect2i(1, 5, 3, 2), 1)
	if layer is ValCornerGround:
		layer.paint(palette, mask)
	else:
		layer.paint(palette, mask, 7)
