class_name ValAttackModifiers
extends Resource
## A resolved attack profile. Future equipment and skill systems can fill a
## per-character copy and hand it to the attack without owning player movement.

@export var shield: ValShieldRules
@export var label := "Base Warrior"
@export_range(0.0, 128.0) var minimum_displacement := 11.2
@export_range(0.0, 128.0) var maximum_displacement := 32.0
@export_range(0.01, 0.50, 0.01) var momentum_duration := 0.22
@export_range(1.1, 5.0, 0.1) var deceleration_power := 2.0
@export_range(0.1, 4.0, 0.1) var charge_power := 1.0
## Radians per second. Zero locks the direction chosen at release.
@export_range(0.0, 4.0, 0.1) var steering_rate := 0.0
@export_range(0.0, 4.0, 0.05) var damage_multiplier := 1.0
@export_range(0.25, 2.0, 0.05) var animation_speed := 1.0
@export_range(0.0, 1.0, 0.01) var recovery_seconds := 0.0
## Added to the target's own hit reaction, when supported.
@export_range(0.0, 400.0, 5.0) var enemy_knockback := 0.0
@export_range(0.0, 1.0, 0.01) var enemy_stagger := 0.0
@export_range(0, 100) var interruption_threshold := 0
@export_range(0.0, 0.95, 0.05) var charge_damage_resistance := 0.0
@export_range(0.0, 1.0, 0.05) var charge_move_multiplier := 0.50

func displacement(charge_ratio: float) -> float:
	return lerpf(minf(minimum_displacement, maximum_displacement), maximum_displacement,
		pow(clampf(charge_ratio, 0.0, 1.0), maxf(charge_power, 0.01)))

## Cumulative travel, so fractional physics steps still sum to a fixed distance.
func travel_fraction(seconds: float, duration: float) -> float:
	return 1.0 - pow(1.0 - clampf(seconds / maxf(duration, 0.001), 0.0, 1.0),
		maxf(deceleration_power, 1.01))
