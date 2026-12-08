class_name ValWildlifeProfile
extends Resource

@export var species: Array[ValPassiveSpecies]
@export var weights: PackedInt32Array
@export_range(0, 16) var groups := 1
@export_range(1, 12) var animals_per_group := 3
@export var minimum_road_distance := 3
@export var seed_offset := 7
@export var respawn_on_refresh := false

func choose(random: RandomNumberGenerator) -> ValPassiveSpecies:
	var total := 0
	for index in mini(species.size(), weights.size()):
		if species[index] != null:
			total += maxi(0, weights[index])
	if total <= 0:
		return null
	var roll := random.randi_range(1, total)
	for index in mini(species.size(), weights.size()):
		if species[index] == null:
			continue
		roll -= maxi(0, weights[index])
		if roll <= 0:
			return species[index]
	return null
