
extends CharacterBody2D

signal level_changed(new_level: int)
signal experience_changed(current: int, required: int)

# -------------------------
# MOVEMENT
# -------------------------
@onready var body: AnimatedSprite2D = get_node_or_null("Visuals/Body") as AnimatedSprite2D
@onready var rig: ValCharacterRig = $Visuals/CharacterRig
const TRAINING_SWORD = preload("res://data/animation/briar_blade.tres")
@export var move_speed: float = 210.0
@export var dodge_speed: float = 420.0
@export var dodge_duration: float = 0.35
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


# HEAVY ATTACK

@export var heavy_modifiers: ValAttackModifiers = preload("res://data/combat/warrior_heavy.tres")
var committed_heavy: ValAttackModifiers
var heavy_momentum_elapsed := 0.0
var heavy_momentum_distance := 0.0
var heavy_recovery_left := 0.0
var heavy_release_origin := Vector2.ZERO
var heavy_actual_displacement := 0.0
var heavy_charge_ratio := 0.0

@export var heavy_full_charge: float = 0.65
@export var heavy_swing_duration: float = 0.38

var heavy_charging := false
var heavy_swinging := false

var heavy_charge_elapsed := 0.0
var heavy_swing_elapsed := 0.0

var heavy_aim_angle := 0.0
var heavy_damage_amount := 16

var heavy_hits: Dictionary = {}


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

# -------------------------
# ANIMATION STATE
# -------------------------

var facing_direction := "down"

@export var hurt_animation_duration: float = 0.20

var hurt_animation_timer := 0.0

func _ready() -> void:
	# Detect enemy hurtboxes on physics layer 2.
	sword_hitbox.collision_layer = 0
	sword_hitbox.collision_mask = 2
	sword_hitbox.monitoring = true

	rig.bind(body, "Warrior", TRAINING_SWORD)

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
	#body.play("walk_s")

