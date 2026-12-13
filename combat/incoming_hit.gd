class_name ValIncomingHit
extends RefCounted
## One packet per attack instance against a player. Reuse it for duplicate callbacks.

enum Trait { BLOCKABLE = 1, PARRYABLE = 2, GUARD_BREAK = 4, PROJECTILE = 8, ENVIRONMENT = 16 }

var source: Node2D
var amount: int
var direction: Vector2
var traits: int
var consumed := false

func _init(attacker: Node2D, damage: int, travel_direction: Vector2, flags := 3) -> void:
	source = attacker
	amount = damage
	direction = travel_direction
	traits = flags

func has_trait(flag: int) -> bool:
	return (traits & flag) != 0

func from_live_hostile() -> bool:
	return is_instance_valid(source) and source.is_inside_tree() and not source.is_queued_for_deletion() \
		and source.is_in_group("hostile_combatant") and source.get("health") > 0
