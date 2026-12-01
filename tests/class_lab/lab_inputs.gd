class_name LabInputs
extends RefCounted
## Namespaced bindings prevent replacing the game's existing input actions.
static func setup() -> void:
    _key("lab_left", KEY_A)
    _key("lab_right", KEY_D)
    _key("lab_up", KEY_W)
    _key("lab_down", KEY_S)
    _key("lab_dodge", KEY_SPACE)
    _key("lab_slot1", KEY_1)
    _mouse("lab_basic", MOUSE_BUTTON_LEFT)
    _mouse("lab_alt", MOUSE_BUTTON_RIGHT)

static func _key(action: StringName, physical_key: int) -> void:
    if InputMap.has_action(action):
        return
    InputMap.add_action(action)
    var event := InputEventKey.new()
    event.physical_keycode = physical_key
    InputMap.action_add_event(action, event)

static func _mouse(action: StringName, button: int) -> void:
    if InputMap.has_action(action):
        return
    InputMap.add_action(action)
    var event := InputEventMouseButton.new()
    event.button_index = button
    InputMap.action_add_event(action, event)
