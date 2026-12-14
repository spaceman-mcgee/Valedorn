class_name ValWarriorEffects
extends RefCounted

var values := {}
var rhythm := 0
var decay := 0.0
var haste := 0.0
var perpetual := 0.0
var opening := 0.0
var counter := 0.0
var attack_landed := false
var combo_hits := 0
var last_critical := false

func value(id: String) -> float:
	return values.get(id, 0.0)

func clear() -> void:
	rhythm = 0
	decay = 0.0
	haste = 0.0
	perpetual = 0.0
	opening = 0.0
	counter = 0.0
	attack_landed = false
	combo_hits = 0

func advance(delta: float) -> void:
	perpetual = maxf(0.0, perpetual - delta)
	haste = maxf(0.0, haste - delta)
	opening = maxf(0.0, opening - delta)
	counter = maxf(0.0, counter - delta)
	decay -= delta
	if rhythm > 0 and decay <= 0.0:
		rhythm -= 1
		decay = 1.0

static func hostile(area: Node) -> Node:
	var actor := area.get_parent()
	if actor != null and actor.is_in_group("hostile_combatant") and actor.get("health") > 0:
		return actor
	return null

func begin_attack(step := 0) -> void:
	attack_landed = false
	if step == 1:
		combo_hits = 0

func landed() -> void:
	if attack_landed:
		return
	attack_landed = true
	if value("rhythm") > 0.0:
		if rhythm == 6 and perpetual <= 0.0:
			perpetual = value("perpetual_duration")
		rhythm = mini(7, rhythm + 1)
		decay = 3.0

func finish(step: int, energy: ValEnergy) -> void:
	if not attack_landed:
		rhythm = maxi(0, rhythm - 1)
	elif step > 0:
		combo_hits += 1
	if step == 3 and combo_hits == 3:
		energy.restore(value("combo_energy"))
		if value("combo_rhythm") > 0 and rhythm > 0:
			decay = 3.0

func perfect_dodge(energy: ValEnergy) -> void:
	energy.restore(value("dodge_energy"))
	if value("dodge_haste") > 0:
		haste = 3.0
	if value("dodge_attack") > 0:
		opening = 4.0

func damage(base: int, light: bool, eligible: bool) -> int:
	var multiplier := 1.0 + (value("light_damage") if light else 0.0)
	if eligible and opening > 0.0:
		multiplier += value("dodge_attack")
		opening = 0.0
	if eligible and light and counter > 0.0:
		multiplier += value("parry_attack")
		counter = 0.0
	last_critical = eligible and value("crit_chance") > 0.0 and randf() < value("crit_chance")
	if last_critical:
		multiplier *= 1.5
	return roundi(base * multiplier)

func status_text() -> String:
	var flags := PackedStringArray()
	if rhythm > 0:
		flags.append("Rhythm ×%d" % rhythm)
	if perpetual > 0.0:
		flags.append("Perpetual Motion")
	if haste > 0.0:
		flags.append("Haste")
	if opening > 0.0:
		flags.append("Opening Gambit")
	if counter > 0.0:
		flags.append("Counterforce")
	return " · ".join(flags)
