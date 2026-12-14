class_name ValAmbientNpc
extends CharacterBody2D

const BODY_PATH := "res://data/animation/shared_warrior_locomotion.tres"

var identity := {}
var movement_bounds: Rect2
var idle_points: Array[Vector2]
var route: PackedVector2Array
var route_index := 0
var npc_profile: ValNpcProfile
var body: AnimatedSprite2D
var rig: ValCharacterRig
var cosmetic: ValHeldArt
var random := RandomNumberGenerator.new()
var target: Vector2
var heading := Vector2.DOWN
var rest := 0.0
var speed := 30.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	collider.shape = circle
	add_child(collider)

	var outfit: Dictionary = identity.get("appearance", {})
	body = AnimatedSprite2D.new()
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.sprite_frames = _resource(outfit.get("body", BODY_PATH)) as SpriteFrames
	if body.sprite_frames == null:
		body.sprite_frames = load(BODY_PATH)
	body.modulate = outfit.get("tint", Color.WHITE)
	add_child(body)
	rig = ValCharacterRig.new()
	for key: String in outfit.get("layers", {}):
		var layer := _resource(outfit.layers[key]) as SpriteFrames
		if layer != null and key in ValCharacterRig.LAYERS:
			rig.layer_frames[key] = layer
	add_child(rig)
	rig.bind(body, "", null, false)
	rig.apply_appearance(outfit)
	cosmetic = _resource(outfit.get("held", "")) as ValHeldArt
	random.seed = identity.get("seed", 0)
	rest = random.randf_range(0.5, 2.0)
	target = position
	_pose("idle")
	set_physics_process(false)

func _resource(path: String) -> Resource:
	return load(path) if not path.is_empty() and ResourceLoader.exists(path) else null

func _physics_process(delta: float) -> void:
	if rest > 0.0:
		rest -= delta
		if rest <= 0.0:
			target = Vector2(random.randf_range(movement_bounds.position.x, movement_bounds.end.x),
				random.randf_range(movement_bounds.position.y, movement_bounds.end.y))
			if not route.is_empty():
				target = route[route_index]
				route_index = (route_index + 1) % route.size()
			elif not idle_points.is_empty() and random.randf() < 0.3:
				target = idle_points[random.randi_range(0, idle_points.size() - 1)]
		return
	var offset := target - position
	if offset.length() < 3.0:
		_wait()
		return
	heading = offset.normalized()
	if move_and_collide(heading * minf(speed * delta, offset.length())) != null:
		_wait()
	else:
		_pose("walk")

func _wait() -> void:
	rest = random.randf_range(0.8, 2.8)
	if random.randf() < 0.4:
		heading = Vector2.from_angle(random.randi_range(0, 7) * PI / 4.0)
	_pose("idle")

func face(point: Vector2) -> void:
	heading = global_position.direction_to(point)
	_pose("idle")

func _pose(family: String) -> void:
	var clip := ValCharacterRig.resolve(body.sprite_frames, family, ValCharacterRig.direction_name(heading))
	if not clip.is_empty():
		body.flip_h = clip.flip
		if body.animation != clip.clip or not body.is_playing():
			body.play(clip.clip)
	rig.sync_layers()
	rig.present_cosmetic(cosmetic, heading)
