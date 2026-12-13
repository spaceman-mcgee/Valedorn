extends CharacterBody2D
## TEMPORARY shared player for the Ranger/Magister/Hierophant.
## The existing animated Warrior scene continues to own its original combat.
@export_enum("Ranger", "Magister", "Hierophant") var class_id: String = "Ranger"
@export var move_speed: float = 170.0
@export var dodge_speed: float = 425.0
@export var dodge_duration: float = 0.34
@export var dodge_invulnerable_seconds: float = 0.20
@export var dodge_cooldown: float = 0.55
@export var maximum_health: float = 100.0

const DEFAULT_WEAPONS := {"Ranger": preload("res://data/animation/whisper_bow.tres"),
    "Magister": preload("res://data/animation/firefly_staff.tres"),
    "Hierophant": preload("res://data/animation/grove_icon.tres")}
const CLASS_FAMILY := {"Ranger": "bow", "Magister": "staff", "Hierophant": "focus"}
@onready var rig: ValCharacterRig = $Visuals/CharacterRig
var release_pose_remaining := 0.0
@onready var visuals: ValDirectionalVisuals = $Visuals
@onready var ability_host: Node2D = $AbilityHost
@onready var energy: ValEnergy = $Energy
@onready var progression: ValProgression = $Progression

var health: float = 100.0
var dodge_remaining: float = 0.0
var dodge_cooldown_remaining: float = 0.0
var dodge_invulnerability_remaining: float = 0.0
var dodge_direction: Vector2 = Vector2.RIGHT
var last_aim: Vector2 = Vector2.RIGHT
var active_loadout: ValClassLoadout
var character_data: Dictionary = {}

func configure_class(new_class: String) -> void:
    class_id = new_class

func apply_character_setup(data: Dictionary) -> void:
    character_data = data.duplicate(true)
    rig.apply_appearance(data)
    if data.has("class_id"):
        configure_class(str(data["class_id"]))

func _ready() -> void:
    ValInput.setup()
    add_to_group("player")
    collision_layer = 1
    collision_mask = 1
    health = maximum_health
    _activate_loadout()
    rig.bind($Visuals/Body, class_id, DEFAULT_WEAPONS.get(class_id))
    if $Visuals/Body.sprite_frames == null:
        queue_redraw()  # Use color-coded placeholder until sprite art is added.

func _activate_loadout() -> void:
    active_loadout = null
    for child in ability_host.get_children():
        if not child is ValClassLoadout:
            continue
        var loadout := child as ValClassLoadout
        loadout.visible = (loadout.name == class_id)
        if loadout.name == class_id:
            active_loadout = loadout
            loadout.bind_player(self)
    if active_loadout == null:
        push_error("ClassPlayer: missing loadout for " + class_id)

func get_aim_direction() -> Vector2:
    var offset := get_global_mouse_position() - global_position
    if offset.length_squared() > 1.0:
        last_aim = offset.normalized()
    return last_aim

func _physics_process(delta: float) -> void:
    if active_loadout == null:
        return
    var move_dir := Input.get_vector("val_left", "val_right", "val_up", "val_down")
    get_aim_direction()
    dodge_remaining = maxf(0.0, dodge_remaining - delta)
    dodge_cooldown_remaining = maxf(0.0, dodge_cooldown_remaining - delta)
    dodge_invulnerability_remaining = maxf(0.0, dodge_invulnerability_remaining - delta)

    if Input.is_action_just_pressed("val_dodge") and dodge_cooldown_remaining <= 0.0:
        dodge_direction = move_dir.normalized() if move_dir.length_squared() > 0.01 else last_aim
        dodge_remaining = dodge_duration
        dodge_cooldown_remaining = dodge_cooldown
        dodge_invulnerability_remaining = dodge_invulnerable_seconds
        active_loadout.cancel_action()
        ValFoundry.play(get_parent(), "movement/dodge-roll-whoosh", global_position, 0.65, dodge_direction.angle())

    if dodge_remaining <= 0.0:
        if Input.is_action_just_pressed("val_alt"):
            active_loadout.alt_pressed()
        if Input.is_action_just_released("val_alt"):
            active_loadout.alt_released()
        if Input.is_action_pressed("val_basic"):
            active_loadout.basic_held()
        if Input.is_action_just_pressed("val_slot1"):
            active_loadout.slot1_pressed()

    active_loadout.tick(delta)
    energy.advance(delta, active_loadout.regeneration_locked())
    if dodge_remaining > 0.0:
        velocity = dodge_direction * dodge_speed
    else:
        velocity = move_dir * move_speed * active_loadout.movement_multiplier()
    move_and_slide()
    _present_action(delta, move_dir)
    queue_redraw()

