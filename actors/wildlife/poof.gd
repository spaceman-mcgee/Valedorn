extends Node2D

var elapsed := 0.0

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 0.32:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var progress := clampf(elapsed / 0.32, 0.0, 1.0)
	for index in 7:
		var direction := Vector2.from_angle(index * TAU / 7.0)
		draw_circle(Vector2(0, -7) + direction * (5.0 + progress * 17.0),
			6.0 - 3.0 * progress, Color(1.0, 0.95, 0.84, 1.0 - progress))
