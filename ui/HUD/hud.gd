extends CanvasLayer

@onready var exp_bar: ProgressBar = $HUDRoot/ExperienceBar
@onready var level_label: Label = $HUDRoot/LevelLabel

var progression: Node
var energy_source: ValEnergy
@export var health_art: ValResourceArt = preload("res://ui/HUD/resources/health.tres")
@export var energy_art: ValResourceArt = preload("res://ui/HUD/resources/energy.tres")
@export var resource_scale := 1.0
@export var margins := Vector2(16, 14)
@export var resource_spacing := 3.0
@export var health_icon_offset := Vector2.ZERO
@export var energy_icon_offset := Vector2.ZERO
@export var journal_scale := 1.0
@export var journal_margin := Vector2(16, 14)
@export_file("*.png") var journal_art := "res://assets/HUD/journalicon.png"
var energy_bar: ValResourceBar
var health_bar: ValResourceBar
var session_menu: Node
var energy_flash := 0.0

func bind_player(player: Node2D) -> void:
	actor = player
	if is_instance_valid(energy_source):
		energy_source.changed.disconnect(_energy_changed)
		energy_source.rejected.disconnect(_energy_rejected)
		energy_source.restored.disconnect(_energy_restored)
	energy_source = player.get_node_or_null("Energy") as ValEnergy
	if energy_source != null and is_instance_valid(energy_bar):
		energy_source.changed.connect(_energy_changed)
		energy_source.rejected.connect(_energy_rejected)
		energy_source.restored.connect(_energy_restored)
		_energy_changed(energy_source.current, energy_source.maximum)
	if is_instance_valid(progression):
		progression.disconnect(_xp_signal(progression), _on_xp_changed)
		progression.disconnect("level_changed", _on_level_changed)

	progression = player.get_node("Progression")
	progression.connect(_xp_signal(progression), _on_xp_changed)
	progression.connect("level_changed", _on_level_changed)
	_on_xp_changed(progression.get("experience"), progression.call("xp_required"))
	_on_level_changed(progression.get("level"))

func _xp_signal(component: Node) -> StringName:
	return &"xp_changed" if component.has_signal("xp_changed") else &"experience_changed"

func _on_xp_changed(current: int, required: int) -> void:
	exp_bar.max_value = required
	exp_bar.value = current

func _on_level_changed(new_level: int) -> void:
	level_label.text = "Level %d" % new_level

var actor: Node2D
var skill_status: Label
var stats: Label
var tracked: Label
var notice: Label
var fortune_label: Label
var notice_timeout := 0.0
var hud_update := 0.0

func _ready() -> void:
	var wallet_row := ValWalletRow.new()
	wallet_row.position = Vector2(16, 453)
	add_child(wallet_row)
	wallet_row.bind(GameState.loot_inventory, 20)
	health_bar = _resource_bar(health_art, margins, health_icon_offset, Color("#d8565f"), "♥")
	energy_bar = _resource_bar(energy_art, margins + Vector2(0, health_art.frame_size.y * resource_scale + resource_spacing),
		energy_icon_offset, Color("#f0cb54"), "ϟ")
	exp_bar.add_theme_stylebox_override("fill", _fill(Color("#74bd72")))
	skill_status = _hud_label(margins + Vector2(0, (health_art.frame_size.y + energy_art.frame_size.y) * resource_scale + resource_spacing + 4))
	stats = _hud_label(Vector2(16, 410))
	fortune_label = _hud_label(Vector2(16, 432))
	tracked = _hud_label(Vector2.ZERO)
	tracked.reparent($HUDRoot, false)
	tracked.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tracked.offset_left = -260.0
	tracked.offset_right = -journal_margin.x
	tracked.offset_top = journal_margin.y + 38.0 * journal_scale
	notice = _hud_label(Vector2(16, 368))
	session_menu = preload("res://ui/HUD/session_menus.gd").new()
	add_child(session_menu)
	_add_journal()
	GameState.game_event.connect(_on_game_event)
	_refresh_quest()

