extends Node2D

var item: Dictionary
var target: Vector2
var pickup_radius := 28.0
var manual := false
var elapsed := 0.0
var tint := Color.WHITE
var visual := 0
var landed := false
var pickup_blocked := false
var start: Vector2
@export var coin_world_scale := 0.5
var visual_scale := 1.0
var icon: Texture2D
var animation_frames: SpriteFrames
const PICKUP_ANIMATION := &"spin"

func _ready() -> void:
	start = global_position
	z_index = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var id: String = item.get("id", "gold" if item.kind == "gold" else "")
	var definition: Dictionary = ValTreasurePool.CATALOG.definitions.get(id, {})
	icon = ValTreasurePool.CATALOG.texture(id, true)
	if item.kind in ["gold", "coin"]:
		visual_scale = definition.get("world_scale", coin_world_scale)
	if not GameState.preferences.values.reduced_effects:
		animation_frames = definition.get("world_animation")
	var tier := ValLootService.CATALOG.rarity(item.get("rarity", ""))
	tint = Color(definition.get("color", tier.get("color", "#f3d482")))
	visual = 0 if GameState.preferences.values.reduced_effects else tier.get("visual", 0)
	var sound: Variant = tier.get("drop_sound")
	if sound is AudioStream:
		var audio := AudioStreamPlayer2D.new()
		audio.stream = sound
		audio.bus = &"Effects"
		add_child(audio)
		audio.play()

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed < 0.28:
		global_position = start.lerp(target, elapsed / 0.28)
	elif not landed:
		global_position = target
		landed = true
		if item.kind == "knot" and visual >= 2:
			var rarity: String = item.get("rarity", "rare")
			var variant := "ui/loot-beam/%s/strict" % rarity
			var effect := variant if ValFoundry.catalog().has(variant) else "ui/loot-beam"
			ValFoundry.play(self, effect, Vector2.ZERO, 0.55, 0.0, true, true)
	queue_redraw()

func try_pickup(player: Node2D, manual_request: bool) -> bool:
	if not landed or (manual and not manual_request):
		return false
	if global_position.distance_squared_to(player.global_position) > pickup_radius * pickup_radius:
		return false
	var query := PhysicsRayQueryParameters2D.create(player.global_position, global_position, 1, [player.get_rid()])
	if get_world_2d().direct_space_state.intersect_ray(query).has("collider"):
		return false
	if GameState.loot_inventory.add(item):
		if item.kind in ["gold", "coin"]:
			ValFoundry.play(get_tree().current_scene, "ui/coin-pickup", global_position, 0.45)
		elif item.kind == "treasure":
			ValFoundry.play(get_tree().current_scene, "ui/gem-pickup", global_position, 0.5)
		GameState.autosave()
		queue_free()
		return true
	pickup_blocked = not GameState.loot_inventory.claimed.has(item.uid)
	return false

func _draw() -> void:
	var height := sin(minf(elapsed / 0.28, 1.0) * PI) * 22.0
	if landed:
		height = 6.0 + sin(elapsed * 4.0) * 3.0
	var center := Vector2(0, -height)
	if pickup_blocked:
		draw_string(ThemeDB.fallback_font, Vector2(-23, -22), "Bag full", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 8, Color(0, 0, 0, 0.43))
	draw_set_transform(Vector2.ZERO)
	if elapsed > 0.28 and elapsed < 0.50:
		draw_arc(Vector2.ZERO, 5.0 + (elapsed - 0.28) * 50.0, 0, TAU, 16, Color(tint, (0.50 - elapsed) * 3), 1)
	if visual >= 1:
		draw_circle(center, 9.0 + visual, Color(tint, 0.18))
	if visual >= 3:
		draw_colored_polygon(PackedVector2Array([center + Vector2(-6, 4), center + Vector2(6, 4),
			center + Vector2(3, -35), center + Vector2(-3, -35)]), Color(tint, 0.28 + visual * 0.06))
	if visual >= 2:
		for index in visual + 2:
			var angle := index * TAU / (visual + 2) + elapsed
			var distance := 12.0 + (maxf(0, 0.6 - elapsed) * 18.0 if visual >= 4 else 0.0)
			draw_circle(center + Vector2.from_angle(angle) * distance, 1.5, tint)
	if item.get("perfect", false):
		for index in 7:
			draw_circle(center + Vector2.from_angle(index * TAU / 7.0 + elapsed * 2.0) * 14.0,
				2, Color.from_hsv(index / 7.0, 0.8, 1.0))
	if item.kind == "knot":
		for index in 3:
			var angle := elapsed * 2.0 + index * TAU / 3.0
			draw_arc(center, 7, angle, angle + 2.8, 14, tint, 2, true)
	elif item.kind == "equipment":
		var angle := sin(elapsed * 2.0) * 0.35
		var blade := Vector2.UP.rotated(angle) * 7.0
		draw_line(center - blade, center + blade, tint, 4, true)
	else:
		var texture := icon
		if animation_frames != null and animation_frames.has_animation(PICKUP_ANIMATION):
			var count := animation_frames.get_frame_count(PICKUP_ANIMATION)
			if count > 0:
				var frame := floori(elapsed * animation_frames.get_animation_speed(PICKUP_ANIMATION)) % count
				texture = animation_frames.get_frame_texture(PICKUP_ANIMATION, frame)
		if texture != null:
			var dimensions := texture.get_size() * visual_scale
			draw_texture_rect(texture, Rect2((center - dimensions / 2.0).round(), dimensions), false)
		else:
			draw_rect(Rect2(center - Vector2(4, 4), Vector2(8, 8)), tint)
