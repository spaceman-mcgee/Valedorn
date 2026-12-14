class_name ValShieldRules
extends Resource

@export var activation_cost := 7.0
@export var upkeep_per_second := 14.0
@export var parry_reward := 21.0
@export var parry_window := 0.20
@export var raise_again_delay := 0.35
@export var break_recovery := 0.70
@export_range(0.0, 360.0) var coverage_degrees := 120.0
@export_range(0.0, 1.0) var block_reduction := 0.70
@export_range(0.0, 1.0) var move_multiplier := 0.50
@export var turn_radians_per_second := 10.0
@export var attacker_stagger := 0.40
