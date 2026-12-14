class_name ValFateweaverService
extends RefCounted

static func price(knot: Dictionary, category := "") -> int:
	return ValLootService.CATALOG.rarity(knot.rarity).get("cost", 0) + (0 if category.is_empty() else ValLootService.CATALOG.guide_fee)

## In-place replacement needs one existing slot, even when the bag is full.
static func unravel(inventory: ValLootInventory, uid: String, category := "") -> Dictionary:
	var index := inventory.index_of(uid)
	if index < 0 or inventory.items[index].kind != "knot":
		return {"error": "Fateknot is no longer in your bag."}
	var knot := inventory.items[index]
	if knot.get("condition", "Fateweaver") != "Fateweaver":
		return {"error": "This knot has an unmet identification condition."}
	var cost := price(knot, category)
	if inventory.gold < cost:
		return {"error": "You need %d gold." % cost}
	var item := ValLootService.realize(knot, category)
	if item.is_empty() or inventory.index_of(item.uid) >= 0:
		return {"error": "This Fateknot cannot be unraveled with that choice."}
	inventory.items[index] = item
	inventory.claimed[item.uid] = true
	inventory.change_gold(-cost, false)
	inventory.changed.emit()
	return item

## Processes affordable knots in inventory order, reporting each successful result.
static func bulk(inventory: ValLootInventory) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in inventory.items.duplicate():
		if item.kind == "knot":
			var outcome := unravel(inventory, item.uid)
			if not outcome.has("error"):
				result.append(outcome)
	return result
