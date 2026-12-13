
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
var guard := ValShieldGuard.new()
var specialization_id := ""
var skill_effects := ValWarriorEffects.new()
signal perfect_dodged(hit: ValIncomingHit)
signal skill_combat_event(kind: String, action_id: int)
var parry_audio: AudioStreamPlayer2D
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
var status_visuals := ValStatusVisuals.new()
var foundry_slash := false
var foundry_whirlwind: AnimatedSprite2D
var whirlwind_facing := Vector2.DOWN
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

@onready var energy_meter: ValEnergy = $Energy
@export var light_costs := Vector3(4, 4, 6)
@export var heavy_windup_cost := 7.0
@export var heavy_charge_cost := 14.0
var energy: float:
	get: return energy_meter.current
	set(value): energy_meter.current = value
var max_energy: float:
	get: return energy_meter.maximum

# -------------------------
# WHIRLWIND SLASH
# -------------------------

@export var whirlwind_cost: float = 28.0
@export var whirlwind_damage: int = 30
@export var whirlwind_duration: float = 0.55

var whirlwind_active := false
var whirlwind_time_left := 0.0

var whirlwind_hits: Dictionary = {}

# -------------------------
# ANIMATION STATE
# -------------------------

var facing_direction := "s"

@export var hurt_animation_duration: float = 0.20

var hurt_animation_timer := 0.0

func _ready() -> void:
	var shield_visual := preload("res://combat/shield_visual.gd").new()
	shield_visual.guard = guard
	shield_visual.z_index = 3
	add_child(shield_visual)
	guard.parried.connect(_on_parried)
	parry_audio = AudioStreamPlayer2D.new()
	parry_audio.stream = preload("res://assets/audio/parry_placeholder.wav")
	parry_audio.bus = &"Effects"
	add_child(parry_audio)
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
	skill_effects.advance(delta)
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
		guard.lower()
		_stop_whirlwind()
		dodge_timer = dodge_duration
		cooldown_timer = dodge_cooldown * (1.0 - skill_effects.value("dodge_recovery"))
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

		ValFoundry.play(get_parent(), "movement/dodge-roll-whoosh", global_position, 0.65, dodge_direction.angle())

	# WHIRLWIND SLASH
	if Input.is_action_just_pressed("whirlwind") and dodge_timer <= 0.0:
		_try_whirlwind(move_dir)

	heavy_recovery_left = maxf(0.0, heavy_recovery_left - delta)
	_update_secondary(delta, Input.is_action_just_pressed("heavy_attack"), Input.is_action_pressed("heavy_attack"))


	# SWORD ATTACK
	if Input.is_action_just_pressed("attack") and dodge_timer <= 0.0 and not whirlwind_active and not heavy_charging \
and not heavy_swinging and heavy_recovery_left <= 0.0 and not guard.raised():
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

	elif guard.raised():
		velocity = move_dir * move_speed * guard.rules.move_multiplier
	elif heavy_charging:
		velocity = move_dir * move_speed * heavy_modifiers.charge_move_multiplier

	elif heavy_swinging:
		var blend := clampf((heavy_swing_elapsed / heavy_swing_duration - 0.90) / 0.10, 0.0, 1.0)
		velocity = move_dir * move_speed * lerpf(0.30, 1.0, blend)
		velocity += _heavy_momentum_velocity(delta)


	elif whirlwind_active:
		velocity = move_dir * move_speed * (0.40 + skill_effects.value("whirlwind_move"))

	elif attacking:
		velocity = move_dir * move_speed * 0.65

	else:
		velocity = move_dir * move_speed



# Apply damage knockback.
	if dodge_timer <= 0.0 and skill_effects.haste > 0.0:
		velocity *= 1.0 + skill_effects.value("dodge_haste")
	velocity += knockback_velocity

	knockback_velocity = knockback_velocity.move_toward(
	Vector2.ZERO,
	1200.0 * delta
)

	status_visuals.sync(self, "haste", skill_effects.haste > 0.0)
	status_visuals.sync(self, "perpetual_motion", skill_effects.perpetual > 0.0)
	energy_meter.advance(delta, heavy_charging or heavy_swinging or whirlwind_active or guard.raised(),
		skill_effects.value("perpetual_regen") if skill_effects.perpetual > 0.0 else 0.0)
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
	if attacking or guard.raised():
		return
	var next := combo_step + 1 if combo_timer > 0.0 and combo_step < 3 else 1
	attack_queued = false
	if not energy_meter.try_spend(light_costs[next - 1] * (1.0 - skill_effects.value("light_efficiency"))):
		return
	combo_step = next
	skill_effects.begin_attack(combo_step)
	skill_combat_event.emit("attack_committed", energy_meter.action_id)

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


	foundry_slash = ValFoundry.catalog().has("melee/dagger-slash/default/strict")
	# Lock the attack direction when swinging.
	attack_angle = aim_direction.angle()
	hit_this_swing.clear()

	rig.notify(&"attack_started")
	sword_pivot.visible = true
	print("Sword combo attack: ", combo_step)


