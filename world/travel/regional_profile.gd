class_name ValRegionalProfile
extends Resource

@export var region_id: StringName
@export var region_name := "Travel region"
@export var road_texture: Texture2D = preload("res://assets/tiles/path.png")
@export var roadside_texture: Texture2D = preload("res://assets/tiles/grass.png")
@export var tile_set: TileSet
@export var ground_palette: TileSet
@export var ground_terrain_set := 0
@export var grass_terrain := 0
@export var path_terrain := 1
@export var default_seed := 7007
@export var bounds := Rect2i(0, 0, 46, 30)
@export var terrain: Array[ValTravelTerrain]
## Optional walkable transition tile on the first wilderness cell beside authored ground.
@export var edge_terrain: ValTravelTerrain
@export var spawn_rules: Array[ValTravelSpawnRule]
@export_range(1, 20) var site_stride := 2
@export_range(1, 100) var refresh_days := 7
@export_range(1, 100) var baseline_difficulty := 1
## Each Vector2i is (minimum distance in cells, added difficulty). Sorted by distance.
@export var difficulty_bands: Array[Vector2i] = [Vector2i(0, 0), Vector2i(4, 1), Vector2i(8, 3), Vector2i(12, 5)]
@export var health_per_difficulty := 15
@export var damage_per_difficulty := 3
@export_range(100, 3000) var activation_radius := 600.0

func difficulty(distance: int) -> int:
	var result := baseline_difficulty
	for band in difficulty_bands:
		if distance >= band.x:
			result = baseline_difficulty + band.y
	return result

@export var wildlife: ValWildlifeProfile
