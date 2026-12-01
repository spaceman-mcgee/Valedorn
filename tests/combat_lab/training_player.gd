
extends CharacterBody2D

# -------------------------
# MOVEMENT
# -------------------------

@export var move_speed: float = 210.0
@export var dodge_speed: float = 600.0
@export var dodge_duration: float = 0.16
@export var dodge_cooldown: float = 0.55

var aim_direction := Vector2.DOWN
var dodge_direction := Vector2.DOWN

var dodge_timer := 0.0
var cooldown_timer := 0.0

# -------------------------
# SWORD COMBAT
# -------------------------

@onready var sword_pivot: Node2D = $SwordPivot
@onready var sword_hitbox: Area2D = $SwordPivot/SwordHitbox
@onready var whirlwind_hitbox: Area2D = $WhirlwindHitbox

var attacking := false
var attack_elapsed := 0.0
var attack_duration := 0.22
var attack_angle := 0.0

var combo_step := 0
var combo_timer := 0.0
var attack_queued := false

var hit_this_swing: Dictionary = {}
var slash_trail: Line2D
# PLAYER HEALTH
@export var max_health: int = 100

var health: int = 100
var invulnerability_timer := 0.0
var knockback_velocity := Vector2.ZERO
var spawn_position := Vector2.ZERO

# -------------------------
# ENERGY SYSTEM
# -------------------------

@export var max_energy: float = 100.0
@export var energy_regen: float = 12.0

var energy: float = 100.0

@export var energy_regen_delay: float = 0.65

var energy_regen_timer: float = 0.0
# -------------------------
# WHIRLWIND SLASH
# -------------------------

@export var whirlwind_cost: float = 35.0
@export var whirlwind_damage: int = 30
@export var whirlwind_duration: float = 0.55

var whirlwind_active := false
var whirlwind_time_left := 0.0

var whirlwind_hits: Dictionary = {}


func _ready() -> void:
	# Detect enemy hurtboxes on physics layer 2.
	sword_hitbox.collision_layer = 0
	sword_hitbox.collision_mask = 2
	sword_hitbox.monitoring = true

	# Temporary sword graphic.
	var blade := Line2D.new()
	blade.name = "SwordVisual"
	blade.points = PackedVector2Array([
		Vector2(12, 0),
		Vector2(57, 0)
	])
	blade.width = 8.0
	blade.default_color = Color(0.8, 0.9, 1.0)
	blade.z_index = 5
	sword_pivot.add_child(blade)

	sword_pivot.visible = false

	health = max_health
	spawn_position = global_position
	add_to_group("player")
	
	# Create the visual sword trail.
	slash_trail = Line2D.new()
	slash_trail.name = "SlashTrail"
	slash_trail.width = 7.0
	slash_trail.default_color = Color(0.55, 0.85, 1.0, 0.9)
	slash_trail.antialiased = true
	slash_trail.z_index = 6
	slash_trail.visible = false

	add_child(slash_trail)

	# Configure Whirlwind damage detection.
	whirlwind_hitbox.collision_layer = 0
	whirlwind_hitbox.collision_mask = 2
	whirlwind_hitbox.monitoring = true

	energy = max_energy


func _physics_process(delta: float) -> void:
	dodge_timer = maxf(0.0, dodge_timer - delta)
	cooldown_timer = maxf(0.0, cooldown_timer - delta)
	invulnerability_timer = maxf(
		0.0,
		invulnerability_timer - delta
	)
	
	

# Count down regeneration delay.
	energy_regen_timer = maxf(
   	0.0,
	energy_regen_timer - delta
)

