class_name ValGroundPainter
extends TileMapLayer
## Paints visual material masks using the authored profiles on full-size tiles.

const CARDINALS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const FULL_EDGE := 255
const EDGE_SAMPLES := 8

func paint(palette: TileSet, surfaces: Dictionary, art_seed: int) -> void:
	tile_set = palette
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collision_enabled = false
	navigation_enabled = false
	clear()
	var tiles := _read_tiles(palette)
	if tiles.is_empty():
		return

	var choices := {}
	var candidates := {}
	var cost_cache := _build_edge_costs(tiles)
	for cell: Vector2i in surfaces:
		var terrain: int = surfaces[cell]
		var path_neighbors := 0
		for direction in CARDINALS:
			path_neighbors += int(surfaces.get(cell + direction, 0))
		var ranked: Array[Vector2i] = []
		for index in tiles.size():
			var tile: Dictionary = tiles[index]
			var target := (100 if path_neighbors >= 3 else 86) if terrain == 1 else 0
			var penalty := absi(target - tile.coverage)
			# Solid material interiors stay solid; mixed artwork belongs at the edges.
			if (terrain == 0 and tile.coverage > (3 if path_neighbors == 0 else 23)) or (terrain == 1 and tile.coverage < 50):
				penalty += 150
			for side in 4:
				if not surfaces.has(cell + CARDINALS[side]):
					continue
				var expected := FULL_EDGE if terrain == 1 and surfaces[cell + CARDINALS[side]] == 1 else 0
				penalty += _mismatch(tile.edges[side], expected)
			ranked.append(Vector2i(index, penalty * 5 + posmod(hash([art_seed, cell, index]), 3)))
		ranked.sort_custom(func(a: Vector2i, b: Vector2i): return a.y < b.y)
		candidates[cell] = ranked.slice(0, 5)
		choices[cell] = ranked[0].x

	# Relax both directions. Neighbor costs compare aligned strips along the original tile edges.
	var cells := surfaces.keys()
	for sweep in 2:
		for cell: Vector2i in cells:
			var best := 2147483647
			for candidate: Vector2i in candidates[cell]:
				var score := candidate.y
				var edge_cost: Array = cost_cache[candidate.x]
				for side in 4:
					var neighbor: int = choices.get(cell + CARDINALS[side], -1)
					if neighbor >= 0:
						score += edge_cost[neighbor][side]
				if score < best:
					best = score
					choices[cell] = candidate.x
		cells.reverse()
	for cell: Vector2i in choices:
		var selected: Vector3i = tiles[choices[cell]].ref
		set_cell(cell, selected.x, Vector2i(selected.y, selected.z), tiles[choices[cell]].transform)

func _read_tiles(palette: TileSet) -> Array[Dictionary]:
	var tiles: Array[Dictionary] = []
	for index in palette.get_source_count():
		var source_id := palette.get_source_id(index)
		var atlas := palette.get_source(source_id) as TileSetAtlasSource
		if atlas == null:
			continue
		for tile_index in atlas.get_tiles_count():
			var coords := atlas.get_tile_id(tile_index)
			var data := atlas.get_tile_data(coords, 0)
			if data.get_custom_data("has_alpha"):
				continue
			var edges: Vector4i = data.get_custom_data("edge_profiles")
			var coverage: int = data.get_custom_data("path_coverage")
			var rotations := [0, TileSetAtlasSource.TRANSFORM_TRANSPOSE | TileSetAtlasSource.TRANSFORM_FLIP_H,
				TileSetAtlasSource.TRANSFORM_FLIP_H | TileSetAtlasSource.TRANSFORM_FLIP_V,
				TileSetAtlasSource.TRANSFORM_TRANSPOSE | TileSetAtlasSource.TRANSFORM_FLIP_V]
			for rotation in (4 if coverage > 10 and coverage < 94 else 1):
				tiles.append({"ref": Vector3i(source_id, coords.x, coords.y),
					"edges": edges, "coverage": coverage, "transform": rotations[rotation]})
				edges = Vector4i(edges.w, _reverse_edge(edges.x), edges.y, _reverse_edge(edges.z))
	return tiles

func _build_edge_costs(tiles: Array[Dictionary]) -> Array:
	var result := []
	for tile in tiles:
		var neighbors := []
		for other in tiles:
			var costs := PackedInt32Array()
			for side in 4:
				costs.append(_mismatch(tile.edges[side], other.edges[(side + 2) % 4]) * 12)
			neighbors.append(costs)
		result.append(neighbors)
	return result

func _reverse_edge(edge: int) -> int:
	var reversed := 0
	for shift in EDGE_SAMPLES:
		reversed = (reversed << 1) | ((edge >> shift) & 1)
	return reversed

func _mismatch(first: int, second: int) -> int:
	var difference := first ^ second
	var count := 0
	for shift in EDGE_SAMPLES:
		count += (difference >> shift) & 1
	return count

static func fill_rect(surfaces: Dictionary, rectangle: Rect2i, terrain: int) -> void:
	for y in range(rectangle.position.y, rectangle.end.y):
		for x in range(rectangle.position.x, rectangle.end.x):
			surfaces[Vector2i(x, y)] = terrain
