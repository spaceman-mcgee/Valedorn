extends Node

signal game_event(kind: String, payload: Dictionary)

const PLAYABLE_CLASSES: Array[String] = ["Warrior", "Ranger", "Magister", "Hierophant"]
const CLASS_DESCRIPTIONS := {
	"Warrior": "Melee fighter • sword combos, dodge, Whirlwind Slash",
	"Ranger": "Mobile hunter • bows, precision shots, traps",
	"Magister": "Arcane caster • elemental magic, Fireball, Blink",
	"Hierophant": "Spiritual fighter • wards, healing, radiant attacks"
}
const APPROACH := "res://world/greenmere/approach.tscn"
const ARENA := "res://world/game_world/game_world.tscn"
const GREENFOLD := "res://world/dungeons/greenfold/greenfold.tscn"
const TRAVEL := "res://world/travel/greenmere/greenmere_road.tscn"
const SHOP := "res://ui/loot/loose_ends.tscn"
const SETTLEMENT := "res://world/greenmere/greenmere.tscn"
const MENU := "res://ui/menus/main_menu.tscn"
const CREATOR := "res://ui/character_creator/character_creator.tscn"
const CHARM = preload("res://data/items/guardian_charm.tres")
const RULES: ValProgressionRules = preload("res://data/progression/early_game.tres")
const QUEST_BOOK: ValQuestBook = preload("res://data/quests/greenmere.tres")
const REPUTATION: ValReputationRules = preload("res://data/progression/reputation.tres")
const SAVE_PATH := ValCharacterSaves.LEGACY

const FORTUNE: ValFortune = preload("res://data/economy/adaptive_fortune.tres")

var mastery := ValMastery.new()
var economy := {}
var wildlife := {}
var wildlife_rewards := {}
var character_data := {}
var loot_inventory := ValLootInventory.new()
var active_equipment_class := "Warrior"
var active_slot := -1
var active_player: Node2D
var vitals := {}
var rank_index := 0
var reputation := {}
var achievements := {}
var quests := {}
var tracked_quest := ""
var regions := {}
var populations := {}
var checkpoints := {}
var location := {"scene": ARENA, "spawn": ""}
var world_seed := 42017
var world_day := 0
var autosave_enabled := true
var preferences := ValPreferences.new()
var day_seconds := 0.0
@export var seconds_per_day := 1200.0
var dungeon_completed := false
var charm_equipped := false
var transition_pending := false
var suppress_saved_checkpoint := false
var training_snapshot := {}

func begin_training() -> void:
	if not OS.is_debug_build() or not training_snapshot.is_empty():
		return
	capture_player()
	training_snapshot = {"profile": character_data, "vitals": vitals, "inventory": loot_inventory.snapshot(),
		"class": active_equipment_class, "slot": active_slot, "economy": economy, "mastery": mastery,
		"charm": charm_equipped, "quest": tracked_quest}
	character_data = {}
	vitals = {}
	economy = {}
	mastery = ValMastery.new()
	charm_equipped = false
	tracked_quest = ""
	active_slot = -1
	loot_inventory.restore({})
	game_event.emit("training", {"active": true})

func end_training() -> void:
	if training_snapshot.is_empty():
		return
	character_data = training_snapshot.profile
	vitals = training_snapshot.vitals
	loot_inventory.restore(training_snapshot.inventory)
	active_equipment_class = training_snapshot.class
	active_slot = training_snapshot.slot
	economy = training_snapshot.economy
	mastery = training_snapshot.mastery
	charm_equipped = training_snapshot.charm
	tracked_quest = training_snapshot.quest
	training_snapshot.clear()
	game_event.emit("training", {"active": false})


func _ready() -> void:
	preferences.load_preferences()
	game_event.connect(func(kind: String, payload: Dictionary):
		if training_snapshot.is_empty() and kind != "training":
			QUEST_BOOK.on_event(self, kind, payload))
	loot_inventory.item_collected.connect(func(item: Dictionary):
		record_gear(item)
		game_event.emit("collect", {"id": item.get("id", item.kind), "kind": item.kind,
			"name": item.get("name", "Gold"), "amount": item.get("amount", 1)}))

