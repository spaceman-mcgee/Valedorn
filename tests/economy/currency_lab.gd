extends Node2D

@onready var drops: ValWorldLoot = $Drops
@onready var report: Label = $HUD/Report
var wallet: ValLootInventory
var conversation: ValConversation
const BANKER := preload("res://data/dialogue/greenmere_banker.tres")
var count := 0
var merchant := ValMarket.new()
var market_state := {}

func _ready() -> void:
	if not OS.is_debug_build() or GameState.active_slot > 0:
		queue_free()
		return
	wallet = GameState.loot_inventory
	merchant.id = "currency_lab"
	merchant.goods = {
		"feather": {"stock": 7, "ask_coins": {"bronze": 14}},
		"timber": {"stock": 7, "ask_coins": {"silver": 7}},
		"last_breath": {"stock": 7, "ask_coins": {"gold": 20}},
		"fates_favor": {"stock": 7, "ask_coins": {"gold": 3, "silver": 5}}
	}
	conversation = ValConversation.new()
	add_child(conversation)
	var row := ValWalletRow.new()
	row.position = Vector2(16, 12)
	$HUD.add_child(row)
	row.bind(wallet)
	report.text = "Currency lab · Walk over coins or press G for manual pickups\n" \
		+ "F1 Bronze · F2 Silver · F3 Gold · C open test chest · E exchange\n" \
		+ "F6 grant 2000 Bronze · F7 reset balances · F8 coin scale · F9 sample 70,000 rolls\n" \
		+ "7 buy for 14 Bronze · 8 buy for 7 Silver · 9 buy for 20 Gold · 0 buy for 3 Gold + 5 Silver"

func _unhandled_key_input(event: InputEvent) -> void:
	if wallet == null or not event is InputEventKey or not event.pressed or event.echo:
		return
	var point: Vector2 = $ClassEntry.active_player.global_position + Vector2(80, 0)
	match event.keycode:
		KEY_F1, KEY_F2, KEY_F3:
			var id: String = ["bronze", "silver", "gold"][event.keycode - KEY_F1]
			drops.scatter([ValTreasurePool.CATALOG.item(id, 7, _id(), "Currency Lab")], point)
		KEY_C:
			drops.rewards(ValWorldLoot.CHEST_TABLE, $TestChest.global_position, "Currency Lab", 1, _id(), count)
		KEY_E:
			conversation.begin(BANKER.dialogue_file, "start", {"name": BANKER.display_name}, BANKER)
		KEY_F6:
			wallet.change_coins({"bronze": 2000})
		KEY_F7:
			wallet.change_coins({"gold": -wallet.gold, "silver": -wallet.silver, "bronze": -wallet.bronze})
		KEY_F8:
			drops.coin_world_scale = 1.0 if drops.coin_world_scale < 1.0 else 0.5
			$HUD/Result.text = "New physical coin scale: %.1f" % drops.coin_world_scale
		KEY_F9:
			var random := RandomNumberGenerator.new()
			random.seed = 721
			var totals := {"bronze": 0, "silver": 0, "gold": 0}
			for index in 70000:
				totals[ValCoins.denomination(random)] += 1
			$HUD/Result.text = str(totals)
		KEY_7, KEY_8, KEY_9, KEY_0:
			var goods := {KEY_7: "feather", KEY_8: "timber", KEY_9: "last_breath", KEY_0: "fates_favor"}
			var id: String = goods[event.keycode]
			var record := merchant.record(market_state, 0)
			var cost: String = merchant.quote(id, record, false).ask_text
			var bought := merchant.buy(wallet, id, record, false)
			$HUD/Result.text = ("Purchased for " if bought else "Purchase failed. Requires ") + cost

func _id() -> String:
	count += 1
	return "currency_lab/%d" % count
