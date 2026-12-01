extends CharacterBody2D
## Shared movement/dodge/health/aim; all combat delegated to active class loadout.
@export_enum("Warrior", "Ranger", "Magister", "Hierophant") var class_id: String = "Ranger"
@export var move_speed: float = 170.0
@export var dodge_speed: float = 425.0
@export var dodge_duration: float = 0.34
@export var dodge_invulnerable_seconds: float = 0.20
@export var dodge_cooldown: float = 0.55
@export var maximum_health: float = 100.0

@onready var ability_host: Node2D = $AbilityHost
@onready var energy: LabEnergy = $Energy
@onready var progression: LabProgression = $Progression

var health: float = 100.0
var dodge_remaining: float = 0.0
var dodge_cooldown_remaining: float = 0.0
var dodge_invulnerability_remaining: float = 0.0
var dodge_direction: Vector2 = Vector2.RIGHT
var last_aim: Vector2 = Vector2.RIGHT
var active_loadout: LabLoadout

func _ready() -> void:
    add_to_group("player")
    collision_layer = 1
    collision_mask = 1
    health = maximum_health
    for child in ability_host.get_children():
        if not child is LabLoadout:
            continue
        var loadout := child as LabLoadout
        loadout.visible = (loadout.name == class_id)
        if loadout.name == class_id:
            active_loadout = loadout
            loadout.bind_player(self)
    if active_loadout == null:
        push_error("Class Lab: unknown class '" + class_id + "'.")
    queue_redraw()

func get_aim_direction() -> Vector2:
    var offset := get_global_mouse_position() - global_position
    if offset.length_squared() > 1.0:
        last_aim = offset.normalized()
    return last_aim

func _physics_process(delta: float) -> void:
    if active_loadout == null:
        return
    var move_dir := Input.get_vector("lab_left", "lab_right", "lab_up", "lab_down")
    get_aim_direction()
    dodge_remaining = maxf(0.0, dodge_remaining - delta)
    dodge_cooldown_remaining = maxf(0.0, dodge_cooldown_remaining - delta)
    dodge_invulnerability_remaining = maxf(0.0, dodge_invulnerability_remaining - delta)

    if Input.is_action_just_pressed("lab_dodge") and dodge_cooldown_remaining <= 0.0:
        dodge_direction = move_dir.normalized() if move_dir.length_squared() > 0.01 else last_aim
        dodge_remaining = dodge_duration
        dodge_cooldown_remaining = dodge_cooldown
        dodge_invulnerability_remaining = dodge_invulnerable_seconds
        active_loadout.cancel_action()

    if dodge_remaining <= 0.0:
        if Input.is_action_just_pressed("lab_alt"):
            active_loadout.alt_pressed()
        if Input.is_action_just_released("lab_alt"):
            active_loadout.alt_released()
        if Input.is_action_pressed("lab_basic"):
            active_loadout.basic_held()
        if Input.is_action_just_pressed("lab_slot1"):
            active_loadout.slot1_pressed()

    active_loadout.tick(delta)
    if dodge_remaining > 0.0:
        velocity = dodge_direction * dodge_speed
    else:
        velocity = move_dir * move_speed * active_loadout.movement_multiplier()
    move_and_slide()
    queue_redraw()

func take_damage(amount: int, _direction: Vector2 = Vector2.ZERO) -> void:
    if dodge_invulnerability_remaining > 0.0:
        return
    health = maxf(0.0, health - float(amount))
    if health <= 0.0:
        # Test only: avoid forcing the user to rebuild a class after dying.
        health = maximum_health
        energy.current = energy.maximum
        active_loadout.cancel_action()
        global_position = Vector2.ZERO

func heal(amount: float) -> void:
    health = minf(maximum_health, health + amount)

func _draw() -> void:
    var tint := Color(0.85, 0.40, 0.29)
    match class_id:
        "Warrior": tint = Color(0.86, 0.38, 0.31)
        "Ranger": tint = Color(0.33, 0.72, 0.43)
        "Magister": tint = Color(0.35, 0.55, 0.99)
        "Hierophant": tint = Color(0.71, 0.53, 0.92)
    draw_circle(Vector2.ZERO, 11.0, Color(0.08, 0.10, 0.13))
    draw_circle(Vector2.ZERO, 9.0, tint)
    draw_line(Vector2.ZERO, last_aim * 16.0, Color(1.0, 0.96, 0.85), 2.0)

    # Five-segment meter uses the same charge state for Warrior and Ranger,
    # and can display Magister beam charge or Hierophant's Radiance channel.
    if active_loadout != null and active_loadout.charge_active():
        var filled := ceili(active_loadout.charge_fraction() * 5.0)
        for index in range(5):
            var rect := Rect2(-28.0 + index * 11.0, -37.0, 9.0, 7.0)
            draw_rect(rect, Color(0.13, 0.18, 0.22))
            if index < filled:
                draw_rect(rect.grow(-1.0), Color(1.0, 0.87, 0.37))
            draw_rect(rect, Color(0.90, 0.90, 0.85), false, 1.0)
