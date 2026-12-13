class_name ValSpecialization
extends Resource

@export var id := ""
@export var base_class := "Warrior"
@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
@export var color := Color("#b87353")
@export var minimum_level := 1
@export var minimum_rank := 0
@export var required_achievement := ""
@export var maximum_level := 35
@export var starting_xp_cost := 100
@export var xp_cost_growth := 50
@export var xp_multiplier := 1.0
@export var points_per_level := 1
@export var profile: ValAttackModifiers
## Stable skill IDs map to branch, cost, rank cap, prerequisites and effect data.
@export var skills: Dictionary

func xp_required(level: int) -> int:
	return maxi(1, starting_xp_cost + xp_cost_growth * (level - 1))

func graph_valid() -> bool:
	var visited := {}
	var stack := {}
	for skill in skills:
		if not _validate(skill, visited, stack):
			return false
	return true

func _validate(skill: String, visited: Dictionary, stack: Dictionary) -> bool:
	if visited.has(skill):
		return true
	if not skills.has(skill) or stack.has(skill):
		return false
	stack[skill] = true
	var requirements: Dictionary = skills[skill].get("requires", {})
	for dependency in requirements:
		if not _validate(dependency, visited, stack) or requirements[dependency] < 1 \
				or requirements[dependency] > skills[dependency].get("max_rank", 1):
			return false
	stack.erase(skill)
	visited[skill] = true
	return true
