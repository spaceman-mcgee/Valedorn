
extends Area2D

func take_damage(amount: int) -> void:
	var actor := get_parent()

	if actor.has_method("take_damage"):
		actor.call("take_damage", amount)
