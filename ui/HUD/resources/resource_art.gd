class_name ValResourceArt
extends Resource

@export_file("*.png") var sheet_path: String
@export_file("*.png") var icon_path: String
@export var frame_size := Vector2i(128, 32)
@export var frame_count := 101
## Zero uses the full sheet width divided by frame width.
@export var columns := 0
@export var sheet_origin := Vector2i.ZERO
@export var frame_spacing := Vector2i.ZERO
@export var reverse_order := false
@export var icon_width := 32
@export var bar_material: Material

func resolve(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

func layout_columns(sheet: Texture2D) -> int:
	return columns if columns > 0 else (sheet.get_width() - sheet_origin.x + frame_spacing.x) / maxi(1, frame_size.x + frame_spacing.x)

func frame_region(index: int, sheet: Texture2D) -> Rect2i:
	var across := maxi(1, layout_columns(sheet))
	var order := frame_count - index - 1 if reverse_order else index
	var origin := sheet_origin + Vector2i(order % across, order / across) * (frame_size + frame_spacing)
	return Rect2i(origin + Vector2i(icon_width, 0), frame_size - Vector2i(icon_width, 0))

func has_valid_layout(sheet: Texture2D) -> bool:
	var across := layout_columns(sheet)
	if across <= 0 or frame_count != 101 or frame_size.x <= icon_width or frame_size.y <= 0:
		return false
	var stride := frame_size + frame_spacing
	if stride.x <= 0 or stride.y <= 0 or sheet_origin.x < 0 or sheet_origin.y < 0:
		return false
	var far_edge := sheet_origin + Vector2i(mini(across, frame_count) - 1, (frame_count - 1) / across) * stride + frame_size
	if far_edge.x > sheet.get_width() or far_edge.y > sheet.get_height():
		return false
	if columns == 0:
		var rows := (sheet.get_height() - sheet_origin.y + frame_spacing.y) / stride.y
		return across * rows == frame_count
	return true
