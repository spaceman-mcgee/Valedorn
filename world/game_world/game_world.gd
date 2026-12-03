extends Node2D

@export var player_scene: PackedScene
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
	world_loot.valid_position = func(point: Vector2): return Rect2(0, 0, 960, 540).has_point(to_local(point))
	for enemy in get_children():
		if enemy.has_signal("defeated"):
			enemy.defeated.connect(_enemy_reward.bind(enemy))

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F6:
			get_tree().change_scene_to_file("res://world/dungeons/dungeon.tscn")
		KEY_F7:
			get_tree().change_scene_to_file("res://world/dungeons/greenfold/greenfold.tscn")
		KEY_F8:
			get_tree().change_scene_to_file("res://world/travel/greenmere/greenmere_road.tscn")

		KEY_F10:
			get_tree().change_scene_to_file("res://ui/loot/loose_ends.tscn")
		KEY_E:
			var player := get_tree().get_first_node_in_group("player") as Node2D
			if not chest_opened and player != null and player.global_position.distance_to($LootChest.global_position) < 55:
				chest_opened = true
				world_loot.rewards(ARENA_CHEST, $LootChest.global_position, "Training Arena", 1, "arena/chest", randi())
				var gold := {"kind": "gold", "uid": "arena/gold/%d" % randi(), "amount": 28}
				world_loot.scatter([gold], $LootChest.global_position + Vector2(0, 8))
				$LootChest.hide()

func _enemy_reward(enemy: Node2D) -> void:
	var table: ValLootTable = enemy.loot_table if enemy.loot_table != null else ValWorldLoot.ENEMY_TABLE
	world_loot.rewards(table, enemy.global_position, "Training Arena", 1, "arena/enemy", randi())
	if enemy.bonus_loot_table != null:
		world_loot.rewards(enemy.bonus_loot_table, enemy.global_position, "Training Arena", 1, "arena/bonus", randi())