func _update_attack(delta: float) -> void:
	var previous := attack_elapsed / attack_duration
	attack_elapsed += delta * (1.0 + skill_effects.rhythm * skill_effects.value("rhythm")
		+ (skill_effects.value("perpetual_speed") if skill_effects.perpetual > 0.0 else 0.0))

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
		var angle := heavy_aim_angle if heavy_swinging else attack_angle
		var effect := "melee/greatsword-sweep" if heavy_swinging else "melee/dagger-slash"
		if not heavy_swinging and GameState.mastery.active == "warrior_blade_dancer":
			effect = "melee/quickdraw-slash"
		foundry_slash = ValFoundry.play(self, effect, Vector2.from_angle(angle) * 14.0, 0.8, angle, false, true) != null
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

		var enemy := _record_skill_hit(target)
		damage = skill_effects.damage(damage + GameState.damage_bonus(), true, enemy != null)
		_show_critical(enemy)
		target.take_damage(damage)
		if enemy != null and is_instance_valid(enemy) and skill_effects.value("light_stagger") > 0.0 \
				and enemy.has_method("apply_heavy_reaction"):
			enemy.apply_heavy_reaction(Vector2.ZERO, 0.0, 0.16 * skill_effects.value("light_stagger"))


func _finish_attack() -> void:
	skill_effects.finish(combo_step, energy_meter)
	if not skill_effects.attack_landed:
		skill_combat_event.emit("attack_missed", energy_meter.action_id)
	elif combo_step == 3:
		skill_combat_event.emit("combo_completed", energy_meter.action_id)
		ValFoundry.play(self, "ui/combo-flash", Vector2(0, -18), 0.60, 0.0, false, true)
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

	if whirlwind_active and not is_instance_valid(foundry_whirlwind):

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
	attack_direction: Vector2,
	guarded := false
) -> void:

	energy_meter.note_combat()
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
	if not withstand and not guarded:
		guard.lower()
		hurt_animation_timer = hurt_animation_duration
		_cancel_attack()
		_cancel_heavy_attack()
		rig.reset()
		knockback_velocity = attack_direction.normalized() * 260.0 * (1.0 - skill_effects.value("knockback_resist"))

	print("Player HP: ", health, "/", max_health)

	if health <= 0:
		skill_effects.clear()
		guard.lower()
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

func receive_combat_hit(hit: ValIncomingHit) -> void:
	if hit.consumed or hit.amount <= 0 or hit.source == self:
		return
	hit.consumed = true
	energy_meter.note_combat()
	if invulnerability_timer > 0.0:
		if dodge_timer > dodge_duration * 0.5 and hit.from_live_hostile() and not hit.has_trait(ValIncomingHit.Trait.ENVIRONMENT):
			skill_effects.perfect_dodge(energy_meter)
			perfect_dodged.emit(hit)
			ValFoundry.play(self, "telegraphs/attack-glint", Vector2(0, -12), 0.6, 0.0, false, true)
			skill_combat_event.emit("perfect_dodge", hit.get_instance_id())
		return
	var before_guard := guard.state
	var damage := guard.mitigate(hit, energy_meter)
	_guard_break_effect(before_guard)
	if damage > 0:
		if damage < hit.amount:
			ValFoundry.play(self, "impacts/block-guard", Vector2(0, -10), 0.65, 0.0, false, true)
		if hit.from_live_hostile():
			skill_effects.rhythm = maxi(0, skill_effects.rhythm - 2)
		take_damage(damage, hit.direction, damage < hit.amount)

func _on_parried(hit: ValIncomingHit) -> void:
	if skill_effects.value("parry_attack") > 0.0:
		skill_effects.counter = 4.0
	parry_audio.play()
	ValFoundry.play(self, "impacts/parry", guard.facing * 12.0, 0.72, guard.facing.angle(), false, true)
	if hit.source.has_method("on_parried"):
		hit.source.on_parried(guard.rules.attacker_stagger)
	GameState.game_event.emit("parry", {"attack": hit.get_instance_id(), "damage": hit.amount})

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

	slash_trail.visible = not foundry_slash and progress > 0.12 and progress < 0.95


