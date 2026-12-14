class_name ValTravelTerrain
extends Resource

@export var texture: Texture2D
@export_range(0.0, 100.0) var weight := 1.0
@export var blocked := false

@export var atlas_source_id := -1
@export var atlas_coords := Vector2i.ZERO
