extends Node2D
## A tiny, self-contained enemy that awakens after collecting all clues.

signal slain
signal struck_player

const SPRITE := preload("res://assets/actors/wisp.png")
var target: Node2D
var hp := 4
var hit_cooldown := 0.0
var wobble := 0.0

func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
    wobble += delta
    hit_cooldown = maxf(0.0, hit_cooldown - delta)
    if not is_instance_valid(target):
        return
    var distance := global_position.distance_to(target.global_position)
    if distance < 310 and distance > 26:
        global_position += (target.global_position - global_position).normalized() * 46.0 * delta
    if distance < 29 and hit_cooldown <= 0.0:
        hit_cooldown = 1.5
        struck_player.emit()
    queue_redraw()

func hurt(amount: int) -> void:
    hp -= amount
    if hp <= 0:
        slain.emit()
        queue_free()
    else:
        queue_redraw()

func _draw() -> void:
    draw_texture_rect(SPRITE, Rect2(-16, -29 + sin(wobble * 3.0) * 3.0, 32, 40), false)
    draw_rect(Rect2(-17, -37, 34, 5), Color("243c3e"))
    draw_rect(Rect2(-16, -36, hp * 8, 3), Color("a6e8be"))
