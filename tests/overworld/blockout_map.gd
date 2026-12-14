extends Control

var streamer: ValOverworldStreamer
var player: Node2D
var show_chunks := false

func map_point(point: Vector2) -> Vector2:
	return point / streamer.sampler.size * size

func _draw() -> void:
	if streamer == null:
		return
	var source := streamer.sampler.geography
	draw_rect(Rect2(Vector2.ZERO, size), source.colors.ocean)
	for polygon in source.land:
		draw_colored_polygon(_scaled(polygon), Color("6f865a"))
	for feature in source.features:
		draw_colored_polygon(_scaled(feature.polygon), source.colors.get(feature.terrain, Color.GRAY))
	for road in source.roads:
		var line := PackedVector2Array()
		for point in source.road_points(road, streamer.sampler.size):
			line.append(map_point(point))
		draw_polyline(line, Color("e8ce93"), 2.0)
	if show_chunks:
		for region in source.regions:
			var boundary := _scaled(region.polygon)
			if not boundary.is_empty():
				boundary.append(boundary[0])
				draw_polyline(boundary, Color(1, 1, 1, 0.55), 1.0)
		for bounds: Rect2 in streamer.sampler.bounds.values():
			draw_rect(Rect2(map_point(bounds.position), map_point(bounds.size)), Color("f6d285"), false)
		var edge := streamer.chunk_tiles * ValOverworldSampler.TILE
		for key: Vector2i in streamer.loaded:
			draw_rect(Rect2(map_point(Vector2(key * edge)), map_point(Vector2.ONE * edge)), Color(1, 1, 1, 0.35), false)
	for id: String in source.settlements:
		var point := map_point(source.anchor(id, streamer.sampler.size))
		draw_circle(point, 4.0, Color.WHITE)
		draw_string(ThemeDB.fallback_font, point + Vector2(8, 3), source.settlements[id].label)
	if is_instance_valid(player):
		draw_circle(map_point(player.global_position), 5.0, Color("ff714d"))

func _scaled(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		result.append(point * size)
	return result
