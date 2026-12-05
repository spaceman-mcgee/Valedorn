class_name ValLootInventory
extends RefCounted

signal changed
signal item_collected(item: Dictionary)
var gold := 0
var capacity := 24
var items: Array[Dictionary] = []
var equipped := {}
var claimed := {}

func add(item: Dictionary) -> bool:
	if item.is_empty() or claimed.has(item.uid):
		return false
	if item.kind == "gold":
		gold += item.amount
	else:
		var stack := -1
		if item.kind not in ["knot", "equipment", "unique", "quest"]:
			for index in items.size():
				if items[index].get("id") == item.id and items[index].kind == item.kind:
					stack = index
					break
		if stack >= 0:
			items[stack].amount += item.amount
		elif items.size() < capacity:
			items.append(item.duplicate(true))
		else:
			return false
	claimed[item.uid] = true
	changed.emit()
	item_collected.emit(item)
	return true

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
	gold += price
	items.remove_at(index)
	changed.emit()
	return true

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
	for index in range(items.size() - 1, -1, -1):
		var uid: String = items[index].uid
		if quoted_prices.has(uid):
			gold += int(quoted_prices[uid])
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
	return {"gold": gold, "items": items, "equipped": equipped, "claimed": claimed}.duplicate(true)

func restore(data: Dictionary) -> void:
	gold = data.get("gold", 0)
	items.assign(data.get("items", []))
	equipped = data.get("equipped", {}).duplicate(true)
	claimed = data.get("claimed", {}).duplicate(true)
	changed.emit()
