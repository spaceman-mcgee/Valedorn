class_name ValCoins
extends RefCounted

const IDS := ["gold", "silver", "bronze"]
const RANGES := {"bronze": Vector2i(14, 35), "silver": Vector2i(4, 12), "gold": Vector2i(1, 3)}

static func denomination(random: RandomNumberGenerator) -> String:
	var roll := random.randi_range(1, 7)
	return "bronze" if roll <= 4 else ("silver" if roll <= 6 else "gold")

static func configure_reward(item: Dictionary, seed_value: int, ranges: Dictionary, fixed_coin := "") -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash([seed_value, item.uid, "denomination"])
	var id := fixed_coin if fixed_coin in IDS else denomination(random)
	var bounds: Vector2i = ranges.get(id, RANGES[id])
	var low := clampi(bounds.x, 1, 100000)
	var high := clampi(bounds.y, low, 100000)
	item.kind = "coin"
	item.id = id
	item.name = id.capitalize()
	item.amount = random.randi_range(low, high)

static func rate(source: String, target: String) -> int:
	if (source == "bronze" and target == "silver") or (source == "silver" and target == "gold"):
		return 10
	return 0

static func bronze_value(amounts: Dictionary) -> int:
	return amounts.get("bronze", 0) + 10 * amounts.get("silver", 0) + 100 * amounts.get("gold", 0)

static func describe(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for id in IDS:
		if amounts.get(id, 0) > 0:
			parts.append("%d %s" % [amounts[id], id.capitalize()])
	return " + ".join(parts)
