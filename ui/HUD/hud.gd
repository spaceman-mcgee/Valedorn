extends CanvasLayer

@onready var exp_bar: ProgressBar = $HUDRoot/ExperienceBar
@onready var level_label: Label = $HUDRoot/LevelLabel

var progression: Node

func bind_player(player: Node2D) -> void:
	if is_instance_valid(progression):
		progression.disconnect(_xp_signal(progression), _on_xp_changed)
		progression.disconnect("level_changed", _on_level_changed)

	progression = player.get_node("Progression")
	progression.connect(_xp_signal(progression), _on_xp_changed)
	progression.connect("level_changed", _on_level_changed)
	_on_xp_changed(progression.get("experience"), progression.call("xp_required"))
	_on_level_changed(progression.get("level"))

func _xp_signal(component: Node) -> StringName:
	return &"xp_changed" if component.has_signal("xp_changed") else &"experience_changed"

func _on_xp_changed(current: int, required: int) -> void:
	exp_bar.max_value = required
	exp_bar.value = current

func _on_level_changed(new_level: int) -> void:
	level_label.text = "Level %d" % new_level
