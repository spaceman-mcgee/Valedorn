class_name ValLootTable
extends Resource

@export var pool_id := "woodland"
@export var knot_title := "Woodland"
@export var drop_chance := Vector2i(5, 7)
@export var rolls := 2
@export var knot_chance := Vector2i(4, 7)
@export var perfect_chance := Vector2i(1, 343)
@export var allow_perfect := true
@export var protect_generated_equipment := false
@export var manual_pickup := false
@export var pickup_radius := 28.0
## Each entry has kind and weight. Ordinary items also have id, name and amount.
@export var entries: Array[Dictionary]
@export var treasure_pool: ValTreasurePool
@export var treasure_owner := ""

## Per-table quantity ranges, e.g. bronze: Vector2i(12, 24).
@export var coin_quantities: Dictionary
## Optional regional keys and ascending minimum encounter levels can override quantities.
@export var regional_coin_quantities: Dictionary
@export var level_coin_quantities: Dictionary
@export_enum("random", "bronze", "silver", "gold") var fixed_coin := "random"
