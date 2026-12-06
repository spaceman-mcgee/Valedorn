extends AcceptDialog

var town: Node2D
var options: VBoxContainer
var summary: Label
var current_target := -1
var selected := 0
var profiles: Array[ValPopulationProfile]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	title = "Population and dialogue lab"
	min_size = Vector2i(555, 470)
	ok_button_text = "Close"
	confirmed.connect(close)
	canceled.connect(close)
	options = VBoxContainer.new()
	add_child(options)
	var selector := OptionButton.new()
	for profile in profiles:
		selector.add_item(profile.region)
	selector.item_selected.connect(func(index: int):
		town.population.select_profile(profiles[index])
		town.population.refresh(-1, current_target)
		_update())
	options.add_child(selector)
	var size := OptionButton.new()
	for count in [10, 25, 50, 100]:
		size.add_item("%d NPCs" % count, count)
	size.item_selected.connect(func(_index: int):
		current_target = size.get_selected_id()
		town.population.refresh(-1, current_target)
		_update())
	options.add_child(size)
	_make_button("Generate profile defaults", func():
		current_target = -1
		town.population.refresh()
		_update())
	_make_button("Add one generated NPC", func():
		current_target = town.population.state.residents.size() + town.population.state.visitors.size() + 1
		town.population.refresh(-1, current_target)
		_update())
	_make_button("Refresh visitors", func():
		town.population.refresh(town.population.state.epoch + 1, current_target)
		_update())
	_make_button("Inspect next NPC", func():
		selected += 1
		_update())
	_make_button("Start selected conversation", func():
		var actor := _actor()
		if actor != null:
			close()
			town.speak(actor))
	_make_button("Toggle Trusted reputation", func():
		var region: String = town.population.profile.region
		var old: int = GameState.reputation.get(region, 0)
		GameState.reputation[region] = 0 if old > 0 else 14
		_update())
	_make_button("Cycle rank", func():
		GameState.rank_index = (GameState.rank_index + 1) % GameState.RULES.ranks.size()
		_update())
	_make_button("Toggle Warden flag", func():
		var flag := "boss:greenfold_warden"
		if GameState.achievements.has(flag):
			GameState.achievements.erase(flag)
		else:
			GameState.achievements[flag] = true
		_update())
	summary = Label.new()
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size.x = 510
	options.add_child(summary)

func _make_button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	options.add_child(button)

func _actor() -> ValAmbientNpc:
	var actors: Array = town.population.residents.values()
	return null if actors.is_empty() else actors[posmod(selected, actors.size())]

func open() -> void:
	if get_tree().paused:
		return
	_update()
	popup_centered()
	get_tree().paused = true

func close() -> void:
	hide()
	get_tree().paused = false

func _update() -> void:
	var actor := _actor()
	var pop: ValNpcPopulation = town.population
	var lines := PackedStringArray([
		"%d placed · %d active at last scan · last generation %.2f ms" % [
			pop.residents.size(), pop.active_count, pop.generation_usec / 1000.0],
		"%s · reputation %d · Warden defeated: %s" % [GameState.rank_definition().name,
			GameState.reputation.get(pop.profile.region, 0), GameState.achievements.has("boss:greenfold_warden")]
	])
	if actor != null:
		var id := actor.identity
		lines.append("%s · %s · %s · %s" % [id.name, id.occupation, id.personality, "Resident" if id.permanent else "Visitor"])
		lines.append("%s · seed %s" % [id.id, id.seed])
		lines.append("Outfit %s · held %s" % [id.appearance.get("id", "default"), id.appearance.get("held", "none")])
		lines.append("Appearance %s / %s / %s" % [id.appearance.get("skin_palette", "default"),
			id.appearance.get("hair_style", "default"), id.appearance.get("hair_color", "default")])
		lines.append("Pool %s · cue %s" % [pop.profile.rolodex.dialogue_file, id.dialogue])
	summary.text = "\n".join(lines)
