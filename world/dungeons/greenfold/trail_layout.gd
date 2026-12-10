extends RefCounted
## Visual trail intent built from existing room connections, independent of the atlas.

static func add_room(surfaces: Dictionary, origin: Vector2i, size: Vector2i,
		doors: Array[Vector2i], seed_value: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var center := size / 2
	ValGroundPainter.fill_rect(surfaces, Rect2i(origin, size), 0)
	for row in range(-2, 3):
		var radius := random.randi_range(2, 3) - absi(row)
		for x in range(-radius, radius + 1):
			surfaces[origin + center + Vector2i(x, row)] = 1
	for door in doors:
		var horizontal := door.x != 0
		var depth := size.x if horizontal else size.y
		var sign_along := door.x if horizontal else door.y
		var bend := random.randi_range(-1, 1)
		for step in range(depth / 2 + 1):
			var axis := clampi(depth / 2 + step * sign_along, 0, depth - 1)
			# Keeping the two outer rows straight makes the neighboring room join identical.
			var offset := bend if step > 0 and step < depth / 2 - 1 else 0
			var width := 3 if step == 1 and offset != 0 else 2
			for lane in width:
				var cross := (center.y if horizontal else center.x) - 1 + offset + lane
				var cell := Vector2i(axis, cross) if horizontal else Vector2i(cross, axis)
				surfaces[origin + cell] = 1
