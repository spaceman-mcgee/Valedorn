class_name ValNpcAppearancePool
extends Resource

## Rows are complete compatible outfits, each with a weight and optional body, layers and held art.
@export var outfits: Array[Dictionary]
@export var skin_palettes: Array[String]
@export var hair_styles: Array[String]
@export var hair_colors: Array[String]

func generate(random: RandomNumberGenerator, occupation: String, region: String) -> Dictionary:
	var eligible: Array[Dictionary] = []
	for outfit in outfits:
		if occupation in outfit.get("occupations", [occupation]) and region in outfit.get("regions", [region]):
			eligible.append(outfit)
	var result: Dictionary = ValNpcSelection.weighted(eligible, random).duplicate(true)
	var fields := {"skin_palette": skin_palettes, "hair_style": hair_styles, "hair_color": hair_colors}
	for field in fields:
		var choices: Array = fields[field]
		if not choices.is_empty():
			result[field] = choices[random.randi_range(0, choices.size() - 1)]
	return result
