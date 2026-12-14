extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(result: bool, message: String) -> void:
	if not result:
		failures.append(message)

func run() -> void:
	var game := root.get_node("GameState")
	var catalog := ValFoundry.catalog()
	check(catalog.size() == 992, "Complete current Foundry grid catalog")
	for key: String in catalog:
		var path: String = catalog[key]
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary or data.get("frames", []).is_empty():
			check(false, "Missing frames " + key)
			continue
		check(ResourceLoader.exists(path.get_base_dir().path_join(data.frames[0].sheet.image)), "Imported sheet " + key)
	for key in ["melee/dagger-slash/default/strict", "projectiles/arrow-flight/default/strict",
		"arcane/arcane-beam/default/strict", "shadow/shadow-tendrils/default/strict", "ui/coin-pickup/default/strict"]:
		var item := ValFoundry.resolve(key)
		check(not item.is_empty() and item.get("length", 0.0) > 0.0, "Playable resource " + key)
	game.start_new_game({"name": "Foundry Test", "class_id": "Warrior"})
	change_scene_to_file(game.APPROACH)
	await scene_changed
	await process_frame
	var training := current_scene.get_node_or_null("TrainingGrounds")
	if training == null:
		check(false, "Approach loads training grounds")
	else:
		var player: Node2D = game.active_player
		check(player.global_position.is_equal_approx(Vector2(0, 365)), "Default approach position unchanged")
		game.loot_inventory.gold = 77
		var initial: Dictionary = game.loot_inventory.snapshot()
		var achievements: Dictionary = game.achievements.duplicate(true)
		var actor_id := player.get_instance_id()
		player.position.y = 1888.0
		Input.action_press("move_down")
		for frame in 24:
			await physics_frame
		Input.action_release("move_down")
		await process_frame
		check(training.active and not game.has_character() and game.loot_inventory.gold == 0, "South boundary enters disposable training")
		check(game.save_playtest() == ERR_UNAVAILABLE and game.travel_to(game.SETTLEMENT) == ERR_BUSY, "Training cannot save or travel")
		for class_id in game.PLAYABLE_CLASSES:
			training._change_class(class_id)
			var test_actor: Node2D = game.active_player
			check(test_actor.get_instance_id() != actor_id and training.entry.active_class == class_id, "Training class profile " + class_id)
			check(test_actor.rig.body.sprite_frames != null, "Shared body " + class_id)
			if class_id != "Warrior":
				check(str(test_actor.active_loadout.name) == class_id, "Preserved ability controller " + class_id)
		var gallery := load("res://world/training/vfx_gallery.gd").new() as AcceptDialog
		training.add_child(gallery)
		gallery.open()
		check(paused and gallery.results.item_count == catalog.size(), "Gallery opens every effect")
		gallery.search.text_changed.emit("arrow-flight")
		check(gallery.results.item_count > 0 and gallery.results.item_count < catalog.size()
			and is_instance_valid(gallery.sprite), "Gallery filters and plays")
		gallery.hide()
		check(not paused, "Gallery returns gameplay control")
		training.entry.move_to_spawn(training.to_global(Vector2(-360, 270)))
		training._open_chest()
		await process_frame
		check(training.loot.get_child_count() >= 3, "Practice chest emits coin, ruby, and Fateknot")
		game.loot_inventory.gold = 900
		training.entry.move_to_spawn(training.to_global(Vector2(0, -112)))
		Input.action_press("val_up")
		for frame in 8:
			await physics_frame
		Input.action_release("val_up")
		await process_frame
		check(game.has_character() and game.active_equipment_class == "Warrior", "Original class restored")
		check(game.loot_inventory.snapshot() == initial and game.achievements == achievements, "Loot and achievements unaffected")
		var hud := current_scene.get_node("HUD")
		var meter := hud.get_node("HUDRoot/ExperienceBar") as ValResourceBar
		for sample in [[0, 100], [1, 99], [25, 75], [50, 50], [75, 25], [100, 0]]:
			hud._on_xp_changed(sample[0], 100)
			check(meter.frame_index == sample[1], "XP frame %d" % sample[0])
		check(meter.material != null and hud.health_bar.material == null and not meter.icon.visible, "XP material and icon isolation")
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("PASS Foundry training: 992 catalog entries, imported sheets, disposable four-class training and XP frames")
	quit(0 if failures.is_empty() else 1)
