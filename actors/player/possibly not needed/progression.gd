
extends Node

signal level_changed(new_level: int)
signal experience_changed(current: int, required: int)

@export var level: int = 1

var experience: int = 0

const WARRIOR_UNLOCKS := {
	"charged_cleave": 1,
	"whirlwind": 3,
	"shield_rush": 5,
	"blade_tempest": 10
}


func xp_required() -> int:
	return 70 + 35 * (level - 1)


func gain_xp(amount: int) -> void:
	experience += maxi(0, amount)

	while experience >= xp_required():
		var required := xp_required()

		experience -= required
		level += 1

		level_changed.emit(level)
		print("LEVEL UP! Now level ", level)

	experience_changed.emit(
		experience,
		xp_required()
	)


func can_use_ability(ability_id: String) -> bool:
	if not WARRIOR_UNLOCKS.has(ability_id):
		return false

	return level >= WARRIOR_UNLOCKS[ability_id]
