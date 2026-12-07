extends CanvasLayer

var inventory: ValLootInventory
var panel: PanelContainer
var contents: VBoxContainer
var gold_label: Label
var fortune_button: Button
var fortune_label: Label
var quest_treasure_button: Button
var item_list: ItemList
var details: RichTextLabel
var choices: OptionButton
var controls: HBoxContainer
var message: Label
var reveal: Label
var animation: Tween
var service_open := false
var selection := ""
var npc_title := ""
var dialogue := ""
var debug_open := false
var item_filter: OptionButton
var item_order: OptionButton
var discard_button: Button
var discard_dialog: ConfirmationDialog
var discard_uid := ""
var sell_all_button: Button
var sell_all_dialog: ConfirmationDialog
var quoted_prices := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	inventory = GameState.loot_inventory
	panel = PanelContainer.new()
	panel.position = Vector2(96, 32)
	panel.size = Vector2(768, 472)
	add_child(panel)
	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 14)
	panel.add_child(margin)
	contents = VBoxContainer.new()
	margin.add_child(contents)
	gold_label = Label.new()
	var balance := HBoxContainer.new()
	contents.add_child(balance)
	var coin_icon := ValTreasurePool.CATALOG.texture("gold")
	if coin_icon != null:
		var coin := TextureRect.new()
		coin.texture = coin_icon
		coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		balance.add_child(coin)
	balance.add_child(gold_label)
	var fortune_row := HBoxContainer.new()
	contents.add_child(fortune_row)
	fortune_label = Label.new()
	fortune_row.add_child(fortune_label)
	fortune_button = Button.new()
	fortune_button.text = "Equip selected"
	fortune_button.pressed.connect(func():
		if inventory.set_fortune(selection):
			GameState.autosave()
			message.text = "Fortune item equipped."
		else:
			message.text = "Cannot equip that item.")
	fortune_row.add_child(fortune_button)
	var return_button := Button.new()
	return_button.text = "Return to bag"
	return_button.pressed.connect(func():
		if inventory.clear_fortune():
			GameState.autosave()
			message.text = "Fortune slot cleared."
		else:
			message.text = "Make room in your bag first.")
	fortune_row.add_child(return_button)
	quest_treasure_button = Button.new()
	quest_treasure_button.text = "Claim quest treasure"
	quest_treasure_button.pressed.connect(_claim_quest_treasure)
	fortune_row.add_child(quest_treasure_button)
	var filters := HBoxContainer.new()
	contents.add_child(filters)
	item_filter = OptionButton.new()
	item_order = OptionButton.new()
	for title in ["All items", "Equipment", "Fateknots", "Materials", "Consumables", "Quest / unique", "Treasures"]:
		item_filter.add_item(title)
	for title in ["Name", "Rarity", "Category", "Level", "Value"]:
		item_order.add_item(title)
	item_filter.item_selected.connect(func(_index: int): _refresh())
	item_order.item_selected.connect(func(_index: int): _refresh())
	filters.add_child(item_filter)
	filters.add_child(item_order)
	discard_button = Button.new()
	discard_button.text = "Discard"
	discard_button.tooltip_text = "Select an unequipped, unlocked item to discard. Quest and protected items are kept."
	discard_button.pressed.connect(_offer_discard)
	filters.add_child(discard_button)
	discard_dialog = ConfirmationDialog.new()
	discard_dialog.title = "Discard item?"
	discard_dialog.ok_button_text = "Discard"
	discard_dialog.confirmed.connect(_confirm_discard)
	discard_dialog.canceled.connect(func(): discard_uid = "")
	panel.add_child(discard_dialog)
	sell_all_button = Button.new()
	sell_all_button.text = "Sell All Gear"
	sell_all_button.pressed.connect(_offer_sell_all)
	filters.add_child(sell_all_button)
	sell_all_dialog = ConfirmationDialog.new()
	sell_all_dialog.title = "Sell all spare equipment?"
	sell_all_dialog.ok_button_text = "Sell All Gear"
	sell_all_dialog.confirmed.connect(_confirm_sell_all)
	sell_all_dialog.canceled.connect(func(): quoted_prices.clear())
	panel.add_child(sell_all_dialog)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contents.add_child(row)
	item_list = ItemList.new()
	item_list.custom_minimum_size = Vector2(290, 270)
	row.add_child(item_list)
	item_list.item_selected.connect(_select)
	details = RichTextLabel.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)
	reveal = Label.new()
	reveal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reveal.pivot_offset = Vector2(13, 12)
	row.add_child(reveal)
	choices = OptionButton.new()
	choices.item_selected.connect(func(_index: int): _update_details())
	contents.add_child(choices)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contents.add_child(message)
	controls = HBoxContainer.new()
	contents.add_child(controls)
	_button("Equip / Unequip", _equip)
	_button("Unravel", _unravel)
	_button("Trust Fate (bulk)", _bulk)
	_button("Sell", _sell)
	_button("Skip reveal", _finish_reveal)
	_button("Close", close)
	_button("Lock / Unlock", func(): inventory.toggle_lock(selection))
	inventory.changed.connect(_refresh)
	panel.hide()