func _fill(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	return style

func _resource_bar(art: ValResourceArt, at: Vector2, offset: Vector2, color: Color, symbol: String) -> ValResourceBar:
	var bar := ValResourceBar.new()
	bar.art = art
	bar.position = at.round()
	bar.display_scale = resource_scale
	bar.icon_offset = offset
	bar.fallback_color = color
	bar.fallback_icon = symbol
	$HUDRoot.add_child(bar)
	return bar

func _add_journal() -> void:
	var button := Button.new()
	button.name = "Journal"
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.tooltip_text = "Quest Journal (J)"
	var image := health_art.resolve(journal_art)
	button.icon = image
	button.text = "J" if image != null else "Journal · J"
	button.expand_icon = image != null
	button.flat = image != null
	$HUDRoot.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	var extent := (Vector2(56, 32) if image != null else Vector2(108, 32)) * journal_scale
	button.offset_left = -journal_margin.x - extent.x
	button.offset_right = -journal_margin.x
	button.offset_top = journal_margin.y
	button.offset_bottom = journal_margin.y + extent.y
	button.pressed.connect(session_menu.open_journal)

func _energy_changed(value: float, limit: float) -> void:
	energy_bar.set_resource(value, limit)

func _energy_rejected() -> void:
	energy_bar.modulate = Color("#ff9a89")
	energy_flash = 0.23

func _energy_restored(_amount: float) -> void:
	energy_bar.modulate = Color("#fffbd1") * 1.25
	energy_flash = 0.3

func _hud_label(location: Vector2) -> Label:
	var label := Label.new()
	label.position = location
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_outline_color", Color("#10151b"))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", 14)
	add_child(label)
	return label

func _process(delta: float) -> void:
	if energy_flash > 0.0:
		energy_flash -= delta
		if energy_flash <= 0.0:
			energy_bar.modulate = Color.WHITE
	notice_timeout -= delta
	if notice_timeout <= 0:
		notice.text = ""
	if is_instance_valid(actor):
		var health_cap: float = actor.get("max_health") if "max_health" in actor else actor.get("maximum_health")
		health_bar.set_resource(actor.get("health"), health_cap)
	hud_update -= delta
	if hud_update > 0 or not is_instance_valid(actor):
		return
	hud_update = 0.15
	var tonics := 0
	for item in GameState.loot_inventory.items:
		if item.get("id") == "tonic":
			tonics += item.amount
	stats.text = "Q Tonic ×%d   1 Ability   K Skills   P Pause" % tonics
	skill_status.text = actor.skill_effects.status_text() if "skill_effects" in actor else ""
	fortune_label.text = "Fortune Slot · " + GameState.loot_inventory.fortune_slot.get("name", "Empty")
	var barrier := GameState.rank_barrier(progression.level) if GameState.has_character() else ""
	level_label.text = "Level %d · %s%s" % [progression.level, GameState.rank_definition().name,
		"" if barrier.is_empty() else " · " + barrier]
	if not barrier.is_empty():
		exp_bar.value = mini(progression.experience, progression.xp_required())

func _refresh_quest() -> void:
	tracked.text = GameState.QUEST_BOOK.objective_text(GameState, GameState.tracked_quest)
	tracked.visible = not tracked.text.is_empty()
	tracked.custom_minimum_size.x = 235
	tracked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _on_game_event(kind: String, payload: Dictionary) -> void:
	match kind:
		"mastery_level":
			notice.text = "%s Mastery increased to Level %d" % [payload.name, payload.level]
		"quest_update", "quest_complete", "journal":
			_refresh_quest()
			if kind != "journal":
				notice.text = "%s · %s" % [payload.name, "Completed" if kind == "quest_complete" else "Objective updated"]
		"collect":
			if GameState.preferences.values.loot_notice:
				notice.text = "+%d %s" % [payload.amount, payload.name]
		"xp": notice.text = "+%d XP" % payload.amount
		"level": notice.text = "Level %d reached" % payload.level
		"rank": notice.text = "Promoted to " + payload.name
		"reputation": notice.text = "%+d reputation · %s" % [payload.amount, payload.scope.capitalize()]
		"discover": notice.text = "Discovered " + payload.id.replace("_", " ").capitalize()
		"checkpoint": notice.text = "Checkpoint reached"
		"respawn": notice.text = "Defeated · Returned to this area's safe entry"
		"tonic": notice.text = "Healing Tonic used"
		"save_error": notice.text = "Autosave failed. Try saving from Pause."
		_: return
	notice_timeout = 3.0
