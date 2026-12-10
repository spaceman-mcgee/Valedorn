class_name ValTravelSpawnRule
extends Resource

enum Kind { VEGETATION, ENEMY, CHEST, HARVEST, STRUCTURE, ENCOUNTER, SECRET, WANDERER }
@export var id: StringName
@export var title: String
@export var kind: Kind
@export var scene: PackedScene
@export var texture: Texture2D
@export var loot_table: ValLootTable
@export var bonus_loot_table: ValLootTable
@export var persistent := false
@export var rare := false
@export_range(0, 1000) var numerator := 1
@export_range(1, 1000) var denominator := 7
@export_range(0, 200) var minimum := 0
@export_range(0, 200) var maximum := 8
@export_range(1, 30) var spacing := 2
@export_range(1, 100) var minimum_difficulty := 1
@export_range(1, 100) var maximum_difficulty := 100

func is_actor() -> bool:
	return kind in [Kind.ENEMY, Kind.ENCOUNTER, Kind.WANDERER]

@export var treasure_owner := ""
@export var fortune_cave := false
@export var cave_guard: PackedScene
