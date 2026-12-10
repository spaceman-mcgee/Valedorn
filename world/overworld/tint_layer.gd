class_name ValOverworldTintLayer
extends Node2D

var cells := {}
var tile_size := 32

func _draw() -> void:
	for cell: Vector2i in cells:
		draw_rect(Rect2(Vector2(cell * tile_size), Vector2.ONE * tile_size), cells[cell])
