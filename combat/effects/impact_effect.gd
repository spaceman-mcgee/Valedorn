
extends Node2D

var lifetime := 0.5
var elapsed := 0.0

var impact_color: Color = Color.YELLOW
var damage_label: Label
var spark_replaced := false


func _ready() -> void:
	set_process(false)
	z_index = 30


func begin(amount: int, color: Color = Color.YELLOW) -> void:
	impact_color = color
	if not GameState.preferences.values.reduced_effects:
		spark_replaced = ValFoundry.play(get_parent(), "impacts/hit-spark", global_position, 0.52) != null

	damage_label = Label.new()
	damage_label.text = str(amount)
	damage_label.position = Vector2(-10, -43)

	damage_label.add_theme_font_size_override(
		"font_size", 16
	)

	damage_label.add_theme_color_override(
		"font_color", impact_color
	)

	add_child(damage_label)
	damage_label.visible = GameState.preferences.values.damage_numbers
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	position += Vector2.UP * 35.0 * delta

	var fade := 1.0 - clampf(
		elapsed / lifetime, 0.0, 1.0
	)

	damage_label.modulate.a = fade
	queue_redraw()

	if elapsed >= lifetime:
		queue_free()


func _draw() -> void:
	if elapsed > 0.16 or GameState.preferences.values.reduced_effects or spark_replaced:
		return

	var fade := 1.0 - elapsed / 0.16

	var spark_color := impact_color
	spark_color.a = fade

	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var direction := Vector2.RIGHT.rotated(angle)

		draw_line(
			direction * 5.0,
			direction * (17.0 + elapsed * 40.0),
			spark_color,
			2.0,
			true
		)
