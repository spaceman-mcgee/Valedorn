extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var classes := ["Warrior", "Ranger", "Magister", "Hierophant"]
	for index in classes.size():
		if change_scene_to_file("res://ui/menus/main_menu.tscn") != OK:
			fail("Main menu could not load")
			return
		await scene_changed
		current_scene.get("new_game_button").pressed.emit()
		await scene_changed
		current_scene.get("name_input").text = "Playtester"
		current_scene.get("class_select").select(index)
		current_scene.get("begin_button").pressed.emit()
		await scene_changed
		if current_scene.scene_file_path != "res://world/greenmere/approach.tscn":
			fail("New Game did not open on Greenmere Approach")
			return
		var players := get_nodes_in_group("player")
		if players.size() != 1:
			fail("Expected one player for %s" % classes[index])
			return
		var player := players[0] as Node2D
		if player.get_parent().get("active_class") != classes[index] or player.global_position != current_scene.get_node("PlayerSpawn").global_position:
			fail("Incorrect class or spawn for %s" % classes[index])
			return
		if index == 0 and player.get("spawn_position") != player.global_position:
			fail("Warrior respawn position differs from spawn")
			return
		var progress := player.get_node("Progression")
		progress.gain_xp(14)
		var expected_frame := ValResourceBar.index_for(14, progress.xp_required())
		if current_scene.get_node("HUD/HUDRoot/ExperienceBar").frame_index != expected_frame:
			fail("HUD XP did not update for %s" % classes[index])
			return
		var entry := player.get_parent()
		if get_root().get_camera_2d() != player.get_node("Camera2D"):
			fail("Current camera did not follow the spawned player")
			return
		entry.call("spawn_class", classes[(index + 1) % classes.size()])
		if get_nodes_in_group("player").size() != 1 or current_scene.get_node("HUD/HUDRoot/ExperienceBar").frame_index != expected_frame:
			fail("HUD or player count did not retain XP on class swap")
			return
		print("PASS ", classes[index])
	quit()

func fail(reason: String) -> void:
	push_error(reason)
	quit(1)
