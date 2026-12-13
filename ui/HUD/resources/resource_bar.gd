class_name ValResourceBar
extends Control

@export var art: ValResourceArt
@export var show_icon := true
@export var display_scale := 1.0
@export var icon_offset := Vector2.ZERO
@export var fallback_color := Color("#d8565f")
@export var fallback_icon := "♥"
## Pixels trimmed from the top and bottom of the bar region.
@export var vertical_crop := Vector2i.ZERO
@export var palette_override: Material
@export var stretch_to_size := false
@export var edge_width := 0.0

var frame_index := 100
var sheet: Texture2D
var icon: TextureRect
var frame_regions: Array[Rect2]
var draw_offset := Vector2.ZERO
var visible_height := 0

static func index_for(current: float, maximum: float) -> int:
	if not is_finite(current) or not is_finite(maximum) or maximum <= 0.0 or current <= 0.0:
		return 100
	if current >= maximum:
		return 0
	return 100 - clampi(floori(current / maximum * 100.0), 1, 99)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if art == null:
		return
	var top := clampi(vertical_crop.x, 0, art.frame_size.y - 1)
	var bottom := clampi(vertical_crop.y, 0, art.frame_size.y - top - 1)
	visible_height = art.frame_size.y - top - bottom
	sheet = art.resolve(art.sheet_path)
	if sheet != null and not art.has_valid_layout(sheet):
		push_warning("Invalid 101-frame layout for %s. Configure Frame Size and Columns before using it." % art.sheet_path)
		sheet = null
	if sheet != null:
		for index in art.frame_count:
			var region := art.frame_region(index, sheet)
			region.position.y += top
			region.size.y = visible_height
			frame_regions.append(Rect2(region))
		material = palette_override if palette_override != null else art.bar_material
	var logical_width := art.frame_size.x if show_icon else art.frame_size.x - art.icon_width
	if stretch_to_size:
		resized.connect(queue_redraw)
	else:
		custom_minimum_size = Vector2(logical_width, visible_height) * display_scale
		size = custom_minimum_size
	draw_offset.x = art.icon_width * display_scale if show_icon else 0.0
	icon = TextureRect.new()
	icon.name = "Icon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = art.resolve(art.icon_path)
	icon.position = icon_offset
	icon.size = Vector2(art.icon_width, art.frame_size.y) * display_scale
	icon.visible = show_icon
	add_child(icon)
	if show_icon and icon.texture == null:
		var label := Label.new()
		label.text = fallback_icon
		label.position = Vector2(6, 4) * display_scale
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.add_child(label)

func set_resource(current: float, maximum: float) -> void:
	var next := index_for(current, maximum)
	if next != frame_index:
		frame_index = next
		queue_redraw()

func _draw() -> void:
	if art == null:
		return
	var bar_size := Vector2(art.frame_size.x - art.icon_width, visible_height) * display_scale
	if stretch_to_size:
		bar_size = size
	if sheet != null:
		var source := frame_regions[frame_index]
		var edge := minf(edge_width, minf(source.size.x / 3.0, bar_size.x / 3.0))
		if edge <= 0.0:
			draw_texture_rect_region(sheet, Rect2(draw_offset, bar_size), source, Color.WHITE, false, true)
			return
		var destination_widths := [edge, bar_size.x - 2.0 * edge, edge]
		var source_widths := [edge, source.size.x - 2.0 * edge, edge]
		var destination := Rect2(draw_offset, bar_size)
		for index in 3:
			source.size.x = source_widths[index]
			destination.size.x = destination_widths[index]
			draw_texture_rect_region(sheet, destination, source, Color.WHITE, false, true)
			source.position.x += source.size.x
			destination.position.x += destination.size.x
	else:
		var height := minf(bar_size.y, 12.0 if show_icon else 5.0)
		var origin := draw_offset + Vector2(0, (bar_size.y - height) * 0.5)
		draw_rect(Rect2(origin, Vector2(bar_size.x, height)), Color("#342f3b"))
		draw_rect(Rect2(origin, Vector2(bar_size.x * (100.0 - frame_index) / 100.0, height)), fallback_color)
