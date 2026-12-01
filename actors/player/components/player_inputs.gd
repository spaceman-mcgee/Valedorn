class_name ValInput
extends RefCounted
## Namespaced inputs: this never changes the binding names used by the existing Warrior.
static func setup() -> void:
    _key("val_left", KEY_A)
    _key("val_right", KEY_D)
    _key("val_up", KEY_W)
    _key("val_down", KEY_S)
    _key("val_dodge", KEY_SPACE)
    _key("val_slot1", KEY_1)
    _mouse("val_basic", MOUSE_BUTTON_LEFT)
    _mouse("val_alt", MOUSE_BUTTON_RIGHT)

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
