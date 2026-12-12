extends CharacterBody2D

signal defeated

# First Valedorn Hobgoblin: chase, directional attack, stagger, HP, respawn.

enum State { IDLE, CHASE, WINDUP, RECOVERY, STAGGER, DEAD }

@export var max_health: int = 70
@export var move_speed: float = 100.0
@export var detection_range: float = 230.0
@export var attack_range: float = 46.0
@export_flags("Blockable", "Parryable", "Guard break", "Projectile", "Environment") var attack_traits := 3
@export var attack_damage: int = 14
@export var xp_reward: int = 14
@export var reward_level := 1
@export var respawn_for_testing: bool = true
@export var respawn_delay: float = 3.0
@export var impact_effect_script: Script
@export var loot_table: ValLootTable
@export var bonus_loot_table: ValLootTable

@onready var visuals: EnemyVisuals = $Visuals
@onready var hurtbox: Area2D = $Hurtbox
@onready var body_collision: CollisionShape2D = $CollisionShape2D
@onready var hurt_collision: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var health_bar: ProgressBar = $HealthBar

var health: int = 70
var state: State = State.IDLE
var target: CharacterBody2D
var home_position: Vector2
var facing: Vector2 = Vector2.RIGHT
var state_timer: float = 0.0
var respawn_timer: float = 0.0
var pending_player_hit: ValIncomingHit
var flash_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("hostile_combatant")
	health = max_health
	home_position = global_position

	# Physical body blocks terrain/actors on layer 1.
	collision_layer = 1
	collision_mask = 1

	# Damage receiver: detected by the player's layer-2 sword hitboxes.
	hurtbox.collision_layer = 2
	hurtbox.collision_mask = 0
	hurtbox.monitorable = true

	health_bar.show_percentage = false
	health_bar.max_value = max_health
	health_bar.value = health
	health_bar.position = Vector2(-22.0, -42.0)
	health_bar.size = Vector2(44.0, 7.0)
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			_respawn()
		return

	flash_timer = maxf(0.0, flash_timer - delta)
	visuals.body.modulate = Color(1.0, 0.65, 0.65) if flash_timer > 0.0 else Color.WHITE

	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as CharacterBody2D

	var intended_velocity := Vector2.ZERO

	if target == null:
		state = State.IDLE
	else:
		var offset := target.global_position - global_position
		var distance := offset.length()

		match state:
			State.IDLE:
				if distance <= detection_range:
					state = State.CHASE

			State.CHASE:
				if distance > detection_range * 1.5:
					state = State.IDLE
				elif distance <= attack_range:
					if distance > 0.01:
						facing = offset.normalized()
					pending_player_hit = null
					state = State.WINDUP
					state_timer = 0.55
				else:
					intended_velocity = offset.normalized() * move_speed

			State.WINDUP:
				state_timer -= delta
				# Aim in early windup; commit before the strike.
				if state_timer > 0.20 and distance > 0.01:
					facing = offset.normalized()
				if state_timer <= 0.0:
					_perform_attack()
					if state == State.WINDUP:
						state = State.RECOVERY
						state_timer = 0.65

			State.RECOVERY:
				state_timer -= delta
				if state_timer <= 0.0:
					state = State.CHASE

			State.STAGGER:
				state_timer -= delta
				if state_timer <= 0.0:
					state = State.CHASE

	velocity = intended_velocity + knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	if is_instance_valid(target) and state in [State.CHASE, State.WINDUP, State.RECOVERY]:
		var target_energy := target.get_node_or_null("Energy") as ValEnergy
		if target_energy != null:
			target_energy.note_combat()
	move_and_slide()
	visuals.set_motion(intended_velocity)
	queue_redraw()


func on_parried(duration: float) -> void:
	if health > 0 and duration > 0.0:
		state = State.STAGGER
		state_timer = duration

func _perform_attack() -> void:
	if not is_instance_valid(target):
		return

	var offset := target.global_position - global_position
	if offset.length() > attack_range + 10.0:
		return

	if offset.length_squared() > 0.01:
		if offset.normalized().dot(facing) < 0.35:
			return

	if target.has_method("receive_combat_hit"):
		if pending_player_hit == null:
			pending_player_hit = ValIncomingHit.new(self, attack_damage, offset.normalized(), attack_traits)
		target.receive_combat_hit(pending_player_hit)
	elif target.has_method("take_damage"):
		target.call("take_damage", attack_damage, facing)


func take_damage(amount: int) -> void:
	if state == State.DEAD or health <= 0 or amount <= 0:
		return

	var damage_dealt := mini(amount, health)
	health -= damage_dealt
	health_bar.value = health
	flash_timer = 0.13

	if is_instance_valid(target):
		var away := global_position - target.global_position
		if away.length_squared() > 0.01:
			knockback_velocity = away.normalized() * 165.0

	_spawn_impact(damage_dealt)

	if health <= 0:
		_die()
	else:
		state = State.STAGGER
		state_timer = 0.16


func apply_heavy_reaction(direction: Vector2, impulse: float, stagger: float) -> void:
	if state == State.STAGGER and health > 0:
		knockback_velocity += direction * impulse
		state_timer += stagger


func _spawn_impact(amount: int) -> void:
	if impact_effect_script == null:
		return
	var effect := impact_effect_script.new() as Node2D
	if effect == null:
		return
	get_tree().current_scene.add_child(effect)
	effect.global_position = global_position
	if effect.has_method("begin"):
		# Works with both one-argument and optional-color versions.
		effect.call("begin", amount)


func _die() -> void:
	defeated.emit()
	var recipient := target if is_instance_valid(target) else get_tree().get_first_node_in_group("player")
	if recipient != null:
		var progression := recipient.get_node_or_null("Progression") as ValProgression
		if progression != null:
			progression.gain_xp(xp_reward, reward_level)
	GameState.game_event.emit("enemy", {"id": "hobgoblin"})

	if not respawn_for_testing:
		queue_free()
		return

	state = State.DEAD
	respawn_timer = respawn_delay
	knockback_velocity = Vector2.ZERO
	velocity = Vector2.ZERO
	visible = false
	body_collision.set_deferred("disabled", true)
	hurt_collision.set_deferred("disabled", true)


func _respawn() -> void:
	health = max_health
	health_bar.value = health
	global_position = home_position
	knockback_velocity = Vector2.ZERO
	velocity = Vector2.ZERO
	flash_timer = 0.0
	state = State.IDLE
	state_timer = 0.0
	body_collision.set_deferred("disabled", false)
	hurt_collision.set_deferred("disabled", false)
	visible = true
	visuals.set_motion(Vector2.ZERO)


func _draw() -> void:
	if state == State.WINDUP:
		var angle := facing.angle()
		draw_arc(
			Vector2.ZERO,
			attack_range,
			angle - deg_to_rad(70.0),
			angle + deg_to_rad(70.0),
			24,
			Color(1.0, 0.2, 0.2, 0.9),
			3.0,
			true
		)
