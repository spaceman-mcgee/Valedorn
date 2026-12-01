extends Control
## Click a class: enter the self-contained test arena.

@onready var warrior_button: Button = $Center/Panel/Margin/VBox/Choices/WarriorButton
@onready var ranger_button: Button = $Center/Panel/Margin/VBox/Choices/RangerButton
@onready var magister_button: Button = $Center/Panel/Margin/VBox/Choices/MagisterButton
@onready var hierophant_button: Button = $Center/Panel/Margin/VBox/Choices/HierophantButton
@onready var back_button: Button = $Center/Panel/Margin/VBox/BackButton

func _ready() -> void:
    warrior_button.pressed.connect(_choose_warrior)
    ranger_button.pressed.connect(_choose_ranger)
    magister_button.pressed.connect(_choose_magister)
    hierophant_button.pressed.connect(_choose_hierophant)
    back_button.pressed.connect(_back)

func _choose_warrior() -> void:
    _choose("Warrior")

func _choose_ranger() -> void:
    _choose("Ranger")

func _choose_magister() -> void:
    _choose("Magister")

func _choose_hierophant() -> void:
    _choose("Hierophant")

func _choose(which: String) -> void:
    ClassLabSession.selected_class = which
    get_tree().change_scene_to_file("res://tests/class_lab/world/class_test_world.tscn")

func _back() -> void:
    if ResourceLoader.exists("res://ui/menus/main_menu.tscn"):
        get_tree().change_scene_to_file("res://ui/menus/main_menu.tscn")
    else:
        get_tree().quit()
