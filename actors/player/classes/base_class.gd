class_name ValClassLoadout
extends Node2D
## Only the active class receives input/tick calls. All four are editor-tunable.

@export var slot1_unlock_level: int = 1 # Leave at 1 for the class playtest.
var actor
var energy: ValEnergy
var progression: ValProgression

@export var windup_cost := 7.0
@export var additional_charge_cost := 14.0
var charging: bool = false
var charge_elapsed: float = 0.0
var charge_seconds: float = 0.65
var basic_interval_remaining: float = 0.0

const PROJECTILE_SCENE = preload("res://combat/projectiles/projectile.tscn")
const FLASH_SCENE = preload("res://combat/effects/combat_flash.tscn")

func bind_player(new_actor) -> void:
    actor = new_actor
    energy = actor.get_node("Energy") as ValEnergy
    progression = actor.get_node("Progression") as ValProgression

func tick(delta: float) -> void:
    basic_interval_remaining = maxf(0.0, basic_interval_remaining - delta)
    if charging:
        charge_elapsed = energy.charge_step(charge_elapsed, charge_seconds, additional_charge_cost, delta)

func basic_held() -> void:
    pass

func alt_pressed() -> void:
    pass

func alt_released() -> void:
    pass

func slot1_pressed() -> void:
    pass

func cancel_action() -> void:
    charging = false
    charge_elapsed = 0.0

func movement_multiplier() -> float:
    return 1.0

func regeneration_locked() -> bool:
    return charging

func charge_active() -> bool:
    return charging

func charge_fraction() -> float:
    if charge_seconds <= 0.0:
        return 1.0
    return clampf(charge_elapsed / charge_seconds, 0.0, 1.0)

func start_charge(seconds: float) -> void:
    if charging or not energy.try_spend(windup_cost):
        return
    charging = true
    charge_seconds = maxf(0.05, seconds)
    charge_elapsed = 0.0

func finish_charge() -> float:
    var result := charge_fraction()
    charging = false
    charge_elapsed = 0.0
    return result

func slot1_ready() -> bool:
    return progression.level >= slot1_unlock_level

func aim() -> Vector2:
    return actor.get_aim_direction()

func _fire_projectile(direction: Vector2, amount: int, kind: String = "arrow", speed: float = 470.0, color: Color = Color(0.95, 0.78, 0.36), splash: float = 0.0) -> void:
    actor.show_release(&"projectile_release")
    var projectile = PROJECTILE_SCENE.instantiate()
    projectile.add_to_group("class_projectiles")
    projectile.set_meta("caster", actor.get_instance_id())
    get_tree().current_scene.add_child(projectile)
    projectile.global_position = actor.global_position + direction.normalized() * 18.0
    projectile.setup(direction, amount + GameState.damage_bonus(), kind, speed, color, splash)

func _effect(effect: String, point: Vector2, scale_factor := 0.65, angle := 0.0) -> AnimatedSprite2D:
    return ValFoundry.play(get_tree().current_scene, effect, point, scale_factor, angle)

func _flash_world(at_position: Vector2, radius: float, color: Color, seconds: float = 0.22) -> void:
    var fx = FLASH_SCENE.instantiate()
    get_tree().current_scene.add_child(fx)
    fx.global_position = at_position
    fx.begin(radius, color, seconds)

func _damage_circle(center: Vector2, radius: float, amount: int, cone_direction: Vector2 = Vector2.ZERO, minimum_dot: float = -1.1) -> void:
    var shape := CircleShape2D.new()
    shape.radius = radius
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = shape
    query.transform = Transform2D(0.0, center)
    query.collision_mask = 2
    query.collide_with_areas = true
    query.collide_with_bodies = false
    for hit in get_world_2d().direct_space_state.intersect_shape(query, 32):
        var area: Object = hit["collider"]
        if not area.has_method("take_damage"):
            continue
        if cone_direction != Vector2.ZERO:
            var area_node := area as Node2D
            if area_node == null:
                continue
            var target_direction: Vector2 = (area_node.global_position - actor.global_position).normalized()
            if target_direction.dot(cone_direction.normalized()) < minimum_dot:
                continue
        area.call("take_damage", amount + GameState.damage_bonus())

func _damage_line(start: Vector2, distance: float, amount: int) -> void:
    var end := start + aim() * distance
    var query := PhysicsRayQueryParameters2D.create(start, end, 2)
    query.collide_with_areas = true
    query.collide_with_bodies = false
    var hit := get_world_2d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        var area: Object = hit["collider"]
        if area.has_method("take_damage"):
            area.call("take_damage", amount + GameState.damage_bonus())
