class_name ValRewardPool
extends Resource
## Repeat a reward ID to give it greater weight.
@export var entries: PackedStringArray

func roll(random: RandomNumberGenerator) -> String:
	return "" if entries.is_empty() else entries[random.randi_range(0, entries.size() - 1)]
