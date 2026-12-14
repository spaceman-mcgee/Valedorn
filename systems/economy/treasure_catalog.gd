class_name ValTreasureCatalog
extends Resource

@export var definitions: Dictionary

func item(id: String, quantity: int, uid: String, origin: String) -> Dictionary:
	var definition: Dictionary = definitions.get(id, {})
	if definition.is_empty() or quantity <= 0:
		return {}
	return {"id": id, "uid": uid, "amount": quantity, "origin": origin,
		"name": definition.name, "description": definition.description,
		"kind": definition.kind, "rarity": definition.get("rarity", "common")}

func texture(id: String, world := false) -> Texture2D:
	var definition: Dictionary = definitions.get(id, {})
	var icon: Texture2D = definition.get("icon")
	return definition.get("world_sprite", icon) if world else icon
