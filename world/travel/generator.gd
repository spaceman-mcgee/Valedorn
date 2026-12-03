class_name ValTravelGenerator
extends RefCounted

const CARDINAL := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
var terrain := {}
var distances := {}
var sites: Array[Vector2i] = []
var blocks := {}

## Masks use grid cells. Protected cells never receive generated terrain or placements.
func build(profile: ValRegionalProfile, seed_value: int, road: Array[Vector2i], protected: Dictionary,
		authored_blocks: Dictionary) -> void:
	terrain.clear()
	distances.clear()
	sites.clear()
	blocks = authored_blocks.duplicate()
	var noise := FastNoiseLite.new()
	noise.seed = hash(str(seed_value)) & 0x7fffffff
	noise.frequency = 0.10
	var total := 0.0
	for type in profile.terrain:
		total += type.weight
	for y in range(profile.bounds.position.y, profile.bounds.end.y):
		for x in range(profile.bounds.position.x, profile.bounds.end.x):
			var cell := Vector2i(x, y)
			if protected.has(cell) or total <= 0.0:
				continue
			if profile.edge_terrain != null and not profile.edge_terrain.blocked and _touches_mask(cell, protected):
				terrain[cell] = profile.edge_terrain
				continue
			var choice := clampf((noise.get_noise_2d(x, y) + 1.0) * 0.5, 0.0, 0.99999) * total
			for type in profile.terrain:
				choice -= type.weight
				if choice < 0.0:
					terrain[cell] = type
					if type.blocked:
						blocks[cell] = true
					break

	# Multi-source flood fill gives both reachability and path distance from the road.
	var frontier: Array[Vector2i] = []
	for cell in road:
		if profile.bounds.has_point(cell) and not blocks.has(cell):
			distances[cell] = 0
			frontier.append(cell)
	var cursor := 0
	while cursor < frontier.size():
		var cell := frontier[cursor]
		cursor += 1
		for direction in CARDINAL:
			var next: Vector2i = cell + direction
			if profile.bounds.has_point(next) and not blocks.has(next) and not distances.has(next):
				distances[next] = distances[cell] + 1
				frontier.append(next)

	for cell: Vector2i in terrain:
		if not distances.has(cell) or posmod(cell.x, profile.site_stride) or posmod(cell.y, profile.site_stride):
			continue
		sites.append(cell)

func _touches_mask(cell: Vector2i, protected: Dictionary) -> bool:
	for direction in CARDINAL:
		if protected.has(cell + direction):
			return true
	return false

static func roll_site(random: RandomNumberGenerator, numerator: int, denominator: int, modifier := 1.0) -> bool:
	if not is_equal_approx(modifier, 1.0):
		return random.randf() < clampf(numerator * modifier / denominator, 0.0, 1.0)
	var slots := clampi(numerator, 0, denominator)
	return random.randi_range(1, denominator) <= slots

func placements(profile: ValRegionalProfile, seed_value: int, epoch: int,
		persistent: bool, reserved: Array[Dictionary], force_rare := false, discovery_modifier := 1.0) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var occupied := {}
	for record in reserved:
		occupied[record.cell] = record.rule.spacing
	for rule in profile.spawn_rules:
		if rule.persistent != persistent or rule.id.is_empty() or rule.maximum == 0:
			continue
		var random := RandomNumberGenerator.new()
		random.seed = hash([seed_value, epoch if not persistent else 0, String(rule.id)])
		var candidates: Array[Vector2i] = sites.duplicate()
		for index in range(candidates.size() - 1, 0, -1):
			var swap := random.randi_range(0, index)
			var cell := candidates[index]
			candidates[index] = candidates[swap]
			candidates[swap] = cell
		var count := 0
		var fallback: Array[Vector2i] = []
		for cell in candidates:
			var difficulty := profile.difficulty(distances[cell])
			if difficulty < rule.minimum_difficulty or difficulty > rule.maximum_difficulty:
				continue
			if not _has_space(cell, occupied, rule.spacing):
				continue
			if not (force_rare and rule.rare and count == 0) and not roll_site(random, rule.numerator, rule.denominator, discovery_modifier):
				fallback.append(cell)
				continue
			result.append(_record(cell, rule, epoch, difficulty))
			occupied[cell] = rule.spacing
			count += 1
			if count == rule.maximum:
				break
		for cell in fallback:
			if count >= mini(rule.minimum, rule.maximum):
				break
			if _has_space(cell, occupied, rule.spacing):
				result.append(_record(cell, rule, epoch, profile.difficulty(distances[cell])))
				occupied[cell] = rule.spacing
				count += 1
	return result

func _has_space(cell: Vector2i, occupied: Dictionary, spacing: int) -> bool:
	for other in occupied:
		var gap := maxi(spacing, occupied[other])
		if cell.distance_squared_to(other) < gap * gap:
			return false
	return true

func _record(cell: Vector2i, rule: ValTravelSpawnRule, epoch: int, difficulty: int) -> Dictionary:
	return {"cell": cell, "rule": rule, "difficulty": difficulty,
		"id": "%s:%d:%d:%d" % [rule.id, cell.x, cell.y, 0 if rule.persistent else epoch]}
