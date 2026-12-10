class_name ValOverworldGeography
extends Resource
## All outline vertices, settlement anchors and road bends are normalized.

@export var standard_size := Vector2(230400, 307200)
## An ID, display label and normalized polygon for each named region.
@export var regions: Array[Dictionary]
@export var land: Array[PackedVector2Array]
## Each feature contains polygon, terrain, and optional blocked.
@export var features: Array[Dictionary]
## ID to point, label, optional size in pixels and optional PackedScene.
@export var settlements: Dictionary
## Roads may explicitly cross blocked terrain listed in crossings.
@export var roads: Array[Dictionary]
@export var colors := {
	"ocean": Color("275374"), "river": Color("3a7798"), "rock": Color("766d62"),
	"snow": Color("bfcfd6"), "marsh": Color("557053"), "forest": Color("33583a"),
	"field": Color("728351"), "town": Color("a39679"), "bridge": Color("aa8056")
}

func world_size(preset: int) -> Vector2:
	return standard_size * [0.65, 1.0, 1.5][clampi(preset, 0, 2)]

func region_at(point: Vector2, size: Vector2) -> String:
	for region in regions:
		if Geometry2D.is_point_in_polygon(point / size, region.polygon):
			return region.label
	return ""

func anchor(id: String, size: Vector2) -> Vector2:
	return settlements[id].point * size

func road_points(road: Dictionary, size: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array([anchor(road.from, size)])
	for bend: Vector2 in road.get("bends", PackedVector2Array()):
		points.append(bend * size)
	points.append(anchor(road.to, size))
	return points

func route(origin: String, destination: String, size: Vector2) -> Dictionary:
	if not settlements.has(origin) or not settlements.has(destination):
		return {}
	var distances := {origin: 0.0}
	var paths := {origin: [origin]}
	var closed := {}
	while true:
		var current := ""
		var best := INF
		for id: String in distances:
			if not closed.has(id) and distances[id] < best:
				current = id
				best = distances[id]
		if current.is_empty():
			return {}
		if current == destination:
			return {"pixels": best, "settlements": paths[current]}
		closed[current] = true
		for road in roads:
			if current not in [road.from, road.to]:
				continue
			var next: String = road.to if current == road.from else road.from
			var points := road_points(road, size)
			var distance := best
			for index in range(1, points.size()):
				distance += points[index - 1].distance_to(points[index])
			if distance < distances.get(next, INF):
				distances[next] = distance
				paths[next] = paths[current] + [next]
	return {}
