class_name ValPassiveSpecies
extends Resource

enum Reaction { STARTLE, FLEE, INVESTIGATE, IGNORE }

enum Category { PROTECTED_DOMESTIC, HARVESTABLE, WILD, AMBIENT, INTERACTIVE }

@export var id := ""
@export var display_name := ""
@export var category := Category.AMBIENT
@export var faction := "wildlife"
@export var texture: Texture2D
@export var frames: SpriteFrames
## State name to animation stem. Directional names append _n, _ne, _e, etc.
@export var animations: Dictionary
@export_enum("Static:1", "Four:4", "Eight:8") var directions := 4
@export var mirror_west := true
@export var sprite_dimensions := Vector2(22, 20)
## Each variant may have color, texture, frames, and integer weight.
@export var variants: Array[Dictionary]
@export var speed := 26.0
@export var acceleration := 130.0
@export var idle_seconds := Vector2(0.7, 2.1)
@export var wander_seconds := Vector2(1.0, 2.7)
@export var forage_chance := Vector2i(2, 7)
@export var forage_seconds := Vector2(0.65, 1.65)
@export var forage_animation := "peck"
@export var wander_radius := 76.0
@export var awareness_radius := 105.0
@export var nearby_reaction := Reaction.STARTLE
@export var startled_seconds := 0.55
@export var hurt_seconds := 0.19
@export var flee_seconds := 1.4
@export var investigation_seconds := 1.5
@export var flee_distance := 90.0
@export var flee_speed := 72.0
@export var collision_radius := 9.0
@export var damageable := false
@export var max_health := 1
@export var loot: ValLootTable
## In-game hours. Zero means no respawn.
@export var respawn_hours := 24.0
@export var reaction_sound: AudioStream
@export var defeat_effect: PackedScene
## Seconds to show a defeat animation, if one exists.
@export var defeat_animation_seconds := 0.0
@export_multiline var interaction_text := ""

func can_take_damage() -> bool:
	return damageable and category != Category.PROTECTED_DOMESTIC
