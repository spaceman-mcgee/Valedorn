
extends CanvasLayer

@onready var exp_bar: ProgressBar = $HUDRoot/ExperienceBar
@onready var level_label: Label = $HUDRoot/LevelLabel


func _ready() -> void:
	# Let the player finish entering the scene first.
	call_deferred("_find_player")


func _find_player() -> void:
	var player := get_tree().get_first_node_in_group("player")

	if player == null:
		push_warning("HUD: No player found.")
		return

	bind_player(player)


func bind_player(player: Node) -> void:
	var progression := player.get_node_or_null("Progression")

	if progression == null:
		push_warning("HUD: Player has no Progression node.")
		return

	var xp_callback := Callable(self, "_on_xp_changed")
	var level_callback := Callable(self, "_on_level_changed")

	if not progression.is_connected("experience_changed", xp_callback):
		progression.connect("experience_changed", xp_callback)

	if not progression.is_connected("level_changed", level_callback):
		progression.connect("level_changed", level_callback)

	# Display the current values immediately.
	_on_xp_changed(
		int(progression.get("experience")),
		int(progression.call("xp_required"))
	)

	_on_level_changed(
		int(progression.get("level"))
	)


func _on_xp_changed(current: int, required: int) -> void:
	exp_bar.max_value = required
	exp_bar.value = current


func _on_level_changed(new_level: int) -> void:
	level_label.text = "Level " + str(new_level)