func show_release(event: StringName) -> void:
    release_pose_remaining = 0.16
    rig.notify(event)

func _present_action(delta: float, motion: Vector2) -> void:
    release_pose_remaining = maxf(0.0, release_pose_remaining - delta)
    var family: String = CLASS_FAMILY.get(class_id, "")
    if dodge_remaining > 0.0:
        release_pose_remaining = 0.0
    elif active_loadout.charge_active():
        rig.action(family, last_aim, active_loadout.charge_fraction() * 0.58, INF, true)
        return
    elif "beam_remaining" in active_loadout and active_loadout.beam_remaining > 0.0:
        rig.action(family, last_aim, 0.65, INF, true)
        return
    elif release_pose_remaining > 0.0:
        rig.action(family, last_aim, 0.58 + (1.0 - release_pose_remaining / 0.16) * 0.41, INF, true)
        return
    rig.reset()
    if dodge_remaining > 0.0:
        var body := visuals.body
        var clip := ValCharacterRig.resolve(body.sprite_frames, "dodge", ValCharacterRig.direction_name(dodge_direction))
        if not clip.is_empty():
            body.flip_h = clip.flip
            body.play(clip.clip)
            return
    visuals.body.flip_h = false
    visuals.set_motion(motion)

func take_damage(amount: int, _direction: Vector2 = Vector2.ZERO) -> void:
    energy.note_combat()
    if dodge_invulnerability_remaining > 0.0:
        return
    health = maxf(0.0, health - float(amount))
    if health <= 0.0 and GameState.active_player == self:
        health = ValFortune.prevent_death(GameState.loot_inventory, health, maximum_health)
        if health > 0.0:
            dodge_invulnerability_remaining = 0.8
            GameState.autosave()
    if health <= 0.0:
        if GameState.active_player == self:
            GameState.game_event.emit("death", {})
        health = maximum_health  # Temporary workshop respawn.
        energy.current = energy.maximum
        active_loadout.cancel_action()
        release_pose_remaining = 0.0
        rig.reset()
        if get_parent() is Node2D:
            global_position = (get_parent() as Node2D).global_position
        else:
            global_position = Vector2.ZERO
        energy.changed.emit(energy.current, energy.maximum)
        dodge_invulnerability_remaining = 1.25
        if GameState.active_player == self:
            GameState.game_event.emit("respawn", {})
    queue_redraw()

func heal(amount: float) -> void:
    health = minf(maximum_health, health + amount)

func _draw() -> void:
    var body_node: AnimatedSprite2D = get_node_or_null("Visuals/Body") as AnimatedSprite2D
    if body_node == null or body_node.sprite_frames == null:
        var tint := Color(0.33, 0.72, 0.43)
        match class_id:
            "Magister": tint = Color(0.35, 0.55, 0.99)
            "Hierophant": tint = Color(0.71, 0.53, 0.92)
        draw_circle(Vector2.ZERO, 11.0, Color(0.08, 0.10, 0.13))
        draw_circle(Vector2.ZERO, 9.0, tint)
        draw_line(Vector2.ZERO, last_aim * 16.0, Color(1.0, 0.96, 0.85), 2.0)
    if active_loadout != null and active_loadout.charge_active():
        var filled := ceili(active_loadout.charge_fraction() * 5.0)
        for index in range(5):
            var rect := Rect2(-28.0 + index * 11.0, -37.0, 9.0, 7.0)
            draw_rect(rect, Color(0.13, 0.18, 0.22))
            if index < filled:
                draw_rect(rect.grow(-1.0), Color(1.0, 0.87, 0.37))
            draw_rect(rect, Color(0.90, 0.90, 0.85), false, 1.0)
