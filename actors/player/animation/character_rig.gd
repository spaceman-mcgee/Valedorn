class_name ValCharacterRig
extends Node2D

signal visual_event(event: StringName)

const PROFILE: ValAttachmentProfile = preload("res://data/animation/placeholder_attachments.tres")
const DIRECTIONS := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const MIRROR := {"w": "e", "nw": "ne", "sw": "se"}
const LAYERS := ["skin", "pants", "boots", "upper", "hair", "headgear", "accessories"]

@export var attachments: ValAttachmentProfile = PROFILE
## Optional authored body animations. With no sheet, keep the regular directional body.
@export var action_frames: SpriteFrames
@export var action_body_offset := Vector2(0, -16)
## Optional SpriteFrames per layer. Keys match LAYERS.
@export var layer_frames: Dictionary
## Optional skin-overlay colors keyed by character creator palette name.
@export var skin_palettes: Dictionary
## Keys are character creator option names. Values are SpriteFrames or Color respectively.
@export var hair_styles: Dictionary
@export var hair_colors: Dictionary
var appearance := {}
var body: AnimatedSprite2D
var held: Sprite2D
var original_frames: SpriteFrames
var original_offset := Vector2.ZERO
var original_flip := false
var original_animation := &""
var original_frame := 0
var original_progress := 0.0
var original_playing := false
var class_id: String
var fallback: ValHeldArt
var equipment: ValHeldArt
var overlays := {}
var current_family := ""
var current_pose := -1
var active_pose := {}
var hide_held := false
var current_direction := "s"
var hidden_layers := {}
var visual_variant: ValHeldArt

func bind(sprite: AnimatedSprite2D, actor_class: String, default_art: ValHeldArt, use_inventory := true) -> void:
	body = sprite
	original_frames = body.sprite_frames
	class_id = actor_class
	fallback = default_art
	held = Sprite2D.new()
	held.name = "HeldEquipment"
	held.centered = false
	held.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	held.hide()
	body.add_child(held)
	for key in LAYERS:
		if layer_frames.has(key):
			add_layer(key, layer_frames[key])
	body.frame_changed.connect(sync_layers)
	body.animation_changed.connect(sync_layers)
	if use_inventory:
		GameState.loot_inventory.changed.connect(refresh_equipment)
		refresh_equipment()

func add_layer(key: String, frames: SpriteFrames) -> void:
	if overlays.has(key):
		overlays[key].sprite_frames = frames
		return
	var layer := AnimatedSprite2D.new()
	layer.name = key.capitalize()
	layer.sprite_frames = frames
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.add_child(layer)
	overlays[key] = layer
	sync_layers()

func refresh_equipment() -> void:
	equipment = null if GameState.has_character() else fallback
	for item in GameState.loot_inventory.equipment_for(class_id):
		var definition: Dictionary = ValLootService.CATALOG.equipment.get(item.id, {})
		if definition.get("slot") == "weapon":
			var visual: Variant = definition.get("equipped_visual", fallback)
			if visual is String and ResourceLoader.exists(visual):
				visual = load(visual)
			equipment = visual as ValHeldArt
			break
	held.texture = equipment.texture if equipment != null else null

func apply_appearance(data: Dictionary) -> void:
	appearance = data.duplicate(true)
	var style := hair_styles.get(appearance.get("hair_style", "")) as SpriteFrames
	if style != null:
		add_layer("hair", style)
	sync_layers()

static func direction_name(direction: Vector2) -> String:
	return DIRECTIONS[posmod(roundi(direction.angle() / (PI / 4.0)), 8)] if not direction.is_zero_approx() else "s"

static func resolve(frames: SpriteFrames, family: String, direction: String) -> Dictionary:
	var exact := family + "_" + direction
	if frames.has_animation(exact):
		return {"clip": exact, "flip": false}
	var east: String = MIRROR.get(direction, direction)
	if east != direction and frames.has_animation(family + "_" + east):
		return {"clip": family + "_" + east, "flip": true}
	if frames.has_animation(family):
		return {"clip": family, "flip": east != direction}
	return {}

