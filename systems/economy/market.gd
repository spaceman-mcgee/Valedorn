class_name ValMarket
extends Resource

@export var id := ""
@export var region := "Greenmere"
@export var culture := "human"
@export var goods: Dictionary
@export_range(1, 120) var interval := 7
@export_range(0, 100000) var budget := 98
@export_range(1.0, 10.0) var ask_margin := 1.3
@export_range(0.01, 1.0) var bid_margin := 0.7
@export_range(0.0, 1.0) var trusted_discount := 0.07
@export_range(0.0, 1.0) var saturation := 0.07

func record(markets: Dictionary, day: int) -> Dictionary:
	var cycle := floori(float(day) / maxi(1, interval))
	var data: Dictionary = markets.get(id, {})
	if data.get("cycle", -1) != cycle:
		data = {"cycle": cycle, "stock": {}, "sold_to": {}, "budget": budget, "sequence": 0}
		for item_id in goods:
			data.stock[item_id] = goods[item_id].get("stock", 0)
		markets[id] = data
	return data

func quote(item_id: String, data: Dictionary, trusted: bool) -> Dictionary:
	var definition: Dictionary = ValTreasurePool.CATALOG.definitions.get(item_id, {})
	if definition.is_empty() or not goods.has(item_id):
		return {}
	var good: Dictionary = goods[item_id]
	var units: int = data.sold_to.get(item_id, 0)
	var base: float = definition.value * good.get("value", 1.0) * definition.culture.get(culture, 1.0) \
		* definition.regions.get(region, 1.0)
	var ask := clampi(ceili(base * ask_margin * (1.0 - trusted_discount if trusted else 1.0)), 2, 100000)
	var bid := clampi(floori(base * bid_margin * maxf(0.0, 1.0 - units * saturation)), 1, ask - 1)
	var ask_coins: Dictionary = good.get("ask_coins", {"gold": ask})
	var bid_coins: Dictionary = good.get("bid_coins", {"gold": bid})
	var cost := ValCoins.bronze_value(bid_coins)
	return {"ask": ask, "bid": bid, "ask_coins": ask_coins, "bid_coins": bid_coins,
		"ask_text": ValCoins.describe(ask_coins), "bid_text": ValCoins.describe(bid_coins),
		"stock": data.stock.get(item_id, 0),
		"buy": definition.buyable and not ask_coins.is_empty() and data.stock.get(item_id, 0) > 0,
		"sell": definition.sellable and units < good.get("demand", 7) and cost > 0
			and cost < ValCoins.bronze_value(ask_coins) and data.get("budget_bronze", data.budget * 100) >= cost}

func buy(inventory: ValLootInventory, item_id: String, data: Dictionary, trusted: bool) -> bool:
	var offer := quote(item_id, data, trusted)
	if not offer.get("buy", false):
		return false
	var uid := "market/%s/%d/%d" % [id, data.cycle, data.sequence]
	if not inventory.add(ValTreasurePool.CATALOG.item(item_id, 1, uid, region), offer.ask_coins):
		return false
	data.stock[item_id] -= 1
	data.sequence += 1
	return true

func sell(inventory: ValLootInventory, uid: String, data: Dictionary, trusted: bool) -> bool:
	var index := inventory.index_of(uid)
	if index < 0:
		return false
	var item_id: String = inventory.items[index].get("id", "")
	var offer := quote(item_id, data, trusted)
	if not offer.get("sell", false) or not inventory.sell_units(uid, 1, offer.bid_coins, false):
		return false
	data.budget_bronze = data.get("budget_bronze", data.budget * 100) - ValCoins.bronze_value(offer.bid_coins)
	data.budget = int(data.budget_bronze / 100)
	data.sold_to[item_id] = data.sold_to.get(item_id, 0) + 1
	inventory.changed.emit()
	return true
