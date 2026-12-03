class_name ValPreferences
extends RefCounted

const PATH := "user://valedorn_settings.cfg"
var values := {"master": 1.0, "music": 1.0, "effects": 1.0, "fullscreen": false,
	"damage_numbers": true, "loot_notice": true, "reduced_effects": false, "autosave": true}

func load_preferences() -> void:
	var data := ConfigFile.new()
	if data.load(PATH) == OK:
		for key in values.keys():
			values[key] = data.get_value("settings", key, values[key])
	_apply()

func update(key: String, value: Variant) -> void:
	values[key] = value
	_apply()
	var data := ConfigFile.new()
	for option in values:
		data.set_value("settings", option, values[option])
	data.save(PATH)

func _apply() -> void:
	for bus in ["Master", "Music", "Effects"]:
		var index := AudioServer.get_bus_index(bus)
		if index < 0:
			AudioServer.add_bus()
			index = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
		var volume: float = values[bus.to_lower()]
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.001, volume)))
		AudioServer.set_bus_mute(index, volume <= 0)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
