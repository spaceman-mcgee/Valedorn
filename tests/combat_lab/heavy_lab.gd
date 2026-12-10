extends Node2D

const PROFILES := [
	preload("res://data/combat/warrior_heavy.tres"),
	preload("res://tests/combat_lab/profiles/blade_dancer.tres"),
	preload("res://tests/combat_lab/profiles/bastion.tres")
]
const TUNING := [
	[&"maximum_displacement", 4.0, 0.0, 128.0],
	[&"momentum_duration", 0.02, 0.02, 0.50],
	[&"charge_power", 0.1, 0.1, 4.0],
	[&"recovery_seconds", 0.02, 0.0, 1.0],
	[&"damage_multiplier", 0.05, 0.0, 4.0],
	[&"enemy_knockback", 10.0, 0.0, 400.0],
	[&"enemy_stagger", 0.02, 0.0, 1.0],
	[&"animation_speed", 0.05, 0.25, 2.0],
	[&"deceleration_power", 0.1, 1.1, 5.0],
	[&"minimum_displacement", 1.0, 0.0, 128.0]
]

@onready var player: CharacterBody2D = $Warrior
@onready var report: Label = $HUD/Report
var option := 0

func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	_select(0)
	for wall in [Rect2(260, -190, 18, 390), Rect2(70, 260, 260, 16),
		Rect2(70, 322, 260, 16), Rect2(-610, -400, 1220, 24), Rect2(-610, 455, 1220, 24),
		Rect2(-610, -400, 24, 880), Rect2(586, -400, 24, 880)]:
		_add_wall(wall)

func _select(index: int) -> void:
	player.heavy_modifiers = PROFILES[index].duplicate()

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
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			var setting: Array = TUNING[option]
			var modifiers: ValAttackModifiers = player.heavy_modifiers
			var step: float = setting[1] if event.keycode == KEY_BRACKETRIGHT else -setting[1]
			modifiers.set(setting[0], clampf(float(modifiers.get(setting[0])) + step, setting[2], setting[3]))

func _process(_delta: float) -> void:
	var profile: ValAttackModifiers = player.heavy_modifiers
	var key: StringName = TUNING[option][0]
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
	report.text += "F1 Base · F2 Blade Dancer · F3 Bastion · Tab setting · [ / ] adjust\n%s %.2f" % [
		String(key).capitalize(), float(profile.get(key))]
