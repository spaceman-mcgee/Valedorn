extends SceneTree

const LAB := "res://tests/wildlife/wildlife_lab.tscn"
var errors: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(valid: bool, message: String) -> void:
	if not valid:
		errors.append(message)

func run() -> void:
	var game := root.get_node("GameState")
	check(game.create_character({"name": "Wildlife Smoke", "class_id": "Warrior"}) == OK, "Create test save")
	change_scene_to_file(LAB)
	await scene_changed
	await physics_frame
	await process_frame
	var lab := current_scene
	var coop: Node = lab.population.get_child(0)
	var horses: Node = lab.population.get_child(1)
	check(coop.active.size() == 7 and horses.active.size() == 2, "Initial populations")
	if coop.active.size() < 5 or horses.active.is_empty():
		finish()
		return
	var probe: Node2D = coop.active.values()[0]
	check(probe.test_move(probe.global_transform, Vector2(-200, 0)), "Creature collision sweep detects the fence")
	coop.movement_bounds = Rect2()
	var horse: Node2D = horses.active.values()[0]
	var horse_id: String = horse.identity
	var horse_variant: int = horse.variant_index
	var feather_ids := []
	for class_id in ["Warrior", "Ranger", "Magister", "Hierophant"]:
		lab.entry.spawn_class(class_id)
		var player: Node2D = lab.entry.active_player
		var chicken: Node2D = coop.active.values()[0]
		var id: String = chicken.identity
		player.global_position = Vector2(85, 95)
		_target(chicken, player.global_position + Vector2(42, 0))
		_target(horse, player.global_position + Vector2(53, 0))
		await physics_frame
		await physics_frame
		var xp: int = player.get_node("Progression").experience
		if class_id == "Warrior":
			player.aim_direction = Vector2.RIGHT
			player._start_attack()
		elif class_id == "Ranger":
			player.active_loadout._fire_projectile(Vector2.RIGHT, 9, "arrow", 400, Color.WHITE)
		elif class_id == "Magister":
			player.active_loadout._fire_projectile(Vector2.RIGHT, 15, "fireball", 315, Color.ORANGE, 55.0)
		else:
			player.active_loadout._damage_circle(chicken.global_position, 25.0, 14)
		await create_timer(0.29).timeout
		check(not coop.active.has(id), "%s can defeat chicken with live combat" % class_id)
		check(is_instance_valid(horse) and horse.health == 1 and horse.hurtbox == null, "%s leaves horse immune" % class_id)
		check(player.get_node("Progression").experience == xp, "No XP for chickens")
		if game.wildlife_rewards.has(id + "/0"):
			var reward: Dictionary = game.wildlife_rewards[id + "/0"]
			check(reward.items.size() == 1 and reward.items[0].id == "feather" and reward.items[0].amount == 1, "One feather")
			feather_ids.append(reward.items[0].uid)
		else:
			check(false, "Recognizable persistent reward")
	lab.entry.spawn_class("Warrior")
	var warrior: Node2D = lab.entry.active_player
	warrior.global_position = Vector2(85, 95)
	for attack in ["heavy", "whirlwind"]:
		var target: Node2D = coop.active.values()[0]
		var target_id: String = target.identity
		_target(target, warrior.global_position + Vector2(42, 0))
		await physics_frame
		await physics_frame
		if attack == "heavy":
			warrior.heavy_swinging = true
			warrior.heavy_swing_elapsed = 0.0
			warrior.heavy_aim_angle = 0.0
		else:
			warrior._try_whirlwind()
		await create_timer(0.4).timeout
		check(not coop.active.has(target_id) and horse.health == 1, "%s hits chicken and passes through horse" % attack)
	var chicken: Node2D = coop.active.values()[0]
	var id: String = chicken.identity
	var home: Vector2 = chicken.home
	var variant: int = chicken.variant_index
	chicken.take_damage(99)
	chicken.take_damage(99)
	horse.take_damage(99)
	check(horse.health == 1 and game.wildlife[horse_id].alive, "Direct damage gate")
	check(not game.wildlife[id].alive and game.wildlife_rewards.has(id + "/0"), "Defeat persisted immediately")
	await process_frame
	var effect_found := false
	for child in coop.get_children():
		effect_found = effect_found or child.get_script() != null and child.get_script().resource_path.ends_with("/poof.gd")
	check(effect_found, "Poof spawns on defeat")
	check(game.wildlife_rewards[id + "/0"].items.size() == 1, "Repeated damage awards one drop")
	await create_timer(0.45).timeout
	for drop in coop.pending_loot.get_children():
		if drop.item.uid in feather_ids:
			lab.entry.active_player.global_position = drop.global_position
			drop.try_pickup(lab.entry.active_player, true)
			break
	check(game.loot_inventory.items.any(func(item: Dictionary): return item.get("id") == "feather"), "Feather pickup reaches inventory")
	var slot: int = game.active_slot
	check(game.save_playtest() == OK and game.load_playtest(slot) == OK, "Save round trip")
	check(not game.wildlife[id].alive and game.wildlife[id].variant == variant and game.wildlife[horse_id].variant == horse_variant, "Identity, defeat and appearance persist")
	coop.restore_population()
	check(not coop.active.has(id), "Reload cannot bypass the respawn delay")
	game.world_day += 1
	coop.restore_population()
	check(coop.active.has(id) and coop.active[id].home == home and game.wildlife[id].generation == 1, "Respawn restores same home and increments generation")

	var refresh := {"epoch": 7}
	coop.respawn_policy = 2
	coop.refresh_epoch = func(): return refresh.epoch
	coop.active[id].take_damage(99)
	check(game.wildlife[id].respawn_epoch == 8, "Defeat records next regional refresh")
	var placement: String = coop.placement_id
	lab.population.remove_child(coop)
	coop.queue_free()
	coop = lab._add_group(lab.CHICKEN, "coop", Vector2(-125, -115), 7)
	check(coop.placement_id == placement, "Replacement spawner retains placement ID")
	coop.respawn_policy = 2
	coop.refresh_epoch = func(): return refresh.epoch
	await process_frame
	check(not coop.active.has(id), "Recreated spawner cannot bypass regional refresh")
	refresh.epoch = 8
	coop.restore_population()
	check(coop.active.has(id) and game.wildlife[id].generation == 2, "Regional refresh restores the same animal")

	for amount in [7, 14, 49, 100]:
		var before := Time.get_ticks_usec()
		lab._reset(amount)
		await process_frame
		var loaded := 0
		for group in lab.population.get_children():
			loaded += group.active.size()
		print("WILDLIFE SAMPLE %d chickens + 2 horses, loaded %d, setup and frame %.2f ms" % [
			amount, loaded, (Time.get_ticks_usec() - before) / 1000.0])
		check(loaded == amount + 2, "Lab loads requested count %d" % amount)
		await physics_frame
	for actor: Node2D in get_nodes_in_group("passive_wildlife"):
		check(actor._valid_step(actor.global_position), "Spawn remains inside assigned movement area")
	current_scene.queue_free()
	await process_frame
	finish()

func _target(actor: Node2D, point: Vector2) -> void:
	actor.global_position = point
	actor.home = point
	actor.area = Rect2()
	actor.radius = 0.0
	actor.set_physics_process(false)

func finish() -> void:
	if errors.is_empty():
		print("PASS wildlife: four-class combat, protected horses, poof, feathers, persistence, respawn and populations")
	else:
		for message in errors:
			push_error(message)
	quit(0 if errors.is_empty() else 1)
