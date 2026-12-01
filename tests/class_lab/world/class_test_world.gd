extends Node2D
## Lightweight test world. Keep Greenmere and your combat_lab separate.
const LAB_PLAYER_SCENE = preload("res://tests/class_lab/player/lab_player.tscn")

@onready var title_label: Label = $HUD/Overlay/TopLeft/TitleLabel
@onready var controls_label: Label = $HUD/Overlay/TopLeft/ControlsLabel
@onready var hp_bar: ProgressBar = $HUD/Overlay/TopLeft/HealthBar
@onready var energy_bar: ProgressBar = $HUD/Overlay/TopLeft/EnergyBar
@onready var xp_label: Label = $HUD/Overlay/BottomXP/XPLabel
@onready var xp_bar: ProgressBar = $HUD/Overlay/BottomXP/XPBar
@onready var back_button: Button = $HUD/Overlay/TopLeft/BackButton

var player

func _ready() -> void:
    LabInputs.setup()
    player = LAB_PLAYER_SCENE.instantiate()
    player.class_id = ClassLabSession.selected_class
    add_child(player)
    player.global_position = Vector2.ZERO
    title_label.text = "CLASS LAB  •  " + ClassLabSession.selected_class.to_upper()
    controls_label.text = "WASD move | Mouse aim | LMB basic | RMB charge/channeled | 1 skill | Space dodge"
    back_button.pressed.connect(_back)
    for bar in [hp_bar, energy_bar, xp_bar]:
        bar.show_percentage = false
        bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    queue_redraw()

func _process(_delta: float) -> void:
    if not is_instance_valid(player):
        return
    hp_bar.max_value = player.maximum_health
    hp_bar.value = player.health
    energy_bar.max_value = player.energy.maximum
    energy_bar.value = player.energy.current
    xp_bar.max_value = player.progression.xp_required()
    xp_bar.value = player.progression.experience
    xp_label.text = "LEVEL %d      XP %d/%d" % [player.progression.level, player.progression.experience, player.progression.xp_required()]

func _back() -> void:
    get_tree().change_scene_to_file("res://tests/class_lab/ui/class_select.tscn")

func _draw() -> void:
    for x in range(-550, 551, 32):
        draw_line(Vector2(x, -350), Vector2(x, 350), Color(0.24, 0.38, 0.27, 0.29), 1.0)
    for y in range(-350, 351, 32):
        draw_line(Vector2(-550, y), Vector2(550, y), Color(0.24, 0.38, 0.27, 0.29), 1.0)
