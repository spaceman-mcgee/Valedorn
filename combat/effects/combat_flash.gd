extends Node2D
## Asset-free placeholder for attacks and magic. Replaced by Aseprite later.
var lifetime: float = 0.20
var remaining: float = 0.20
var size: float = 28.0
var color: Color = Color.WHITE

func begin(radius: float, tint: Color, seconds: float = 0.20) -> void:
    size = radius
    color = tint
    lifetime = seconds
    remaining = seconds
    queue_redraw()

func _process(delta: float) -> void:
    remaining -= delta
    if remaining <= 0.0:
        queue_free()
    else:
        queue_redraw()

func _draw() -> void:
    var alpha := clampf(remaining / maxf(lifetime, 0.001), 0.0, 1.0)
    var tint := Color(color.r, color.g, color.b, alpha)
    draw_arc(Vector2.ZERO, size * (1.0 + (1.0 - alpha) * 0.18), 0.0, TAU, 30, tint, 2.0)