# Recover Energy when not performing Whirlwind.
	if not whirlwind_active and energy_regen_timer <= 0.0:
		energy = minf(
		max_energy,
		energy + energy_regen * delta
	)


	
	if Engine.get_physics_frames() % 30 == 0:
		print("Current invulnerability: ", invulnerability_timer)
	
	if not attacking:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer <= 0.0:
			combo_step = 0

	var move_dir := Input.get_vector(
		"move_left", "move_right",
		"move_up", "move_down"
	)

	var mouse_dir := get_global_mouse_position() - global_position
	if mouse_dir.length_squared() > 16.0:
		aim_direction = mouse_dir.normalized()

	# DODGE
	if Input.is_action_just_pressed("dodge") and cooldown_timer <= 0.0:
		_cancel_attack()
		_stop_whirlwind()
		dodge_timer = dodge_duration
		cooldown_timer = dodge_cooldown
		invulnerability_timer = maxf(
 		   invulnerability_timer,
			dodge_duration
		)
		invulnerability_timer = maxf(
 		   0.0,
			invulnerability_timer - delta
		)
		if move_dir != Vector2.ZERO:
			dodge_direction = move_dir
		else:
			dodge_direction = aim_direction

	# WHIRLWIND SLASH
	if Input.is_action_just_pressed("whirlwind") and dodge_timer <= 0.0:
		_try_whirlwind()

	# SWORD ATTACK
	if Input.is_action_just_pressed("attack") and dodge_timer <= 0.0 and not whirlwind_active:
		if attacking:
			attack_queued = true
		else:
			_start_attack()

	if attacking:
		_update_attack(delta)
	if whirlwind_active:
		_update_whirlwind(delta)
	# MOVEMENT

	if dodge_timer > 0.0:
		velocity = dodge_direction * dodge_speed

	elif whirlwind_active:
		velocity = move_dir * move_speed * 0.40

	elif attacking:
		velocity = move_dir * move_speed * 0.65

	else:
		velocity = move_dir * move_speed

# Apply damage knockback.
	velocity += knockback_velocity

	knockback_velocity = knockback_velocity.move_toward(
	Vector2.ZERO,
	1200.0 * delta
)

	move_and_slide()
	queue_redraw()


# -------------------------
# ATTACK FUNCTIONS
# -------------------------

func _start_attack() -> void:
	if combo_timer > 0.0 and combo_step < 3:
		combo_step += 1
	else:
		combo_step = 1

	attacking = true
	attack_queued = false
	attack_elapsed = 0.0
	combo_timer = 0.0

	# Different durations for combo attacks.
	match combo_step:
		1:
			attack_duration = 0.22
		2:
			attack_duration = 0.24
		3:
			attack_duration = 0.32


	# Make the final strike visually heavier.
	if combo_step == 3:
		slash_trail.width = 12.0
	else:
		slash_trail.width = 7.0


	# Lock the attack direction when swinging.
	attack_angle = aim_direction.angle()
	hit_this_swing.clear()

	sword_pivot.visible = true
	print("Sword combo attack: ", combo_step)


func _update_attack(delta: float) -> void:
	attack_elapsed += delta

	var progress := clampf(
		attack_elapsed / attack_duration,
		0.0, 1.0
	)

	var start_offset := -70.0
	var end_offset := 70.0

	# Second attack swings in reverse.
	if combo_step == 2:
		start_offset = 70.0
		end_offset = -70.0

	var swing_offset := lerpf(
		start_offset,
		end_offset,
		progress
	)

	sword_pivot.rotation = attack_angle + deg_to_rad(swing_offset)
	_update_slash_trail(progress)
	# Active damage frames.
	if progress >= 0.15 and progress <= 0.92:
		_check_sword_hits()

	if progress >= 1.0:
		_finish_attack()
		slash_trail.visible = false

func _check_sword_hits() -> void:
	for target in sword_hitbox.get_overlapping_areas():
		if not target.has_method("take_damage"):
			continue

		var target_id := target.get_instance_id()

		if hit_this_swing.has(target_id):
			continue

		hit_this_swing[target_id] = true

		var damage := 10
		if combo_step == 3:
			damage = 18

		target.take_damage(damage)


func _finish_attack() -> void:
	attacking = false
	sword_pivot.visible = false
	combo_timer = 0.35

	if attack_queued:
		_start_attack()


func _cancel_attack() -> void:
	attacking = false
	attack_queued = false
	combo_step = 0
	combo_timer = 0.0
	sword_pivot.visible = false
	hit_this_swing.clear()
	slash_trail.visible = false

func _draw() -> void:
	draw_line(
		Vector2.ZERO,
		aim_direction * 30.0,
		Color(1.0, 0.8, 0.2),
		2.0
	)

# Health bar background.
	draw_rect(
		Rect2(-24, -38, 48, 6),
		Color(0.25, 0.1, 0.1)
	)

