extends VBoxContainer

var health: ValResourceBar
var energy: ValResourceBar
var enemy: ValResourceBar
var label := Label.new()

func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	for art in [preload("res://ui/HUD/resources/health.tres"), preload("res://ui/HUD/resources/energy.tres")]:
		var bar := ValResourceBar.new()
		bar.art = art
		bar.display_scale = 3
		add_child(bar)
		if health == null:
			health = bar
		else:
			energy = bar
	enemy = preload("res://ui/HUD/resources/enemy_health_bar.tscn").instantiate()
	enemy.display_scale = 3
	add_child(enemy)
	add_child(label)
	var slider := HSlider.new()
	slider.max_value = 100.0
	slider.step = 1
	slider.custom_minimum_size.x = 384
	add_child(slider)
	slider.value_changed.connect(_preview)
	var row := HBoxContainer.new()
	add_child(row)
	for percentage in [100, 75, 50, 25, 10, 1, 0]:
		var button := Button.new()
		button.text = "%d%%" % percentage
		button.pressed.connect(func(): slider.value = percentage)
		row.add_child(button)
	slider.value = 100

func _preview(value: float) -> void:
	health.set_resource(value, 100)
	energy.set_resource(value, 100)
	enemy.set_resource(value, 100)
	label.text = "%d%% · Frame index %d" % [value, health.frame_index]
