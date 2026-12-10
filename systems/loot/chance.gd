class_name ValChance
extends RefCounted

static func roll(random: RandomNumberGenerator, numerator: int, denominator: int, modifier := 1.0) -> bool:
	denominator = maxi(1, denominator)
	if is_equal_approx(modifier, 1.0):
		return random.randi_range(1, denominator) <= clampi(numerator, 0, denominator)
	return random.randf() < clampf(numerator * modifier / denominator, 0.0, 1.0)
