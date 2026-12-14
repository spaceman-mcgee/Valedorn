class_name ValCharacterSaves
extends RefCounted

const VERSION := 2
const DIRECTORY := "user://characters"
const LEGACY := "user://valedorn_playtest.cfg"

static func path(slot: int) -> String:
	return DIRECTORY.path_join("character_%03d.cfg" % slot)

static func slots() -> Array[int]:
	var result: Array[int] = []
	var directory := DirAccess.open(DIRECTORY) if DirAccess.dir_exists_absolute(DIRECTORY) else null
	var files := directory.get_files() if directory != null else PackedStringArray()
	for filename in files:
		if not filename.begins_with("character_") or not filename.ends_with(".cfg"):
			continue
		var number := filename.trim_prefix("character_").trim_suffix(".cfg")
		if number.is_valid_int() and number.to_int() > 0:
			result.append(number.to_int())
	result.sort()
	if FileAccess.file_exists(LEGACY):
		result.push_front(0)
	return result

static func next_slot() -> int:
	var existing := slots()
	return 1 if existing.is_empty() else existing.back() + 1

static func read(slot: int) -> ConfigFile:
	var data := ConfigFile.new()
	var source := LEGACY if slot == 0 else path(slot)
	if data.load(source) == OK:
		return data
	if slot > 0 and data.load(source + ".bak") == OK:
		return data
	return null

static func write(slot: int, data: ConfigFile) -> Error:
	var error := DirAccess.make_dir_recursive_absolute(DIRECTORY)
	if error != OK:
		return error
	var destination := path(slot)
	var temporary := destination + ".tmp"
	error = data.save(temporary)
	if error != OK:
		return error
	if FileAccess.file_exists(destination):
		error = DirAccess.copy_absolute(destination, destination + ".bak")
		if error != OK:
			return error
	return DirAccess.rename_absolute(temporary, destination)