func _button(title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	controls.add_child(button)

func open_shop(title: String, text: String) -> void:
	npc_title = title
	dialogue = text
	_open(true)

func _open(shop: bool) -> void:
	service_open = shop
	message.text = dialogue if shop else "Select equipment to compare or equip it."
	panel.show()
	get_tree().paused = true
	_refresh()

func close() -> void:
	discard_dialog.hide()
	discard_uid = ""
	sell_all_dialog.hide()
	quoted_prices.clear()
	_finish_reveal()
	panel.hide()
	debug_open = false
	get_tree().paused = false

func _exit_tree() -> void:
	if is_instance_valid(panel) and panel.visible:
		get_tree().paused = false

func _refresh() -> void:
	if not panel.visible:
		return
	gold_label.text = "%s   ·   %d gold   ·   %d/%d items" % [
		npc_title if service_open else "Inventory", inventory.gold, inventory.items.size(), inventory.capacity]
	quest_treasure_button.visible = not GameState.economy.get("quest_treasure", {}).is_empty()
	fortune_label.text = "Fortune Slot · " + inventory.fortune_slot.get("name", "Empty")
	sell_all_button.visible = service_open
	sell_all_button.disabled = not service_open or inventory.sale_quote().is_empty()
	item_list.clear()
	var visible_items := inventory.items.filter(_matches_filter)
	visible_items.sort_custom(_sort_items)
	for item in visible_items:
		var prefix := "● " if item.uid in inventory.equipped.values() else ""
		if item.get("locked", false):
			prefix += "🔒 "
		var icon := ValTreasurePool.CATALOG.texture(item.get("id", ""))
		if item.kind == "equipment":
			icon = ValLootService.CATALOG.equipment.get(item.id, {}).get("icon") as Texture2D
		item_list.add_item(prefix + item.name + (" ×%d" % item.amount if item.has("amount") else ""), icon)
		var row := item_list.item_count - 1
		item_list.set_item_metadata(row, item.uid)
		item_list.set_item_tooltip(row, "%s · %s" % [item.kind.capitalize(), item.origin])
		item_list.set_item_custom_fg_color(row, Color(ValLootService.CATALOG.rarity(item.get("rarity", "")).get("color", "#ededed")))
		if item.uid == selection:
			item_list.select(row)
	_update_details()

func _claim_quest_treasure() -> void:
	var pending: Dictionary = GameState.economy.get("quest_treasure", {})
	for id in pending.keys():
		if inventory.claimed.has(pending[id].uid) or inventory.add(pending[id]):
			pending.erase(id)
	message.text = "Collected quest treasure." if pending.is_empty() else "Make space to collect quest treasure."
	_refresh()
	GameState.autosave()

func _matches_filter(item: Dictionary) -> bool:
	match item_filter.selected:
		1: return item.kind == "equipment"
		2: return item.kind == "knot"
		3: return item.kind in ["material", "harvest"]
		4: return item.kind in ["consumable", "fortune"]
		5: return item.kind in ["quest", "unique"]
		6: return item.kind == "treasure"
	return true

func _sort_items(a: Dictionary, b: Dictionary) -> bool:
	var first := ValLootService.CATALOG.rarity(a.get("rarity", ""))
	var second := ValLootService.CATALOG.rarity(b.get("rarity", ""))
	match item_order.selected:
		1, 4:
			if first.get("cost", 0) != second.get("cost", 0):
				return first.get("cost", 0) > second.get("cost", 0)
		2:
			if a.kind != b.kind:
				return a.kind < b.kind
		3:
			if a.get("level", 0) != b.get("level", 0):
				return a.get("level", 0) > b.get("level", 0)
	return a.name.naturalnocasecmp_to(b.name) < 0

func _select(index: int) -> void:
	selection = item_list.get_item_metadata(index)
	choices.clear()
	_update_details()

func _update_details() -> void:
	discard_button.disabled = not inventory.can_discard(selection) or item_list.get_selected_items().is_empty()
	var index := inventory.index_of(selection)
	choices.visible = false
	fortune_button.disabled = index < 0 or inventory.items[index].kind != "fortune"
	controls.get_child(1).disabled = true
	controls.get_child(2).disabled = not service_open
	controls.get_child(3).disabled = not service_open
	if index < 0:
		details.text = ""
		return
	var item := inventory.items[index]
	var description := "%s\nOrigin: %s" % [item.name, item.origin]
	if item.kind in ["knot", "equipment"]:
		description += "\n%s · Item level %d" % [item.rarity.capitalize(), item.level]
		if item.perfect:
			description += "\nPerfect alignment · maximum rolled attributes"
	if item.kind in ["treasure", "fortune", "material"]:
		description += "\n" + item.get("description", "")
	if item.kind == "knot":
		description += "\n" + item.description
		if service_open:
			controls.get_child(1).disabled = false
			var previous := maxi(0, choices.selected)
			choices.clear()
			choices.add_item("Trust Fate · %d gold" % ValFateweaverService.price(item))
			choices.set_item_metadata(0, "")
			for category: String in item.categories:
				if ValLootService.CATALOG.eligible(item.pool, item.rarity, [category]).is_empty():
					continue
				choices.add_item("Guide Fate: %s · %d gold" % [category, ValFateweaverService.price(item, category)])
				choices.set_item_metadata(choices.item_count - 1, category)
			choices.select(mini(previous, choices.item_count - 1))
			choices.show()
	elif item.kind == "equipment":
		var definition: Dictionary = ValLootService.CATALOG.equipment[item.id]
		var equipped_uid: String = inventory.equipped.get(definition.slot, "")
		var equipped_index := inventory.index_of(equipped_uid)
		description += "\nClasses: %s · Requires Lv %d" % [definition.classes if not definition.classes.is_empty() else "Any", definition.get("minimum_level", 1)]
		description += "\n%s · %s\n%s\nBase %s\nRolled %s\nTraits %s" % [
			definition.category, definition.slot, definition.description, item.stats, item.attributes, item.effects]
		if equipped_index >= 0:
			var equipped := inventory.items[equipped_index]
			description += "\nEquipped: %s\nBase %s · Rolled %s" % [equipped.name, equipped.stats, equipped.attributes]
	if debug_open:
		description += "\nID %s\nSeed %s\nPool %s" % [item.uid, item.get("seed", "—"), item.get("pool", "—")]
	details.text = description

func _equip() -> void:
	var index := inventory.index_of(selection)
	if index < 0 or inventory.items[index].kind != "equipment":
		return
	var slot: String = ValLootService.CATALOG.equipment[inventory.items[index].id].slot
	if inventory.equipped.get(slot) == selection:
		inventory.unequip(slot)
		message.text = "Unequipped."
	elif inventory.equip(selection, GameState.active_equipment_class, GameState.active_player.get_node("Progression").level):
		message.text = "Equipped."
	else:
		message.text = "This equipment is incompatible with your class."

func _unravel() -> void:
	if not service_open or choices.selected < 0:
		return
	var outcome := ValFateweaverService.unravel(inventory, selection, choices.get_item_metadata(choices.selected))
	if outcome.has("error"):
		message.text = outcome.error
		return
	GameState.record_gear(outcome)
	GameState.autosave()
	selection = outcome.uid
	_refresh()
	_animate_reveal(outcome)

func _bulk() -> void:
	if not service_open:
		return
	var outcomes := ValFateweaverService.bulk(inventory)
	var names: PackedStringArray = []
	for item in outcomes:
		names.append(item.name)
		GameState.record_gear(item)
	message.text = "Received " + ", ".join(names) if not names.is_empty() else "No affordable Fateknots."
	if not outcomes.is_empty():
		GameState.autosave()
		selection = outcomes.back().uid
		_refresh()

func _sell() -> void:
	if service_open:
		message.text = "Sold." if inventory.sell(selection) else "Only unequipped, unlocked, unprotected gear can be sold."

func _offer_discard() -> void:
	if not panel.visible or not inventory.can_discard(selection):
		return
	discard_uid = selection
	var item := inventory.items[inventory.index_of(discard_uid)]
	var label: String = item.name
	if item.get("amount", 1) > 1:
		label += " ×%d (whole stack)" % item.amount
	discard_dialog.dialog_text = "Permanently discard %s to free an inventory slot?" % label
	discard_dialog.popup_centered()

func _confirm_discard() -> void:
	if not panel.visible or discard_uid.is_empty():
		return
	message.text = "Discarded. One inventory slot is free." if inventory.discard(discard_uid) else "That item can no longer be discarded."
	discard_uid = ""

func _offer_sell_all() -> void:
	if not service_open:
		return
	quoted_prices = inventory.sale_quote()
	if quoted_prices.is_empty():
		return
	sell_all_dialog.dialog_text = "Sell %d pieces of spare equipment for %d gold? This includes gear hidden by filters." % [
		quoted_prices.size(), _quoted_gold()]
	sell_all_dialog.popup_centered()

func _confirm_sell_all() -> void:
	if not service_open or not panel.visible:
		return
	var count := quoted_prices.size()
	var proceeds := _quoted_gold()
	if inventory.sell_all(quoted_prices):
		message.text = "Sold %d pieces of equipment for %d gold." % [count, proceeds]
	else:
		message.text = "Your sale quote changed. Select Sell All Gear again."
	quoted_prices.clear()

func _quoted_gold() -> int:
	var total := 0
	for price in quoted_prices.values():
		total += int(price)
	return total

func _animate_reveal(item: Dictionary) -> void:
	_finish_reveal()
	message.text = "The threads begin to unravel…"
	reveal.text = "◇"
	reveal.modulate = Color(ValLootService.CATALOG.rarity(item.rarity).color)
	details.visible = false
	animation = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	animation.tween_property(reveal, "rotation", TAU, 0.55)
	animation.tween_callback(func(): reveal.text = "✦")
	animation.tween_interval(0.25)
	animation.tween_callback(func():
		_finish_reveal()
		message.text = "%s revealed. Equipment is in your inventory." % item.name)

func _finish_reveal() -> void:
	if animation != null and animation.is_valid():
		animation.kill()
	reveal.rotation = 0
	reveal.text = ""
	details.show()

func _input(event: InputEvent) -> void:
	if get_tree().paused and not panel.visible:
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_I:
		if panel.visible:
			close()
		else:
			_open(false)
		get_viewport().set_input_as_handled()
	elif panel.visible and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F5:
		var status := GameState.save_playtest()
		if panel.visible:
			message.text = "Saved." if status == OK else "Create a character before saving."
	elif OS.is_debug_build() and event.keycode == KEY_F11:
		if not panel.visible:
			_open(false)
		debug_open = not debug_open
		message.text = "Debug: 0–9 knot tier · P Perfect · O gold · B full bag · Z empty gold · M odds · H physical gear"
		_update_details()
	elif debug_open:
		_debug_key(event.keycode)

func _debug_key(key: int) -> void:
	# Debug supplies use the same generator and inventory rules as gameplay.
	var uid := "debug/%d" % randi()
	if key >= KEY_0 and key - KEY_0 < ValLootService.CATALOG.rarities.size():
		var tier: String = ValLootService.CATALOG.rarities[key - KEY_0].id
		_debug_drop(ValLootService.make_knot(ValWorldLoot.CHEST_TABLE, tier, "Woodland", 7, uid, randi(), false))
	match key:
		KEY_P:
			_debug_drop(ValLootService.make_knot(ValWorldLoot.CHEST_TABLE, "rare", "Woodland", 7, uid, randi(), true))
		KEY_H:
			_debug_drop(ValLootService.realize(ValLootService.make_knot(ValWorldLoot.CHEST_TABLE,
				"rare", "Woodland", 7, uid, randi(), false)))
		KEY_O:
			inventory.change_gold(147)
		KEY_Z:
			inventory.change_gold(-inventory.gold)
		KEY_B:
			inventory.capacity = inventory.items.size() if inventory.capacity == 24 else 24
		KEY_M:
			var random := RandomNumberGenerator.new()
			random.seed = 7007
			var counts := {}
			for index in 20000:
				var tier := ValLootService.pick_rarity(random, "woodland")
				counts[tier] = counts.get(tier, 0) + 1
			var untouched := 1.0
			var lines: PackedStringArray = []
			for tier in ValLootService.CATALOG.rarities:
				var chance: float = float(tier.chance.x) / tier.chance.y
				lines.append("%s: %d/%d conditional · %.2f%% effective · %.2f%% observed" % [
					tier.id, tier.chance.x, tier.chance.y, 100.0 * untouched * chance, counts.get(tier.id, 0) / 200.0])
				untouched *= 1.0 - chance
			details.text = "\n".join(lines)
			return
	_refresh()

func _debug_drop(item: Dictionary) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	for child in get_tree().current_scene.get_children():
		if child is ValWorldLoot:
			child.scatter([item], player.global_position, 32.0, true)
			message.text = "Close inventory and press G near the debug drop."
			return
