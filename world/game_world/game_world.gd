extends Node2D

@export var player_scene: PackedScene
@export var opening_help := PackedStringArray([
	"WASD move · Mouse aim · Left click attack · Right click charge",
	"Space dodge · 1 class ability · E interact · Q use tonic",
	"Press F9 for Greenmere. The supply chest here holds a Fateknot.",
])
var help_line := 0
const ARENA_CHEST: ValLootTable = preload("res://data/loot/arena_chest.tres")
var world_loot := ValWorldLoot.new()
var chest_opened := false
@onready var player_spawn: Marker2D = $PlayerSpawn

func _ready() -> void:
	if player_scene == null:
		push_error("GameWorld needs a ClassEntry scene.")
		return

	var entry := player_scene.instantiate() as ValClassEntry
	entry.position = to_local(player_spawn.global_position)
	entry.player_changed.connect($HUD.bind_player)
	add_child(entry)
	add_child(world_loot)
	_restore_chest()
	_show_opening_help()
	world_loot.valid_position = func(point: Vector2): return Rect2(0, 0, 960, 540).has_point(to_local(point))
	for enemy in get_children():
		if enemy.has_signal("defeated"):
			enemy.defeated.connect(_enemy_reward.bind(enemy))

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_TAB:
			help_line += 1
			_show_opening_help()
		KEY_F6:
			GameState.travel_to("res://world/dungeons/dungeon.tscn")
		KEY_F7:
			GameState.travel_to(GameState.GREENFOLD)
		KEY_F8:
			GameState.travel_to(GameState.TRAVEL, "A")

		KEY_F9:
			GameState.travel_to(GameState.SETTLEMENT)
		KEY_F10:
			GameState.travel_to(GameState.SHOP, "arena")
		KEY_E:
			var player := get_tree().get_first_node_in_group("player") as Node2D
			if not chest_opened and player != null and player.global_position.distance_to($LootChest.global_position) < 55:
				chest_opened = true
				_open_chest()
				ValFoundry.play(self, "ui/chest-open", $LootChest.global_position, 0.65)
				$LootChest.hide()

func _restore_chest() -> void:
	if GameState.economy.get("treasure_sources", {}).has("arena/chest"):
		chest_opened = true
		$LootChest.hide()
		_open_chest()

func _open_chest() -> void:
	var gold := {"kind": "gold", "id": "gold", "uid": "arena/chest/gold", "amount": 28}
	world_loot.rewards(ARENA_CHEST, $LootChest.global_position, "Training Arena", 1,
		"arena/chest", GameState.world_seed, [gold], true)

func _enemy_reward(enemy: Node2D) -> void:
	var table: ValLootTable = enemy.loot_table if enemy.loot_table != null else ValWorldLoot.ENEMY_TABLE
	world_loot.rewards(table, enemy.global_position, "Training Arena", 1, "arena/enemy", randi())
	if enemy.bonus_loot_table != null:
		world_loot.rewards(enemy.bonus_loot_table, enemy.global_position, "Training Arena", 1, "arena/bonus", randi())


func _show_opening_help() -> void:
	var label: Label = $CanvasLayer/OpeningHelp
	label.visible = help_line < opening_help.size()
	if label.visible:
		label.text = opening_help[help_line] + "   ·   Tab: next / dismiss"
