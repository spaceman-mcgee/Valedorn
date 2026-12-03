extends Node2D

@export var artisan_name := "Merriwick Thimblethorn"
@export var shop_name := "Loose Ends"
@export_multiline var greeting := "Every thread leads somewhere, traveler."
@export var interaction_radius := 65.0
@export var panel_path: NodePath

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or event.keycode != KEY_E:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null and global_position.distance_to(player.global_position) <= interaction_radius:
		get_node(panel_path).open_shop(shop_name + " · " + artisan_name, greeting)
		get_viewport().set_input_as_handled()
