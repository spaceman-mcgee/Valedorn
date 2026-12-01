
extends Area2D
const IMPACT_EFFECT = preload("res://tests/combat_lab/impact_effect.gd")
@export var max_health: int = 100

var health: int
var flash_timer := 0.0
var respawn_timer := 0.0


func _ready() -> void:
	# Physics layer 2: enemy hurtboxes.
	collision_layer = 2
	collision_mask = 0

	health = max_health
	queue_redraw()


func _physics_process(delta: float) -> void:
	if respawn_timer > 0.0:
		respawn_timer -= delta

		if respawn_timer <= 0.0:
			health = max_health
			visible = true
			$CollisionShape2D.set_deferred("disabled", false)
			queue_redraw()
			flash_timer = 0.0
		return

	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - delta)
		queue_redraw()



func take_damage(damage: int) -> void:
	if respawn_timer > 0.0:
		return

	# Reduce health.
	health = maxi(0, health - damage)

	# Flash when hit.
	flash_timer = 0.12

	# Spawn sparks and damage numbers.
	_show_hit_effect(damage)

	print("Dummy HP: ", health, "/", max_health)

	queue_redraw()

	# Handle death.
	if health <= 0:
		print("Training dummy defeated!")
		respawn_timer = 1.5
		visible = false

		$CollisionShape2D.set_deferred(
			"disabled", true
		)


func _draw() -> void:
	# Draw a simple wooden target.
	var body_color := Color(0.48, 0.29, 0.13)

	if flash_timer > 0.0:
		body_color = Color(1.0, 1.0, 1.0)

	draw_rect(
		Rect2(-14, -18, 28, 36),
		body_color
	)

	# Health bar background.
	draw_rect(
		Rect2(-20, -30, 40, 5),
		Color(0.25, 0.1, 0.1)
	)

	# Remaining health.
	var hp_fraction := float(health) / float(max_health)

	draw_rect(
		Rect2(-20, -30, 40 * hp_fraction, 5),
		Color(0.2, 0.85, 0.3)
	)

func _show_hit_effect(amount: int) -> void:
	var effect = IMPACT_EFFECT.new()

	get_tree().current_scene.add_child(effect)
	effect.global_position = global_position

	effect.begin(amount, Color.ORANGE)
