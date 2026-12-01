extends CharacterBody2D
## Player: top-down character movement, facing, sword effect, and a follow camera.

const WALK_SPEED := 142.0
const SPRITE := preload("res://assets/actors/player.png")

var can_move := true
var facing := Vector2.DOWN
var attack_flash := 0.0
var invulnerable := 0.0
var game

func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    collision_layer = 1
    collision_mask = 1
    var sprite := Sprite2D.new()
    sprite.texture = SPRITE
    sprite.position = Vector2(0, -14)
    add_child(sprite)
    var collision := CollisionShape2D.new()
    var shape := CircleShape2D.new()
    shape.radius = 10
    collision.shape = shape
    collision.position = Vector2(0, -5)
    add_child(collision)
    var camera := Camera2D.new()
    camera.name = "Camera2D"
    camera.zoom = Vector2(1.55, 1.55)
    camera.position = Vector2(0, -16)
    camera.position_smoothing_enabled = true
    camera.position_smoothing_speed = 7.0
    camera.enabled = true
    add_child(camera)

func _physics_process(delta: float) -> void:
    invulnerable = maxf(0.0, invulnerable - delta)
    attack_flash = maxf(0.0, attack_flash - delta)
    if can_move:
        var input := Vector2.ZERO
        if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
            input.x -= 1
        if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
            input.x += 1
        if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
            input.y -= 1
        if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
            input.y += 1
        velocity = input.normalized() * WALK_SPEED
        if input != Vector2.ZERO:
            facing = input.normalized()
    else:
        velocity = Vector2.ZERO
    move_and_slide()
    # Keep the character inside the playable terrain.
    if game != null and is_instance_valid(game.world):
        position.x = clampf(position.x, 18, game.world.map_width * 32 - 18)
        position.y = clampf(position.y, 22, game.world.map_height * 32 - 18)
    queue_redraw()

func _draw() -> void:
    if attack_flash > 0.0:
        var mid := facing.angle()
        draw_arc(facing * 28 + Vector2(0, -9), 19, mid - 0.9, mid + 0.9, 16, Color("fff0b1"), 5.0, true)
    if invulnerable > 0.0:
        draw_arc(Vector2(0, -12), 19, 0, TAU, 22, Color(0.75, 0.93, 1.0, 0.3), 2.0)
