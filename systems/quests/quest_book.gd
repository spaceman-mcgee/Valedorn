class_name ValQuestBook
extends Resource

@export var definitions: Dictionary

func can_accept(state: Node, id: String) -> bool:
	var definition: Dictionary = definitions.get(id, {})
	if definition.is_empty() or state.quests.has(id):
		return false
	for prerequisite in definition.get("prerequisites", []):
		if not state.achievements.has(prerequisite):
			return false
	for scope in definition.get("reputation", {}):
		if state.reputation.get(scope, 0) < definition.reputation[scope]:
			return false
	return true

func accept(state: Node, id: String) -> bool:
	if not can_accept(state, id):
		return false
	var definition: Dictionary = definitions[id]
	var counts: Array[int] = []
	for objective in definition.objectives:
		counts.append(1 if state.achievements.has(objective.event + ":" + objective.id) else 0)
	state.quests[id] = {"complete": false, "counts": counts}
	state.tracked_quest = id
	state.game_event.emit("quest_update", {"id": id, "name": definition.name})
	return true

func on_event(state: Node, kind: String, payload: Dictionary) -> void:
	for id in state.quests.keys():
		var record: Dictionary = state.quests[id]
		if record.complete or not definitions.has(id):
			continue
		var definition: Dictionary = definitions[id]
		for index in definition.objectives.size():
			var objective: Dictionary = definition.objectives[index]
			if kind != objective.event or payload.get("id", "") != objective.id:
				continue
			var previous: int = record.counts[index]
			record.counts[index] = mini(objective.get("count", 1), previous + maxi(0, int(payload.get("amount", 1))))
			if previous != record.counts[index]:
				state.game_event.emit("quest_update", {"id": id, "name": definition.name})

func ready_to_turn_in(state: Node, id: String) -> bool:
	if not state.quests.has(id) or not definitions.has(id) or state.quests[id].complete:
		return false
	var objectives: Array = definitions[id].objectives
	for index in objectives.size():
		if state.quests[id].counts[index] < objectives[index].get("count", 1):
			return false
	return true

func turn_in(state: Node, id: String) -> bool:
	if not ready_to_turn_in(state, id):
		return false
	var definition: Dictionary = definitions[id]
	var rewards: Dictionary = definition.rewards
	if not state.loot_inventory.change_gold(rewards.get("gold", 0), false):
		return false
	state.quests[id].complete = true
	var pool: ValTreasurePool = rewards.get("treasure_pool")
	if pool != null:
		var reward := pool.roll(rewards.get("treasure_region", ""), rewards.get("treasure_owner", ""),
			"quest/" + id, state.world_seed)
		if not reward.is_empty() and not state.loot_inventory.add(reward):
			var unclaimed: Dictionary = state.economy.get_or_add("quest_treasure", {})
			unclaimed[id] = reward
	state.loot_inventory.changed.emit()
	state.accomplish("quest", id, rewards.get("xp", 0))
	for scope in rewards.get("reputation", {}):
		state.add_reputation(scope, rewards.reputation[scope])
	state.game_event.emit("quest_complete", {"id": id, "name": definition.name})
	state.autosave()
	return true

func objective_text(state: Node, id: String) -> String:
	if not state.quests.has(id) or not definitions.has(id):
		return ""
	var record: Dictionary = state.quests[id]
	var definition: Dictionary = definitions[id]
	if record.complete:
		return definition.name + " · Completed"
	var lines: PackedStringArray = [definition.name]
	for index in definition.objectives.size():
		var objective: Dictionary = definition.objectives[index]
		lines.append("%s  %d/%d" % [objective.text, record.counts[index], objective.get("count", 1)])
	if ready_to_turn_in(state, id):
		lines.append("Return to " + str(definition.giver))
	return "\n".join(lines)