func _try_whirlwind(move_dir := Vector2.ZERO) -> void:
	if heavy_charging or heavy_swinging or heavy_recovery_left > 0.0 or guard.raised():
		return
	# Prevent casting during cooldown or without Energy.
	if whirlwind_active:
		return


	if not energy_meter.try_spend(whirlwind_cost):
		return

	# Interrupt the current sword combo.
	_cancel_attack()

	# Spend Energy and start the ability.

	skill_effects.begin_attack()
	whirlwind_active = true
	whirlwind_time_left = whirlwind_duration
	var facing := _get_direction_name(move_dir)
	var facing_index := ValCharacterRig.DIRECTIONS.find(facing)
	whirlwind_facing = Vector2.from_angle(facing_index * PI / 4.0) if facing_index >= 0 else Vector2.DOWN
	# The atlas is authored facing south. Reflect north across the horizontal axis.
	var north := facing == "n"
	var west := facing in ["sw", "w", "nw"]
	var rotation_from_south := 0.0 if north else whirlwind_facing.angle() - PI / 2.0
	foundry_whirlwind = ValFoundry.play(self, "melee/spin-slash", Vector2.ZERO, 0.95, rotation_from_south, true, true)
	if foundry_whirlwind != null:
		foundry_whirlwind.flip_h = west
		foundry_whirlwind.flip_v = north
		# A flipped atlas rectangle must keep its authored pivot at the player.
		var frame_size := foundry_whirlwind.sprite_frames.get_frame_texture(&"default", 0).get_size()
		if west:
			foundry_whirlwind.offset.x = -frame_size.x - foundry_whirlwind.offset.x
		if north:
			foundry_whirlwind.offset.y = -frame_size.y - foundry_whirlwind.offset.y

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
		var enemy := _record_skill_hit(target_area)
		var damage := skill_effects.damage(whirlwind_damage + GameState.damage_bonus(), false, enemy != null)
		_show_critical(enemy)
		target_area.take_damage(damage)

	if whirlwind_time_left <= 0.0:
		_stop_whirlwind()




func _stop_whirlwind() -> void:
	if is_instance_valid(foundry_whirlwind):
		foundry_whirlwind.queue_free()
		foundry_whirlwind = null
	if not whirlwind_active:
		return

	skill_effects.finish(0, energy_meter)
	whirlwind_active = false
	rig.notify(&"hitbox_off")
	whirlwind_time_left = 0.0
	whirlwind_hits.clear()

	# Wait before Energy begins regenerating.
	energy_meter.regen_delay_remaining = energy_meter.regeneration_delay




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
		var angle := whirlwind_facing.angle() + progress * TAU
		rig.action("spin", whirlwind_facing, progress, angle)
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


func can_switch_specialization() -> bool:
	return health > 0 and energy_meter.combat_remaining <= 0.0 and dodge_timer <= 0.0 \
		and hurt_animation_timer <= 0.0 and not (attacking or heavy_charging or heavy_swinging or whirlwind_active) \
		and heavy_recovery_left <= 0.0 and guard.state == ValShieldGuard.State.READY

func has_one_handed_weapon() -> bool:
	var inventory := GameState.loot_inventory
	var index := inventory.index_of(inventory.equipped.get("weapon", ""))
	if index < 0:
		return false
	return ValLootService.CATALOG.equipment.get(inventory.items[index].id, {}).get("hands", 2) == 1

func has_compatible_shield() -> bool:
	var inventory := GameState.loot_inventory
	var index := inventory.index_of(inventory.equipped.get("offhand", ""))
	return index >= 0 and has_one_handed_weapon() \
		and ValLootService.CATALOG.equipment.get(inventory.items[index].id, {}).get("category") == "Shields"

func apply_specialization(data: ValSpecialization, modifiers: Dictionary) -> void:
	var id := data.id if data != null else ""
	if specialization_id != id:
		skill_effects.clear()
	specialization_id = id
	skill_effects.values = modifiers
	var template: ValAttackModifiers = data.profile if data != null else preload("res://data/combat/warrior_heavy.tres")
	heavy_modifiers = template.duplicate(true) as ValAttackModifiers
	var momentum := 1.0 + skill_effects.value("heavy_travel")
	heavy_modifiers.minimum_displacement *= momentum
	heavy_modifiers.maximum_displacement *= momentum
	heavy_modifiers.recovery_seconds *= 1.0 - skill_effects.value("heavy_recovery")
	if heavy_modifiers.shield != null:
		var shield := heavy_modifiers.shield
		shield.upkeep_per_second *= 1.0 - skill_effects.value("upkeep")
		shield.block_reduction = minf(0.9, shield.block_reduction + skill_effects.value("block"))
		shield.break_recovery *= 1.0 - skill_effects.value("break_recovery")
		shield.parry_window += skill_effects.value("parry_window")
		shield.parry_reward += skill_effects.value("parry_energy")

