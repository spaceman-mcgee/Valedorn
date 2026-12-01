extends "res://tests/class_lab/loadouts/base_loadout.gd"
## Stand-in ONLY. Your working combat_lab Warrior combo is deliberately untouched.
@export var sword_damage: int = 10
@export var sword_interval: float = 0.28
@export var cleave_charge_seconds: float = 0.65
@export var cleave_min_damage: int = 16
@export var cleave_max_damage: int = 32
@export var whirlwind_energy_cost: float = 35.0

func basic_held() -> void:
    if charging or basic_interval_remaining > 0.0:
        return
    _damage_circle(actor.global_position + aim() * 29.0, 37.0, sword_damage, aim(), 0.18)
    _flash_world(actor.global_position + aim() * 35.0, 26.0, Color(0.95, 0.89, 0.75))
    basic_interval_remaining = sword_interval

func alt_pressed() -> void:
    start_charge(cleave_charge_seconds)

func alt_released() -> void:
    if not charging:
        return
    var ratio := finish_charge()
    var amount := roundi(lerpf(float(cleave_min_damage), float(cleave_max_damage), ratio))
    _damage_circle(actor.global_position + aim() * 40.0, 47.0, amount, aim(), 0.20)
    _flash_world(actor.global_position + aim() * 40.0, 43.0, Color(1.0, 0.74, 0.26), 0.33)

func slot1_pressed() -> void:
    if charging or not slot1_ready() or not energy.try_spend(whirlwind_energy_cost):
        return
    _damage_circle(actor.global_position, 65.0, 30)
    _flash_world(actor.global_position, 65.0, Color(0.44, 0.83, 1.0), 0.55)

func movement_multiplier() -> float:
    return 0.52 if charging else 1.0
