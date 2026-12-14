extends "res://actors/player/classes/base_class.gd"
## Quick Shot / Charged Shot / Multishot.
## Tune these exports in Player -> AbilityHost -> Ranger.

@export var quickshot_energy_cost := 3.0
@export var quickshot_interval: float = 0.21
@export var quickshot_damage: int = 8
@export var arrow_speed: float = 530.0

@export var charged_shot_seconds: float = 0.65
@export var charged_min_damage: int = 14
@export var charged_max_damage: int = 30
@export var charge_movement_multiplier: float = 0.52

@export_range(0.0, 80.0, 1.0) var multishot_spread_degrees: float = 25.0
@export var multishot_damage_per_arrow: int = 8
@export var multishot_energy_cost: float = 21.0

func tick(delta: float) -> void:
    var was_ready := charge_elapsed >= charge_seconds
    super.tick(delta)
    if charging and not was_ready and charge_elapsed >= charge_seconds:
        ValFoundry.play(actor, "telegraphs/attack-glint", aim() * 12.0, 0.55, aim().angle(), false, true)

func basic_held() -> void:
    if charging or basic_interval_remaining > 0.0:
        return
    if not energy.try_spend(quickshot_energy_cost):
        return
    _fire_projectile(aim(), quickshot_damage, "arrow", arrow_speed)
    basic_interval_remaining = quickshot_interval

func alt_pressed() -> void:
    if not charging:
        start_charge(charged_shot_seconds)

func alt_released() -> void:
    if not charging:
        return
    var ratio := finish_charge()
    var amount := roundi(lerpf(float(charged_min_damage), float(charged_max_damage), ratio))
    _fire_projectile(aim(), amount, "arrow", arrow_speed * 1.25, Color(1.0, 0.82, 0.36))
    _effect("wind/air-burst", actor.global_position + aim() * 18.0, 0.65, aim().angle())

func slot1_pressed() -> void:
    if charging or not slot1_ready() or not energy.try_spend(multishot_energy_cost):
        return
    var center := aim()
    var spread := deg_to_rad(multishot_spread_degrees)
    # Screen coordinates: -angle fires ABOVE the cursor, +angle BELOW.
    for offset in [-spread, 0.0, spread]:
        _fire_projectile(center.rotated(offset), multishot_damage_per_arrow, "arrow", arrow_speed)
    _flash_world(actor.global_position, 22.0, Color(0.50, 1.0, 0.60), 0.16)

func movement_multiplier() -> float:
    return charge_movement_multiplier if charging else 1.0
