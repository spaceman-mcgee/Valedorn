class_name EnemyVisuals
extends Node2D

# Reusable eight-direction animation selector with left/right fallbacks.
# The parent enemy supplies its desired movement; this script only handles art.

@onready var body: AnimatedSprite2D = $Body

var last_horizontal: String = "e"
var last_direction: String = "e"


func _ready() -> void:
    if body.sprite_frames == null:
        push_warning("EnemyVisuals: Assign a SpriteFrames resource to Visuals/Body.")
    set_motion(Vector2.ZERO)


func set_motion(motion: Vector2) -> void:
    if body.sprite_frames == null:
        return

    if motion.length_squared() > 1.0:
        if absf(motion.x) > 0.01:
            last_horizontal = "e" if motion.x > 0.0 else "w"

        last_direction = _direction_suffix(motion)

        var candidates: Array[String] = [
            "walk_" + last_direction,
            "walk_" + last_horizontal,
            "walk_e",
            "walk_w"
        ]
        _play_first_available(candidates, true)
    else:
        var candidates: Array[String] = [
            "idle_" + last_direction,
            "idle_" + last_horizontal,
            "idle_e",
            "idle_w"
        ]

        if not _play_first_available(candidates, false):
            # No idle artwork yet? Hold frame zero of a walk animation.
            var fallback := "walk_" + last_horizontal
            if body.sprite_frames.has_animation(fallback):
                if body.animation != fallback or body.is_playing():
                    body.play(fallback)
                    body.stop()
                    body.frame = 0


func _direction_suffix(direction: Vector2) -> String:
    var directions: Array[String] = [
        "e", "se", "s", "sw", "w", "nw", "n", "ne"
    ]
    var index := posmod(roundi(direction.angle() / (PI / 4.0)), 8)
    return directions[index]


func _play_first_available(candidates: Array[String], moving: bool) -> bool:
    for animation_name in candidates:
        if body.sprite_frames.has_animation(animation_name):
            if body.animation != animation_name:
                body.play(animation_name)
            elif moving and not body.is_playing():
                body.play(animation_name)
            return true
    return false
