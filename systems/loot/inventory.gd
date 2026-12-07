class_name ValLootInventory
extends RefCounted

signal changed
signal item_collected(item: Dictionary)
var gold := 0
var capacity := 24
var items: Array[Dictionary] = []
var equipped := {}
var claimed := {}

const MAX_GOLD := 1_000_000_000
const MAX_QUANTITY := 100_000
var fortune_slot := {}

func can_change_gold(delta: int) -> bool:
	return delta >= -gold and delta <= MAX_GOLD - gold

func change_gold(delta: int, notify := true) -> bool:
	if not can_change_gold(delta):
		return false
	gold += delta
	if notify:
		changed.emit()
	return true

func add(item: Dictionary, gold_cost := 0) -> bool:
	var uid: String = item.get("uid", "")
	var kind: String = item.get("kind", "")
	var id: String = item.get("id", "")
	var quantity: Variant = item.get("amount", 1)
	if uid.is_empty() or kind.is_empty() or claimed.has(uid) or not quantity is int \
			or quantity <= 0 or quantity > MAX_QUANTITY or gold_cost < 0 or gold_cost > gold:
		return false
	var delta: int = quantity - gold_cost if kind == "gold" else -gold_cost
	if not can_change_gold(delta):
		return false
	if kind != "gold":
		if kind in ["knot", "equipment", "unique", "quest"]:
			if quantity != 1 or items.size() >= capacity:
				return false
			items.append(item.duplicate(true))
		else:
			var definition: Dictionary = ValTreasurePool.CATALOG.definitions.get(id, {})
			var limit := clampi(definition.get("stack_limit", MAX_QUANTITY), 1, MAX_QUANTITY)
			var available := maxi(0, capacity - items.size()) * limit
			for stack in items:
				if stack.get("id") == id and stack.kind == kind and stack.get("protected", false) == item.get("protected", false) \
						and not stack.get("locked", false):
					available += maxi(0, limit - int(stack.amount))
			if available < quantity:
				return false
			var remaining: int = quantity
			for stack in items:
				if stack.get("id") != id or stack.kind != kind or stack.get("locked", false) \
						or stack.get("protected", false) != item.get("protected", false):
					continue
				var transfer := mini(remaining, maxi(0, limit - int(stack.amount)))
				stack.amount += transfer
				remaining -= transfer
			var part := 0
			while remaining > 0:
				var stack := item.duplicate(true)
				stack.uid = uid if part == 0 else "%s/stack/%d" % [uid, part]
				stack.amount = mini(limit, remaining)
				items.append(stack)
				remaining -= stack.amount
				part += 1
	change_gold(delta, false)
	claimed[uid] = true
	changed.emit()
	item_collected.emit(item)
	return true

func sell_units(uid: String, quantity: int, unit_price: int, notify := true) -> bool:
	var index := index_of(uid)
	if index < 0 or quantity <= 0 or quantity > MAX_QUANTITY or unit_price <= 0 or unit_price > MAX_GOLD:
		return false
	var item := items[index]
	if not _can_remove(item) or quantity > item.get("amount", 1) or not change_gold(quantity * unit_price, false):
		return false
	if quantity == item.get("amount", 1):
		items.remove_at(index)
	else:
		item.amount -= quantity
	if notify:
		changed.emit()
	return true

func set_fortune(uid: String) -> bool:
	var index := index_of(uid)
	if index < 0 or items[index].kind != "fortune" or not _can_remove(items[index]):
		return false
	var item := items[index]
	if not _return_fortune(uid if item.amount == 1 else ""):
		return false
	fortune_slot = item.duplicate(true)
	fortune_slot.amount = 1
	item.amount -= 1
	if item.amount == 0:
		items.erase(item)
	changed.emit()
	return true

func _return_fortune(freeing_uid := "") -> bool:
	if fortune_slot.is_empty():
		return true
	for item in items:
		if item.uid != freeing_uid and item.kind == "fortune" and item.id == fortune_slot.id \
				and not item.get("locked", false) and item.amount < ValTreasurePool.CATALOG.definitions[item.id].stack_limit:
			item.amount += 1
			fortune_slot = {}
			return true
	if items.size() >= capacity and freeing_uid.is_empty():
		return false
	var returned := fortune_slot.duplicate()
	if index_of(returned.uid) >= 0:
		var suffix := 0
		while index_of("%s/returned/%d" % [returned.uid, suffix]) >= 0:
			suffix += 1
		returned.uid = "%s/returned/%d" % [returned.uid, suffix]
	items.append(returned)
	fortune_slot = {}
	return true

