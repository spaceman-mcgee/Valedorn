extends Node2D

const PROFILES := [
	preload("res://data/combat/warrior_heavy.tres"),
	preload("res://tests/combat_lab/profiles/blade_dancer.tres"),
	preload("res://tests/combat_lab/profiles/bastion.tres")
]
const TUNING := [
	["energy_meter", &"maximum", 5.0, 5.0, 250.0],
	["player", &"light_costs", 1.0, 0.0, 25.0],
	["player", &"heavy_windup_cost", 1.0, 0.0, 30.0],
	["player", &"heavy_charge_cost", 1.0, 0.0, 50.0],
	["energy_meter", &"regeneration_per_second", 1.0, 0.0, 50.0],
	["energy_meter", &"idle_regeneration_per_second", 1.0, 0.0, 60.0],
	["energy_meter", &"regeneration_delay", 0.05, 0.0, 2.0],
	["shield", &"activation_cost", 1.0, 0.0, 50.0],
	["shield", &"upkeep_per_second", 1.0, 0.0, 50.0],
	["shield", &"parry_reward", 1.0, 0.0, 100.0],
	["shield", &"parry_window", 0.02, 0.0, 0.5],
	["shield", &"coverage_degrees", 5.0, 0.0, 360.0],
	["shield", &"block_reduction", 0.05, 0.0, 1.0],
	["shield", &"break_recovery", 0.05, 0.0, 2.0],
	["shield", &"move_multiplier", 0.05, 0.0, 1.0],
	["heavy_modifiers", &"maximum_displacement", 4.0, 0.0, 128.0],
	["heavy_modifiers", &"momentum_duration", 0.02, 0.02, 0.5],
	["heavy_modifiers", &"charge_power", 0.10, 0.1, 4.0],
	["heavy_modifiers", &"recovery_seconds", 0.02, 0.0, 1.0],
	["heavy_modifiers", &"damage_multiplier", 0.05, 0.0, 4.0],
	["heavy_modifiers", &"enemy_knockback", 10.0, 0.0, 400.0],
	["heavy_modifiers", &"enemy_stagger", 0.02, 0.0, 1.0],
	["heavy_modifiers", &"animation_speed", 0.05, 0.25, 2.0],
	["heavy_modifiers", &"deceleration_power", 0.1, 1.1, 5.0]
]

@onready var player: CharacterBody2D = $Warrior
@onready var report: Label = $HUD/Report
var option := 0
var attack_delay := 0.0
var test_hit: ValIncomingHit
var attack_name := ""
var mastery_dialog: AcceptDialog

func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	if not GameState.has_character():
		GameState.active_player = player
	_select(0)
	for wall in [Rect2(260, -190, 18, 390), Rect2(70, 260, 260, 16),
		Rect2(70, 322, 260, 16), Rect2(-610, -400, 1220, 24), Rect2(-610, 455, 1220, 24),
		Rect2(-610, -400, 24, 880), Rect2(586, -400, 24, 880)]:
		_add_wall(wall)

func _select(index: int) -> void:
	player.select_combat_profile(PROFILES[index].duplicate(true))
	if not GameState.has_character():
		var ids := ["", "warrior_blade_dancer", "warrior_bastion"]
		GameState.switch_specialization(ids[index], true)

