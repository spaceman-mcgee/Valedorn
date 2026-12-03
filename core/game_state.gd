extends Node
## Shared character setup for the current game session.
## Autoload this script with the name GameState.

const PLAYABLE_CLASSES: Array[String] = [
    "Warrior", "Ranger", "Magister", "Hierophant"
]

const CLASS_DESCRIPTIONS := {
    "Warrior": "Melee fighter • sword combos, dodge, Whirlwind Slash",
    "Ranger": "Mobile hunter • bows, precision shots, traps",
    "Magister": "Arcane caster • elemental magic, Fireball, Blink",
    "Hierophant": "Spiritual fighter • wards, healing, radiant attacks"
}

var character_data: Dictionary = {}
var loot_inventory := ValLootInventory.new()
var active_equipment_class := "Warrior"

func start_new_game(data: Dictionary) -> void:
    character_data = data.duplicate(true)
    loot_inventory.restore({})
    dungeon_completed = false
    charm_equipped = false

func has_character() -> bool:
    return not character_data.is_empty()

const CHARM = preload("res://data/items/guardian_charm.tres")
const SAVE_PATH := "user://valedorn_playtest.cfg"

var dungeon_completed: bool = false
var charm_equipped: bool = false

func damage_bonus() -> int:
    return (CHARM.damage_bonus if charm_equipped else 0) + ValEquipmentEffects.damage(loot_inventory.equipment_for(active_equipment_class))

func save_playtest() -> Error:
    if not has_character():
        return ERR_UNCONFIGURED
    var save := ConfigFile.new()
    save.set_value("save", "version", 1)
    save.set_value("character", "profile", character_data)
    save.set_value("quests", "guardian_depths_completed", dungeon_completed)
    save.set_value("equipment", "charm", CHARM.id if charm_equipped else &"")
    save.set_value("loot", "inventory", loot_inventory.snapshot())
    return save.save(SAVE_PATH)

func load_playtest() -> Error:
    var save := ConfigFile.new()
    var result := save.load(SAVE_PATH)
    if result != OK:
        return result
    var profile: Variant = save.get_value("character", "profile", {})
    if save.get_value("save", "version", 0) != 1 or not profile is Dictionary:
        return ERR_INVALID_DATA
    if profile.get("class_id") not in PLAYABLE_CLASSES or str(profile.get("name", "")).strip_edges().is_empty():
        return ERR_INVALID_DATA
    character_data = profile.duplicate(true)
    dungeon_completed = save.get_value("quests", "guardian_depths_completed", false) == true
    charm_equipped = dungeon_completed and save.get_value("equipment", "charm", &"") == CHARM.id
    loot_inventory.restore(save.get_value("loot", "inventory", {}))
    return OK
