extends Node2D

const CHICKEN := preload("res://data/wildlife/chicken.tres")
const HORSE := preload("res://data/wildlife/horse.tres")
const GROUND := preload("res://assets/tiles/greenmere/terrain_test_grass_dirt.tres")

@onready var entry: ValClassEntry = $ClassEntry
@onready var report: Label = $HUD/Report
var population: Node2D
var inspect := false
var serial := 0
var round_index := 0

func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	var painter := ValCornerGround.new()
	painter.z_index = -5
	add_child(painter)
	var surfaces := {}
	ValGroundPainter.fill_rect(surfaces, Rect2i(-20, -12, 40, 24), 0)
	ValGroundPainter.fill_rect(surfaces, Rect2i(-20, 2, 40, 2), 1)
	painter.paint(GROUND, surfaces)
	for fence in [Rect2(-250, -190, 265, 12), Rect2(-250, 31, 265, 12),
			Rect2(-250, -190, 12, 233), Rect2(3, -190, 12, 100), Rect2(3, -37, 12, 80)]:
		_wall(fence)
	_wall(Rect2(-159, -91, 57, 25), Color("#776e67"))
	_wall(Rect2(168, -146, 44, 38), Color("#776e67"))
	_reset(7)

func _wall(rect: Rect2, color := Color("#9b6d46")) -> void:
	var fence := StaticBody2D.new()
	fence.position = rect.get_center()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	fence.add_child(collision)
	var display := Polygon2D.new()
	var corner := rect.size / 2.0
	display.color = color
	display.polygon = PackedVector2Array([-corner, Vector2(corner.x, -corner.y), corner, Vector2(-corner.x, corner.y)])
	fence.add_child(display)
	add_child(fence)

func _reset(amount: int) -> void:
	round_index += 1
	if is_instance_valid(population):
		remove_child(population)
		population.queue_free()
	for key in GameState.wildlife.keys():
		if key.begins_with("wildlife_lab/"):
			GameState.wildlife.erase(key)
	for key in GameState.wildlife_rewards.keys():
		if key.begins_with("wildlife_lab/"):
			GameState.wildlife_rewards.erase(key)
	population = Node2D.new()
	add_child(population)
	_add_group(CHICKEN, "coop", Vector2(-125, -115), amount if amount < 14 else 7)
	if amount >= 14:
		_add_group(CHICKEN, "field", Vector2(240, 122), amount - 7)
	_add_group(HORSE, "stable", Vector2(172, -69), 2)

func _add_group(species: ValPassiveSpecies, id: String, point: Vector2, amount: int) -> ValPassiveSpawner:
	var group := ValPassiveSpawner.new()
	group.region_id = "wildlife_lab"
	group.placement_id = "%s_%d" % [id, round_index]
	group.species = species
	group.count = amount
	group.position = point
	group.respawn_hours = 3.0
	group.spawn_radius = 325.0 if id == "field" else 55.0
	if id == "coop":
		group.movement_bounds = Rect2(Vector2(-228, -168) - point, Vector2(222, 186))
	if id == "field":
		group.movement_bounds = Rect2(Vector2(-160, 100) - point, Vector2(700, 250))
	population.add_child(group)
	return group

func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F6: inspect = not inspect
		KEY_F7: _reset(7)
		KEY_F8: _reset(14)
		KEY_F9: _reset(49)
		KEY_F10: _reset(100)
		KEY_R:
			for id in GameState.wildlife:
				if id.begins_with("wildlife_lab/") and not GameState.wildlife[id].alive:
					GameState.wildlife[id].respawn_at = 0.0
		KEY_T:
			serial += 1
			_add_group(CHICKEN, "extra_chicken_%d" % serial, entry.active_player.global_position + Vector2(65, 0), 1)
			_add_group(HORSE, "extra_horse_%d" % serial, entry.active_player.global_position + Vector2(-65, 0), 1)

func _process(_delta: float) -> void:
	if not is_instance_valid(entry.active_player):
		return
	var text := "Wildlife Lab · F1–F4 class · F6 inspect · F7–F10 reset chickens (7/14/49/100)\nR mature respawns · T add chicken and horse"
	if inspect:
		var nearest: ValPassiveCreature
		var distance := INF
		var active := 0
		for group in population.get_children():
			active += group.active.size()
			for actor: ValPassiveCreature in group.active.values():
				var next := actor.global_position.distance_squared_to(entry.active_player.global_position)
				if next < distance:
					distance = next
					nearest = actor
		text += "\nLoaded %d · Engine FPS %d" % [active, Engine.get_frames_per_second()]
		if nearest != null:
			text += "\n%s · %s · %d HP · Damageable %s · Variant %d · Animation %s" % [
				nearest.identity, ValPassiveCreature.State.keys()[nearest.state], nearest.health,
				nearest.species.can_take_damage(), nearest.variant_index, nearest.sprite.animation]
			text += "\nHome %s · Radius %.0f · Goal %s · Awareness %.0f" % [
				nearest.home.round(), nearest.radius, nearest.destination.round(), nearest.species.awareness_radius]
		for id in GameState.wildlife:
			var record: Dictionary = GameState.wildlife[id]
			if id.begins_with("wildlife_lab/") and not record.alive:
				var clock: float = GameState.world_day * 24.0 + GameState.day_seconds * 24.0 / GameState.seconds_per_day
				text += "\n%s · Respawn in %.1f game hours" % [id, maxf(0.0, record.respawn_at - clock)]
				break
	report.text = text
