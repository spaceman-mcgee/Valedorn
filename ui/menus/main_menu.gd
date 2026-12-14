extends Control

@onready var new_game_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/NewGameButton
@onready var quit_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/QuitButton

func _ready() -> void:
	new_game_button.pressed.connect(_on_new_game_pressed)
	quit_button.pressed.connect(func(): get_tree().quit())
	var menu := new_game_button.get_parent()
	var selector := OptionButton.new()
	for slot in ValCharacterSaves.slots():
		var data := ValCharacterSaves.read(slot)
		var profile: Dictionary = data.get_value("character", "profile", {}) if data != null else {}
		selector.add_item("%s · %s" % [("Legacy" if slot == 0 else str(slot)), profile.get("name", "Unreadable save")], slot)
	var resume := Button.new()
	resume.text = "Continue"
	resume.disabled = selector.item_count == 0
	if selector.item_count > 0:
		selector.select(selector.item_count - 1)
		menu.add_child(selector)
		menu.move_child(selector, quit_button.get_index())
	menu.add_child(resume)
	menu.move_child(resume, quit_button.get_index())
	resume.pressed.connect(func():
		if GameState.load_playtest(selector.get_selected_id()) != OK or GameState.resume_character() != OK:
			resume.text = "Save unavailable")
	if selector.item_count == 0:
		selector.queue_free()

func _on_new_game_pressed() -> void:
	GameState.travel_to(GameState.CREATOR)
