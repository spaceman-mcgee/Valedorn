class_name ValDirectionalVisuals
extends Node2D
## Put an AnimatedSprite2D child named Body here.
## Allows partial art sets (idle_e, idle_w, walk_e, walk_w) and later 8 directions.
@onready var body: AnimatedSprite2D = get_node_or_null("Body") as AnimatedSprite2D
var last_horizontal: String = "e"
var last_direction: String = "e"

func set_motion(motion: Vector2) -> void:
    if body == null or body.sprite_frames == null:
        return
    if motion.length_squared() > 0.01:
        if absf(motion.x) > 0.01:
            last_horizontal = "e" if motion.x > 0.0 else "w"
        last_direction = _direction(motion)
        _choose(["walk_" + last_direction, "walk_" + last_horizontal, "walk_e", "walk_w"], true)
    else:
        if not _choose(["idle_" + last_direction, "idle_" + last_horizontal, "idle_e", "idle_w", "idle"], false):
            # Missing idle art: freeze the first frame of the last facing walk.
            var walk := "walk_" + last_horizontal
            if body.sprite_frames.has_animation(walk):
                if body.animation != walk or body.is_playing():
                    body.play(walk)
                    body.stop()
                    body.frame = 0

func _direction(direction: Vector2) -> String:
    var names: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
    return names[wrapi(roundi(direction.angle() / (PI / 4.0)), 0, 8)]

func _choose(candidates: Array[String], moving: bool) -> bool:
    for name in candidates:
        if body.sprite_frames.has_animation(name):
            if body.animation != name:
                body.play(name)
            elif moving and not body.is_playing():
                body.play(name)
            return true
    return false