func action(family: String, aim: Vector2, progress: float, world_angle: float = INF, use_equipment_family := false) -> void:
	if use_equipment_family and equipment != null and not equipment.family.is_empty():
		family = equipment.family
	var direction := direction_name(aim)
	var pose := attachments.sample(family, direction, progress)
	var result := resolve(action_frames, family, direction) if action_frames != null else {}
	if pose.is_empty():
		reset()
		return
	if current_family.is_empty():
		original_offset = body.offset
		original_flip = body.flip_h
		original_animation = body.animation
		original_frame = body.frame
		original_progress = body.frame_progress
		original_playing = body.is_playing()
	if not result.is_empty():
		body.sprite_frames = action_frames
		body.pause()
		body.offset = action_body_offset
		var clip: StringName = result.clip
		body.animation = clip
		body.flip_h = result.flip
		var count := action_frames.get_frame_count(clip)
		body.set_frame_and_progress(mini(floori(clampf(progress, 0.0, 0.99999) * count), count - 1), 0.0)
	elif original_frames != null:
		body.sprite_frames = original_frames
		body.offset = original_offset
		var idle := resolve(original_frames, "idle", direction)
		if not idle.is_empty():
			body.pause()
			body.animation = idle.clip
			body.flip_h = idle.flip
			body.set_frame_and_progress(0, 0.0)
	current_direction = direction
	active_pose = pose
	var art := visual_variant if visual_variant != null else equipment
	_update_held(art, pose, aim, world_angle)
	sync_layers()
	if current_family != family or current_pose != pose.index:
		current_family = family
		current_pose = pose.index
		if pose.has("event"):
			visual_event.emit(StringName(pose.event))

func _update_held(art: ValHeldArt, pose: Dictionary, aim: Vector2, angle: float) -> void:
	held.hide()
	if hide_held or art == null or art.texture == null or not art.visible or not pose.get("visible", true) 			or body.animation in attachments.baked_weapon_animations:
		return
	var socket := "main" if art.socket == "both" else art.socket
	var hand := socket_position(pose, socket)
	var frame_offset: Vector2 = pose.get("equipment_offset", Vector2.ZERO)
	var offset: Vector2 = art.position_offset + frame_offset
	if pose.mirror:
		offset.x *= -1
	held.position = (hand + offset + Vector2(art.directional_offsets.get(current_direction, Vector2.ZERO))).round()
	var authored_angle := deg_to_rad(float(pose.get("rotation", 0)) + art.rotation_offset_degrees)
	if is_finite(angle):
		held.rotation = angle + (authored_angle * -1 if pose.mirror else authored_angle)
	else:
		held.rotation = aim.angle() + (authored_angle * -1 if pose.mirror else authored_angle)
	held.scale = art.sprite_scale
	held.texture = art.texture
	held.flip_v = pose.mirror
	var grip := art.grip
	if held.flip_v:
		grip.y = art.texture.get_height() - grip.y
	held.offset = -grip
	held.show_behind_parent = art.behind_override or pose.get("behind", current_direction in ["n", "ne", "nw"])
	held.show()

func socket_position(pose: Dictionary, socket: String) -> Vector2:
	var point: Vector2 = pose.get(socket, Vector2.ZERO)
	return Vector2(-point.x, point.y) if pose.get("mirror", false) else point

func sync_layers() -> void:
	for key in overlays:
		var layer: AnimatedSprite2D = overlays[key]
		if body.sprite_frames == null:
			layer.hide()
			continue
		var name_value := body.animation
		var naming := String(name_value).rsplit("_", true, 1)
		var family := naming[0] if naming.size() == 2 and naming[1] in DIRECTIONS else String(name_value)
		var direction := naming[1] if current_family.is_empty() and naming.size() == 2 and naming[1] in DIRECTIONS else current_direction
		var resolved := resolve(layer.sprite_frames, family, direction)
		if not layer.sprite_frames.has_animation(name_value):
			if resolved.is_empty():
				layer.hide()
				continue
			name_value = resolved.clip
		layer.animation = name_value
		layer.flip_h = body.flip_h if resolved.is_empty() or name_value == body.animation else resolved.flip
		layer.offset = body.offset
		layer.speed_scale = body.speed_scale
		layer.set_frame_and_progress(mini(body.frame, layer.sprite_frames.get_frame_count(name_value) - 1), body.frame_progress)
		if key == "skin":
			layer.modulate = skin_palettes.get(appearance.get("skin_palette", ""), Color.WHITE)
		elif key == "hair":
			layer.modulate = hair_colors.get(appearance.get("hair_color", ""), Color.WHITE)
		layer.visible = not hidden_layers.get(key, false)

## Ambient actors share the rig without owning or observing player inventory.
func present_cosmetic(art: ValHeldArt, direction: Vector2) -> void:
	current_direction = direction_name(direction)
	var pose := attachments.sample("focus", current_direction, 0.0)
	if not pose.is_empty():
		_update_held(art, pose, direction, direction.angle())

func reset() -> void:
	if held == null:
		return
	held.hide()
	if current_family.is_empty():
		return
	current_family = ""
	current_pose = -1
	active_pose.clear()
	body.flip_h = original_flip
	body.offset = original_offset
	body.sprite_frames = original_frames
	if original_frames != null and original_frames.has_animation(original_animation):
		body.animation = original_animation
		if original_playing:
			body.play()
		body.set_frame_and_progress(original_frame, original_progress)
	sync_layers()

func notify(event: StringName) -> void:
	visual_event.emit(event)