func _show_critical(enemy: Node) -> void:
	if skill_effects.last_critical and enemy is Node2D:
		ValFoundry.play(get_parent(), "impacts/crit-hit", enemy.global_position, 0.72)

func _record_skill_hit(area: Node) -> Node:
	var enemy := ValWarriorEffects.hostile(area)
	if enemy != null:
		enemy.set_meta("mastery_credit", {"player": get_instance_id(), "id": specialization_id})
		if not skill_effects.attack_landed:
			skill_effects.landed()
			skill_combat_event.emit("attack_hit", energy_meter.action_id)
	return enemy

func select_combat_profile(profile: ValAttackModifiers) -> void:
	_cancel_attack()
	_cancel_heavy_attack()
	_stop_whirlwind()
	guard.lower()
	heavy_modifiers = profile

func _update_secondary(delta: float, pressed: bool, held: bool) -> void:
	var before := guard.state
	guard.advance(delta, held, aim_direction, energy_meter)
	_guard_break_effect(before)
	if heavy_modifiers.shield == null:
		_update_heavy_attack(delta)
	elif pressed and not (attacking or whirlwind_active or dodge_timer > 0.0) \
			and (not GameState.has_character() or has_compatible_shield()):
		if guard.raise_shield(heavy_modifiers.shield, energy_meter, aim_direction):
			ValFoundry.play(self, "telegraphs/attack-glint", guard.facing * 12.0, 0.54, guard.facing.angle(), false, true)
		_guard_break_effect(before)

func _guard_break_effect(before: int) -> void:
	if before != ValShieldGuard.State.BROKEN and guard.state == ValShieldGuard.State.BROKEN:
		ValFoundry.play(self, "ui/guard-break", Vector2(0, -12), 0.68, 0.0, false, true)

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
			skill_effects.finish(0, energy_meter)
			skill_combat_event.emit("heavy_completed", energy_meter.action_id)
			_cancel_heavy_attack()
			heavy_recovery_left = profile.recovery_seconds

		return

	# Charge while holding right-click.
	if heavy_charging:
		var was_full := heavy_charge_elapsed >= heavy_full_charge
		heavy_charge_elapsed = energy_meter.charge_step(heavy_charge_elapsed, heavy_full_charge, heavy_charge_cost, delta)

		if not was_full and heavy_charge_elapsed >= heavy_full_charge:
			ValFoundry.play(self, "telegraphs/attack-glint", Vector2(0, -14), 0.65, 0.0, false, true)

		if Input.is_action_just_released("heavy_attack"):
			_release_heavy_attack(aim_direction)

		return

	# Start charging.
	if Input.is_action_just_pressed("heavy_attack"):
		if attacking or whirlwind_active or dodge_timer > 0.0 or heavy_recovery_left > 0.0:
			return

		if not energy_meter.try_spend(heavy_windup_cost):
			return
		heavy_charging = true
		heavy_charge_elapsed = 0.0


func _release_heavy_attack(direction: Vector2) -> void:
	heavy_charge_ratio = clampf(heavy_charge_elapsed / maxf(heavy_full_charge, 0.001), 0.0, 1.0)
	committed_heavy = heavy_modifiers.duplicate() as ValAttackModifiers
	heavy_charging = false
	heavy_swinging = true
	skill_effects.begin_attack()
	heavy_swing_elapsed = 0.0
	heavy_momentum_elapsed = 0.0
	heavy_momentum_distance = committed_heavy.displacement(heavy_charge_ratio)
	heavy_release_origin = global_position
	if not GameState.preferences.values.reduced_effects:
		var effect := "movement/speed-lines" if specialization_id == "warrior_blade_dancer" else "smoke/dash-dust"
		ValFoundry.play(get_parent(), effect, global_position, 0.55, direction.angle())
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
		var enemy := _record_skill_hit(target_area)
		var damage := skill_effects.damage(heavy_damage_amount + GameState.damage_bonus(), false, enemy != null)
		_show_critical(enemy)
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
