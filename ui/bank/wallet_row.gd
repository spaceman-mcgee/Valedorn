class_name ValWalletRow
extends HBoxContainer

var amounts := {}
var wallet: ValLootInventory

func bind(inventory: ValLootInventory, icon_size := 24) -> void:
	wallet = inventory
	for id in ValCoins.IDS:
		var icon := TextureRect.new()
		icon.texture = ValTreasurePool.CATALOG.texture(id)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2.ONE * icon_size
		icon.tooltip_text = id.capitalize()
		add_child(icon)
		var label := Label.new()
		label.tooltip_text = id.capitalize()
		label.add_theme_constant_override("outline_size", 4)
		label.add_theme_color_override("font_outline_color", Color("#10151b"))
		add_child(label)
		amounts[id] = label
	refresh_amounts()
	inventory.changed.connect(refresh_amounts)

func refresh_amounts() -> void:
	for id in amounts:
		amounts[id].text = str(wallet.balance(id))
