class_name ValDungeonRoom
extends Node2D

const SIZE := Vector2i(384, 256)
const CELL := 32
const WALL := 16.0
const OPENING := 80.0

func build(
	doors: Array[Vector2i],
	floor_textures: Array[Texture2D] = [],
	wall_color: Color = Color("#374454"),
	art_seed: int = 0,
	draw_legacy_floor := true
) -> void:
	if draw_legacy_floor:
		_build_legacy_floor(floor_textures, art_seed)

	for direction in ValDungeonLayout.DIRECTIONS:
		var horizontal: bool = direction.y != 0
		var length := float(SIZE.x if horizontal else SIZE.y)
		var center := Vector2(SIZE) / 2.0 * (Vector2.ONE + Vector2(direction))
		if doors.has(direction):
			var segment := (length - OPENING) / 2.0
			var offset := (length + OPENING) / 4.0
			var tangent := Vector2.RIGHT if horizontal else Vector2.DOWN
			add_wall(center - tangent * offset, segment, horizontal, wall_color)
			add_wall(center + tangent * offset, segment, horizontal, wall_color)
		else:
			add_wall(center, length, horizontal, wall_color)

func _build_legacy_floor(floor_textures: Array[Texture2D], art_seed: int) -> void:
	var floor_layer := TileMapLayer.new()
	floor_layer.name = "Floor"
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(CELL, CELL)
	var textures := floor_textures
	if textures.is_empty():
		textures = [preload("res://assets/tiles/darkstone.png")]
	for texture in textures:
		var atlas := TileSetAtlasSource.new()
		atlas.texture = texture
		atlas.texture_region_size = Vector2i(CELL, CELL)
		atlas.create_tile(Vector2i.ZERO)
		tiles.add_source(atlas)
	floor_layer.tile_set = tiles
	add_child(floor_layer)
	var random := RandomNumberGenerator.new()
	random.seed = art_seed
	for x in range(SIZE.x / CELL):
		for y in range(SIZE.y / CELL):
			floor_layer.set_cell(Vector2i(x, y), random.randi_range(0, textures.size() - 1), Vector2i.ZERO)

func add_wall(center: Vector2, length: float, horizontal: bool, wall_color: Color) -> void:
	var dimensions := Vector2(length, WALL) if horizontal else Vector2(WALL, length)
	var body := StaticBody2D.new()
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	var visual := Polygon2D.new()
	var half := dimensions / 2.0
	visual.polygon = PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	visual.color = wall_color
	body.add_child(visual)
	add_child(body)
