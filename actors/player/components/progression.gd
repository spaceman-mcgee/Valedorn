class_name ValProgression
extends Node

signal xp_changed(current: int, required: int)
signal level_changed(new_level: int)

const DEFAULT_RULES: ValProgressionRules = preload("res://data/progression/early_game.tres")
@export var rules: ValProgressionRules = DEFAULT_RULES
@export var level: int = 1
var experience: int = 0
var lifetime_xp: int = 0
var managed := false

func xp_required() -> int:
	return rules.xp_required(level)

func gain_xp(amount: int, source_level := 0) -> int:
	if source_level > 0 and level - source_level >= rules.trivial_level_gap:
		amount = floori(amount * rules.trivial_xp_multiplier)
	experience += maxi(0, amount)
	lifetime_xp += maxi(0, amount)
	_check_levels()
	if managed and amount > 0:
		GameState.game_event.emit("xp", {"amount": amount})
	return maxi(0, amount)

func _check_levels() -> void:
	if managed:
		GameState.check_rank(level, lifetime_xp)
	while experience >= xp_required():
		if managed and level >= GameState.rank_definition().cap:
			experience = mini(experience, xp_required() * rules.bank_levels)
			break
		experience -= xp_required()
		level += 1
		if managed:
			GameState.check_rank(level, lifetime_xp)
		level_changed.emit(level)
	xp_changed.emit(experience, xp_required())
