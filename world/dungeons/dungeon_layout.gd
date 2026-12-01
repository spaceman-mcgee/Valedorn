class_name ValDungeonLayout
extends RefCounted

const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

static func generate(seed_value: int, room_count: int = 5) -> Array[Vector2i]:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var rooms: Array[Vector2i] = [Vector2i.ZERO]
	while rooms.size() < room_count:
		var candidates: Array[Vector2i] = []
		for direction in DIRECTIONS:
			var next: Vector2i = rooms.back() + direction
			if not rooms.has(next):
				candidates.append(next)
		if candidates.is_empty():
			# Extend from the eastern edge if the current path reached a dead end.
			var easternmost := rooms[0]
			for room in rooms:
				if room.x > easternmost.x:
					easternmost = room
			candidates.append(easternmost + Vector2i.RIGHT)
		rooms.append(candidates[random.randi_range(0, candidates.size() - 1)])
	return rooms
