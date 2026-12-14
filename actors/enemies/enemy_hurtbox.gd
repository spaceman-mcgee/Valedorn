extends Area2D

# Attach to the Hurtbox Area2D, NOT to its CollisionShape2D.
func take_damage(amount: int) -> void:
	var actor := get_parent()
	if actor != null and actor.has_method("take_damage"):
		actor.call("take_damage", amount)

func take_heavy_damage(amount: int, direction: Vector2, impulse: float, stagger: float) -> void:
	var actor := get_parent()
	take_damage(amount)
	if actor != null and actor.has_method("apply_heavy_reaction"):
		actor.apply_heavy_reaction(direction, impulse, stagger)
