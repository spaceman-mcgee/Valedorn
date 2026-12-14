extends Control

var region: Node2D

func _draw() -> void:
	if not is_instance_valid(region):
		return
	var bounds: Rect2i = region.profile.bounds
	var tile := minf(size.x / bounds.size.x, size.y / bounds.size.y)
	var offset := (size - Vector2(bounds.size) * tile) / 2.0
	draw_rect(Rect2(offset, Vector2(bounds.size) * tile), Color("#202629"))
	for cell: Vector2i in region.state.explored:
		if bounds.has_point(cell):
			_cell(cell, bounds, offset, tile, Color("#486849"))
	for cell: Vector2i in region.road:
		_cell(cell, bounds, offset, tile, Color("#d6b581"))
	for gate: Vector2i in region.gates:
		draw_circle(offset + (Vector2(gate - bounds.position) + Vector2(0.5, 0.5)) * tile, 4, Color("#efa455"))
	var player: Node2D = region.entry.active_player
	var grid: Vector2 = region.to_local(player.global_position) / region.CELL
	draw_circle(offset + (grid - Vector2(bounds.position)) * tile, 4.5, Color.WHITE)

func _cell(cell: Vector2i, bounds: Rect2i, offset: Vector2, tile: float, tint: Color) -> void:
	draw_rect(Rect2(offset + Vector2(cell - bounds.position) * tile, Vector2.ONE * tile), tint)