func _add_wall(rect: Rect2) -> void:
	var wall := StaticBody2D.new()
	wall.position = rect.get_center()
	var hit := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	hit.shape = shape
	wall.add_child(hit)
	var face := ColorRect.new()
	face.position = -rect.size / 2.0
	face.size = rect.size
	face.color = Color("#5d6874")
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wall.add_child(face)
	add_child(wall)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F1, KEY_F2, KEY_F3:
			_select(event.keycode - KEY_F1)
		KEY_TAB:
			option = (option + 1) % TUNING.size()
		KEY_F4: _schedule("Quick frontal", 0.30, 3)
		KEY_F5: _schedule("Slow heavy", 0.9, 3)
		KEY_F6: _schedule("Rear", 0.55, 3, true)
		KEY_F7: _schedule("Projectile packet", 0.5, 11)
		KEY_F8: _schedule("Unblockable", 0.55, 0)
		KEY_F9: _schedule("Guard breaker", 0.65, 7)
		KEY_K: _mastery_menu()
		KEY_F10:
			player.energy_meter.current = player.energy_meter.maximum
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			var setting: Array = TUNING[option]
			var target := _tuning_target(setting[0])
			if target == null:
				return
			var value: Variant = target.get(setting[1])
			var step: float = setting[2] if event.keycode == KEY_BRACKETRIGHT else -setting[2]
			if value is Vector3:
				target.set(setting[1], (value + Vector3.ONE * step).clamp(Vector3.ZERO, Vector3.ONE * 25.0))
			else:
				target.set(setting[1], clampf(float(value) + step, setting[3], setting[4]))

func _mastery_menu() -> void:
	if GameState.has_character() or is_instance_valid(mastery_dialog):
		return
	mastery_dialog = AcceptDialog.new()
	mastery_dialog.title = "Specialization Lab"
	mastery_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := ValSpecializationMenu.new()
	panel.debug_controls = true
	mastery_dialog.add_child(panel)
	add_child(mastery_dialog)
	mastery_dialog.visibility_changed.connect(func():
		if not mastery_dialog.visible:
			get_tree().paused = false
			mastery_dialog.queue_free())
	get_tree().paused = true
	mastery_dialog.popup_centered()

func _tuning_target(section: String) -> Object:
	if section == "player":
		return player
	if section == "shield":
		return player.heavy_modifiers.shield
	return player.get(section)

func _schedule(label: String, delay: float, flags: int, rear := false) -> void:
	var direction: Vector2 = player.aim_direction if rear else -player.aim_direction
	test_hit = ValIncomingHit.new($Hobgoblin, 20, direction, flags)
	attack_delay = delay
	attack_name = label

func _process(delta: float) -> void:
	var profile: ValAttackModifiers = player.heavy_modifiers
	var setting: Array = TUNING[option]
	var target := _tuning_target(setting[0])
	if test_hit != null:
		attack_delay -= delta
		if attack_delay <= 0.0:
			player.receive_combat_hit(test_hit)
			test_hit = null
	var state := "Idle"
	if player.heavy_charging:
		state = "Charging"
	elif player.heavy_swinging:
		state = "Swinging"
	elif player.heavy_recovery_left > 0.0:
		state = "Recovery"
	var ratio: float = player.heavy_charge_elapsed / player.heavy_full_charge if player.heavy_charging else player.heavy_charge_ratio
	report.text = "%s · %s · Charge %.0f%% · Travel %.1f / %.1f px\n" % [
		profile.label, state, ratio * 100.0, player.heavy_actual_displacement, player.heavy_momentum_distance]
	report.text += "Damage per hit %d · Targets hit %d · Dummy HP %d\n" % [
		player.heavy_damage_amount + GameState.damage_bonus(), player.heavy_hits.size(), $Dummy.health]
	var guard: ValShieldGuard = player.guard
	var energy: ValEnergy = player.energy_meter
	report.text += "Energy %.1f/%.0f · Action %d · Last spent %.2f · Restored %.1f\n" % [
		energy.current, energy.maximum, energy.action_id, energy.last_spent, energy.last_restored]
	report.text += "Shield %s · %.2f s · %s %d · %s %s\n" % [
		ValShieldGuard.State.keys()[guard.state], guard.timer, guard.feedback, guard.last_damage,
		attack_name, "%.2f s" % attack_delay if test_hit != null else ""]
	report.text += "F1–F3 profiles · F4–F9 incoming hits · F10 refill · K mastery · Tab setting · [ / ] adjust\n%s %s" % [
		String(setting[1]).capitalize(), str(target.get(setting[1])) if target != null else "Unavailable"]
