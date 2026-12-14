extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(valid: bool, message: String) -> void:
	if not valid:
		failures.append(message)

func run() -> void:
	var meter := ValEnergy.new()
	root.add_child(meter)
	meter.current = 21.0
	check(meter.try_spend(7), "Commit windup")
	var charged := meter.charge_step(0, 0.65, 14, 0.65)
	check(is_equal_approx(charged, 0.65) and is_zero_approx(meter.current), "Full charge costs 21")
	check(is_equal_approx(meter.charge_step(charged, 0.65, 14, 10), charged), "Full charge stops spending")
	meter.current = 3.5
	charged = meter.charge_step(0, 0.65, 14, 1.0)
	check(is_equal_approx(charged, 0.65 / 4.0) and is_zero_approx(meter.current), "Unaffordable charge caps at paid fraction")
	check(not meter.try_spend(7), "No negative Energy")
	meter.advance(0.49, false)
	check(is_zero_approx(meter.current), "No regeneration during delay")
	meter.advance(0.11, false)
	check(is_equal_approx(meter.current, 1.4), "Combat regeneration after delay")
	meter.advance(2.0, true)
	check(is_equal_approx(meter.current, 1.4), "Channel blocks regeneration")
	for rate in [30, 60, 144]:
		meter.current = 100
		var guard := ValShieldGuard.new()
		guard.raise_shield(ValShieldRules.new(), meter, Vector2.RIGHT)
		for frame in rate:
			guard.advance(1.0 / rate, true, Vector2.RIGHT, meter)
		check(is_equal_approx(meter.current, 79), "Shield upkeep at %d Hz" % rate)
		check(guard.state == ValShieldGuard.State.GUARDING, "Holding cannot renew parry")
	meter.apply_modifiers({"maximum_multiplier": 0.5})
	check(meter.maximum == 50 and meter.current == 50, "Status clamps effective maximum")
	meter.apply_modifiers({})
	check(meter.maximum == 100 and meter.current == 50, "Removing maximum modifier does not grant free Energy")
	meter.queue_free()

	change_scene_to_file("res://tests/combat_lab/heavy_lab.tscn")
	await scene_changed
	var lab := current_scene
	var player: CharacterBody2D = lab.player
	player.set_physics_process(false)
	var enemy: Node2D = lab.get_node("Hobgoblin")
	enemy.set_physics_process(false)
	lab.get_node("Hobgoblin2").set_physics_process(false)
	for index in 3:
		player._start_attack()
		player._finish_attack()
	check(is_equal_approx(player.energy, 86), "Warrior committed missed combo costs 14")
	player.energy = 3
	player._start_attack()
	check(not player.attacking and player.energy == 3, "Rejected light spends nothing")
	player.energy = 56
	player._try_whirlwind()
	player._try_whirlwind()
	check(player.whirlwind_active and player.energy == 28, "Whirlwind costs 28 and rejects overlap")
	player._stop_whirlwind()
	player._try_whirlwind()
	check(player.whirlwind_active and player.energy == 0, "Whirlwind has no cooldown")
	lab._select(2)
	var guard: ValShieldGuard = player.guard
	player.energy = 60
	var identity := player.get_instance_id()
	player._update_secondary(0.0, true, true)
	check(player.get_instance_id() == identity and guard.raised() and not player.heavy_charging, "Bastion right-click raises shield on same actor")
	var initial_hp: int = player.health
	var packet := ValIncomingHit.new(enemy, 20, Vector2.LEFT)
	guard.facing = Vector2.RIGHT
	player.receive_combat_hit(packet)
	player.receive_combat_hit(packet)
	check(player.health == initial_hp and is_equal_approx(player.energy, 74), "One parry negates damage and restores Energy once")
	player.receive_combat_hit(ValIncomingHit.new(enemy, 20, Vector2.LEFT))
	check(player.health == initial_hp - 6, "Ordinary frontal block mitigates 70 percent")
	player.invulnerability_timer = 0.0
	player.receive_combat_hit(ValIncomingHit.new(enemy, 20, Vector2.RIGHT))
	check(player.health == initial_hp - 26, "Rear attack bypasses shield")
	check(not guard.raise_shield(player.heavy_modifiers.shield, player.energy_meter, Vector2.RIGHT), "Re-raise delay enforced")
	guard.advance(0.36, false, Vector2.RIGHT, player.energy_meter)
	player.energy = 8
	guard.raise_shield(player.heavy_modifiers.shield, player.energy_meter, Vector2.RIGHT)
	guard.advance(0.15, true, Vector2.RIGHT, player.energy_meter)
	check(guard.state == ValShieldGuard.State.BROKEN and is_zero_approx(player.energy), "Energy depletion breaks guard")
	guard.advance(1.0, true, Vector2.RIGHT, player.energy_meter)
	check(guard.state == ValShieldGuard.State.READY, "Held button does not re-raise")

	player.energy = 100
	player.invulnerability_timer = 0.0
	guard.raise_shield(player.heavy_modifiers.shield, player.energy_meter, Vector2.RIGHT)
	player.receive_combat_hit(ValIncomingHit.new(enemy, 20, Vector2.LEFT, 7))
	check(guard.state == ValShieldGuard.State.BROKEN, "Authored guard breaker forces recovery")
	guard.advance(0.8, false, Vector2.RIGHT, player.energy_meter)
	player.energy = 100
	player.invulnerability_timer = 0.0
	guard.raise_shield(player.heavy_modifiers.shield, player.energy_meter, Vector2.RIGHT)
	var before_environment: float = player.energy
	player.receive_combat_hit(ValIncomingHit.new(null, 5, Vector2.LEFT, 19))
	check(player.energy == before_environment and guard.state != ValShieldGuard.State.GUARDING,
		"Environmental hits never reward parries")

	var entry: Node2D = load("res://world/class_entry/class_entry.tscn").instantiate()
	entry.use_game_state = false
	entry.position = Vector2.ZERO
	lab.add_child(entry)
	for id in ["Ranger", "Magister", "Hierophant"]:
		entry.spawn_class(id)
		var actor: Node2D = entry.active_player
		actor.set_physics_process(false)
		var loadout: Node = actor.active_loadout
		var initial: float = actor.energy.current
		if id == "Hierophant":
			loadout.sprite_max_range = 1000000
		loadout.basic_held()
		var expected := 3.0 if id == "Ranger" else 5.0
		check(is_equal_approx(actor.energy.current, initial - expected), "%s left click costs Energy" % id)
		loadout.basic_held()
		check(is_equal_approx(actor.energy.current, initial - expected), "Held repeat respects interval")
		loadout.alt_pressed()
		check(is_equal_approx(actor.energy.current, initial - expected - 7.0), "%s windup is charged" % id)
		if id == "Magister":
			loadout.alt_released()
			loadout.tick(0.1)
			check(is_equal_approx(actor.energy.current, initial - expected - 8.4), "Beam pays per firing second")
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PASS combat Energy: all classes, costs, sustained beam, combo, guard, parry and frame independence")
	quit(0 if failures.is_empty() else 1)
