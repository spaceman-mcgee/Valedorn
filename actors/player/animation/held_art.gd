class_name ValHeldArt
extends Resource

@export var texture: Texture2D
@export var family := ""
@export_enum("main", "off", "both", "back", "waist", "head") var socket := "main"
## Pixel coordinates from the sprite's top-left corner.
@export var grip := Vector2.ZERO
@export var position_offset := Vector2.ZERO
@export var rotation_offset_degrees := 0.0
@export var sprite_scale := Vector2.ONE
@export var visible := true
@export var directional_offsets: Dictionary
@export var behind_override := false
