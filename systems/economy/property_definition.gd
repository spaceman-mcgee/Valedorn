class_name ValPropertyDefinition
extends Resource

@export var deed: ValWealthOpportunity
@export var location := ""
@export var benefits: Array[String]
@export var upgrades: Array[String]

func is_owned(economy: Dictionary) -> bool:
	return deed != null and economy.get("opportunities", {}).get(deed.id, false)
