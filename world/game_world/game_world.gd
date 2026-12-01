extends Node2D
## The persistent gameplay scene. For now this is a small test world;
## later this scene can contain region instances and shared UI.

@export var player_scene: PackedScene
@onready var player_spawn: Marker2D = $PlayerSpawn

func _ready() -> void:
	if player_scene == null:
		push_error("GameWorld: assign your player.tscn to Player Scene in the Inspector.")
		return

	var player := player_scene.instantiate()
	add_child(player)
	if player is Node2D:
		player.global_position = player_spawn.global_position

	if player.has_method("apply_character_setup"):
		player.call("apply_character_setup", GameState.character_data)

	if GameState.has_character():
		print("Entering Valedorn as ", GameState.character_data.get("name", "Adventurer"),
			" (", GameState.character_data.get("class_id", "Warrior"), ")")
	else:
		print("Game World started directly without a character. Test mode.")
