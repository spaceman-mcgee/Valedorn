extends AcceptDialog

var search: LineEdit
var results: ItemList
var canvas: Control
var preview: Node2D
var details: Label
var speed: SpinBox
var zoom: SpinBox
var angle: SpinBox
var sprite: AnimatedSprite2D
var current_key := ""
var offset_x: SpinBox
var offset_y: SpinBox
var background: ColorPickerButton
var show_pivot: CheckButton
var launch_requested: Callable
var preview_target: OptionButton

func open() -> void:
	title = "Foundry VFX Gallery"
	process_mode = Node.PROCESS_MODE_ALWAYS
	exclusive = true
	var column := VBoxContainer.new()
	column.name = "VBoxContainer"
	column.custom_minimum_size = Vector2(650, 460)
	add_child(column)
	search = LineEdit.new()
	search.placeholder_text = "Search family, effect name, variant, strict or lit"
	column.add_child(search)
	search.text_changed.connect(_filter)
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(content)
	results = ItemList.new()
	results.custom_minimum_size.x = 320
	results.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	results.item_selected.connect(func(index: int): _show_effect(results.get_item_text(index)))
	content.add_child(results)
	canvas = Panel.new()
	canvas.clip_contents = true
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(canvas)
	preview = Node2D.new()
	canvas.add_child(preview)
	canvas.resized.connect(func(): preview.position = canvas.size * 0.5)
	preview.draw.connect(func():
		if is_instance_valid(show_pivot) and show_pivot.button_pressed:
			preview.draw_line(Vector2(-8, 0), Vector2(8, 0), Color.CYAN)
			preview.draw_line(Vector2(0, -8), Vector2(0, 8), Color.CYAN))
	details = Label.new()
	details.clip_text = true
	column.add_child(details)
	var path := Label.new()
	path.name = "AssetPath"
	path.clip_text = true
	column.add_child(path)
	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	_button(buttons, "Replay", func(): _show_effect(current_key))
	_button(buttons, "Play / Pause", func():
		if is_instance_valid(sprite):
			if sprite.is_playing():
				sprite.pause()
			else:
				sprite.play())
	_button(buttons, "Step", func():
		if is_instance_valid(sprite):
			sprite.pause()
			sprite.set_frame_and_progress((sprite.frame + 1) % sprite.sprite_frames.get_frame_count(&"default"), 0.0))
	speed = _number(buttons, "Speed", 0.1, 3.0, 0.1, 1.0)
	zoom = _number(buttons, "Scale", 0.25, 4.0, 0.25, 1.0)
	angle = _number(buttons, "Angle", -180.0, 180.0, 5.0, 0.0)
	var layout := HBoxContainer.new()
	column.add_child(layout)
	offset_x = _number(layout, "X ", -100.0, 100.0, 1.0, 0.0)
	offset_y = _number(layout, "Y ", -100.0, 100.0, 1.0, 0.0)
	background = ColorPickerButton.new()
	background.text = "Background"
	background.color = Color("#252833")
	background.color_changed.connect(_background)
	layout.add_child(background)
	_background(background.color)
	show_pivot = CheckButton.new()
	show_pivot.text = "Pivot"
	show_pivot.toggled.connect(func(_enabled: bool): preview.queue_redraw())
	layout.add_child(show_pivot)
	preview_target = OptionButton.new()
	for target in ["At player", "At world cursor", "Projectile"]:
		preview_target.add_item(target)
	layout.add_child(preview_target)
	_button(layout, "Preview in world", _world_preview)
	visibility_changed.connect(func():
		if not visible:
			get_tree().paused = false
			queue_free())
	get_tree().paused = true
	_filter("")
	popup_centered_clamped(Vector2i(680, 510))
	search.grab_focus()

func _filter(query: String) -> void:
	results.clear()
	for key: String in ValFoundry.catalog():
		if query.is_empty() or key.containsn(query):
			results.add_item(key)
	if results.item_count > 0:
		results.select(0)
		_show_effect(results.get_item_text(0))
	else:
		if is_instance_valid(sprite):
			sprite.queue_free()
		current_key = ""
		details.text = "No matching effects"

func _show_effect(key: String) -> void:
	if is_instance_valid(sprite):
		sprite.queue_free()
	current_key = key
	sprite = ValFoundry.play(preview, key, Vector2.ZERO, 1.0, 0.0, true, true)
	_apply()
	if sprite != null:
		var entry := ValFoundry.resolve(key)
		details.text = "%d frames · %d × %d · pivot (%.0f, %.0f) · %.2f s · %d matching" % [
			sprite.sprite_frames.get_frame_count(&"default"), entry.size.x, entry.size.y,
			entry.pivot.x, entry.pivot.y, entry.length, results.item_count]
		var path := get_node("VBoxContainer/AssetPath") as Label
		path.text = entry.path
		path.tooltip_text = entry.path

func _apply() -> void:
	if is_instance_valid(sprite):
		sprite.speed_scale = speed.value
		sprite.scale = Vector2.ONE * zoom.value
		sprite.rotation_degrees = angle.value
		sprite.position = Vector2(offset_x.value, offset_y.value)
		preview.queue_redraw()

func _background(color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	canvas.add_theme_stylebox_override("panel", style)

func _world_preview() -> void:
	if not current_key.is_empty() and launch_requested.is_valid():
		launch_requested.call(current_key, preview_target.selected, zoom.value, deg_to_rad(angle.value),
			speed.value, Vector2(offset_x.value, offset_y.value))
		hide()

func _button(row: HBoxContainer, label: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.pressed.connect(action)
	row.add_child(button)

func _number(row: HBoxContainer, label: String, low: float, high: float, step_size: float, initial: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.prefix = label
	spin.min_value = low
	spin.max_value = high
	spin.step = step_size
	spin.value = initial
	spin.value_changed.connect(func(_value: float): _apply())
	row.add_child(spin)
	return spin
