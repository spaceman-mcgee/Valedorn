extends Node2D

const PLAYER = preload("res://world/class_entry/class_entry.tscn")
const DIRT := preload("res://assets/tiles/greenmere/grass_dirt.tres")
const COBBLE := preload("res://assets/tiles/greenmere/grass_cobblestone.tres")

func _ready() -> void:
	if not OS.is_debug_build():
		return
	_paint_sample($Dirt, DIRT)
	_paint_sample($Cobblestone, COBBLE)
	var player := PLAYER.instantiate()
	player.use_game_state = false
	player.position = Vector2(222, 177)
	add_child(player)

func _paint_sample(layer: TileMapLayer, palette: TileSet) -> void:
	var mask := {}
	ValGroundPainter.fill_rect(mask, Rect2i(0, 0, 24, 15), 0)
	ValGroundPainter.fill_rect(mask, Rect2i(2, 6, 20, 3), 1)
	ValGroundPainter.fill_rect(mask, Rect2i(9, 2, 3, 11), 1)
	ValGroundPainter.fill_rect(mask, Rect2i(16, 8, 3, 5), 1)
	ValGroundPainter.fill_rect(mask, Rect2i(3, 10, 5, 3), 1)
	layer.paint(palette, mask, 7)
