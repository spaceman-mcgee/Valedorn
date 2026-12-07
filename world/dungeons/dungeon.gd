extends Node2D

@export var dungeon_seed: int = 42017

const CAVE_PALETTE := preload("res://assets/tiles/cave/cave_ground.tres")
const ROOM = preload("res://world/dungeons/dungeon_room.tscn")
const ENEMY = preload("res://actors/enemies/hobgoblin/hobgoblin.tscn")
var remaining_guardians: int

const PLAYER = preload("res://world/class_entry/class_entry.tscn")

func _ready() -> void:
	var layout := ValDungeonLayout.generate(dungeon_seed)
	remaining_guardians = layout.size() - 1
	var surfaces := {}
	var room_size := ValDungeonRoom.SIZE / ValDungeonRoom.CELL
	for cell in layout:
		var room := ROOM.instantiate() as ValDungeonRoom
		room.position = Vector2(cell * ValDungeonRoom.SIZE)
		var doors: Array[Vector2i] = []
		for direction in ValDungeonLayout.DIRECTIONS:
			if layout.has(cell + direction):
				doors.append(direction)
		room.build(doors, [], Color("#453530"), 0, false)
		ValGroundPainter.fill_rect(surfaces, Rect2i(cell * room_size, room_size), 1)
		$Rooms.add_child(room)
		if cell == layout.front():
			var entry := PLAYER.instantiate() as ValClassEntry
			entry.position = room.get_node("EntrySpawn").global_position
			entry.player_changed.connect($HUD.bind_player)
			$Actors.add_child(entry)
		else:
			var enemy := ENEMY.instantiate() as CharacterBody2D
			enemy.position = room.get_node("EncounterSpawn").global_position
			enemy.respawn_for_testing = false
			enemy.defeated.connect(_on_guardian_defeated, CONNECT_ONE_SHOT)
			$Actors.add_child(enemy)

	var ground := ValCornerGround.new()
	ground.name = "GroundArt"
	ground.z_index = -2
	add_child(ground)
	ground.paint(CAVE_PALETTE, surfaces)
	_refresh_objective()

func _on_guardian_defeated() -> void:
	remaining_guardians -= 1
	if remaining_guardians == 0:
		GameState.dungeon_completed = true
	_refresh_objective()

func _refresh_objective() -> void:
	if remaining_guardians > 0:
		$HUD/Objective.text = "Guardians remaining: %d   •   Esc: menu" % remaining_guardians
	else:
		var status := "equipped" if GameState.charm_equipped else "available"
		$HUD/Objective.text = "Guardian Charm %s   •   E: equip/unequip   •   F5: save   •   Esc: menu" % status

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			GameState.travel_to(GameState.MENU)
		KEY_E:
			if remaining_guardians == 0:
				GameState.charm_equipped = not GameState.charm_equipped
				_refresh_objective()
		KEY_F5:
			var result := GameState.save_playtest()
			_refresh_objective()
			$HUD/Objective.text += "   •   Saved" if result == OK else "   •   Save unavailable"