# Current health.
	var hp_ratio := float(health) / float(max_health)

	draw_rect(
		Rect2(-24, -38, 48.0 * hp_ratio, 6),
		Color(0.2, 0.85, 0.3)
	)

	# Energy bar background.
	draw_rect(
		Rect2(-24, -29, 48, 4),
		Color(0.08, 0.14, 0.24)
	)

	# Current Energy.
	var energy_ratio := energy / max_energy

	draw_rect(
		Rect2(-24, -29, 48.0 * energy_ratio, 4),
		Color(0.25, 0.65, 1.0)
	)

# Temporary visual indication of invulnerability.
	if invulnerability_timer > 0.0:
		draw_circle(
			Vector2.ZERO,
			16,
			Color(0.3, 0.7, 1.0, 0.16)
		)

	# -------------------------
	# WHIRLWIND VISUAL
	# -------------------------

	if whirlwind_active:

		var progress := 1.0 - (
			whirlwind_time_left / whirlwind_duration
		)

		# Rotate multiple sword arcs.
		for i in range(3):
			var start_angle := (
				progress * TAU * 2.5
				+ float(i) * TAU / 3.0
			)

			var end_angle := start_angle + 0.85

			draw_arc(
				Vector2.ZERO,
				65.0,
				start_angle,
				end_angle,
				20,
				Color(0.45, 0.85, 1.0, 0.9),
				6.0,
				true
			)


func take_damage(
	amount: int,
	attack_direction: Vector2
) -> void:

	# Ignore attacks during invulnerability.
	if invulnerability_timer > 0.0:
		return

	health = maxi(0, health - amount)
	invulnerability_timer = 0.8

	# Stop attacking when struck.
	_cancel_attack()

	# Knock player away from enemy.
	knockback_velocity = attack_direction.normalized() * 260.0

	print("Player HP: ", health, "/", max_health)

	if health <= 0:
		print("Player defeated! Respawning...")

		health = max_health
		global_position = spawn_position
		knockback_velocity = Vector2.ZERO
		invulnerability_timer = 1.25

	queue_redraw()

func _update_slash_trail(progress: float) -> void:
	var start_angle := -70.0
	var end_angle := 70.0

	# Second attack swings backward.
	if combo_step == 2:
		start_angle = 70.0
		end_angle = -70.0

	# The trail follows the last part of the swing.
	var trail_start := maxf(0.0, progress - 0.28)

	var points := PackedVector2Array()

	for i in range(16):
		var t := float(i) / 15.0
		var sample := lerpf(trail_start, progress, t)

		var angle_degrees := lerpf(
			start_angle,
			end_angle,
			sample
		)

		var angle := attack_angle + deg_to_rad(
			angle_degrees
		)

		var point := Vector2.RIGHT.rotated(angle) * 49.0
		points.append(point)

	slash_trail.points = points

	# Fade slightly as the swing finishes.
	slash_trail.default_color = Color(
		0.55,
		0.85,
		1.0,
		0.9 * (1.0 - progress * 0.4)
	)

	slash_trail.visible = progress > 0.12 and progress < 0.95


func _try_whirlwind() -> void:

	# Prevent casting during cooldown or without Energy.
	if whirlwind_active:
		return


	if energy < whirlwind_cost:
		return

	# Interrupt the current sword combo.
	_cancel_attack()

	# Spend Energy and start the ability.
	energy -= whirlwind_cost

	whirlwind_active = true
	whirlwind_time_left = whirlwind_duration

	# Allow each enemy to be hit once.
	whirlwind_hits.clear()

	print("WHIRLWIND SLASH!")


func _update_whirlwind(delta: float) -> void:
	if not whirlwind_active:
		return

	whirlwind_time_left -= delta

	# Find every damageable Area2D in range.
	for target_area in whirlwind_hitbox.get_overlapping_areas():

		if not target_area.has_method("take_damage"):
			continue

		var target_id := target_area.get_instance_id()

		# Each target can be damaged only once.
		if whirlwind_hits.has(target_id):
			continue

		whirlwind_hits[target_id] = true

		# Use our existing damage system.
		target_area.take_damage(whirlwind_damage)

	if whirlwind_time_left <= 0.0:
		_stop_whirlwind()




func _stop_whirlwind() -> void:
	if not whirlwind_active:
		return

	whirlwind_active = false
	whirlwind_time_left = 0.0
	whirlwind_hits.clear()

	# Wait before Energy begins regenerating.
	energy_regen_timer = energy_regen_delay
