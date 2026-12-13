class_name ValShieldGuard
extends RefCounted

signal parried(hit: ValIncomingHit)

enum State { READY, RAISING, GUARDING, LOWERING, BROKEN }

var state := State.READY
var rules: ValShieldRules
var facing := Vector2.DOWN
var timer := 0.0
var feedback := ""
var flash := 0.0
var last_damage := 0

func raised() -> bool:
	return state == State.RAISING or state == State.GUARDING

func raise_shield(config: ValShieldRules, energy: ValEnergy, aim: Vector2) -> bool:
	if config == null or state != State.READY or not energy.try_spend(config.activation_cost):
		return false
	rules = config
	if energy.current <= 0.00001:
		break_guard()
		return false
	facing = aim.normalized()
	timer = maxf(0.0, rules.parry_window)
	state = State.RAISING if timer > 0.0 else State.GUARDING
	return true

func lower() -> void:
	if raised():
		state = State.LOWERING
		timer = rules.raise_again_delay

func break_guard() -> void:
	state = State.BROKEN
	timer = rules.break_recovery
	feedback = "Guard broken"
	flash = 0.28

func advance(delta: float, held: bool, aim: Vector2, energy: ValEnergy) -> void:
	flash = maxf(0.0, flash - delta)
	timer = maxf(0.0, timer - delta)
	if state in [State.LOWERING, State.BROKEN] and timer <= 0.0:
		state = State.READY
	if not raised():
		return
	if not held:
		lower()
		return
	if state == State.RAISING and timer <= 0.0:
		state = State.GUARDING
	if rules.turn_radians_per_second > 0.0 and not aim.is_zero_approx():
		facing = Vector2.from_angle(rotate_toward(facing.angle(), aim.angle(), rules.turn_radians_per_second * delta))
	energy.sustain(rules.upkeep_per_second, delta)
	if energy.current <= 0.00001:
		break_guard()

func mitigate(hit: ValIncomingHit, energy: ValEnergy) -> int:
	if not raised() or not hit.has_trait(ValIncomingHit.Trait.BLOCKABLE) or hit.has_trait(ValIncomingHit.Trait.ENVIRONMENT):
		return hit.amount
	if facing.dot(-hit.direction.normalized()) < cos(deg_to_rad(rules.coverage_degrees / 2.0)):
		return hit.amount
	if hit.has_trait(ValIncomingHit.Trait.GUARD_BREAK):
		break_guard()
		return hit.amount
	if state == State.RAISING and hit.has_trait(ValIncomingHit.Trait.PARRYABLE) and hit.from_live_hostile():
		state = State.GUARDING
		timer = 0.0
		energy.restore(rules.parry_reward)
		last_damage = hit.amount
		feedback = "Parried"
		flash = 0.24
		parried.emit(hit)
		return 0
	var reduced := roundi(hit.amount * (1.0 - rules.block_reduction))
	last_damage = hit.amount - reduced
	feedback = "Blocked"
	flash = 0.14
	return reduced
