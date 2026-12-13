extends SceneTree

const BLADE := "warrior_blade_dancer"
const BASTION := "warrior_bastion"

var errors: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)

func run() -> void:
	var state := root.get_node("GameState")
	var blade := ValMastery.definition(BLADE)
	var bastion := ValMastery.definition(BASTION)
	check(blade != null and bastion != null, "Both definitions load")
	if blade == null or bastion == null:
		finish()
		return
	check(ValMastery.registry_valid() and blade.skills.size() == 21 and bastion.skills.size() == 21, "Valid 42-node graph")
	var broken := blade.duplicate(true) as ValSpecialization
	broken.skills.flowing_blade.requires = {"featherstep": 1}
	check(not broken.graph_valid(), "Detect circular prerequisites")
	broken.skills.flowing_blade.requires = {"missing_skill": 1}
	check(not broken.graph_valid(), "Detect missing prerequisites")
	check(state.create_character({"name": "Mastery Smoke", "class_id": "Warrior"}) == OK, "Create save slot")
	change_scene_to_file("res://tests/combat_lab/heavy_lab.tscn")
	await scene_changed
	var player: CharacterBody2D = current_scene.player
	state.bind_player(player)
	player.set_physics_process(false)
	var enemy := current_scene.get_node("Hobgoblin") as Node2D
	enemy.set_physics_process(false)
	current_scene.get_node("Hobgoblin2").set_physics_process(false)
	check(player.specialization_id.is_empty() and state.mastery.active.is_empty(), "Character begins in base profile")
	player.energy = 60
	player.health = 70
	check(state.switch_specialization(BLADE).is_empty() and player.heavy_modifiers.shield == null, "Blade preserves heavy attack")
	check(player.energy == 60 and player.health == 70, "Switch does not restore vitals")
	var blade_progress: Dictionary = state.mastery.record(BLADE)
	var bastion_progress: Dictionary = state.mastery.record(BASTION)
	var progression := player.get_node("Progression")
	player._record_skill_hit(enemy.get_node("Hurtbox"))
	state.award_enemy_xp(enemy, player, 420)
	state.award_enemy_xp(enemy, player, 420)
	check(blade_progress.level == 3 and blade_progress.xp == 170 and blade_progress.points == 2
		and bastion_progress.level == 1 and progression.lifetime_xp == 420, "Independent awards, overflow and duplicate protection")
	check(not state.purchase_skill(BLADE, "featherstep") and blade_progress.points == 2, "Failed purchase preserves points")
	check(state.purchase_skill(BLADE, "flowing_blade")
		and is_equal_approx(player.heavy_modifiers.maximum_displacement, 96 * 1.28), "Momentum purchase applies")
	check(state.purchase_skill(BLADE, "rhythm_of_steel"), "Rhythm purchase")
	player.skill_effects.begin_attack()
	player._record_skill_hit(enemy.get_node("Hurtbox"))
	player._record_skill_hit(enemy.get_node("Hurtbox"))
	check(player.skill_effects.rhythm == 1, "One Rhythm stack per attack")
	player.skill_effects.begin_attack()
	player._record_skill_hit(current_scene.get_node("Dummy"))
	check(not player.skill_effects.attack_landed, "Targets outside hostile group cannot award Rhythm")
	player.energy_meter.note_combat()
	check(not state.switch_specialization(BASTION).is_empty(), "Cannot switch during combat")
	player.energy_meter.combat_remaining = 0.0
	check(state.switch_specialization(BASTION).is_empty() and player.has_compatible_shield()
		and player.heavy_modifiers.shield != null and player.skill_effects.rhythm == 0, "Bastion equips training shield and clears inactive buffs")
	var second := current_scene.get_node("Hobgoblin2") as Node2D
	player._record_skill_hit(second.get_node("Hurtbox"))
	state.award_enemy_xp(second, player, 450)
	check(blade_progress.level == 3 and bastion_progress.level == 4 and bastion_progress.points == 3, "Bastion has separate mastery")
	check(not state.purchase_skill(BLADE, "surgical_strike"), "Inactive skill cannot be bought")
	check(state.purchase_skill(BASTION, "iron_guard") and is_equal_approx(player.heavy_modifiers.shield.upkeep_per_second, 12.04), "Guardian skill")
	check(state.purchase_skill(BASTION, "perfect_timing") and is_equal_approx(player.heavy_modifiers.shield.parry_window, 0.27), "Duelist skill")
	check(state.purchase_skill(BASTION, "crushing_steel") and player.skill_effects.value("light_stagger") > 0.2, "Juggernaut skill")
	player._update_secondary(0.0, true, true)
	check(player.guard.raised() and not player.heavy_charging, "Bastion right-click guards")
	check(not state.switch_specialization(BLADE).is_empty(), "Cannot switch during guard")

	player.guard.lower()
	player.guard.advance(1, false, Vector2.RIGHT, player.energy_meter)
	player.energy_meter.combat_remaining = 0
	check(state.switch_specialization(BLADE).is_empty(), "Switch back without reset")
	state.mastery.award(BLADE, 1000)
	check(state.purchase_skill(BLADE, "surgical_strike") and is_equal_approx(player.skill_effects.value("crit_chance"), 0.07), "Precision skill")
	check(state.purchase_skill(BLADE, "opening_gambit"), "Opening Gambit prerequisite")
	player.invulnerability_timer = 0.2
	player.dodge_timer = player.dodge_duration
	var hit := ValIncomingHit.new(enemy, 20, Vector2.RIGHT)
	player.receive_combat_hit(hit)
	check(player.skill_effects.opening > 0, "Qualified hostile dodge activates Opening Gambit")
	player.skill_effects.opening = 0
	player.receive_combat_hit(hit)
	check(player.skill_effects.opening == 0, "Duplicate callback cannot reward a dodge")
	check(is_equal_approx(player.heavy_modifiers.maximum_displacement, 96 * 1.28), "Switches never compound modifiers")
	var slot: int = state.active_slot
	check(state.save_playtest() == OK and state.load_playtest(slot) == OK, "Save round trip")
	state.bind_player(player)
	check(player.specialization_id == BLADE and state.mastery.record(BASTION).skills.has("iron_guard")
		and state.mastery.record(BLADE).skills.has("opening_gambit"), "Reload restores both trees and active modifiers")
	var menu: Control = load("res://ui/specialization/specialization_menu.gd").new()
	current_scene.add_child(menu)
	check(menu.get_child_count() > 4, "Skill tree UI builds for Warrior")
	finish()

func finish() -> void:
	for message in errors:
		push_error(message)
	if errors.is_empty():
		print("PASS specializations: 42-node graph, independent XP, six branch purchases, shield, perfect dodge and save")
	quit(0 if errors.is_empty() else 1)