func record_gear(item: Dictionary) -> void:
	var level := 1
	if is_instance_valid(active_player):
		level = active_player.get_node("Progression").level
	FORTUNE.record_equipment(economy, item, active_equipment_class, level)

func record_fortune_encounter(id: String) -> void:
	var encounters: Dictionary = economy.get_or_add("encounters", {})
	if not encounters.has(id):
		encounters[id] = true
		economy.stagnation = mini(100000, int(economy.get("stagnation", 0)) + 1)

func _process(delta: float) -> void:
	if active_slot <= 0 or not is_instance_valid(active_player) or seconds_per_day <= 0:
		return
	day_seconds += delta
	if day_seconds >= seconds_per_day:
		day_seconds -= seconds_per_day
		world_day += 1
		game_event.emit("day", {"day": world_day})

func start_new_game(data: Dictionary) -> void:
	character_data = data.duplicate(true)
	active_equipment_class = str(data.get("class_id", "Warrior"))
	active_slot = -1
	active_player = null
	vitals.clear()
	reputation.clear()
	achievements.clear()
	quests.clear()
	tracked_quest = ""
	regions.clear()
	populations.clear()
	checkpoints.clear()
	mastery.restore({}, active_equipment_class)
	economy.clear()
	wildlife.clear()
	wildlife_rewards.clear()
	rank_index = 0
	world_seed = 42017
	world_day = 0
	day_seconds = 0.0
	location = {"scene": ARENA, "spawn": ""}
	loot_inventory.restore({})
	dungeon_completed = false
	charm_equipped = false

func create_character(data: Dictionary) -> Error:
	start_new_game(data)
	active_slot = ValCharacterSaves.next_slot()
	location = {"scene": APPROACH, "spawn": ""}
	_grant_starting_weapon()
	return save_playtest()

func _grant_starting_weapon() -> void:
	var ids := {"Warrior": "briar_blade", "Ranger": "whisper_bow", "Magister": "firefly_staff", "Hierophant": "grove_icon"}
	var id: String = ids.get(active_equipment_class, "")
	if id.is_empty():
		return
	var definition: Dictionary = ValLootService.CATALOG.equipment[id]
	var item := {"uid": "starter/" + id, "kind": "equipment", "id": id, "name": definition.name,
		"rarity": "common", "level": 1, "origin": "Starting supplies", "stats": definition.stats.duplicate(),
		"attributes": {}, "effects": [], "perfect": false, "protected": true}
	loot_inventory.add(item)
	loot_inventory.equip(item.uid, active_equipment_class)

func use_tonic() -> bool:
	if not is_instance_valid(active_player):
		return false
	var cap: float = active_player.get("max_health") if "max_health" in active_player else active_player.get("maximum_health")
	var hp: float = active_player.get("health")
	if hp >= cap or not loot_inventory.consume_one("tonic"):
		return false
	var restored := minf(hp + 30.0, cap)
	active_player.set("health", int(restored) if "max_health" in active_player else restored)
	game_event.emit("tonic", {})
	return true

func has_character() -> bool:
	return not character_data.is_empty()

func rank_definition() -> Dictionary:
	return RULES.ranks[rank_index]

func rank_barrier(level: int) -> String:
	if level < rank_definition().cap:
		return ""
	if rank_index + 1 >= RULES.ranks.size():
		return "Maximum level reached."
	return RULES.ranks[rank_index + 1].get("requirement", "Complete the next rank's milestones.")

func check_rank(level: int, lifetime_xp: int) -> void:
	if rank_index + 1 >= RULES.ranks.size():
		return
	var next := RULES.ranks[rank_index + 1]
	if level < next.get("level", 1) or lifetime_xp < next.get("minimum_xp", 0) or reputation.get("world", 0) < next.get("renown", 0):
		return
	for key in ["boss", "quest", "milestone"]:
		if next.has(key) and not achievements.has(key + ":" + str(next[key])):
			return
	rank_index += 1
	game_event.emit("rank", {"name": rank_definition().name})

