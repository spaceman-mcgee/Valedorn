class_name ValFoundry
extends RefCounted

const CATALOG_PATH := "res://combat/vfx/foundry_catalog.json"
const CACHE_LIMIT := 24
static var entries: Dictionary
static var cache: Dictionary

static func catalog() -> Dictionary:
	if entries.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
		if data is Dictionary:
			entries = data
	return entries

static func resolve(key: String) -> Dictionary:
	if cache.has(key):
		var hit: Dictionary = cache[key]
		cache.erase(key)
		cache[key] = hit
		return hit
	var path: String = catalog().get(key, "")
	if path.is_empty():
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("schema", "") != "pvfx.fx.export-manifest/1":
		return {}
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 1000.0)
	frames.set_animation_loop(&"default", data.loop_mode != "none")
	var length := 0.0
	var sheets := {}
	for entry in data.frames:
		var sheet: Dictionary = entry.sheet
		var image_path := path.get_base_dir().path_join(sheet.image)
		if not sheets.has(image_path):
			sheets[image_path] = load(image_path) as Texture2D
		if sheets[image_path] == null:
			return {}
		var region := AtlasTexture.new()
		region.atlas = sheets[image_path]
		region.filter_clip = true
		region.region = Rect2(sheet.x, sheet.y, sheet.width, sheet.height)
		var milliseconds := float(entry.duration.numerator_ms) / float(entry.duration.denominator)
		frames.add_frame(&"default", region, milliseconds)
		length += milliseconds / 1000.0
	if frames.get_frame_count(&"default") == 0:
		return {}
	var item := {"frames": frames, "length": length, "pivot": Vector2(data.pivot[0], data.pivot[1]),
		"size": Vector2(data.source_size[0], data.source_size[1]), "path": path}
	if cache.size() >= CACHE_LIMIT:
		cache.erase(cache.keys().front())
	cache[key] = item
	return item

## Point is world-space by default. An attached clip can also be spawned with a local offset.
## Persistent loops are owned by the caller or parent. Transient loops play for one cycle.
static func play(parent: Node2D, effect: String, point: Vector2, size_scale := 0.55,
		angle := 0.0, keep := false, local := false) -> AnimatedSprite2D:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var key := effect if catalog().has(effect) else effect + "/default/strict"
	var item := resolve(key)
	if item.is_empty():
		return null
	var sprite := AnimatedSprite2D.new()
	sprite.set_meta("foundry_effect", key)
	sprite.sprite_frames = item.frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.offset = -item.pivot
	sprite.scale = Vector2.ONE * size_scale
	sprite.rotation = angle
	sprite.z_index = 2
	parent.add_child(sprite)
	sprite.position = point if local else parent.to_local(point)
	sprite.play()
	if not keep:
		if sprite.sprite_frames.get_animation_loop(&"default"):
			parent.get_tree().create_timer(item.length, false).timeout.connect(sprite.queue_free)
		else:
			sprite.animation_finished.connect(sprite.queue_free, CONNECT_ONE_SHOT)
	return sprite
