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

func start_new_game(data: Dictionary) -> void:
    character_data = data.duplicate(true)

func has_character() -> bool:
    return not character_data.is_empty()
