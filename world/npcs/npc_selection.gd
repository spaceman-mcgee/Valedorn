class_name ValNpcSelection
extends RefCounted

static func weighted(options: Array[Dictionary], random: RandomNumberGenerator) -> Dictionary:
	var total := 0
	for row in options:
		total += maxi(0, int(row.get("weight", 1)))
	if total <= 0:
		return {}
	var roll := random.randi_range(1, total)
	for row in options:
		roll -= maxi(0, int(row.get("weight", 1)))
		if roll <= 0:
			return row
	return {}
