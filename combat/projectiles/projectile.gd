extends Node2D
## Ray-swept projectile: avoids tunneling through thin enemy Hurtboxes.
## Enemy Hurtboxes must live on collision layer 2 and expose take_damage(amount).
var direction: Vector2 = Vector2.RIGHT
var travel_speed: float = 470.0
var damage: int = 8
var remaining_lifetime: float = 1.4
var visual_kind: String = "arrow"
var tint: Color = Color(0.95, 0.78, 0.36)
var splash_radius: float = 0.0

var flight: AnimatedSprite2D
const EFFECT_NAMES := {"arrow": "arrow", "bolt": "arcane-bolt", "fireball": "fireball"}

const IMPACT_SCENE = preload("res://combat/effects/combat_flash.tscn")

func setup(new_direction: Vector2, new_damage: int, kind: String = "arrow", speed: float = 470.0, color: Color = Color(0.95, 0.78, 0.36), splash: float = 0.0) -> void:
    direction = new_direction.normalized()
    if direction.length_squared() < 0.001:
        direction = Vector2.RIGHT
    damage = new_damage
    visual_kind = kind
    travel_speed = speed
    tint = color
    splash_radius = splash
    rotation = direction.angle()
    flight = ValFoundry.play(self, "projectiles/" + EFFECT_NAMES.get(kind, "arrow") + "-flight",
        Vector2.ZERO, 0.55, 0.0, true, true)
    queue_redraw()

func _physics_process(delta: float) -> void:
    remaining_lifetime -= delta
    if remaining_lifetime <= 0.0:
        queue_free()
        return
    var start := global_position
    var end := start + direction * travel_speed * delta
    var query := PhysicsRayQueryParameters2D.create(start, end, 2)
    query.collide_with_areas = true
    query.collide_with_bodies = false
    var hit := get_world_2d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        var collider: Object = hit["collider"]
        var point: Vector2 = hit["position"]
        if splash_radius > 0.0:
            _damage_in_radius(point, splash_radius)
        elif collider.has_method("take_damage"):
            collider.call("take_damage", damage)
        _flash(point)
        queue_free()
        return
    global_position = end

func _damage_in_radius(center: Vector2, radius: float) -> void:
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
        if area.has_method("take_damage"):
            area.call("take_damage", damage)

func _flash(at_position: Vector2) -> void:
    if ValFoundry.play(get_tree().current_scene, "projectiles/" + EFFECT_NAMES.get(visual_kind, "arrow") + "-impact",
            at_position, 0.65, direction.angle()) != null:
        return
    var fx = IMPACT_SCENE.instantiate()
    get_tree().current_scene.add_child(fx)
    fx.global_position = at_position
    fx.begin(maxf(10.0, splash_radius), tint, 0.23)

func _draw() -> void:
    if is_instance_valid(flight):
        return
    if visual_kind == "arrow":
        draw_line(Vector2(-9, 0), Vector2(9, 0), tint, 2.0)
        draw_line(Vector2(9, 0), Vector2(3, -4), tint, 2.0)
        draw_line(Vector2(9, 0), Vector2(3, 4), tint, 2.0)
    elif visual_kind == "fireball":
        draw_circle(Vector2.ZERO, 7.0, tint)
        draw_circle(Vector2(-2, -1), 3.0, Color(1.0, 0.90, 0.55))
    else:
        draw_circle(Vector2.ZERO, 4.0, tint)
        draw_circle(Vector2.ZERO, 2.0, Color.WHITE)