func accomplish(kind: String, id: String, xp := 0) -> bool:
	var key := kind + ":" + id
	if achievements.has(key):
		return false
	achievements[key] = true
	var progression := active_player.get_node_or_null("Progression") if is_instance_valid(active_player) else null
	if progression != null:
		progression.gain_xp(xp)
	game_event.emit(kind, {"id": id})
	return true

func add_reputation(scope: String, amount: int) -> void:
	reputation[scope] = maxi(0, reputation.get(scope, 0) + amount)
	game_event.emit("reputation", {"scope": scope, "amount": amount})
	var progression := active_player.get_node_or_null("Progression") if is_instance_valid(active_player) else null
	if progression != null:
		progression.gain_xp(0)

func damage_bonus() -> int:
	return (CHARM.damage_bonus if charm_equipped else 0) + ValEquipmentEffects.damage(loot_inventory.equipment_for(active_equipment_class))

func bind_player(player: Node2D) -> void:
	active_player = player
	var progression := player.get_node("Progression") as ValProgression
	progression.managed = has_character()
	if not progression.managed:
		return
	progression.level = vitals.get("level", 1)
	progression.experience = vitals.get("xp", 0)
	progression.lifetime_xp = vitals.get("lifetime_xp", 0)
	var base_health: int = int(player.get("max_health") if "max_health" in player else player.get("maximum_health"))
	var health_property := "max_health" if "max_health" in player else "maximum_health"
	var energy_node := player.get_node_or_null("Energy")
	var base_energy: float = energy_node.maximum if energy_node != null else player.get("max_energy")
	var apply_growth := func(level: int):
		var max_hp := base_health + (level - 1) * RULES.health_per_level
		var max_energy := base_energy + (level - 1) * RULES.energy_per_level
		player.set(health_property, max_hp)
		if energy_node != null:
			energy_node.maximum = max_energy
		else:
			player.set("max_energy", max_energy)
	apply_growth.call(progression.level)
	progression.level_changed.connect(apply_growth)
	progression.level_changed.connect(func(level: int): game_event.emit("level", {"level": level}))
	var hit_points := clampf(vitals.get("health", player.get(health_property)), 1.0, player.get(health_property))
	player.set("health", int(hit_points) if "max_health" in player else hit_points)
	var energy := clampf(vitals.get("energy", base_energy), 0.0, energy_node.maximum if energy_node != null else player.get("max_energy"))
	if energy_node != null:
		energy_node.current = energy
	else:
		player.set("energy", energy)
	_refresh_specialization()

func switch_specialization(id: String, debug_override := false) -> String:
	var override := debug_override and OS.is_debug_build()
	if not is_instance_valid(active_player) or not active_player.has_method("apply_specialization"):
		return "No compatible active player."
	if not override and (transition_pending or not active_player.can_switch_specialization()):
		return "Leave combat and finish the current action first."
	if not id.is_empty():
		var data := ValMastery.definition(id)
		var level: int = active_player.get_node("Progression").level
		if data == null or not mastery.eligible(data, active_equipment_class, level, rank_index, achievements):
			return "Specialization locked."
		if data.profile.shield != null and not override and not _provide_training_shield():
			return "Equip a one-handed sword and shield, or free a bag slot for a training shield."
		mastery.record(id).unlocked = true
	mastery.active = id
	_refresh_specialization()
	autosave()
	return ""

func _provide_training_shield() -> bool:
	if not active_player.has_one_handed_weapon():
		return false
	if loot_inventory.equipped.has("offhand"):
		return active_player.has_compatible_shield()
	var id := "training_shield"
	var uid := "starter/" + id
	if loot_inventory.index_of(uid) < 0:
		var item := {"uid": uid, "kind": "equipment", "id": id, "name": "Training Shield",
			"rarity": "common", "level": 1, "origin": "Bastion training", "stats": {},
			"attributes": {}, "effects": [], "perfect": false, "protected": true}
		if not loot_inventory.add(item):
			return false
	return loot_inventory.equip(uid, "Warrior")

