extends Control

@onready var name_input: LineEdit = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/NameInput
@onready var ancestry_select: OptionButton = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AncestrySelect
@onready var class_select: OptionButton = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ClassSelect
@onready var class_description: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ClassDescription
@onready var hair_style_select: OptionButton = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HairStyleSelect
@onready var hair_color_select: OptionButton = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HairColorSelect
@onready var skin_palette_select: OptionButton = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/SkinPaletteSelect
@onready var error_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ErrorLabel
@onready var back_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Actions/BackButton
@onready var begin_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Actions/BeginButton

func _ready() -> void:
	_fill_options(ancestry_select, ["Human", "Orc", "Tiefling", "Elf"])
	_fill_options(class_select, GameState.PLAYABLE_CLASSES)
	_fill_options(hair_style_select, ["Short", "Long", "Braided"])
	_fill_options(hair_color_select, ["Blonde", "Brown", "Black", "Red", "Silver"])
	_fill_options(skin_palette_select, ["Palette A", "Palette B", "Palette C", "Palette D"])
	class_select.item_selected.connect(_on_class_changed)
	back_button.pressed.connect(_on_back_pressed)
	begin_button.pressed.connect(_on_begin_pressed)
	_on_class_changed(0)

func _fill_options(option: OptionButton, values: Array) -> void:
	option.clear()
	for value in values:
		option.add_item(str(value))
	option.select(0)

func _on_class_changed(index: int) -> void:
	var selected_class := class_select.get_item_text(index)
	class_description.text = GameState.CLASS_DESCRIPTIONS.get(selected_class, "")

func _on_back_pressed() -> void:
	GameState.travel_to(GameState.MENU)

func _on_begin_pressed() -> void:
	var player_name := name_input.text.strip_edges()
	if player_name.is_empty():
		error_label.text = "Please enter a character name."
		return

	error_label.text = ""
	var result := GameState.create_character({
		"name": player_name,
		"class_id": class_select.get_item_text(class_select.selected),
		"ancestry": ancestry_select.get_item_text(ancestry_select.selected),
		"hair_style": hair_style_select.get_item_text(hair_style_select.selected),
		"hair_color": hair_color_select.get_item_text(hair_color_select.selected),
		"skin_palette": skin_palette_select.get_item_text(skin_palette_select.selected)
	})
	if result != OK:
		error_label.text = "Could not create a save slot."
		return
	GameState.travel_to(GameState.ARENA)
