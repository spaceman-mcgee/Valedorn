extends Node2D

const ENTRY = preload("res://world/class_entry/class_entry.tscn")
const DUMMY = preload("res://actors/enemies/thornling/training_dummy.tscn")
const HAIR = preload("res://data/animation/placeholder_hair.tres")
const FAMILIES := ["swing", "heavy", "spin", "bow", "staff", "wand", "focus", "tool", "walk", "idle", "dodge"]
const ART := ["Equipped / default", "briar_blade", "thorn_axe", "whisper_bow", "root_bow", "firefly_staff",
	"bark_wand", "grove_icon", "moss_scepter", "axe", "pickaxe", "shovel", "Hands only"]

var entry: ValClassEntry
var rig: ValCharacterRig
var family: OptionButton
var facing: OptionButton
var art: OptionButton
var info: Label
var speed: HSlider
var live := false
var playing := true
var markers := true
var hitboxes := false
var interrupted := false
var show_hair := true
var phase := 0.0
var last_event := ""
var preview_art: ValHeldArt

func _ready() -> void:
	if not OS.is_debug_build():
		set_process(false)
		return
	entry = ENTRY.instantiate()
	entry.use_game_state = false
	entry.enable_debug_switching = false
	entry.player_changed.connect(_player_changed)
	add_child(entry)
	var dummy := DUMMY.instantiate() as Node2D
	dummy.position = Vector2(102, 0)
	add_child(dummy)
	_build_controls()

func _player_changed(player: Node2D) -> void:
	rig = player.get_node("Visuals/CharacterRig")
	rig.add_layer("hair", HAIR)
	rig.hidden_layers["hair"] = not show_hair
	rig.visual_event.connect(func(event: StringName): last_event = event)
	player.set_physics_process(live)

func _build_controls() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	$HUD.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var classes := _options(top, GameState.PLAYABLE_CLASSES)
	classes.item_selected.connect(func(index: int):
		entry.spawn_class(GameState.PLAYABLE_CLASSES[index])
		phase = 0.0)
	family = _options(top, FAMILIES)
	facing = _options(top, ValCharacterRig.DIRECTIONS)
	art = _options(top, ART)
	art.item_selected.connect(func(index: int):
		preview_art = load("res://data/animation/" + ART[index] + ".tres") as ValHeldArt if index > 0 and index < ART.size() - 1 else null)
	var controls := HBoxContainer.new()
	box.add_child(controls)
	_button(controls, "Play / pause", func(): playing = not playing)
	_button(controls, "Step", func():
		playing = false
		interrupted = false
		phase = fposmod(phase + 1.0 / maxi(1, _frame_count()), 1.0))
	_button(controls, "Restart", func():
		phase = 0.0
		interrupted = false)
	_button(controls, "Interrupt", func():
		playing = false
		interrupted = true
		rig.reset())
	_button(controls, "Live combat", func():
		rig.reset()
		rig.hide_held = false
		rig.visual_variant = null
		live = not live
		entry.active_player.set_physics_process(live))
	var toggles := HBoxContainer.new()
	box.add_child(toggles)
	_button(toggles, "Sockets / pivot", func(): markers = not markers)
	_button(toggles, "Hitbox bounds", func(): hitboxes = not hitboxes)
	_button(toggles, "Hair layer", func():
		show_hair = not show_hair
		rig.hidden_layers["hair"] = not show_hair
		rig.sync_layers())
	var speed_label := Label.new()
	speed_label.text = "Speed"
	toggles.add_child(speed_label)
	speed = HSlider.new()
	speed.min_value = 0.1
	speed.max_value = 2.0
	speed.step = 0.1
	speed.value = 1.0
	speed.custom_minimum_size.x = 100
	toggles.add_child(speed)
	info = Label.new()
	box.add_child(info)

func _options(row: HBoxContainer, options: Array) -> OptionButton:
	var control := OptionButton.new()
	for option in options:
		control.add_item(option)
	row.add_child(control)
	return control

func _button(row: HBoxContainer, title: String, handler: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(handler)
	row.add_child(button)

func _frame_count() -> int:
	var frames := rig.original_frames if family.selected >= 8 else rig.action_frames
	if frames == null:
		var last_pose := rig.attachments.sample(FAMILIES[family.selected], ValCharacterRig.DIRECTIONS[facing.selected], 1.0)
		return int(last_pose.get("index", 0)) + 1
	var result := ValCharacterRig.resolve(frames, FAMILIES[family.selected], ValCharacterRig.DIRECTIONS[facing.selected])
	return frames.get_frame_count(result.clip) if not result.is_empty() else 1

func _process(delta: float) -> void:
	if not live and not interrupted:
		if playing:
			phase = fposmod(phase + delta * speed.value, 1.0)
		var selected_family: String = FAMILIES[family.selected]
		var direction: String = ValCharacterRig.DIRECTIONS[facing.selected]
		if family.selected >= 8:
			rig.reset()
			var frames := rig.original_frames
			if frames != null:
				var clip := ValCharacterRig.resolve(frames, selected_family, direction)
				if not clip.is_empty():
					rig.body.pause()
					rig.body.animation = clip.clip
					rig.body.flip_h = clip.flip
					rig.body.frame = floori(phase * _frame_count())
					rig.sync_layers()
		else:
			rig.hide_held = art.selected == ART.size() - 1
			rig.visual_variant = preview_art
			var angle := facing.selected * PI / 4.0
			rig.action(selected_family, Vector2.from_angle(angle), phase, angle + phase * TAU if selected_family == "spin" else INF)
	info.text = "%s · %s · %s · frame %d · weapon %d° · %s" % [
		"Live combat" if live else "Preview", rig.current_family, rig.body.animation, rig.body.frame,
		roundi(rad_to_deg(rig.held.rotation)), last_event]
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(rig):
		return
	if markers and not rig.active_pose.is_empty():
		for socket in ["main", "off"]:
			var point := to_local(rig.body.to_global(rig.socket_position(rig.active_pose, socket)))
			draw_circle(point, 2.0, Color.YELLOW if socket == "main" else Color.CYAN)
		if rig.held.visible:
			var pivot := to_local(rig.held.global_position)
			draw_line(pivot, pivot + Vector2.from_angle(rig.held.global_rotation) * 24.0, Color.HOT_PINK, 1.0)
	if hitboxes:
		for path in ["SwordPivot/SwordHitbox/CollisionShape2D", "WhirlwindHitbox/CollisionShape2D"]:
			var collision := entry.active_player.get_node_or_null(path) as CollisionShape2D
			if collision != null:
				draw_set_transform(to_local(collision.global_position), collision.global_rotation)
				draw_rect(collision.shape.get_rect(), Color.INDIAN_RED, false, 1.0)
		draw_set_transform(Vector2.ZERO)
