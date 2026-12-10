extends SceneTree

const LAB := "res://tests/combat_lab/heavy_lab.tscn"
const BASE := preload("res://data/combat/warrior_heavy.tres")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func run() -> void:
	change_scene_to_file(LAB)
	await scene_changed
	var lab := current_scene
	var player: CharacterBody2D = lab.player
	var identity := player.get_instance_id()
	for enemy in [lab.get_node("Hobgoblin"), lab.get_node("Hobgoblin2")]:
		enemy.set_physics_process(false)
	var start := Vector2.ZERO
	await physics_frame
	Input.action_press("heavy_attack")
	player._update_heavy_attack(0.0)
	await create_timer(0.12).timeout
	check(player.heavy_charging and player.global_position.is_equal_approx(start), "Charge does not move the player")
	await physics_frame
	Input.action_release("heavy_attack")
	player._update_heavy_attack(0.0)
	await create_timer(0.50).timeout
	check(player.heavy_actual_displacement > 11.0 and player.heavy_actual_displacement < 32.0, "Release input applies partial charge momentum")
	for index in 8:
		var direction := Vector2.from_angle(index * TAU / 8.0)
		player.global_position = start
		player.heavy_charge_elapsed = player.heavy_full_charge
		player._release_heavy_attack(direction)
		await create_timer(0.43).timeout
		check(player.global_position.distance_to(direction * 32.0) < 0.75, "32-pixel momentum in direction %d" % index)
		check(player.invulnerability_timer <= 0.0, "Lunge grants no invulnerability")
	check(is_equal_approx(BASE.displacement(0.0), 11.2) and is_equal_approx(BASE.displacement(1.0), 32.0), "Charge scaling endpoints")
	for dt in [1.0 / 30.0, 1.0 / 60.0, 1.0 / 144.0]:
		var elapsed := 0.0
		var integrated := 0.0
		while elapsed < 0.3:
			integrated += BASE.travel_fraction(elapsed + dt, BASE.momentum_duration) - BASE.travel_fraction(elapsed, BASE.momentum_duration)
			elapsed += dt
		check(is_equal_approx(integrated, 1.0), "Curve integrates identically at %.0f Hz" % (1.0 / dt))

	var dummy := lab.get_node("Dummy") as Area2D
	dummy.global_position = Vector2(76, 0)
	player.global_position = start
	await physics_frame
	player.heavy_charge_elapsed = player.heavy_full_charge
	player._release_heavy_attack(Vector2.RIGHT)
	await create_timer(0.43).timeout
	check(dummy.health == dummy.max_health - 32, "Moving heavy hitbox lands one full-charge hit")

	lab._select(1)
	player.global_position = Vector2(220, 0)
	player.heavy_charge_elapsed = player.heavy_full_charge
	player._release_heavy_attack(Vector2.RIGHT)
	lab._select(2)
	check(player.get_instance_id() == identity and player.committed_heavy.label == "Blade Dancer", "Profile switch preserves player and committed attack")
	await create_timer(0.45).timeout
	check(player.global_position.x < 260.0 and player.heavy_actual_displacement < 96.0, "Solid wall clips Blade Dancer momentum")

	player.global_position = Vector2.ZERO
	player.heavy_charge_elapsed = player.heavy_full_charge
	player._release_heavy_attack(Vector2.RIGHT)
	await create_timer(0.25).timeout
	check(absf(player.global_position.x - 8.0) < 0.75 and player.heavy_damage_amount == 40, "Bastion momentum and damage")
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("PASS heavy momentum: right-click, eight directions, charge scaling, collision, profiles and fixed-distance curve")
	quit(0 if failures.is_empty() else 1)
