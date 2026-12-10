extends Node2D

@export var artisan_name := "Merriwick Thimblethorn"
@export var shop_name := "Loose Ends"
@export_multiline var greeting := "Every thread leads somewhere, traveler."
@export var interaction_radius := 65.0
@export var panel_path: NodePath

@export_file("*.dialogue") var dialogue_file := "res://data/dialogue/merriwick.dialogue"
var conversation: ValConversation
var profile: ValNpcProfile

func _ready() -> void:
	conversation = ValConversation.new()
	add_child(conversation)
	profile = ValNpcProfile.new()
	profile.display_name = artisan_name
	profile.greeting = greeting
	profile.occupation = "Fateweaver"

func _open_shop() -> void:
	get_node(panel_path).open_shop(shop_name + " · " + artisan_name, greeting)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or event.keycode != KEY_E:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null and global_position.distance_to(player.global_position) <= interaction_radius:
		conversation.begin(dialogue_file, "start", {"name": artisan_name, "occupation": "Fateweaver"}, profile, Callable(), _open_shop)
		get_viewport().set_input_as_handled()
