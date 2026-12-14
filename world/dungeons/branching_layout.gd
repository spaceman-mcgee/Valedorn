class_name ValBranchingLayout
extends RefCounted
## Connected grid topology shared by procedural regions.

var cells: Array[Vector2i] = [Vector2i.ZERO]
var exit_cell: Vector2i

static func generate(seed_value: int, layer: int, area_count: int) -> ValBranchingLayout:
	var layout := ValBranchingLayout.new()
	var random := RandomNumberGenerator.new()
	random.seed = (seed_value ^ (layer * 1000003))
	while layout.cells.size() < area_count:
		var frontier: Array[Vector2i] = []
		for cell in layout.cells:
			for direction in ValDungeonLayout.DIRECTIONS:
				var candidate: Vector2i = cell + direction
				if not layout.cells.has(candidate) and not frontier.has(candidate):
					frontier.append(candidate)
		layout.cells.append(frontier[random.randi_range(0, frontier.size() - 1)])

	# Breadth-first traversal finds a far exit even when adjacent rooms form loops.
	var visited: Array[Vector2i] = [Vector2i.ZERO]
	var index := 0
	while index < visited.size():
		layout.exit_cell = visited[index]
		for direction in layout.doors_at(layout.exit_cell):
			var neighbor := layout.exit_cell + direction
			if not visited.has(neighbor):
				visited.append(neighbor)
		index += 1
	return layout

func doors_at(cell: Vector2i) -> Array[Vector2i]:
	var doors: Array[Vector2i] = []
	for direction in ValDungeonLayout.DIRECTIONS:
		if cells.has(cell + direction):
			doors.append(direction)
	return doors
