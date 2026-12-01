extends Node2D
## Immobile reusable target so each class can test damage and earn XP.
@export var max_health: int = 75
@export var respawn_seconds: float = 1.8
@export var xp_reward: int = 14

@onready var hurtbox: Area2D = $Hurtbox
@onready var shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var bar: ProgressBar = $HealthBar

var health: int = 75
var respawn_timer: float = 0.0
var is_dead: bool = false

func _ready() -> void:
    health = max_health
    hurtbox.collision_layer = 2
    hurtbox.collision_mask = 0
    hurtbox.monitorable = true
    bar.max_value = max_health
    bar.value = health
    bar.show_percentage = false
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

func take_damage(amount: int) -> void:
    if is_dead:
        return
    health = maxi(0, health - amount)
    bar.value = health
    queue_redraw()
    if health <= 0:
        is_dead = true
        respawn_timer = respawn_seconds
        shape.set_deferred("disabled", true)
        var player := get_tree().get_first_node_in_group("player")
        if player != null:
            var xp = player.get_node_or_null("Progression")
            if xp != null:
                xp.gain_xp(xp_reward)

func _physics_process(delta: float) -> void:
    if is_dead:
        respawn_timer -= delta
        if respawn_timer <= 0.0:
            is_dead = false
            health = max_health
            bar.value = max_health
            shape.set_deferred("disabled", false)
            queue_redraw()

func _draw() -> void:
    if is_dead:
        return
    draw_circle(Vector2.ZERO, 19.0, Color(0.17, 0.19, 0.20))
    draw_circle(Vector2.ZERO, 15.0, Color(0.79, 0.57, 0.31))
    draw_line(Vector2(-9, -9), Vector2(9, 9), Color(0.26, 0.21, 0.13), 3.0)
    draw_line(Vector2(-9, 9), Vector2(9, -9), Color(0.26, 0.21, 0.13), 3.0)
