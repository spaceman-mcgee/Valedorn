extends "res://actors/player/classes/base_class.gd"
## Cursor-located damaging sprites; Radiance hold-to-heal; self-centered tendrils.
@export var sprite_energy_cost := 5.0
@export var sprite_interval: float = 0.33
@export var sprite_damage: int = 14
@export var sprite_radius: float = 23.0
@export var sprite_max_range: float = 340.0
@export var radiance_heal_per_second: float = 24.0
@export var radiance_charge_seconds: float = 0.70
@export var radiance_move_multiplier: float = 0.08
@export var tendrils_energy_cost: float = 28.0
@export var tendrils_radius: float = 80.0
@export var tendrils_pulse_damage: int = 13
@export var tendrils_pulse_interval: float = 0.23
@export var tendrils_duration: float = 0.95

var tendrils_remaining: float = 0.0
var tendrils_pulse_timer: float = 0.0
var radiance_effect_timer: float = 0.0

func regeneration_locked() -> bool:
    return charging or tendrils_remaining > 0.0

func tick(delta: float) -> void:
    var before := charge_elapsed
    super.tick(delta)
    radiance_effect_timer = maxf(0.0, radiance_effect_timer - delta)
    if charging and charge_elapsed > before:
        actor.heal(radiance_heal_per_second * (charge_elapsed - before))
        if radiance_effect_timer <= 0.0:
            radiance_effect_timer = 0.12
            _flash_world(actor.global_position, 21.0, Color(0.86, 0.92, 0.45), 0.13)
    if tendrils_remaining > 0.0:
        tendrils_remaining = maxf(0.0, tendrils_remaining - delta)
        tendrils_pulse_timer -= delta
        if tendrils_pulse_timer <= 0.0:
            tendrils_pulse_timer = tendrils_pulse_interval
            _damage_circle(actor.global_position, tendrils_radius, tendrils_pulse_damage)
            _flash_world(actor.global_position, tendrils_radius, Color(0.57, 0.28, 0.78), 0.34)
        queue_redraw()

func basic_held() -> void:
    if charging or basic_interval_remaining > 0.0:
        return
    var desired: Vector2 = actor.get_global_mouse_position()
    # Never silently move the spell away from the exact clicked location.
    if actor.global_position.distance_to(desired) > sprite_max_range:
        return
    if not energy.try_spend(sprite_energy_cost):
        return
    actor.show_release(&"spell_release")
    _damage_circle(desired, sprite_radius, sprite_damage)
    _flash_world(desired, sprite_radius, Color(0.75, 0.62, 1.0), 0.25)
    basic_interval_remaining = sprite_interval

func alt_pressed() -> void:
    if not charging:
        start_charge(radiance_charge_seconds)

func alt_released() -> void:
    if charging:
        finish_charge()

func slot1_pressed() -> void:
    if charging or tendrils_remaining > 0.0 or not slot1_ready() or not energy.try_spend(tendrils_energy_cost):
        return
    actor.show_release(&"spell_release")
    tendrils_remaining = tendrils_duration
    tendrils_pulse_timer = 0.0

func cancel_action() -> void:
    super.cancel_action()
    tendrils_remaining = 0.0

func movement_multiplier() -> float:
    return radiance_move_multiplier if charging else 1.0

func _draw() -> void:
    if tendrils_remaining > 0.0:
        var tint := Color(0.5, 0.23, 0.68, 0.40)
        draw_arc(Vector2.ZERO, tendrils_radius, 0.0, TAU, 48, tint, 2.0)
