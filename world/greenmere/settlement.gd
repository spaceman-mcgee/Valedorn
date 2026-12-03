extends Node2D

const PLAYER = preload("res://world/class_entry/class_entry.tscn")
@export var dirt_palette: TileSet = preload("res://assets/tiles/greenmere/grass_dirt.tres")
@export var cobble_palette: TileSet = preload("res://assets/tiles/greenmere/grass_cobblestone.tres")
@export var npc: ValNpcProfile
@export var interaction_range := 65.0
var player_entry: Node2D
var dialog: AcceptDialog
var actions: VBoxContainer

func _ready() -> void:
	_paint_greenmere()
	player_entry = PLAYER.instantiate()
	var markers := {"road": $Road, "loom": $Loom}
	var spawn: Marker2D = markers.get(GameState.location.get("spawn"), $Arrival)
	player_entry.position = spawn.position
	player_entry.player_changed.connect($HUD.bind_player)
	add_child(player_entry)
	dialog = AcceptDialog.new()
	dialog.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	dialog.min_size = Vector2i(470, 280)
	dialog.confirmed.connect(_close)
	dialog.canceled.connect(_close)
	add_child(dialog)
	actions = VBoxContainer.new()
	dialog.add_child(actions)

func _process(_delta: float) -> void:
	if _near($Scout):
		$HUD/Notice.text = "E · Speak with " + npc.display_name
	elif _near($Road):
		$HUD/Notice.text = "E · Leave for Greenmere Road"
	elif _near($Loom):
		$HUD/Notice.text = "E · Visit Loose Ends"
	else:
		$HUD/Notice.text = "Greenmere · Follow signs to Scout Rowan, the road, or Loose Ends"

func _near(point: Node2D) -> bool:
	return player_entry.active_player.global_position.distance_to(point.global_position) <= interaction_range

func _close() -> void:
	dialog.hide()
	get_tree().paused = false

func _show_dialog() -> void:
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()
	dialog.title = npc.display_name
	var points: int = GameState.reputation.get(npc.settlement, 0)
	var text := Label.new()
	text.custom_minimum_size.x = 430
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var greeting := npc.trusted_greeting if points >= GameState.REPUTATION.discount_threshold else npc.greeting
	text.text = greeting + "\nRelationship: " + GameState.REPUTATION.relationship(points)
	actions.add_child(text)
	if npc.portrait != null:
		var portrait := TextureRect.new()
		portrait.texture = npc.portrait
		actions.add_child(portrait)
	for id in npc.quest_ids:
		var definition: Dictionary = GameState.QUEST_BOOK.definitions[id]
		if not GameState.quests.has(id):
			_choice("Accept: " + definition.name, _accept.bind(id))
		elif GameState.QUEST_BOOK.ready_to_turn_in(GameState, id):
			_choice("Complete: " + definition.name, _turn_in.bind(id))
	var cost := GameState.REPUTATION.price(npc.base_tonic_price, points)
	_choice("Buy Healing Tonic · %d gold" % cost, _buy_tonic.bind(cost))
	dialog.popup_centered()
	get_tree().paused = true

func _choice(title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	actions.add_child(button)

func _accept(id: String) -> void:
	if GameState.QUEST_BOOK.accept(GameState, id):
		GameState.autosave()
		_show_dialog()

func _turn_in(id: String) -> void:
	if GameState.QUEST_BOOK.turn_in(GameState, id):
		_show_dialog()

func _buy_tonic(cost: int) -> void:
	var inventory: ValLootInventory = GameState.loot_inventory
	if inventory.gold < cost:
		dialog.title = npc.display_name + " · Not enough gold"
		return
	if not inventory.add({"uid": "merchant/%d" % randi(), "kind": "consumable", "id": "tonic", "name": "Healing Tonic", "amount": 1, "origin": "Greenmere", "protected": false}):
		dialog.title = npc.display_name + " · Inventory full"
		return
	inventory.gold -= cost
	inventory.changed.emit()
	dialog.title = npc.display_name + " · Tonic purchased"

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or event.keycode != KEY_E:
		return
	if _near($Scout):
		GameState.game_event.emit("speak", {"id": npc.id})
		_show_dialog()
	elif _near($Road):
		GameState.travel_to(GameState.TRAVEL, "A")
	elif _near($Loom):
		GameState.travel_to(GameState.SHOP)


func _paint_greenmere() -> void:
	var lawn := {}
	ValGroundPainter.fill_rect(lawn, Rect2i(-23, -14, 46, 28), 0)
	var plaza := {}
	ValGroundPainter.fill_rect(plaza, Rect2i(-9, -5, 18, 10), 1)
	ValGroundPainter.fill_rect(plaza, Rect2i(-12, -2, 24, 4), 1)
	ValGroundPainter.fill_rect(plaza, Rect2i(-2, 5, 4, 3), 1)
	ValGroundPainter.fill_rect(lawn, Rect2i(12, -1, 11, 2), 1)
	ValGroundPainter.fill_rect(lawn, Rect2i(-2, 8, 4, 6), 1)
	for cell in plaza:
		lawn.erase(cell)
	var grass := ValGroundPainter.new()
	var stone := ValGroundPainter.new()
	for layer in [grass, stone]:
		layer.z_index = -2
		add_child(layer)
	$Square.z_index = -3
	grass.paint(dirt_palette, lawn, 7)
	stone.paint(cobble_palette, plaza, 7)
