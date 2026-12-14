class_name ValCornerGround
extends TileMapLayer
## Render logical ground samples at cell centers. Each art tile spans four samples.

const SAMPLES := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]
const CORNERS := [TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
	TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER]

func paint(palette: TileSet, logical_ground: Dictionary, terrain_set := 0,
		grass_terrain := 0, path_terrain := 1, output_bounds := Rect2i()) -> bool:
	var lookup := _read_patterns(palette, terrain_set, grass_terrain, path_terrain)
	if lookup.size() != 16:
		push_error("Corner ground requires all 16 combinations for the selected terrain pair.")
		return false
	tile_set = palette
	collision_enabled = false
	navigation_enabled = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = Vector2(palette.tile_size) / 2.0
	clear()
	var render_cells := {}
	for sample: Vector2i in logical_ground:
		for offset in SAMPLES:
			render_cells[sample - offset] = true
	for cell: Vector2i in render_cells:
		if output_bounds.has_area() and not output_bounds.has_point(cell):
			continue
		var mask := 0
		for index in SAMPLES.size():
			if logical_ground.get(cell + SAMPLES[index], 0) == 1:
				mask |= 1 << index
		var tile: Vector4i = lookup[mask]
		set_cell(cell, tile.x, Vector2i(tile.y, tile.z), tile.w)
	return true

func _read_patterns(palette: TileSet, terrain_set: int, grass_terrain: int, path_terrain: int) -> Dictionary:
	var lookup := {}
	for index in palette.get_source_count():
		var source_id := palette.get_source_id(index)
		var atlas := palette.get_source(source_id) as TileSetAtlasSource
		if atlas == null:
			continue
		for tile_index in atlas.get_tiles_count():
			var coords := atlas.get_tile_id(tile_index)
			for alt_index in atlas.get_alternative_tiles_count(coords):
				var alternative := atlas.get_alternative_tile_id(coords, alt_index)
				var data := atlas.get_tile_data(coords, alternative)
				if data.terrain_set != terrain_set:
					continue
				var mask := 0
				var valid := true
				for corner in CORNERS.size():
					var terrain := data.get_terrain_peering_bit(CORNERS[corner])
					if terrain == path_terrain:
						mask |= 1 << corner
					elif terrain != grass_terrain:
						valid = false
						break
				if valid and not lookup.has(mask):
					lookup[mask] = Vector4i(source_id, coords.x, coords.y, alternative)
	return lookup