func purchase_skill(id: String, skill: String) -> bool:
	if not mastery.purchase(id, skill):
		return false
	_refresh_specialization()
	autosave()
	return true

func _refresh_specialization() -> void:
	if is_instance_valid(active_player) and active_player.has_method("apply_specialization"):
		var data := ValMastery.definition(mastery.active)
		if data != null and data.base_class != active_equipment_class:
			data = null
		active_player.apply_specialization(data, mastery.modifiers() if data != null else {})

func award_enemy_xp(enemy: Node, recipient: Node, amount: int, level := 0) -> void:
	if enemy.has_meta("xp_awarded") or not is_instance_valid(recipient):
		return
	var progression := recipient.get_node_or_null("Progression") as ValProgression
	if progression == null:
		return
	enemy.set_meta("xp_awarded", true)
	var earned := progression.gain_xp(amount, level)
	var credit: Dictionary = enemy.get_meta("mastery_credit", {})
	if recipient == active_player and has_character() and credit.get("player", 0) == recipient.get_instance_id():
		var id: String = credit.get("id", "")
		if mastery.award(id, earned):
			game_event.emit("mastery_level", {"id": id, "name": ValMastery.definition(id).display_name,
				"level": mastery.record(id).level})

func capture_player() -> void:
	if not is_instance_valid(active_player) or not active_player.is_inside_tree():
		return
	var progress := active_player.get_node_or_null("Progression")
	var energy := active_player.get_node_or_null("Energy")
	if progress != null:
		vitals = {"level": progress.level, "xp": progress.experience, "lifetime_xp": progress.lifetime_xp, "health": active_player.get("health"),
			"energy": energy.current if energy != null else active_player.get("energy")}

func travel_to(scene: String, spawn := "", resume_checkpoint := false) -> Error:
	if not training_snapshot.is_empty() or transition_pending:
		return ERR_BUSY
	if not ResourceLoader.exists(scene, "PackedScene"):
		return ERR_FILE_NOT_FOUND
	capture_player()
	transition_pending = true
	suppress_saved_checkpoint = scene == GREENFOLD and not resume_checkpoint
	var previous := location
	location = {"scene": scene, "spawn": spawn}
	var error := get_tree().change_scene_to_file(scene)
	if error != OK:
		location = previous
		transition_pending = false
		return error
	get_tree().scene_changed.connect(_arrived, CONNECT_ONE_SHOT)
	return OK

func _arrived() -> void:
	transition_pending = false
	game_event.emit("transition", location)
	if location.scene == SETTLEMENT:
		autosave()

func autosave() -> void:
	if autosave_enabled and preferences.values.autosave and active_slot > 0:
		var result := save_playtest()
		if result != OK:
			game_event.emit("save_error", {"code": result})

func save_playtest() -> Error:
	if not training_snapshot.is_empty():
		return ERR_UNAVAILABLE
	if not has_character():
		return ERR_UNCONFIGURED
	capture_player()
	if active_slot <= 0:
		active_slot = ValCharacterSaves.next_slot()
	var save := ConfigFile.new()
	save.set_value("save", "version", ValCharacterSaves.VERSION)
	save.set_value("character", "profile", character_data)
	save.set_value("character", "vitals", vitals)
	save.set_value("character", "rank", rank_index)
	save.set_value("loot", "inventory", loot_inventory.snapshot())
	save.set_value("economy", "state", economy)
	save.set_value("specializations", "mastery", mastery.snapshot())
	save.set_value("wildlife", "animals", wildlife)
	save.set_value("wildlife", "rewards", wildlife_rewards)
	save.set_value("game", "progress", {"achievements": achievements, "reputation": reputation, "quests": quests,
		"tracked": tracked_quest, "regions": regions, "populations": populations, "checkpoints": checkpoints, "location": location,
		"world_seed": world_seed, "day": world_day, "day_seconds": day_seconds, "charm": charm_equipped, "dungeon_completed": dungeon_completed})
	return ValCharacterSaves.write(active_slot, save)

