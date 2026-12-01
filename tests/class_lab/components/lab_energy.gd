class_name LabEnergy
extends Node
signal changed(value: float, maximum: float)

@export var maximum: float = 100.0
@export var regeneration_per_second: float = 12.0
@export var regeneration_delay: float = 0.65

var current: float = 100.0
var regen_delay_remaining: float = 0.0

func _ready() -> void:
    current = maximum
    changed.emit(current, maximum)

func _physics_process(delta: float) -> void:
    if regen_delay_remaining > 0.0:
        regen_delay_remaining = maxf(0.0, regen_delay_remaining - delta)
        return
    if current < maximum:
        current = minf(maximum, current + regeneration_per_second * delta)
        changed.emit(current, maximum)

func try_spend(amount: float) -> bool:
    if current + 0.0001 < amount:
        return false
    current = maxf(0.0, current - amount)
    regen_delay_remaining = regeneration_delay
    changed.emit(current, maximum)
    return true

func spend_over_time(amount_per_second: float, delta: float) -> bool:
    return try_spend(amount_per_second * delta)
