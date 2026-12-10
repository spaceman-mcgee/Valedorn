class_name ValReputationRules
extends Resource

@export var thresholds: Array[int] = [0, 7, 14, 28, 49, 70]
@export var labels := PackedStringArray(["Unknown", "Recognized", "Trusted", "Respected", "Honored", "Revered"])
@export var discount_threshold := 14
@export_range(0.0, 1.0) var trusted_price_multiplier := 0.8

func relationship(points: int) -> String:
	var best := 0
	for index in mini(thresholds.size(), labels.size()):
		if points >= thresholds[index]:
			best = index
	return labels[best] if not labels.is_empty() else ""

func price(base: int, points: int) -> int:
	return maxi(1, floori(base * trusted_price_multiplier)) if points >= discount_threshold else base
