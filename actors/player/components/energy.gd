class_name ValEnergy
extends Node

signal changed(value: float, maximum: float)
signal rejected
signal spent(amount: float)
signal restored(amount: float)

var unmodified_maximum := 100.0
@export var maximum: float:
	get: return unmodified_maximum * maxf(0.0, modifiers.get("maximum_multiplier", 1.0))
	set(value):
		unmodified_maximum = maxf(0.0, value)
		current = minf(current, maximum)
@export var regeneration_per_second := 14.0
@export var idle_regeneration_per_second := 28.0
@export var regeneration_delay := 0.5
@export var combat_duration := 5.0

var current := 100.0:
	set(value):
		current = clampf(value, 0.0, maximum)
		changed.emit(current, maximum)
var regen_delay_remaining := 0.0
var combat_remaining := 0.0
var rejection_remaining := 0.0

## Equipment, specialization or future statuses can provide named modifiers.
var modifiers: Dictionary
var action_id := 0
var last_spent := 0.0
var last_restored := 0.0

func _ready() -> void:
	current = maximum

func apply_modifiers(resolved: Dictionary) -> void:
	modifiers = resolved.duplicate()
	current = minf(current, maximum)

func note_combat() -> void:
	combat_remaining = combat_duration

func advance(delta: float, restricted: bool, bonus := 0.0) -> void:
	var start := minf(delta, regen_delay_remaining)
	var combat_end := clampf(combat_remaining, start, delta)
	regen_delay_remaining = maxf(0.0, regen_delay_remaining - delta)
	combat_remaining = maxf(0.0, combat_remaining - delta)
	rejection_remaining = maxf(0.0, rejection_remaining - delta)
	if restricted or modifiers.get("prevent_regeneration", false) or current >= maximum:
		return
	var amount := (combat_end - start) * regeneration_per_second + (delta - combat_end) * idle_regeneration_per_second
	current += amount * maxf(0.0, modifiers.get("regeneration_multiplier", 1.0)) * (1.0 + bonus)

func cost(amount: float) -> float:
	return maxf(0.0, amount) * maxf(0.0, modifiers.get("cost_multiplier", 1.0))

func try_spend(amount: float, commit := true) -> bool:
	var payment := cost(amount)
	if current + 0.00001 < payment:
		if rejection_remaining <= 0.0:
			rejection_remaining = 0.35
			rejected.emit()
		return false
	if commit:
		action_id += 1
	if payment > 0.0:
		last_spent = payment
		current -= payment
		regen_delay_remaining = regeneration_delay
		spent.emit(payment)
	note_combat()
	return true

func sustain(rate: float, delta: float) -> float:
	var per_second := cost(rate)
	var paid_seconds := minf(delta, current / per_second) if per_second > 0.0 else delta
	if paid_seconds > 0.0:
		try_spend(rate * paid_seconds, false)
	return paid_seconds

func charge_step(elapsed: float, duration: float, total_cost: float, delta: float) -> float:
	var step := minf(delta, maxf(0.0, duration - elapsed))
	if step <= 0.0:
		return elapsed
	return elapsed + sustain(total_cost / maxf(0.001, duration), step)

func restore(amount: float) -> void:
	var before := current
	current += maxf(0.0, amount)
	if current > before:
		last_restored = current - before
		restored.emit(last_restored)
