class_name ValGroundPainter
extends TileMapLayer
## Renders a grass/path mask. World layout and physics belong to the caller.

const PEERS := [
	TileSet.CELL_NEIGHBOR_RIGHT_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
	TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
	TileSet.CELL_NEIGHBOR_LEFT_SIDE, TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER,
	TileSet.CELL_NEIGHBOR_TOP_SIDE, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
]
const CARDINALS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

func paint(palette: TileSet, surfaces: Dictionary, art_seed: int) -> void:
	tile_set = palette
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collision_enabled = false
	navigation_enabled = false
	clear()
	var variants := {}
	var solid := [[], []]
	for index in palette.get_source_count():
		var source_id := palette.get_source_id(index)
		var atlas := palette.get_source(source_id) as TileSetAtlasSource
		if atlas == null:
			continue
		for tile_index in atlas.get_tiles_count():
			var coords := atlas.get_tile_id(tile_index)
			var data := atlas.get_tile_data(coords, 0)
			if data.terrain_set != 0 or data.terrain not in [0, 1]:
				continue
			var signature := data.terrain << 8
			for bit in PEERS.size():
				if data.get_terrain_peering_bit(PEERS[bit]) == 1:
					signature |= 1 << bit
			var ref := Vector3i(source_id, coords.x, coords.y)
			if not variants.has(signature):
				variants[signature] = []
			variants[signature].append(ref)
			var surface: int = data.get_custom_data("solid_surface")
			if surface in [1, 2]:
				solid[surface - 1].append(ref)

	for cell: Vector2i in surfaces:
		var terrain: int = surfaces[cell]
		var signature := terrain << 8
		if terrain == 1:
			for index in CARDINALS.size():
				var side: Vector2i = CARDINALS[index]
				var next_side: Vector2i = CARDINALS[(index + 1) % 4]
				if surfaces.get(cell + side, 0) == 1:
					signature |= 1 << (index * 2)
					if surfaces.get(cell + next_side, 0) == 1 and surfaces.get(cell + side + next_side, 0) == 1:
						signature |= 1 << (index * 2 + 1)
		# A missing transition falls back to solid art without changing the path mask.
		var options: Array = variants.get(signature, solid[terrain])
		if not options.is_empty():
			var selected: Vector3i = options[posmod(hash([art_seed, cell]), options.size())]
			set_cell(cell, selected.x, Vector2i(selected.y, selected.z))

static func fill_rect(surfaces: Dictionary, rectangle: Rect2i, terrain: int) -> void:
	for y in range(rectangle.position.y, rectangle.end.y):
		for x in range(rectangle.position.x, rectangle.end.x):
			surfaces[Vector2i(x, y)] = terrain
