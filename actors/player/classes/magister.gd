extends "res://actors/player/classes/base_class.gd"
## Blue Arcane Bolts; steerable beam on RMB release; Fireball on 1.
## Full predictive Fireball targeting is planned after this playable stand-in.
@export var bolt_energy_cost := 5.0
@export var bolt_interval: float = 0.27
@export var bolt_damage: int = 9
@export var bolt_speed: float = 440.0
@export var beam_charge_seconds: float = 0.62
@export var beam_energy_per_second := 14.0
@export var beam_duration_min: float = 0.24
@export var beam_duration_max: float = 0.66
@export var beam_tick_damage: int = 6
@export var beam_tick_interval: float = 0.13
@export var beam_reach: float = 415.0
@export var fireball_energy_cost: float = 28.0
@export var fireball_damage: int = 21
@export var fireball_splash_radius: float = 43.0

var beam_visual: AnimatedSprite2D
var beam_remaining: float = 0.0
var beam_hit_timer: float = 0.0

func regeneration_locked() -> bool:
    return charging or beam_remaining > 0.0

func tick(delta: float) -> void:
    super.tick(delta)
    if beam_remaining > 0.0:
        var step := minf(delta, beam_remaining)
        if energy.sustain(beam_energy_per_second, step) < step - 0.00001:
            beam_remaining = 0.0
            _clear_beam()
            queue_redraw()
            return
        beam_remaining -= step
        beam_hit_timer -= delta
        if beam_hit_timer <= 0.0:
            beam_hit_timer = beam_tick_interval
            _damage_line(actor.global_position + aim() * 18.0, beam_reach, beam_tick_damage)
        if beam_remaining <= 0.0:
            _clear_beam()
        elif is_instance_valid(beam_visual):
            beam_visual.rotation = aim().angle()
            beam_visual.position = aim() * 18.0
        queue_redraw()

func basic_held() -> void:
    if charging or beam_remaining > 0.0 or basic_interval_remaining > 0.0:
        return
    if not energy.try_spend(bolt_energy_cost):
        return
    _fire_projectile(aim(), bolt_damage, "bolt", bolt_speed, Color(0.33, 0.67, 1.0))
    basic_interval_remaining = bolt_interval

func alt_pressed() -> void:
    if beam_remaining <= 0.0:
        start_charge(beam_charge_seconds)
        if charging:
            ValFoundry.play(actor, "arcane/arcane-cast", Vector2.ZERO, 0.65, aim().angle(), false, true)

func alt_released() -> void:
    if not charging:
        return
    var ratio := finish_charge()
    beam_remaining = lerpf(beam_duration_min, beam_duration_max, ratio)
    beam_hit_timer = 0.0
    beam_visual = ValFoundry.play(actor, "arcane/arcane-beam", aim() * 18.0, 0.6, aim().angle(), true, true)
    if beam_visual != null:
        var frame := beam_visual.sprite_frames.get_frame_texture(&"default", 0)
        beam_visual.offset.x = 0.0
        beam_visual.scale.x = beam_reach / frame.get_width()

func slot1_pressed() -> void:
    if charging or beam_remaining > 0.0 or not slot1_ready() or not energy.try_spend(fireball_energy_cost):
        return
    ValFoundry.play(actor, "fire/fire-cast", Vector2.ZERO, 0.65, aim().angle(), false, true)
    _fire_projectile(aim(), fireball_damage, "fireball", 315.0, Color(1.0, 0.33, 0.12), fireball_splash_radius)

func cancel_action() -> void:
    super.cancel_action()
    beam_remaining = 0.0
    _clear_beam()
    queue_redraw()

func _clear_beam() -> void:
    if is_instance_valid(beam_visual):
        beam_visual.queue_free()
    beam_visual = null

func movement_multiplier() -> float:
    if charging:
        return 0.45
    if beam_remaining > 0.0:
        return 0.65
    return 1.0

func _draw() -> void:
    if beam_remaining > 0.0 and is_instance_valid(actor) and not is_instance_valid(beam_visual):
        var line_end := aim() * beam_reach
        draw_line(Vector2.ZERO, line_end, Color(0.18, 0.50, 1.0, 0.55), 10.0)
        draw_line(Vector2.ZERO, line_end, Color(0.65, 0.90, 1.0), 4.0)
