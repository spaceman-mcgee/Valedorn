extends Node2D

const TERRAIN = preload("res://assets/tiles/greenmere/terrain_test_grass_dirt.tres")
const DUMMY = preload("res://actors/enemies/thornling/training_dummy.tscn")
const CHEST = preload("res://world/travel/greenmere/chest.tscn")
const HOSTILE = preload("res://actors/enemies/hobgoblin/hobgoblin.tscn")
const GALLERY = preload("res://world/training/vfx_gallery.gd")
const SPAWNS := [Vector2(-310, 465), Vector2(80, 500), Vector2(320, 480)]
const CLASSES := ["Warrior", "Ranger", "Magister", "Hierophant"]
const PAD_COLORS := [Color("#794b44"), Color("#476a56"), Color("#39577d"), Color("#674c80")]

var entry: ValClassEntry
var active := false
var original_class := ""
var inside_pad := -1
var targets: Node2D
var loot: ValWorldLoot
var opened := false
var chest: Node2D
var next_sample := 0
var training_hit: ValIncomingHit
var hit_left := 0.0
var unlimited_energy := false
var report: Label

func _ready() -> void:
	if not OS.is_debug_build() or entry == null:
		queue_free()
		return
	var surfaces := {}
	ValGroundPainter.fill_rect(surfaces, Rect2i(-21, -4, 42, 30), 0)
	ValGroundPainter.fill_rect(surfaces, Rect2i(-2, -4, 4, 17), 1)
	ValGroundPainter.fill_rect(surfaces, Rect2i(-14, 11, 28, 8), 1)
	var ground := ValCornerGround.new()
	ground.z_index = -2
	add_child(ground)
	ground.paint(TERRAIN, surfaces)
	for index in CLASSES.size():
		var center := Vector2(-285 + 190 * index, 100)
		var plate := Polygon2D.new()
		plate.position = center
		plate.polygon = PackedVector2Array([Vector2(-76, -26), Vector2(76, -26), Vector2(76, 26), Vector2(-76, 26)])
		plate.color = PAD_COLORS[index]
		add_child(plate)
		_sign(CLASSES[index], center + Vector2(0, -11))
	_sign("Valedorn Training Grounds · Exit north to restore your character", Vector2(0, 18))
	_sign("F8 Gallery · E Chest · R Reset · F7 Warrior profiles · K Skills", Vector2(0, 200))
	_sign("F6 practice hit · Shift rear · Alt unblockable · Ctrl guard break · F10 unlimited Energy", Vector2(0, 230))
	report = _sign("", Vector2(0, 330))
	_sign("Training targets", Vector2(0, 390))
	for item in [["ambient/fireflies", Vector2(-425, 620)], ["arcane/arcane-cast", Vector2(400, 630)]]:
		var emitter := ValFoundryEmitter.new()
		emitter.effect_id = item[0]
		emitter.position = item[1]
		add_child(emitter)
	_sign("Practice chest  [E]", Vector2(-360, 238))
	chest = CHEST.instantiate()
	chest.position = Vector2(-360, 270)
	add_child(chest)
	loot = ValWorldLoot.new()
	add_child(loot)

func _sign(message: String, at: Vector2) -> Label:
	var sign := Label.new()
	sign.text = message
	sign.position = at - Vector2(260, 0)
	sign.size.x = 520.0
	sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.add_theme_color_override("font_shadow_color", Color("#191b27"))
	sign.add_theme_constant_override("shadow_offset_y", 2)
	add_child(sign)
	return sign

func _physics_process(delta: float) -> void:
	if not is_instance_valid(entry) or not is_instance_valid(entry.active_player):
		return
	var point := to_local(entry.active_player.global_position)
	if not active and point.y >= -102.0:
		_enter_training.call_deferred()
	if not active:
		return
	if point.y < -116.0:
		_leave_training.call_deferred()
		return
	if unlimited_energy:
		var meter := entry.active_player.get_node("Energy") as ValEnergy
		meter.restore(meter.maximum)
	if training_hit != null:
		hit_left -= delta
		report.text = "Incoming practice strike · %.1f s" % hit_left
		if hit_left <= 0.0:
			if entry.active_player.has_method("receive_combat_hit"):
				entry.active_player.receive_combat_hit(training_hit)
			training_hit = null
			report.text = "Strike resolved"
	var pad := -1
	for index in CLASSES.size():
		var center := Vector2(-285 + 190 * index, 100)
		if Rect2(center - Vector2(76, 26), Vector2(152, 52)).has_point(point):
			pad = index
	if pad >= 0 and pad != inside_pad and CLASSES[pad] != entry.active_class:
		_change_class.call_deferred(CLASSES[pad])
	inside_pad = pad

func _enter_training() -> void:
	if active:
		return
	active = true
	original_class = entry.active_class
	GameState.begin_training()
	_change_class(original_class)
	_reset()

