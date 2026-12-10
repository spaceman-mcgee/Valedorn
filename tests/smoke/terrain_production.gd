extends SceneTree

const REFERENCE := "res://tests/tile_testing/terrain_test.tscn"
const CAVE := "res://assets/tiles/cave/cave_ground.tres"
const REGION := "res://world/travel/greenmere/greenmere_road.tscn"
const PALETTE := "res://assets/tiles/greenmere/terrain_test_grass_dirt.tres"
const CORNERS := [TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
	TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER]
const OFFSETS := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var reference := (load(REFERENCE) as PackedScene).instantiate()
	root.add_child(reference)
	var layer: TileMapLayer = reference.get_node("ground")
	if layer.get_used_cells().size() != 199 or layer.tile_set.resource_path != PALETTE 			or layer.tile_set.tile_size != Vector2i(32, 32):
		fail("TerrainTest did not retain its authored layer or palette")
		return

	var painter := load("res://world/terrain/corner_ground.gd").new() as TileMapLayer
	root.add_child(painter)
	var samples := {}
	# Place all 16 corner masks in isolated 2×2 patches, including diagonals.
	for mask in range(16):
		for index in range(4):
			samples[Vector2i(mask * 4, 0) + OFFSETS[index]] = (mask >> index) & 1
	if not painter.paint(layer.tile_set, samples):
		fail("TerrainTest does not supply every corner pattern")
		return
	for cell in painter.get_used_cells():
		var data := painter.get_cell_tile_data(cell)
		for index in range(4):
			if data.get_terrain_peering_bit(CORNERS[index]) != samples.get(cell + OFFSETS[index], 0):
				fail("Output corners did not match logical ground")
				return

	var cave := load(CAVE) as TileSet
	if cave.tile_size != Vector2i(32, 32) or cave.get_terrain_set_mode(0) != TileSet.TERRAIN_MODE_MATCH_CORNERS \
			or not painter.paint(cave, samples):
		fail("Cave atlas did not supply every 32×32 corner pattern")
		return
	for scene in ["res://world/dungeons/dungeon.tscn", "res://world/dungeons/greenfold/greenfold.tscn"]:
		change_scene_to_file(scene)
		await scene_changed
		var cave_ground := current_scene.get_node("GroundArt") as TileMapLayer
		if cave_ground.tile_set != cave or cave_ground.collision_enabled or cave_ground.navigation_enabled \
				or cave_ground.get_used_cells().is_empty():
			fail("Dungeon did not render a visual-only cave layer")
			return

	change_scene_to_file(REGION)
	await scene_changed
	var region := current_scene
	var authored_road: Array = region.road.duplicate()
	var expected_tile_data: PackedByteArray = region.ground_layer.tile_map_data
	for seed_value in [17, 127, 81592]:
		region.state.seed_value = seed_value
		region._build_geography()
		if region.road != authored_road or region.ground_layer.tile_map_data != expected_tile_data:
			fail("Wilderness seed changed protected road rendering")
			return
	if region.ground_layer.collision_enabled or region.ground_layer.navigation_enabled:
		fail("Terrain art introduced gameplay collision or navigation")
		return
	print("PASS terrain: saved reference, all 16 corner patterns, fixed road art across three seeds")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
