extends Control

@onready var new_game_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/NewGameButton
@onready var quit_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/QuitButton

func _ready() -> void:
    new_game_button.pressed.connect(_on_new_game_pressed)
    quit_button.pressed.connect(_on_quit_pressed)
    var continue_button := Button.new()
    continue_button.text = "Continue"
    continue_button.custom_minimum_size.y = 40.0
    continue_button.disabled = not FileAccess.file_exists(GameState.SAVE_PATH)
    var menu := new_game_button.get_parent()
    menu.add_child(continue_button)
    menu.move_child(continue_button, quit_button.get_index())
    continue_button.pressed.connect(_on_continue_pressed.bind(continue_button))

func _on_new_game_pressed() -> void:
    get_tree().change_scene_to_file("res://ui/character_creator/character_creator.tscn")

func _on_quit_pressed() -> void:
    get_tree().quit()


func _on_continue_pressed(button: Button) -> void:
    if GameState.load_playtest() == OK:
        get_tree().change_scene_to_file("res://world/game_world/game_world.tscn")
    else:
        button.text = "Save unavailable"
