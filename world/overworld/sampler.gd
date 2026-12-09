class_name ValOverworldSampler
extends RefCounted

const TILE := 32
var geography: ValOverworldGeography
var size: Vector2
var segments: Array[Dictionary]
var bounds: Dictionary
var noise := FastNoiseLite.new()

func configure(source: ValOverworldGeography, preset: int) -> void:
	geography = source
	size = source.world_size(preset)
	segments.clear()
	bounds.clear()
	noise.seed = 42017
	noise.frequency = 0.06
	for road in source.roads:
		var points := source.road_points(road, size)
		var radius := maxf(48, road.get("width", 128) / 2.0)
		for index in range(1, points.size()):
			var a := points[index - 1]
			var b := points[index]
			segments.append({"a": a, "b": b, "radius": radius,
				"crossings": road.get("crossings", []),
				"bounds": Rect2(a.min(b), (a - b).abs()).grow(radius + TILE)})
	for id: String in source.settlements:
		var extent: Vector2 = source.settlements[id].get("size", Vector2(640, 480))
		bounds[id] = Rect2(source.anchor(id, size) - extent / 2.0, extent)

func sample(cell: Vector2i) -> String:
	var point := (Vector2(cell) + Vector2(0.5, 0.5)) * TILE
	var normalized := point / size
	var material := "ocean"
	for polygon in geography.land:
		if Geometry2D.is_point_in_polygon(normalized, polygon):
			material = "grass"
			break
	if material == "ocean":
		return material
	for feature in geography.features:
		if Geometry2D.is_point_in_polygon(normalized, feature.polygon):
			material = feature.terrain
			if feature.get("blocked", false):
				material = "blocked_" + material
	for segment in segments:
		if segment.bounds.has_point(point) and Geometry2D.get_closest_point_to_segment(point, segment.a, segment.b).distance_squared_to(point) <= segment.radius ** 2:
			if not blocked(material):
				return "road"
			var terrain := material.trim_prefix("blocked_")
			if terrain in segment.crossings:
				return "bridge" if terrain == "river" else "road"
	if blocked(material):
		return material
	for rect: Rect2 in bounds.values():
		if rect.has_point(point):
			return "town"
	if material == "grass":
		var value := noise.get_noise_2dv(Vector2(cell))
		if value > 0.35:
			return "forest"
		if value < -0.34:
			return "field"
	return material

static func blocked(material: String) -> bool:
	return material == "ocean" or material.begins_with("blocked_")
