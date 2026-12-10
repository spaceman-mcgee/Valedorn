class_name ValOverworldStreamer
extends Node2D
## Keep the center ring synchronous before physics and fill the outer ring incrementally.

const PALETTE := preload("res://assets/tiles/greenmere/terrain_test_grass_dirt.tres")
const TILE := ValOverworldSampler.TILE

@export_range(16, 64) var chunk_tiles := 24
@export_range(2, 5) var load_radius := 2
@export_range(1, 8) var builds_per_frame := 1

var sampler := ValOverworldSampler.new()
var loaded := {}
var last_build_usec := 0
var max_build_usec := 0
var anchor: Node2D

func chunk_at(point: Vector2) -> Vector2i:
	return Vector2i((point / (chunk_tiles * TILE)).floor())

func reset(source: ValOverworldGeography, preset: int) -> void:
	for chunk: Node2D in loaded.values():
		remove_child(chunk)
		chunk.queue_free()
	loaded.clear()
	last_build_usec = 0
	max_build_usec = 0
	sampler.configure(source, preset)

func _physics_process(_delta: float) -> void:
	if is_instance_valid(anchor):
		stream_at(anchor.global_position)

func stream_at(point: Vector2) -> void:
	var center := chunk_at(point)
	for key: Vector2i in loaded.keys():
		var distance := key - center
		if maxi(absi(distance.x), absi(distance.y)) > load_radius + 1:
			var chunk: Node2D = loaded[key]
			remove_child(chunk)
			chunk.queue_free()
			loaded.erase(key)
	var budget := builds_per_frame
	for ring in range(load_radius + 1):
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				var key := center + Vector2i(x, y)
				if loaded.has(key):
					continue
				if ring > 1:
					if budget <= 0:
						return
					budget -= 1
				_build_chunk(key)

func _build_chunk(key: Vector2i) -> void:
	var start := Time.get_ticks_usec()
	var chunk := Node2D.new()
	chunk.position = Vector2(key * chunk_tiles * TILE)
	var ground := ValCornerGround.new()
	ground.z_index = -10
	chunk.add_child(ground)
	var solids := StaticBody2D.new()
	solids.collision_mask = 0
	chunk.add_child(solids)
	var overlays := ValOverworldTintLayer.new()
	overlays.z_index = -9
	chunk.add_child(overlays)
	var samples := {}
	var origin := key * chunk_tiles
	for y in range(chunk_tiles + 1):
		var run := -1
		for x in range(chunk_tiles + 1):
			var cell := Vector2i(x, y)
			var material := sampler.sample(origin + cell)
			samples[cell] = 1 if material in ["road", "bridge"] else 0
			if x < chunk_tiles and y < chunk_tiles:
				var color_key := material.trim_prefix("blocked_")
				if sampler.geography.colors.has(color_key):
					overlays.cells[cell] = sampler.geography.colors[color_key]
				if sampler.blocked(material):
					if run < 0:
						run = x
					continue
			if run >= 0:
				_wall(solids, run, x, y)
				run = -1
	ground.paint(PALETTE, samples, 0, 0, 1, Rect2i(0, 0, chunk_tiles, chunk_tiles))
	add_child(chunk)
	loaded[key] = chunk
	last_build_usec = Time.get_ticks_usec() - start
	max_build_usec = maxi(last_build_usec, max_build_usec)

func _wall(body: StaticBody2D, from: int, to: int, row: int) -> void:
	var wall := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2((to - from) * TILE, TILE)
	wall.position = Vector2((from + to) * TILE / 2.0, (row + 0.5) * TILE)
	wall.shape = shape
	body.add_child(wall)
