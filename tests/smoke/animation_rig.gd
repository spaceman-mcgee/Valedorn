extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("GameState")
	game.start_new_game({"name": "Rig tester", "class_id": "Warrior", "skin_palette": "Palette B"})
	change_scene_to_file("res://world/game_world/game_world.tscn")
	await scene_changed
	var player := get_first_node_in_group("player")
	var rig := player.get_node("Visuals/CharacterRig")
	rig.add_layer("hair", load("res://data/animation/placeholder_hair.tres"))
	player.set_physics_process(false)
	var inventory: ValLootInventory = game.loot_inventory
	for sword in ["briar_blade", "thorn_axe"]:
		inventory.add({"uid": sword, "id": sword, "kind": "equipment"})
	var legacy: SpriteFrames = rig.body.sprite_frames
	var hitbox := player.get_node("SwordPivot/SwordHitbox/CollisionShape2D")
	var original_transform: Transform2D = hitbox.transform
	inventory.equip("briar_blade", "Warrior")
	rig.action("swing", Vector2.RIGHT, 0.5, 0.3, true)
	var sword_tex: Texture2D = rig.held.texture
	var clip: StringName = rig.body.animation
	var hand: Vector2 = rig.held.position
	if not rig.held.visible or sword_tex == null or rig.overlays.hair.frame != rig.body.frame:
		fail("Sword or synchronized hair frame was missing")
		return
	inventory.equip("thorn_axe", "Warrior")
	rig.action("swing", Vector2.LEFT, 0.5, PI - 0.3, true)
	if rig.held.texture == sword_tex or clip != &"idle_e" or rig.body.animation != &"idle_w" \
			or rig.body.sprite_frames != legacy or hitbox.transform != original_transform:
		fail("Sword swap lost the directional player body, changed the hitbox, or kept the old texture")
		return
	if rig.held.position != Vector2(-hand.x, hand.y):
		fail("Westward mirroring did not mirror the weapon attachment")
		return
	player._start_attack()
	player._cancel_attack()
	if rig.held.visible or rig.body.sprite_frames != legacy or player.attacking:
		fail("Canceled attack did not restore the original body")
		return
	inventory.unequip("weapon")
	rig.action("swing", Vector2.RIGHT, 0.5, 0.3, true)
	if rig.held.visible:
		fail("Unequipped weapon was still visible")
		return
	rig.reset()
	if rig.appearance.get("skin_palette") != "Palette B":
		fail("Character creation data did not reach the visual rig")
		return

	for direction in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT,
			Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		player.energy_meter.current = player.energy_meter.maximum
		player._try_whirlwind(direction)
		player._present_weapon_action()
		var effect: AnimatedSprite2D = player.foundry_whirlwind
		var north: bool = direction == Vector2.UP
		var forward := Vector2.UP if north else Vector2.DOWN
		if effect == null or effect.flip_v != north or effect.flip_h != (direction.x < 0.0) \
				or not forward.rotated(effect.rotation).is_equal_approx(direction.normalized()) \
				or rig.body.sprite_frames != legacy:
			fail("Whirlwind did not follow facing %s with the regular character art" % direction)
			return
		player._stop_whirlwind()
		rig.reset()
	var entry := player.get_parent()
	for player_class in ["Ranger", "Magister", "Hierophant"]:
		entry.spawn_class(player_class)
		var actor := get_first_node_in_group("player")
		actor.set_physics_process(false)
		var class_rig := actor.get_node("Visuals/CharacterRig")
		actor.show_release(&"spell_release")
		actor._present_action(0.01, Vector2.ZERO)
		if class_rig.current_family.is_empty() or class_rig.body.sprite_frames != legacy:
			fail("Class release lost its attachment family or regular sprite")
			return
		actor.dodge_remaining = 0.1
		actor._present_action(0.01, Vector2.ZERO)
		if not class_rig.current_family.is_empty() or class_rig.held.visible:
			fail("Dodge did not reset the cast pose")
			return

	change_scene_to_file("res://tests/animation/animation_lab.tscn")
	await scene_changed
	var lab := current_scene
	lab.family.select(7)
	lab.art.select(10)
	lab.art.item_selected.emit(10)
	await process_frame
	await process_frame
	if lab.rig.current_family != "tool" or not lab.rig.held.visible:
		fail("Mining tool preview did not use the shared pose")
		return
	print("PASS animation: equipment swap, original body, eight Whirlwind directions, cancellation, four classes and tool preview")
	quit()

func fail(reason: String) -> void:
	push_error(reason)
	quit(1)
