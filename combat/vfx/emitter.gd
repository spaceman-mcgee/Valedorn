class_name ValFoundryEmitter
extends Node2D
## Optional scene-owned ambient or ritual decoration. Unloads with its region.
@export var effect_id := "ambient/fireflies"
@export_range(1, 16) var density := 1
@export_range(0.0, 450.0) var spawn_radius := 0.0
@export_range(0.1, 4.0) var playback_speed := 1.0
@export_range(0.1, 4.0) var effect_scale := 0.55
@export var enabled := true
var sprites: Array[AnimatedSprite2D]

func _ready() -> void:
	set_process(false)
	var random := RandomNumberGenerator.new()
	random.seed = hash([effect_id, global_position])
	if not enabled or GameState.preferences.values.reduced_effects:
		return
	for index in density:
		var point := Vector2.from_angle(random.randf() * TAU) * sqrt(random.randf()) * spawn_radius if index > 0 else Vector2.ZERO
		var sprite := ValFoundry.play(self, effect_id, point, effect_scale, 0.0, true, true)
		if sprite != null:
			sprite.speed_scale = playback_speed
			sprites.append(sprite)
	visibility_changed.connect(_sync_playback)

func _sync_playback() -> void:
	for sprite in sprites:
		if is_visible_in_tree():
			sprite.play()
		else:
			sprite.pause()
