class_name ValWorldLoot
extends Node2D

const DROP = preload("res://systems/loot/world_drop.tscn")
const ENEMY_TABLE: ValLootTable = preload("res://data/loot/woodland_enemy.tres")
const CHEST_TABLE: ValLootTable = preload("res://data/loot/woodland_chest.tres")

@export var coin_world_scale := 0.5
var valid_position: Callable
var scan := 0.0
var revision := 0

func rewards(table: ValLootTable, position_value: Vector2, origin: String, level: int,
		source: String, seed_value: int, extra: Array[Dictionary] = [], persistent := false) -> void:
	var modifier := ValEquipmentEffects.discovery(GameState.loot_inventory.equipment_for(GameState.active_equipment_class))
	var items: Array[Dictionary]
	if persistent:
		var resolved: Dictionary = GameState.economy.get_or_add("treasure_sources", {})
		if not resolved.has(source):
			items = ValLootService.generate(table, origin, level, source, seed_value, modifier)
			items.append_array(extra)
			resolved[source] = items
			GameState.autosave()
		else:
			items.assign(resolved[source])
	else:
		items = ValLootService.generate(table, origin, level, source, seed_value, modifier)
	scatter(items, position_value, table.pickup_radius, table.manual_pickup)

func scatter(items: Array, origin: Vector2, pickup_radius := 28.0, manual := false) -> void:
	# Defeated can be emitted while the physics server is flushing queries.
	_materialize.call_deferred(items, origin, pickup_radius, manual, revision)

func _materialize(items: Array, origin: Vector2, radius: float, manual: bool, requested_revision: int) -> void:
	if not is_inside_tree() or requested_revision != revision:
		return
	for index in items.size():
		var item: Dictionary = items[index]
		if GameState.loot_inventory.claimed.has(item.uid) or _has_drop(item.uid):
			continue
		var destination := _find_landing(origin, index)
		if not destination.is_finite():
			continue
		var drop := DROP.instantiate()
		drop.coin_world_scale = coin_world_scale
		drop.item = item
		drop.target = destination
		drop.manual = manual
		drop.pickup_radius = radius
		drop.position = to_local(origin)
		add_child(drop)

func _has_drop(uid: String) -> bool:
	for child in get_children():
		if child.item.uid == uid:
			return true
	return false

func _find_landing(origin: Vector2, index: int) -> Vector2:
	var space := get_world_2d().direct_space_state
	for distance in [24.0, 12.0, 0.0, 48.0, 72.0]:
		for direction in 8:
			var point: Vector2 = origin + Vector2.from_angle((direction + index) * TAU / 8.0) * distance
			if valid_position.is_valid() and not valid_position.call(point):
				continue
			var query := PhysicsPointQueryParameters2D.new()
			query.position = point
			query.collision_mask = 1
			if not space.intersect_point(query, 1).is_empty():
				continue
			var path := PhysicsRayQueryParameters2D.create(origin, point, 1)
			if space.intersect_ray(path).is_empty():
				return point
	return Vector2.INF

func clear_drops() -> void:
	revision += 1
	for child in get_children():
		remove_child(child)
		child.queue_free()

func _process(delta: float) -> void:
	scan -= delta
	if scan > 0.0:
		return
	scan = 0.12
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	for drop in get_children():
		drop.set_process(not drop.landed or player.global_position.distance_squared_to(drop.global_position) < 430.0 ** 2)
		drop.try_pickup(player, false)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_G:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player != null:
			for drop in get_children():
				drop.try_pickup(player, true)
