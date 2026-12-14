class_name ValTreasurePool
extends Resource

const CATALOG: ValTreasureCatalog = preload("res://data/economy/treasures.tres")

@export var chance := Vector2i(2, 7)
@export var rich_cache_chance := Vector2i(0, 7)
@export_range(1, 10) var rich_cache_multiplier := 2
@export var source_type := "chest"
## Item ID to base integer weight. Preferences multiply this weight independently.
@export var weights := {"gold": 21, "ruby": 7, "emerald": 7, "sapphire": 7}
@export var quantities := {"gold": Vector2i(7, 21), "ruby": Vector2i(1, 2),
	"emerald": Vector2i(1, 2), "sapphire": Vector2i(1, 2)}

func roll(origin: String, owner: String, source: String, seed_value: int) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = hash([seed_value, source, "treasure"])
	if not ValChance.roll(random, chance.x, chance.y):
		return {}
	var weighted := {}
	var total := 0
	for id in weights:
		var definition: Dictionary = CATALOG.definitions.get(id, {})
		if source_type not in definition.get("sources", []):
			continue
		var weight := clampi(roundi(weights[id] * definition.get("culture", {}).get(owner, 1.0)
			* definition.get("regions", {}).get(origin, 1.0)), 0, 100000)
		if weight > 0:
			weighted[id] = weight
			total += weight
	if total == 0:
		return {}
	var ticket := random.randi_range(1, total)
	for id in weighted:
		ticket -= weighted[id]
		if ticket <= 0:
			var bounds: Vector2i = quantities.get(id, Vector2i.ONE)
			var quantity := random.randi_range(maxi(1, bounds.x), maxi(maxi(1, bounds.x), bounds.y))
			var rich := rich_cache_chance.x > 0 and ValChance.roll(random, rich_cache_chance.x, rich_cache_chance.y)
			var item := CATALOG.item(id, quantity * (rich_cache_multiplier if rich else 1),
				"%s/%d/treasure" % [source, seed_value], origin)
			item["cache_quality"] = "rich" if rich else "ordinary"
			return item
	return {}
