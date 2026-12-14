class_name ValProgressionRules
extends Resource

@export var xp_base := 70
@export var xp_step := 35
@export var bank_levels := 2
@export var health_per_level := 2
@export var energy_per_level := 0
@export var trivial_level_gap := 6
@export_range(0.0, 1.0) var trivial_xp_multiplier := 0.25
@export var ranks: Array[Dictionary]

func xp_required(level: int) -> int:
	return maxi(1, xp_base + xp_step * (level - 1))
