class_name ValProgression
extends Node
signal xp_changed(current: int, required: int)
signal level_changed(new_level: int)

@export var level: int = 1
var experience: int = 0

func xp_required() -> int:
    return 70 + 35 * (level - 1)

func gain_xp(amount: int) -> void:
    experience += maxi(0, amount)
    while experience >= xp_required():
        experience -= xp_required()
        level += 1
        level_changed.emit(level)
    xp_changed.emit(experience, xp_required())
