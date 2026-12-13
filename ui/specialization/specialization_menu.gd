class_name ValSpecializationMenu
extends VBoxContainer

var selected: String
var message := ""
var debug_controls := false
var choices: OptionButton

func _ready() -> void:
	for definition in ValMastery.DEFINITIONS:
		if definition.base_class == GameState.active_equipment_class:
			selected = definition.id
			break
	rebuild()

func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var data := ValMastery.definition(selected)
	var active := ValMastery.definition(GameState.mastery.active)
	_label("%s · Active: %s" % [GameState.active_equipment_class, active.display_name if active != null else "Base class"])
	if data == null:
		_label("No specialization available for this class yet.")
		return
	choices = OptionButton.new()
	for definition in ValMastery.DEFINITIONS:
		if definition.base_class != GameState.active_equipment_class:
			continue
		var progress := GameState.mastery.record(definition.id)
		choices.add_item("%s · Mastery %d" % [definition.display_name, progress.level])
		var index := choices.item_count - 1
		choices.set_item_metadata(index, definition.id)
		if selected == definition.id:
			choices.select(index)
	choices.item_selected.connect(func(index: int):
		selected = choices.get_item_metadata(index)
		message = ""
		rebuild())
	add_child(choices)
	_label(data.description)
	var record := GameState.mastery.record(selected)
	_label("Mastery %d/%d · %d/%d XP · %d points" % [
		record.level, data.maximum_level, record.xp, data.xp_required(record.level), record.points])
	var buttons := HBoxContainer.new()
	add_child(buttons)
	_button(buttons, "Activate " + data.display_name, _activate.bind(selected))
	_button(buttons, "Use base class", _activate.bind(""))
	_label(message)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(560, 245)
	add_child(tabs)
	var branches := {}
	var skills := data.skills.keys()
	skills.sort_custom(func(a: String, b: String):
		var first: Array = data.skills[a].get("position", [0, 0])
		var second: Array = data.skills[b].get("position", [0, 0])
		return first[0] < second[0] if first[0] != second[0] else first[1] < second[1])
	for skill in skills:
		var node: Dictionary = data.skills[skill]
		if not branches.has(node.branch):
			var scroll := ScrollContainer.new()
			scroll.name = node.branch
			var branch := VBoxContainer.new()
			branch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(branch)
			tabs.add_child(scroll)
			branches[node.branch] = branch
		var status := GameState.mastery.purchase_status(selected, skill)
		var button := _button(branches[node.branch], "%s%s · %d pt · %s" % [
			"◆ " if node.cost >= 3 else "", node.name, node.cost, status], _buy.bind(skill))
		if node.get("icon") is Texture2D:
			button.icon = node.icon
		button.tooltip_text = node.description + "\nMastery %d" % node.level
		for required in node.requires:
			button.tooltip_text += "\nRequires %s rank %d" % [data.skills[required].name, node.requires[required]]
		button.disabled = status != "Available"
	if debug_controls and OS.is_debug_build() and GameState.active_slot < 0:
		_add_debug(data, record)

func _activate(id: String) -> void:
	message = GameState.switch_specialization(id, debug_controls)
	rebuild()

func _buy(id: String) -> void:
	message = "Skill purchased." if GameState.purchase_skill(selected, id) else "Skill is unavailable."
	rebuild()

func _add_debug(data: ValSpecialization, record: Dictionary) -> void:
	var row := HBoxContainer.new()
	add_child(row)
	_button(row, "+500 active XP", func():
		GameState.mastery.award(GameState.mastery.active, 500)
		rebuild())
	_button(row, "+5 points", func():
		record.points += 5
		rebuild())
	_button(row, "Refund tree", func():
		for skill in record.skills:
			record.points += data.skills[skill].cost * record.skills[skill]
		record.skills.clear()
		GameState._refresh_specialization()
		rebuild())
	_button(row, "Unlock implemented", func():
		if GameState.switch_specialization(data.id, true).is_empty():
			record.level = data.maximum_level
			for skill in data.skills:
				if data.skills[skill].available:
					record.skills[skill] = data.skills[skill].get("max_rank", 1)
			GameState._refresh_specialization()
		rebuild())
	var effects: Dictionary = {}
	for node in data.skills.values():
		if node.available:
			effects.merge(node.effects, true)
	_label("Active modifiers %s\nSelected tree effects %s" % [GameState.mastery.modifiers(), effects])

func _label(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)

func _button(parent: Control, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	parent.add_child(button)
	return button