func _physics_process(delta: float) -> void:
	dodge_timer = maxf(0.0, dodge_timer - delta)
	cooldown_timer = maxf(0.0, cooldown_timer - delta)
	invulnerability_timer = maxf(
		0.0,
		invulnerability_timer - delta
	)
	
	hurt_animation_timer = maxf(
	0.0,
	hurt_animation_timer - delta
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
		_cancel_heavy_attack()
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

	heavy_recovery_left = maxf(0.0, heavy_recovery_left - delta)
	_update_heavy_attack(delta)


	# SWORD ATTACK
	if Input.is_action_just_pressed("attack") and dodge_timer <= 0.0 and not whirlwind_active and not heavy_charging \
and not heavy_swinging and heavy_recovery_left <= 0.0:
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

	elif heavy_charging:
		velocity = move_dir * move_speed * heavy_modifiers.charge_move_multiplier

	elif heavy_swinging:
		var blend := clampf((heavy_swing_elapsed / heavy_swing_duration - 0.90) / 0.10, 0.0, 1.0)
		velocity = move_dir * move_speed * lerpf(0.30, 1.0, blend)
		velocity += _heavy_momentum_velocity(delta)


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
	if heavy_swinging:
		heavy_actual_displacement = global_position.distance_to(heavy_release_origin)
	if not _present_weapon_action():
		_update_character_animation(move_dir)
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

	rig.notify(&"attack_started")
	sword_pivot.visible = true
	print("Sword combo attack: ", combo_step)


func _update_attack(delta: float) -> void:
	var previous := attack_elapsed / attack_duration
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
	_notify_damage_window(previous, progress, 0.15, 0.92)
	if progress >= 0.15 and progress <= 0.92:
		_check_sword_hits()

	if progress >= 1.0:
		_finish_attack()
		slash_trail.visible = false

func _notify_damage_window(previous: float, progress: float, opens: float, closes: float) -> void:
	if previous < opens and progress >= opens:
		rig.notify(&"hitbox_on")
	if previous <= closes and progress > closes:
		rig.notify(&"hitbox_off")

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

		target.take_damage(damage + GameState.damage_bonus())


func _finish_attack() -> void:
	rig.notify(&"combo_available")
	rig.notify(&"animation_complete")
	attacking = false
	sword_pivot.visible = false
	combo_timer = 0.35

	if attack_queued:
		_start_attack()


func _cancel_attack() -> void:
	if attacking:
		rig.notify(&"attack_canceled")
		rig.reset()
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

	# -------------------------
	# HEAVY ATTACK CHARGE METER
	# -------------------------

	if heavy_charging:
		var charge_ratio := clampf(
			heavy_charge_elapsed / heavy_full_charge,
			0.0,
			1.0
		)

		# Five charge segments.
		var total_segments := 5

		var filled_segments := clampi(
			ceili(charge_ratio * total_segments),
			0,
			total_segments
		)

		for i in range(total_segments):
			var segment_rect := Rect2(
				-27 + i * 11,
				-58,
				9,
				7
			)

			# Empty segment.
			draw_rect(
				segment_rect,
				Color(0.12, 0.15, 0.2, 0.85)
			)

			# Fill completed segments.
			if i < filled_segments:
				var fill_color := Color(
					1.0, 0.65, 0.20
				)

				if charge_ratio >= 1.0:
					fill_color = Color(
						1.0, 0.95, 0.45
					)

				draw_rect(
					segment_rect.grow(-1.0),
					fill_color
				)

			# Segment outline.
			draw_rect(
				segment_rect,
				Color(0.8, 0.8, 0.8),
				false,
				1.0
			)


func take_damage(
	amount: int,
	attack_direction: Vector2
) -> void:

	# Ignore attacks during invulnerability.
	if invulnerability_timer > 0.0:
		return

	if heavy_charging:
		amount = roundi(amount * (1.0 - heavy_modifiers.charge_damage_resistance))
	var heavy_profile := committed_heavy if heavy_swinging and committed_heavy != null else heavy_modifiers
	var withstand := (heavy_charging or heavy_swinging) and heavy_profile.interruption_threshold > 0 \
		and amount <= heavy_profile.interruption_threshold and amount < health
	health = maxi(0, health - amount)
	if health <= 0 and GameState.active_player == self:
		health = roundi(ValFortune.prevent_death(GameState.loot_inventory, health, max_health))
		if health > 0:
			GameState.autosave()
	invulnerability_timer = 0.8
	if not withstand:
		hurt_animation_timer = hurt_animation_duration
		_cancel_attack()
		_cancel_heavy_attack()
		rig.reset()
		knockback_velocity = attack_direction.normalized() * 260.0

	print("Player HP: ", health, "/", max_health)

	if health <= 0:
		_stop_whirlwind()
		if GameState.active_player == self:
			GameState.game_event.emit("death", {})
		print("Player defeated! Respawning...")

		health = max_health
		global_position = spawn_position
		knockback_velocity = Vector2.ZERO
		invulnerability_timer = 1.25
		if GameState.active_player == self:
			GameState.game_event.emit("respawn", {})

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
	if heavy_charging or heavy_swinging or heavy_recovery_left > 0.0:
		return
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
	rig.notify(&"hitbox_on")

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
		target_area.take_damage(whirlwind_damage + GameState.damage_bonus())

	if whirlwind_time_left <= 0.0:
		_stop_whirlwind()




func _stop_whirlwind() -> void:
	if not whirlwind_active:
		return

	whirlwind_active = false
	rig.notify(&"hitbox_off")
	whirlwind_time_left = 0.0
	whirlwind_hits.clear()

	# Wait before Energy begins regenerating.
	energy_regen_timer = energy_regen_delay




func _get_direction_name(direction: Vector2) -> String:
	if direction.length_squared() < 0.001:
		return facing_direction

	var directions := [
		"e", "se", "s", "sw",
		"w", "nw", "n", "ne"
	]

	var angle := direction.angle()

	var index := posmod(
		roundi(angle / (PI / 4.0)),
		8
	)

	return directions[index]



func apply_character_setup(data: Dictionary) -> void:
	rig.apply_appearance(data)

func _present_weapon_action() -> bool:
	if dodge_timer > 0.0 or hurt_animation_timer > 0.0:
		rig.reset()
	elif whirlwind_active:
		var progress := 1.0 - whirlwind_time_left / whirlwind_duration
		var angle := aim_direction.angle() + progress * TAU
		rig.action("spin", Vector2.from_angle(angle), progress, angle)
		return true
	elif heavy_swinging:
		rig.action("heavy", Vector2.from_angle(heavy_aim_angle), heavy_swing_elapsed / heavy_swing_duration, sword_pivot.rotation)
		return true
	elif heavy_charging:
		rig.action("heavy", aim_direction, 0.3 * heavy_charge_elapsed / heavy_full_charge)
		return true
	elif attacking:
		rig.action("swing", Vector2.from_angle(attack_angle), attack_elapsed / attack_duration, sword_pivot.rotation, true)
		return true
	else:
		rig.reset()
	return false

func _update_character_animation(move_dir: Vector2) -> void:
	if body == null or body.sprite_frames == null:
		return

	var candidates: Array[String] = []

	# PRIORITY 1: Taking damage
	if hurt_animation_timer > 0.0:
		candidates = ["hurt", "idle"]

	# PRIORITY 2: Dodging
	elif dodge_timer > 0.0:
		facing_direction = _get_direction_name(dodge_direction)

		candidates = [
			"dodge_" + facing_direction,
			"dodge_s",
            "idle"
		]

	# PRIORITY 3: Whirlwind
	elif whirlwind_active:
		candidates = [
			"whirlwind_" + facing_direction,
			"whirlwind",
            "idle"
		]

	elif heavy_charging or heavy_swinging:
		facing_direction = _get_direction_name(aim_direction)

		candidates = [
		"heavy_" + facing_direction,
		"idle_" + facing_direction,
        "idle"
	]

	# PRIORITY 4: Regular sword attack
	elif attacking:
		facing_direction = _get_direction_name(aim_direction)

		candidates = [
			"attack_" + facing_direction,
            "idle"
		]

	# PRIORITY 5: Walking
	elif move_dir.length_squared() > 0.001:
		facing_direction = _get_direction_name(move_dir)

		candidates = [
			"walk_" + facing_direction,
			"walk_s",
            "idle"
		]

	# PRIORITY 6: Standing still
	else:
		candidates = [
			"idle_" + facing_direction,
            "idle"
		]

	_play_first_available(candidates)


func _play_first_available(candidates: Array[String]) -> void:
	if body == null or body.sprite_frames == null:
		return

	for animation_name in candidates:
		var naming := animation_name.rsplit("_", true, 1)
		var resolved := {"clip": animation_name, "flip": false} if body.sprite_frames.has_animation(animation_name) else {}
		if resolved.is_empty() and naming.size() == 2 and naming[1] in ValCharacterRig.DIRECTIONS:
			resolved = ValCharacterRig.resolve(body.sprite_frames, naming[0], naming[1])
		if resolved.is_empty():
			continue
		body.flip_h = resolved.flip
		if body.animation != resolved.clip:
			body.play(resolved.clip)
		rig.sync_layers()
		return


func _update_heavy_attack(delta: float) -> void:

	# Swing is already in progress.
	if heavy_swinging:
		var previous := heavy_swing_elapsed / heavy_swing_duration
		var profile := committed_heavy if committed_heavy != null else heavy_modifiers
		heavy_swing_elapsed += delta * profile.animation_speed
		if profile.steering_rate > 0.0:
			heavy_aim_angle = rotate_toward(heavy_aim_angle, aim_direction.angle(), profile.steering_rate * delta)

		var progress := clampf(
			heavy_swing_elapsed / heavy_swing_duration,
			0.0, 1.0
		)

		sword_pivot.rotation = heavy_aim_angle + deg_to_rad(
			lerpf(-100.0, 100.0, progress)
		)

		# Damage is only active during the swing.
		_notify_damage_window(previous, progress, 0.12, 0.90)
		if progress >= 0.12 and progress <= 0.90:
			_check_heavy_hits()

		if progress >= 1.0:
			_cancel_heavy_attack()
			heavy_recovery_left = profile.recovery_seconds

		return

	# Charge while holding right-click.
	if heavy_charging:
		heavy_charge_elapsed = minf(
			heavy_full_charge,
			heavy_charge_elapsed + delta
		)

		if Input.is_action_just_released("heavy_attack"):
			_release_heavy_attack(aim_direction)

		return

	# Start charging.
	if Input.is_action_just_pressed("heavy_attack"):
		if attacking or whirlwind_active or dodge_timer > 0.0 or heavy_recovery_left > 0.0:
			return

		heavy_charging = true
		heavy_charge_elapsed = 0.0


func _release_heavy_attack(direction: Vector2) -> void:
	heavy_charge_ratio = clampf(heavy_charge_elapsed / maxf(heavy_full_charge, 0.001), 0.0, 1.0)
	committed_heavy = heavy_modifiers.duplicate() as ValAttackModifiers
	heavy_charging = false
	heavy_swinging = true
	heavy_swing_elapsed = 0.0
	heavy_momentum_elapsed = 0.0
	heavy_momentum_distance = committed_heavy.displacement(heavy_charge_ratio)
	heavy_release_origin = global_position
	heavy_actual_displacement = 0.0
	heavy_damage_amount = roundi(lerpf(16.0, 32.0, heavy_charge_ratio) * committed_heavy.damage_multiplier)
	heavy_aim_angle = direction.angle()
	sword_pivot.rotation = heavy_aim_angle + deg_to_rad(-100.0)
	heavy_hits.clear()
	sword_pivot.visible = true

func _heavy_momentum_velocity(delta: float) -> Vector2:
	if committed_heavy == null or delta <= 0.0:
		return Vector2.ZERO
	var duration := minf(committed_heavy.momentum_duration,
		heavy_swing_duration / maxf(committed_heavy.animation_speed, 0.01))
	var before := committed_heavy.travel_fraction(heavy_momentum_elapsed, duration)
	heavy_momentum_elapsed += delta
	var after := committed_heavy.travel_fraction(heavy_momentum_elapsed, duration)
	return Vector2.from_angle(heavy_aim_angle) * (heavy_momentum_distance * (after - before) / delta)

func _check_heavy_hits() -> void:
	for target_area in sword_hitbox.get_overlapping_areas():

		if not target_area.has_method("take_damage"):
			continue

		var target_id := target_area.get_instance_id()

		if heavy_hits.has(target_id):
			continue

		heavy_hits[target_id] = true
		var damage := heavy_damage_amount + GameState.damage_bonus()
		if committed_heavy != null and target_area.has_method("take_heavy_damage"):
			target_area.take_heavy_damage(damage, Vector2.from_angle(heavy_aim_angle),
				committed_heavy.enemy_knockback, committed_heavy.enemy_stagger)
		else:
			target_area.take_damage(damage)


func _cancel_heavy_attack() -> void:
	heavy_recovery_left = 0.0
	if not heavy_charging and not heavy_swinging:
		return

	rig.reset()
	committed_heavy = null
	heavy_charging = false
	heavy_swinging = false
	heavy_charge_elapsed = 0.0
	heavy_swing_elapsed = 0.0
	heavy_hits.clear()

	sword_pivot.visible = false
