extends Control
## Optional shortcut: select a class and enter the existing GameWorld.
func _ready() -> void:
    $Center/Panel/Margin/VBox/Warrior.pressed.connect(_warrior)
    $Center/Panel/Margin/VBox/Ranger.pressed.connect(_ranger)
    $Center/Panel/Margin/VBox/Magister.pressed.connect(_magister)
    $Center/Panel/Margin/VBox/Hierophant.pressed.connect(_hierophant)
    $Center/Panel/Margin/VBox/Back.pressed.connect(_back)

func _warrior() -> void:
    _go("Warrior")

func _ranger() -> void:
    _go("Ranger")

func _magister() -> void:
    _go("Magister")

func _hierophant() -> void:
    _go("Hierophant")

func _back() -> void:
    get_tree().change_scene_to_file("res://ui/menus/main_menu.tscn")

func _go(class_choice: String) -> void:
    var state := get_node_or_null("/root/GameState")
    if state == null or not state.has_method("start_new_game"):
        push_error("The workshop selector requires the existing GameState autoload.")
        return
    state.call("start_new_game", {"name":"Class Playtester", "class_id":class_choice})
    get_tree().change_scene_to_file("res://world/game_world/game_world.tscn")
