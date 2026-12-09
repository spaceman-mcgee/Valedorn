extends Node2D

@export var geography: ValOverworldGeography
@export var preset := 1

@onready var streamer: ValOverworldStreamer = $Terrain
@onready var entry: ValClassEntry = $ClassEntry
@onready var report: Label = $HUD/Report
@onready var map: Control = $HUD/WorldMap

var place_ids: Array[String]
var selected := 0
var origin := ""
var timer_started := 0
var timer_finished := 0
var simulated_seconds := 0.0
var region_title := ""
var walking_distance := 0.0
var previous := Vector2.ZERO
var settlement_nodes := {}

func _ready() -> void:
	if not OS.is_debug_build() or GameState.active_slot >= 0 or GameState.has_character():
		queue_free()
		return
	place_ids.assign(geography.settlements.keys())
	if place_ids.is_empty():
		return
	map.streamer = streamer
	_reset()

func _reset() -> void:
	streamer.reset(geography, preset)
	origin = place_ids[0]
	_jump(origin)
	for node: Node2D in settlement_nodes.values():
		remove_child(node)
		node.queue_free()
	settlement_nodes.clear()
	_sync_settlements()

func _sync_settlements() -> void:
	for id in place_ids:
		var definition: Dictionary = geography.settlements[id]
		var anchor: Vector2 = geography.anchor(id, streamer.sampler.size)
		var extent: Vector2 = streamer.sampler.bounds[id].size / 2.0
		var first := streamer.chunk_at(anchor - extent)
		var last := streamer.chunk_at(anchor + extent)
		var nearby := false
		for key: Vector2i in streamer.loaded:
			if key.x >= first.x and key.x <= last.x and key.y >= first.y and key.y <= last.y:
				nearby = true
				break
		if nearby == settlement_nodes.has(id):
			continue
		if not nearby:
			var unloaded: Node2D = settlement_nodes[id]
			remove_child(unloaded)
			unloaded.queue_free()
			settlement_nodes.erase(id)
			continue
		var scene: PackedScene = definition.get("scene")
		var settlement := scene.instantiate() as Node2D if scene != null else Node2D.new()
		settlement.position = anchor
		var signpost := Label.new()
		signpost.text = definition.label
		signpost.position.y = -48
		settlement.add_child(signpost)
		add_child(settlement)
		settlement_nodes[id] = settlement

func _jump(id: String) -> void:
	entry.move_to_spawn(geography.anchor(id, streamer.sampler.size))
	streamer.anchor = entry.active_player
	streamer.stream_at(streamer.anchor.global_position)
	timer_started = 0
	timer_finished = 0
	simulated_seconds = 0.0

func _track_arrival(point: Vector2, delta: float) -> void:
	if timer_started == 0 or timer_finished > 0:
		return
	walking_distance += previous.distance_to(point)
	simulated_seconds += delta
	if streamer.sampler.bounds[place_ids[selected]].has_point(point):
		timer_finished = Time.get_ticks_msec()

func _process(delta: float) -> void:
	if not is_instance_valid(streamer.anchor):
		return
	if entry.active_player != streamer.anchor:
		streamer.anchor = entry.active_player
		previous = streamer.anchor.global_position
	_sync_settlements()
	var player := streamer.anchor
	var point := player.global_position
	_track_arrival(point, delta)
	var current_region := geography.region_at(point, streamer.sampler.size)
	if not current_region.is_empty():
		region_title = current_region
	previous = point
	var target := place_ids[selected]
	var route := geography.route(origin, target, streamer.sampler.size)
	var speed: float = player.get("move_speed")
	var pixels: float = route.get("pixels", 0.0)
	var elapsed := float((timer_finished if timer_finished > 0 else Time.get_ticks_msec()) - timer_started) / 1000.0 if timer_started > 0 else 0.0
	report.text = "Streaming fixture • no campaign geography\nM map · C chunks · Tab destination · T jump · R time from here · 7/8/9 rebuild scale\n"
	report.text += "%s → %s · %.0f px / %.0f tiles · %.1f s estimated @ %.0f px/s\n" % [
		geography.settlements[origin].label, geography.settlements[target].label,
		pixels, pixels / 32.0, pixels / maxf(speed, 1), speed]
	var game_minutes := simulated_seconds * 1440.0 / GameState.seconds_per_day
	report.text += "%s %.1f s real / %.1f game min · %.0f px walked\n" % [
		"Arrived in" if timer_finished > 0 else "Elapsed", elapsed, game_minutes, walking_distance]
	report.text += "%s · %s · %d chunks · max build %.2f ms" % [
		region_title, point.round(), streamer.loaded.size(), streamer.max_build_usec / 1000.0]
	if map.visible:
		map.player = player
		map.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or place_ids.is_empty():
		return
	match event.keycode:
		KEY_M: map.visible = not map.visible
		KEY_C: map.show_chunks = not map.show_chunks
		KEY_TAB: selected = (selected + 1) % place_ids.size()
		KEY_T:
			origin = place_ids[selected]
			_jump(origin)
			walking_distance = 0.0
		KEY_R:
			if origin == place_ids[selected]:
				return
			_jump(origin)
			walking_distance = 0.0
			previous = streamer.anchor.global_position
			timer_started = Time.get_ticks_msec()
		KEY_7, KEY_8, KEY_9:
			preset = int(event.keycode - KEY_7)
			walking_distance = 0.0
			_reset()
