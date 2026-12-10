class_name ValBankDialog
extends AcceptDialog

var wallet: ValLootInventory
var direction := OptionButton.new()
var quantity := SpinBox.new()
var quote := Label.new()
var convert := Button.new()
var all_bronze := Button.new()
var all_silver := Button.new()
var owns_pause := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	title = "Greenmere Exchange"
	ok_button_text = "Close"
	min_size = Vector2i(420, 290)
	var content := VBoxContainer.new()
	add_child(content)
	var row := ValWalletRow.new()
	content.add_child(row)
	row.bind(wallet)
	direction.add_item("10 Bronze → 1 Silver")
	direction.add_item("10 Silver → 1 Gold")
	content.add_child(direction)
	quantity.min_value = 1
	quantity.max_value = 100000000
	quantity.step = 1
	content.add_child(quantity)
	content.add_child(quote)
	for button in [convert, all_bronze, all_silver]:
		content.add_child(button)
	convert.text = "Exchange selected quantity"
	all_bronze.text = "Exchange all eligible Bronze"
	all_silver.text = "Exchange all eligible Silver"
	convert.pressed.connect(func(): _exchange(direction.selected, int(quantity.value)))
	all_bronze.pressed.connect(func(): _exchange(0, _maximum(0)))
	all_silver.pressed.connect(func(): _exchange(1, _maximum(1)))
	direction.item_selected.connect(func(_index: int): _refresh())
	quantity.value_changed.connect(func(_value: float): _refresh())
	confirmed.connect(_release_pause)
	canceled.connect(_release_pause)
	close_requested.connect(_release_pause)
	wallet.changed.connect(_refresh)
	_refresh()

func open_bank() -> void:
	owns_pause = not get_tree().paused
	if owns_pause:
		get_tree().paused = true
	popup_centered()

func _release_pause() -> void:
	if owns_pause:
		get_tree().paused = false
		owns_pause = false

func _exit_tree() -> void:
	_release_pause()

func _source(index: int) -> String:
	return "bronze" if index == 0 else "silver"

func _target(index: int) -> String:
	return "silver" if index == 0 else "gold"

func _maximum(index: int) -> int:
	var input := _source(index)
	var output := _target(index)
	return mini(int(wallet.balance(input) / ValCoins.rate(input, output)),
		ValLootInventory.MAX_GOLD - wallet.balance(output))

func _exchange(index: int, units: int) -> void:
	if wallet.exchange(_source(index), _target(index), units):
		GameState.autosave()

func _refresh() -> void:
	var index := direction.selected
	var input := _source(index)
	var output := _target(index)
	var units := int(quantity.value)
	var remaining := wallet.balance(input) - ValCoins.rate(input, output) * units
	convert.disabled = units > _maximum(index) or units < 1
	all_bronze.disabled = _maximum(0) < 1
	all_silver.disabled = _maximum(1) < 1
	quote.text = "Receive %d %s · %d %s remaining" % [units, output.capitalize(), remaining, input.capitalize()] \
		if not convert.disabled else "Insufficient coins or receiving balance is full."
