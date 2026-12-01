extends Control

@onready var new_game_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/NewGameButton
@onready var quit_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/QuitButton

func _ready() -> void:
    new_game_button.pressed.connect(_on_new_game_pressed)
    quit_button.pressed.connect(_on_quit_pressed)

func _on_new_game_pressed() -> void:
    get_tree().change_scene_to_file("res://ui/character_creator.tscn")

func _on_quit_pressed() -> void:
    get_tree().quit()
