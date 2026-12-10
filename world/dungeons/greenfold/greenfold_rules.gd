class_name ValGreenfoldRules
extends RefCounted

const MAX_LAYER := 50
const CHECKPOINT_INTERVAL := 5

static func is_checkpoint(layer: int) -> bool:
	return layer % CHECKPOINT_INTERVAL == 0

static func area_count(layer: int) -> int:
	return 4 + floori(float(layer - 1) / 10.0)

static func configure_enemy(enemy: Node, layer: int) -> void:
	var depth := layer - 1
	enemy.max_health = 70 + depth * 3
	enemy.attack_damage = 14 + floori(depth * 0.45)
	enemy.move_speed = 100.0 + depth * 0.8
	enemy.xp_reward = 14 + floori(depth * 0.4)
	enemy.respawn_for_testing = false