func load_playtest(slot := -1) -> Error:
	if not training_snapshot.is_empty():
		return ERR_UNAVAILABLE
	if slot < 0:
		slot = active_slot
		if slot < 0:
			var available := ValCharacterSaves.slots()
			if available.is_empty():
				return ERR_FILE_NOT_FOUND
			slot = available.back()
	var save := ValCharacterSaves.read(slot)
	if save == null:
		return ERR_FILE_CANT_READ
	var version: int = save.get_value("save", "version", 0)
	var profile: Variant = save.get_value("character", "profile", {})
	if version not in [1, ValCharacterSaves.VERSION] or not profile is Dictionary:
		return ERR_INVALID_DATA
	if profile.get("class_id") not in PLAYABLE_CLASSES or str(profile.get("name", "")).strip_edges().is_empty():
		return ERR_INVALID_DATA
	var progress: Variant = save.get_value("game", "progress", {})
	var saved_vitals: Variant = save.get_value("character", "vitals", {})
	var saved_inventory: Variant = save.get_value("loot", "inventory", {})
	if not progress is Dictionary or not saved_vitals is Dictionary or not saved_inventory is Dictionary:
		return ERR_INVALID_DATA
	for key in ["achievements", "reputation", "quests", "regions", "populations", "checkpoints", "location"]:
		if not progress.get(key, {}) is Dictionary:
			return ERR_INVALID_DATA
	start_new_game(profile)
	active_slot = slot
	vitals = saved_vitals
	rank_index = clampi(save.get_value("character", "rank", 0), 0, RULES.ranks.size() - 1)
	achievements = progress.get("achievements", {})
	reputation = progress.get("reputation", {})
	quests = progress.get("quests", {})
	tracked_quest = progress.get("tracked", "")
	regions = progress.get("regions", {})
	populations = progress.get("populations", {})
	checkpoints = progress.get("checkpoints", {})
	location = progress.get("location", {"scene": ARENA, "spawn": ""})
	world_seed = progress.get("world_seed", 42017)
	world_day = progress.get("day", 0)
	day_seconds = progress.get("day_seconds", 0.0)
	dungeon_completed = progress.get("dungeon_completed", save.get_value("quests", "guardian_depths_completed", false))
	charm_equipped = progress.get("charm", save.get_value("equipment", "charm", &"") == CHARM.id)
	var saved_economy: Variant = save.get_value("economy", "state", {})
	economy = saved_economy if saved_economy is Dictionary else {}
	var saved_animals: Variant = save.get_value("wildlife", "animals", {})
	var saved_rewards: Variant = save.get_value("wildlife", "rewards", {})
	wildlife = saved_animals if saved_animals is Dictionary else {}
	wildlife_rewards = saved_rewards if saved_rewards is Dictionary else {}
	loot_inventory.restore(saved_inventory)
	mastery.restore(save.get_value("specializations", "mastery", {}), active_equipment_class)
	if not economy.has("best_gear"):
		for item in loot_inventory.items:
			record_gear(item)
	if version == 1:
		_import_legacy_regions()
	return OK

func _import_legacy_regions() -> void:
	var old_regions := ConfigFile.new()
	if old_regions.load("user://valedorn_travel.cfg") != OK:
		return
	for region in old_regions.get_sections():
		var snapshot := {}
		for key in old_regions.get_section_keys(region):
			snapshot[key] = old_regions.get_value(region, key)
		regions[region] = snapshot
		world_day = maxi(world_day, snapshot.get("day", 0))

func resume_character() -> Error:
	var scene: String = location.get("scene", ARENA)
	if scene in [MENU, CREATOR] or not ResourceLoader.exists(scene, "PackedScene"):
		scene = ARENA
	return travel_to(scene, location.get("spawn", ""), true)
