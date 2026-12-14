extends SceneTree

const HEALTH := preload("res://ui/HUD/resources/health.tres")
const ENERGY := preload("res://ui/HUD/resources/energy.tres")
var errors: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(valid: bool, message: String) -> void:
	if not valid:
		errors.append(message)

func run() -> void:
	for art in [HEALTH, ENERGY]:
		var sheet: Texture2D = art.resolve(art.sheet_path)
		check(sheet != null and art.has_valid_layout(sheet) and sheet.get_size() == Vector2(12928, 32), "101-frame source sheet")
		check(art.resolve(art.icon_path) != null, "Independent resource icon loads")
		if sheet != null:
			check(art.frame_region(100, sheet) == Rect2i(12832, 0, 96, 32), "Final frame excludes icon slot")
		for entry in [[100, 100, 0], [150, 200, 25], [250, 500, 50], [1, 100, 99], [0.1, 100, 99], [99.99, 100, 1], [0, 100, 100], [2, 0, 100]]:
			check(ValResourceBar.index_for(entry[0], entry[1]) == entry[2], "Frame mapping %s" % [entry])
	var game := root.get_node("GameState")
	game.start_new_game({"name": "HUD Test", "class_id": "Warrior"})
	change_scene_to_file(game.ARENA)
	await scene_changed
	var hud := current_scene.get_node("HUD")
	var actor: Node2D = game.active_player
	actor.set_physics_process(false)
	current_scene.get_node("Hobgoblin").set_physics_process(false)
	actor.take_damage(25, Vector2.RIGHT)
	await process_frame
	await process_frame
	check(hud.health_bar.frame_index == 25 and hud.health_bar.size == Vector2(128, 32), "HUD health reflects damage")
	actor.health = 100
	await process_frame
	await process_frame
	check(hud.health_bar.frame_index == 0, "HUD health reflects healing")
	var meter := actor.get_node("Energy") as ValEnergy
	meter.maximum = 200
	meter.current = 100
	check(hud.energy_bar.frame_index == 50, "Energy signal normalizes to effective maximum")
	meter.try_spend(25)
	check(hud.energy_bar.frame_index == 63, "Energy signal tracks attack spending")
	meter.restore(25)
	check(hud.energy_bar.frame_index == 50, "Energy restoration updates HUD")
	var enemy := current_scene.get_node("Hobgoblin")
	var profile := ValMastery.definition("warrior_bastion")
	actor.apply_specialization(profile, {})
	actor.guard.raise_shield(actor.heavy_modifiers.shield, meter, Vector2.RIGHT)
	actor.guard.advance(0.1, true, Vector2.RIGHT, meter)
	check(hud.energy_bar.frame_index == ValResourceBar.index_for(91.6, 200), "Bastion upkeep reaches the displayed frame")
	actor.invulnerability_timer = 0.0
	actor.receive_combat_hit(ValIncomingHit.new(enemy, 12, Vector2.LEFT))
	check(hud.energy_bar.frame_index == ValResourceBar.index_for(112.6, 200), "Parry restoration updates the display")
	actor.guard.lower()
	actor.apply_specialization(ValMastery.definition("warrior_blade_dancer"), {"dodge_energy": 7})
	check(hud.energy_bar.frame_index == ValResourceBar.index_for(112.6, 200), "Switching preserves the displayed resource")
	actor.dodge_timer = actor.dodge_duration
	actor.invulnerability_timer = 0.25
	actor.receive_combat_hit(ValIncomingHit.new(enemy, 12, Vector2.LEFT))
	check(hud.energy_bar.frame_index == ValResourceBar.index_for(119.6, 200), "Blade Dancer dodge restores Energy on the display")
	enemy.take_damage(35)
	check(enemy.health_bar.frame_index == 50 and not enemy.health_bar.icon.visible
		and enemy.health_bar.frame_regions[50].size == Vector2(96, 8), "Enemy bar displays cropped half-health frame")
	check(enemy.health_bar.material != null and hud.health_bar.material == null, "Palette is isolated to enemies")
	var journal := hud.get_node("HUDRoot/Journal") as Button
	check(journal.icon != null and journal.anchor_left == 1.0, "Journal icon loads and is right anchored")
	journal.pressed.emit()
	check(hud.session_menu.dialog.visible and paused, "Journal click opens existing quest menu")
	hud.session_menu._close()
	var event := InputEventKey.new()
	event.keycode = KEY_J
	event.pressed = true
	hud.session_menu._unhandled_key_input(event)
	check(hud.session_menu.dialog.visible and paused, "Journal keyboard shortcut still works")
	hud.session_menu._close()
	for message in errors:
		push_error(message)
	if errors.is_empty():
		print("PASS HUD art: 101 frames, normalized Health and Energy, enemy crop, palette isolation and Journal controls")
	quit(0 if errors.is_empty() else 1)
