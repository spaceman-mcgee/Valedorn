extends Node2D
## Temporary shield art, separate from the Warrior body and weapon animations.

var guard: ValShieldGuard

func _process(_delta: float) -> void:
	if guard != null:
		queue_redraw()

func _draw() -> void:
	if guard == null or (not guard.raised() and guard.flash <= 0.0):
		return
	var center := guard.facing * 23.0 + Vector2(0, -9)
	var color := Color("#8193a5")
	if guard.state == ValShieldGuard.State.RAISING or (guard.flash > 0.0 and guard.feedback == "Parried"):
		color = Color("#ffe495")
	elif guard.flash > 0.0 and guard.feedback == "Guard broken":
		color = Color("#ff856e")
	draw_colored_polygon(PackedVector2Array([center + Vector2(-9, -10), center + Vector2(9, -10),
		center + Vector2(8, 5), center + Vector2(0, 12), center + Vector2(-8, 5)]), color)
	draw_line(center + Vector2(0, -7), center + Vector2(0, 8), Color("#ede7d8"), 2)