func clear_fortune() -> bool:
	if not _return_fortune():
		return false
	changed.emit()
	return true

func take_fortune(effect: String) -> Dictionary:
	var definition: Dictionary = ValTreasurePool.CATALOG.definitions.get(fortune_slot.get("id", ""), {})
	if definition.get("effect") != effect:
		return {}
	fortune_slot = {}
	changed.emit()
	return definition

func index_of(uid: String) -> int:
	for index in items.size():
		if items[index].uid == uid:
			return index
	return -1

func equip(uid: String, player_class: String, level := 1) -> bool:
	var index := index_of(uid)
	if index < 0 or items[index].kind != "equipment":
		return false
	var item := items[index]
	var definition: Dictionary = ValLootService.CATALOG.equipment.get(item.id, {})
	if definition.is_empty() or level < definition.get("minimum_level", 1) or (not definition.classes.is_empty() and player_class not in definition.classes):
		return false
	equipped[definition.slot] = uid
	changed.emit()
	return true

func unequip(slot: String) -> void:
	equipped.erase(slot)
	changed.emit()

func equipment_for(player_class: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for uid in equipped.values():
		var index := index_of(uid)
		if index < 0:
			continue
		var definition: Dictionary = ValLootService.CATALOG.equipment.get(items[index].id, {})
		if not definition.is_empty() and (definition.classes.is_empty() or player_class in definition.classes):
			result.append(items[index])
	return result

func sell(uid: String) -> bool:
	var index := index_of(uid)
	if index < 0:
		return false
	var price := _sale_price(items[index])
	if price == 0:
		return false
	return sell_units(uid, 1, price)

func sale_quote() -> Dictionary:
	var prices := {}
	for item in items:
		var price := _sale_price(item)
		if price > 0:
			prices[item.uid] = price
	return prices

func sell_all(quoted_prices: Dictionary) -> bool:
	if quoted_prices.is_empty() or quoted_prices != sale_quote():
		return false
	var total := 0
	for price in quoted_prices.values():
		total += int(price)
	if not change_gold(total, false):
		return false
	for index in range(items.size() - 1, -1, -1):
		var uid: String = items[index].uid
		if quoted_prices.has(uid):
			items.remove_at(index)
	changed.emit()
	return true

func _sale_price(item: Dictionary) -> int:
	if item.kind != "equipment" or not _can_remove(item):
		return 0
	return maxi(1, ValLootService.CATALOG.rarity(item.rarity).get("cost", 7) / 2)

func can_discard(uid: String) -> bool:
	var index := index_of(uid)
	return index >= 0 and _can_remove(items[index])

func discard(uid: String) -> bool:
	var index := index_of(uid)
	if index < 0 or not _can_remove(items[index]):
		return false
	items.remove_at(index)
	# Keep the claim so discarded loot cannot reappear after revisiting its source.
	changed.emit()
	return true

func _can_remove(item: Dictionary) -> bool:
	return item.kind != "quest" and not item.get("protected", false) \
		and not item.get("locked", false) and item.uid not in equipped.values()

func toggle_lock(uid: String) -> void:
	var index := index_of(uid)
	if index >= 0:
		items[index]["locked"] = not items[index].get("locked", false)
		changed.emit()

func consume_one(id: String) -> bool:
	for index in items.size():
		if items[index].get("id") == id and items[index].kind == "consumable":
			items[index].amount -= 1
			if items[index].amount <= 0:
				items.remove_at(index)
			changed.emit()
			return true
	return false

func snapshot() -> Dictionary:
	return {"gold": gold, "items": items, "equipped": equipped, "claimed": claimed, "fortune_slot": fortune_slot}.duplicate(true)

func restore(data: Dictionary) -> void:
	gold = clampi(data.get("gold", 0), 0, MAX_GOLD)
	fortune_slot = data.get("fortune_slot", {}).duplicate(true)
	items.assign(data.get("items", []).duplicate(true))
	equipped = data.get("equipped", {}).duplicate(true)
	claimed = data.get("claimed", {}).duplicate(true)
	changed.emit()
