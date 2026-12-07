class_name ValPopulationProfile
extends Resource

@export var region := "greenmere"
@export var target := 7
@export var minimum := 3
@export var maximum := 12
@export_range(0.0, 3.0) var density := 1.0
@export_range(0.0, 1.0) var resident_fraction := 0.72
@export var refresh_days := 7
@export var activation_distance := 285.0
## Rectangles are verified accessible walk regions, in parent-local coordinates.
@export var movement_regions: Array[Rect2]
@export var people_per_10000_pixels := 0.0
@export var walking_routes: Array[PackedVector2Array]
@export var idle_points: Array[Vector2]
@export var first_names: Array[String]
@export var surnames: Array[String]
@export var personalities: Array[String]
@export var occupations: Array[Dictionary]
@export var appearance_pool: ValNpcAppearancePool
@export var rolodex: ValDialogueRolodex

func population_size() -> int:
	if movement_regions.is_empty():
		return 0
	var base := float(target)
	if people_per_10000_pixels > 0:
		base = 0.0
		for area in movement_regions:
			base += area.get_area() * people_per_10000_pixels / 10000.0
	return clampi(roundi(base * density), minimum, maximum)