func _change_class(class_id: String) -> void:
	var point := entry.active_player.global_position
	training_hit = null
	GameState.mastery.active = ""
	entry.spawn_class(class_id)
	entry.move_to_spawn(point)
	var progression := entry.active_player.get_node("Progression") as ValProgression
	progression.level = 10
	entry.player_changed.emit(entry.active_player)
	ValFoundry.play(entry.active_player, "ui/level-up", Vector2(0, -12), 0.55, 0.0, false, true)
	_refill()

func _leave_training() -> void:
	if not active:
		return
	active = false
	inside_pad = -1
	if is_instance_valid(targets):
		targets.queue_free()
	loot.clear_drops()
	var point := entry.active_player.global_position
	entry.spawn_class(original_class)
	entry.move_to_spawn(point)
	GameState.end_training()
	GameState.bind_player(entry.active_player)
	entry.player_changed.emit(entry.active_player)

func _exit_tree() -> void:
	if active:
		GameState.end_training()

func _refill() -> void:
	var player := entry.active_player
	player.health = player.get("max_health") if "max_health" in player else player.get("maximum_health")
	var meter := player.get_node("Energy") as ValEnergy
	meter.restore(meter.maximum)

func _reset() -> void:
	_refill()
	opened = false
	chest.get_node("Lid").rotation = 0.0
	training_hit = null
	report.text = ""
	loot.clear_drops()
	if is_instance_valid(targets):
		targets.queue_free()
	targets = Node2D.new()
	add_child(targets)
	for index in SPAWNS.size():
		var target := (HOSTILE if index == SPAWNS.size() - 1 else DUMMY).instantiate() as Node2D
		target.position = SPAWNS[index]
		targets.add_child(target)

func _open_chest() -> void:
	if opened or to_local(entry.active_player.global_position).distance_to(Vector2(-360, 270)) > 72.0:
		return
	opened = true
	chest.get_node("Lid").rotation = -0.25
	next_sample += 1
	var origin := to_global(Vector2(-360, 270))
	ValFoundry.play(self, "ui/chest-open", origin, 0.68)
	var source := "training/chest/%d" % next_sample
	var bonus: Array[Dictionary] = [
		{"uid": source + "/coin", "kind": "coin", "id": "bronze", "amount": 14, "name": "Bronze"},
		{"uid": source + "/ruby", "kind": "treasure", "id": "ruby", "amount": 1, "name": "Ruby"}]
	bonus.append(ValLootService.make_knot(ValWorldLoot.CHEST_TABLE, "rare",
		"Greenfold", 7, source + "/knot", hash(source), false))
	loot.rewards(ValWorldLoot.CHEST_TABLE, origin, "Greenfold", 7, source, next_sample, bonus)

func _unhandled_key_input(event: InputEvent) -> void:
	if not active or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F6:
			if entry.active_class == "Warrior" and is_instance_valid(targets) and targets.get_child_count() == SPAWNS.size():
				var actor := entry.active_player
				var direction: Vector2 = actor.aim_direction if event.shift_pressed else -actor.aim_direction
				var flags := 0 if event.alt_pressed else (7 if event.ctrl_pressed else 3)
				training_hit = ValIncomingHit.new(targets.get_child(2), 20, direction, flags)
				hit_left = 0.75
				ValFoundry.play(actor, "telegraphs/attack-glint", Vector2(0, -20), 0.72, 0.0, false, true)
		KEY_F10:
			unlimited_energy = not unlimited_energy
			report.text = "Unlimited Energy enabled" if unlimited_energy else "Ordinary Energy rules"
		KEY_F8:
			var gallery := GALLERY.new()
			gallery.launch_requested = _preview_in_world
			add_child(gallery)
			gallery.open()
		KEY_E: _open_chest()
		KEY_R: _reset()
		KEY_F7:
			if entry.active_class == "Warrior":
				var profiles := ["", "warrior_blade_dancer", "warrior_bastion"]
				var next := (profiles.find(GameState.mastery.active) + 1) % profiles.size()
				GameState.switch_specialization(profiles[next], true)
		_: return
	get_viewport().set_input_as_handled()

func _preview_in_world(key: String, mode: int, size_factor: float, rotation_value: float,
		speed_factor: float, offset: Vector2) -> void:
	var actor := entry.active_player
	var point := actor.global_position + offset
	if mode == 1:
		point = get_global_mouse_position() + offset
	var sprite := ValFoundry.play(self if mode != 0 else actor, key, point, size_factor, rotation_value, true)
	if sprite == null:
		return
	sprite.speed_scale = speed_factor
	var lifetime: float = ValFoundry.resolve(key).length / speed_factor
	get_tree().create_timer(lifetime, false).timeout.connect(sprite.queue_free)
	if mode == 2:
		var direction := Vector2.from_angle(rotation_value)
		sprite.create_tween().tween_property(sprite, "global_position", point + direction * 240.0 * lifetime, lifetime)
