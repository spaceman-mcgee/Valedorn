extends Node

var dialog: AcceptDialog
var box: VBoxContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	dialog = AcceptDialog.new()
	dialog.min_size = Vector2i(480, 260)
	dialog.confirmed.connect(_close)
	dialog.canceled.connect(_close)
	add_child(dialog)
	box = VBoxContainer.new()
	dialog.add_child(box)

func _unhandled_key_input(event: InputEvent) -> void:
	if get_tree().paused or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_P: _pause()
		KEY_J: open_journal()
		KEY_K: _specializations()
		KEY_M:
			var scene := get_tree().current_scene
			if scene == null or not scene.has_method("make_local_map"):
				return
			_start("Local map")
			box.add_child(scene.make_local_map())
			_text("White: player · Gold: road · Orange: gates · Green: explored")
		KEY_Q: GameState.use_tonic()
		KEY_F12:
			if OS.is_debug_build() and GameState.training_snapshot.is_empty():
				_debug()
		_: return
	get_viewport().set_input_as_handled()

func _start(title: String) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	dialog.title = title
	dialog.popup_centered()
	get_tree().paused = true

func _close() -> void:
	dialog.hide()
	get_tree().paused = false

func _exit_tree() -> void:
	if is_instance_valid(dialog) and dialog.visible:
		get_tree().paused = false

func _button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	box.add_child(button)

func _text(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = 440
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)

func _pause() -> void:
	_start("Paused")
	_button("Resume", _close)
	_button("Save at current area's entry or checkpoint", func():
		dialog.title = "Saved" if GameState.save_playtest() == OK else "Save unavailable")
	_button("Specializations", _specializations)
	_button("Settings", _settings)
	_button("Return to main menu", func():
		_close()
		GameState.travel_to(GameState.MENU))
	_button("Exit game", func(): get_tree().quit())

func _settings() -> void:
	_start("Settings")
	for key in ["master", "music", "effects"]:
		_text(key.capitalize() + " volume")
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = GameState.preferences.values[key]
		slider.value_changed.connect(func(value: float): GameState.preferences.update(key, value))
		box.add_child(slider)
	for key in ["fullscreen", "damage_numbers", "loot_notice", "reduced_effects", "autosave"]:
		var toggle := CheckButton.new()
		toggle.text = key.capitalize()
		toggle.button_pressed = GameState.preferences.values[key]
		toggle.toggled.connect(func(value: bool): GameState.preferences.update(key, value))
		box.add_child(toggle)
	_button("Back", _pause)

func _specializations() -> void:
	_start("Specializations · K")
	var menu := ValSpecializationMenu.new()
	menu.debug_controls = not GameState.training_snapshot.is_empty()
	box.add_child(menu)

func open_journal() -> void:
	if not get_tree().paused and GameState.training_snapshot.is_empty():
		_journal()

func _journal() -> void:
	_start("Quest journal")
	if GameState.quests.is_empty():
		_text("No quests yet. Speak with Scout Rowan in Greenmere.")
	for id: String in GameState.quests:
		var definition: Dictionary = GameState.QUEST_BOOK.definitions.get(id, {})
		if definition.is_empty():
			continue
		_text("%s · %s\n%s\n%s · %s\nRewards: %d XP, %d gold" % [
			definition.category, GameState.QUEST_BOOK.objective_text(GameState, id),
			definition.description, definition.giver, definition.location,
			definition.rewards.get("xp", 0), definition.rewards.get("gold", 0)])
		_button("Untrack" if GameState.tracked_quest == id else "Track " + definition.name, _track.bind(id))

func _track(id: String) -> void:
	GameState.tracked_quest = "" if GameState.tracked_quest == id else id
	GameState.game_event.emit("journal", {})
	_journal()

func _debug() -> void:
	_start("Development controls")
	_button("Grant 700 XP", func(): GameState.active_player.get_node("Progression").gain_xp(700))
	_button("Test Wayfarer barrier", func():
		var progress := GameState.active_player.get_node("Progression")
		progress.level = 10
		progress.gain_xp(700))
	_button("Record Warden milestone", func(): GameState.accomplish("boss", "greenfold_warden", 0))
	_button("Grant 14 Greenmere reputation", func(): GameState.add_reputation("greenmere", 14))
	_button("Accept Woodland Watch", func(): GameState.QUEST_BOOK.accept(GameState, "woodland_watch"))
	_button("Complete Woodland Watch", func():
		GameState.accomplish("discover", "greenmere_road")
		GameState.accomplish("boss", "greenfold_warden")
		GameState.QUEST_BOOK.turn_in(GameState, "woodland_watch"))
	_button("Test lethal damage", func():
		_close()
		var player := GameState.active_player
		player.take_damage(99999, Vector2.RIGHT))
	for scene in [GameState.ARENA, GameState.SETTLEMENT, GameState.TRAVEL, GameState.GREENFOLD]:
		_button("Visit " + scene.get_file().get_basename(), func():
			_close()
			GameState.travel_to(scene))
