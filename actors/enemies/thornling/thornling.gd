
extends CharacterBody2D

const IMPACT_EFFECT = preload("res://combat/effects/impact_effect.gd")

enum State {
	IDLE,
	CHASE,
	WINDUP,
	RECOVERY,
	DEAD
}

@export var max_health: int = 55
@export var move_speed: float = 95.0
@export var detection_range: float = 240.0
@export var attack_range: float = 43.0
@export_flags("Blockable", "Parryable", "Guard break", "Projectile", "Environment") var attack_traits := 3
@export var attack_damage: int = 14

@onready var hurtbox: Area2D = $Hurtbox
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D

var health: int = 55
var state := State.IDLE
var target: CharacterBody2D
var knockback_velocity := Vector2.ZERO
var home_position := Vector2.ZERO
var facing := Vector2.RIGHT
var state_timer := 0.0
var respawn_timer := 0.0
var pending_player_hit: ValIncomingHit
var flash_timer := 0.0


var health_bar: ValResourceBar

func _ready() -> void:
	health_bar = preload("res://ui/HUD/resources/enemy_health_bar.tscn").instantiate()
	health_bar.position = Vector2(-19, -27)
	health_bar.display_scale = 38.0 / 96.0
	add_child(health_bar)
	add_to_group("hostile_combatant")
	health = max_health
	health_bar.set_resource(health, max_health)
	home_position = global_position

	# Our sword detects areas on collision layer 2.
	hurtbox.collision_layer = 2
	hurtbox.collision_mask = 0
	hurtbox.monitorable = true


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			_respawn()
		return

	flash_timer = maxf(0.0, flash_timer - delta)

	# Find our player automatically.
	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group(
            "player"
		) as CharacterBody2D

	if target == null:
		velocity = Vector2.ZERO
		return

	var to_player := target.global_position - global_position
	var distance := to_player.length()

	match state:
		State.IDLE:
			velocity = Vector2.ZERO

			if distance <= detection_range:
				state = State.CHASE

		State.CHASE:
			if distance > detection_range * 1.4:
				state = State.IDLE
				velocity = Vector2.ZERO

			elif distance <= attack_range:
				if distance > 0.0:
					facing = to_player.normalized()

				velocity = Vector2.ZERO
				pending_player_hit = null
				state = State.WINDUP
				state_timer = 0.55

			else:
				velocity = to_player.normalized() * move_speed

		State.WINDUP:
			velocity = Vector2.ZERO
			state_timer -= delta

			if state_timer <= 0.0:
				_perform_attack()
				state = State.RECOVERY
				state_timer = 0.7

		State.RECOVERY:
			velocity = Vector2.ZERO
			state_timer -= delta

			if state_timer <= 0.0:
				state = State.CHASE


	# Apply momentum from sword impacts.
	velocity += knockback_velocity

	# Gradually slow down after being pushed.
	knockback_velocity = knockback_velocity.move_toward(
		Vector2.ZERO,
		1000.0 * delta
	)

	if is_instance_valid(target) and state in [State.CHASE, State.WINDUP, State.RECOVERY]:
		var target_energy := target.get_node_or_null("Energy") as ValEnergy
		if target_energy != null:
			target_energy.note_combat()
	move_and_slide()
	queue_redraw()




func _perform_attack() -> void:
	if not is_instance_valid(target):
		print("THORNLING: No valid target!")
		return

	var offset := target.global_position - global_position
	var distance := offset.length()

	# Check whether player is inside the attack arc.
	var facing_score := 1.0

	if distance > 1.0:
		facing_score = offset.normalized().dot(facing)

	print("----- THORNLING ATTACK -----")
	print("Distance: ", distance)
	print("Attack range: ", attack_range + 12.0)
	print("Facing score: ", facing_score)
	print("Player invulnerability: ",
		target.get("invulnerability_timer"))

	if distance > attack_range + 12.0:
		print("MISSED: Player out of range!")
		return

	if facing_score < 0.35:
		print("MISSED: Player outside attack arc!")
		return

	if target.has_method("receive_combat_hit"):
		if pending_player_hit == null:
			pending_player_hit = ValIncomingHit.new(self, attack_damage, offset.normalized(), attack_traits)
		target.receive_combat_hit(pending_player_hit)
	elif target.has_method("take_damage"):
		print("HIT: Sending damage to player!")
		target.take_damage(attack_damage, facing)


func take_damage(amount: int) -> void:
	if state == State.DEAD:
		return

	health = maxi(0, health - amount)
	health_bar.set_resource(health, max_health)
	flash_timer = 0.12
	_show_hit_effect(amount)
	# Push the Thornling away from the player.
	if is_instance_valid(target):
		var away := global_position - target.global_position

		if away.length_squared() > 0.001:
			knockback_velocity = away.normalized() * 450.0

	print("Thornling HP: ", health)

	if health <= 0:
		_die()

	elif state == State.WINDUP:
		# Being struck interrupts its attack.
		state = State.RECOVERY
		state_timer = 0.3

	queue_redraw()


func _die() -> void:
	state = State.DEAD
	respawn_timer = 2.0
	velocity = Vector2.ZERO
	knockback_velocity = Vector2.ZERO
	var recipient := target if is_instance_valid(target) else get_tree().get_first_node_in_group("player")
	GameState.award_enemy_xp(self, recipient, 14)
	visible = false
	body_shape.set_deferred("disabled", true)
	hurt_shape.set_deferred("disabled", true)

	print("Thornling defeated!")


func _respawn() -> void:
	remove_meta("xp_awarded")
	remove_meta("mastery_credit")
	health = max_health
	health_bar.set_resource(health, max_health)
	global_position = home_position
	state = State.IDLE
	flash_timer = 0.0

	body_shape.set_deferred("disabled", false)
	hurt_shape.set_deferred("disabled", false)

	visible = true
	queue_redraw()


func _draw() -> void:
	# Temporary enemy artwork.
	var body_color := Color(0.30, 0.55, 0.23)

	if flash_timer > 0.0:
		body_color = Color.WHITE

	draw_circle(Vector2.ZERO, 14, body_color)

	# Eyes
	draw_circle(Vector2(-5, -3), 2, Color.ORANGE_RED)
	draw_circle(Vector2(5, -3), 2, Color.ORANGE_RED)

	# Red attack indicator during windup.
	if state == State.WINDUP:
		var angle := facing.angle()

		draw_arc(
			Vector2.ZERO,
			attack_range,
			angle - deg_to_rad(70),
			angle + deg_to_rad(70),
			24,
			Color(1.0, 0.2, 0.2, 0.9),
			4.0
		)

func _show_hit_effect(amount: int) -> void:
	var effect = IMPACT_EFFECT.new()

	# Add it to the arena rather than the enemy.
	# It stays visible even if the enemy dies.
	get_tree().current_scene.add_child(effect)

	effect.global_position = global_position
	effect.begin(amount)
