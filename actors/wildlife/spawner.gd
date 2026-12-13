@tool
class_name ValPassiveSpawner
extends Node2D

@export var species: ValPassiveSpecies
@export var placement_id := ""
@export var region_id := "greenmere"
@export_range(1, 100) var count := 3
@export var seed_value := 7
@export var spawn_radius := 64.0
## Negative values use the species default.
@export var wander_radius := -1.0
@export var respawn_hours := -1.0
@export var movement_bounds := Rect2()
@export var activation_distance := 540.0
@export var fixed_variant := -1
@export var start_foraging := false
@export_enum("Species timer", "Never", "Regional refresh") var respawn_policy := 0

var refresh_epoch: Callable
var walkable: Callable
var active := {}
var pending_loot: ValWorldLoot
var tick := 0.0

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	set_process(false)
	if placement_id.is_empty() or species == null or species.id.is_empty():
		set_physics_process(false)
		return
	pending_loot = ValWorldLoot.new()
	pending_loot.valid_position = _allowed
	add_child(pending_loot)
	tick = float(posmod(hash(identity_prefix()), 500)) / 1000.0
	call_deferred("restore_population")

func clock_hours() -> float:
	return GameState.world_day * 24.0 + GameState.day_seconds * 24.0 / maxf(1.0, GameState.seconds_per_day)

func identity_prefix() -> String:
	return "%s/%s/%s" % [region_id, placement_id, species.id]

func restore_population() -> void:
	for index in count:
		var identity := "%s/%d" % [identity_prefix(), index]
		if is_instance_valid(active.get(identity)):
			continue
		var random := RandomNumberGenerator.new()
		random.seed = hash([GameState.world_seed, seed_value, identity])
		var record: Dictionary = GameState.wildlife.get(identity, {})
		if record.is_empty():
			var home := _find_home(random)
			if not home.is_finite():
				continue
			record = {"home": to_local(home), "variant": _pick_variant(random), "generation": 0, "alive": true}
			GameState.wildlife[identity] = record
		if not record.alive:
			if not _respawn_due(record):
				continue
			if not _clear_home(to_global(record.home)):
				continue
			record.generation += 1
			record.alive = true
		if not _clear_home(to_global(record.home)):
			continue
		var actor := ValPassiveCreature.new()
		actor.species = species
		actor.start_foraging = start_foraging
		actor.identity = identity
		actor.position = record.home
		actor.home = to_global(record.home)
		actor.variant_index = record.variant
		actor.radius = species.wander_radius if wander_radius < 0.0 else wander_radius
		actor.area = Rect2(to_global(movement_bounds.position), movement_bounds.size)
		actor.walkable = walkable
		actor.random.seed = hash([random.seed, record.generation])
		actor.defeated.connect(_on_defeated, CONNECT_ONE_SHOT)
		add_child(actor)
		active[identity] = actor
	for identity: String in GameState.wildlife_rewards.keys():
		if not identity.begins_with(identity_prefix() + "/"):
			continue
		var reward: Dictionary = GameState.wildlife_rewards[identity]
		var unclaimed: Array = reward.items.filter(func(item: Dictionary): return not GameState.loot_inventory.claimed.has(item.uid))
		if unclaimed.is_empty():
			GameState.wildlife_rewards.erase(identity)
		else:
			pending_loot.scatter(unclaimed, to_global(reward.position), reward.radius, reward.manual)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	tick -= delta
	if tick > 0.0:
		return
	tick = 0.5
	var player := GameState.active_player
	for creature: ValPassiveCreature in active.values():
		var nearby := is_instance_valid(player) and creature.global_position.distance_squared_to(player.global_position) <= activation_distance ** 2
		if creature.is_physics_processing() != nearby:
			creature.set_physics_process(nearby)
			if not nearby:
				creature.sprite.pause()
	if active.size() < count or not GameState.wildlife_rewards.is_empty():
		restore_population()

func _allowed(point: Vector2) -> bool:
	return (not movement_bounds.has_area() or movement_bounds.has_point(to_local(point))) \
		and (not walkable.is_valid() or walkable.call(point))

func _clear_home(point: Vector2) -> bool:
	if not _allowed(point):
		return false
	var body := CircleShape2D.new()
	body.radius = species.collision_radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body
	query.transform.origin = point
	query.collision_mask = 1
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func _find_home(random: RandomNumberGenerator) -> Vector2:
	for attempt in 28:
		var point := global_position + Vector2.from_angle(random.randf() * TAU) * sqrt(random.randf()) * spawn_radius
		if not _clear_home(point):
			continue
		var separated := true
		for actor: ValPassiveCreature in active.values():
			if actor.home.distance_squared_to(point) < (species.collision_radius * 2.0) ** 2:
				separated = false
				break
		if separated:
			return point
	return Vector2.INF

func _pick_variant(random: RandomNumberGenerator) -> int:
	if fixed_variant >= 0 and fixed_variant < species.variants.size():
		return fixed_variant
	var weight := 0
	for variant in species.variants:
		weight += maxi(0, variant.get("weight", 1))
	if weight == 0:
		return -1
	var roll := random.randi_range(1, weight)
	for index in species.variants.size():
		roll -= maxi(0, species.variants[index].get("weight", 1))
		if roll <= 0:
			return index
	return -1

func _respawn_due(record: Dictionary) -> bool:
	if respawn_policy == 1:
		return false
	if record.has("respawn_epoch"):
		return refresh_epoch.is_valid() and refresh_epoch.call() >= record.respawn_epoch
	var due: float = record.get("respawn_at", -1.0)
	return due >= 0.0 and clock_hours() >= due

func _on_defeated(creature: ValPassiveCreature) -> void:
	active.erase(creature.identity)
	var record: Dictionary = GameState.wildlife[creature.identity]
	record.alive = false
	var delay := species.respawn_hours if respawn_hours < 0.0 else respawn_hours
	record.erase("respawn_epoch")
	record.respawn_at = clock_hours() + delay if delay > 0.0 and respawn_policy == 0 else -1.0
	if respawn_policy == 2 and refresh_epoch.is_valid():
		record.respawn_epoch = int(refresh_epoch.call()) + 1
	if species.loot != null:
		var source := "%s/%d" % [creature.identity, record.generation]
		var items := ValLootService.generate(species.loot, region_id, 1, source, hash(source))
		if not items.is_empty():
			GameState.wildlife_rewards[source] = {"items": items, "position": to_local(creature.global_position),
				"radius": species.loot.pickup_radius, "manual": species.loot.manual_pickup}
			pending_loot.scatter(items, creature.global_position, species.loot.pickup_radius, species.loot.manual_pickup)
	if species.defeat_effect != null and not GameState.preferences.values.reduced_effects:
		_spawn_effect.call_deferred(creature.global_position)
	GameState.autosave()

func _spawn_effect(point: Vector2) -> void:
	if species.id == "chicken" and ValFoundry.play(self, "impacts/death-poof", point, 0.60) != null:
		return
	var effect := species.defeat_effect.instantiate() as Node2D
	effect.position = to_local(point)
	add_child(effect)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()

func _draw() -> void:
	if Engine.is_editor_hint() and species != null:
		var radius := species.wander_radius if wander_radius < 0.0 else wander_radius
		draw_arc(Vector2.ZERO, radius + spawn_radius, 0.0, TAU, 48, Color("92ce80"), 1.0)
		draw_arc(Vector2.ZERO, spawn_radius, 0.0, TAU, 32, Color("ffca6c"), 1.0)
		if movement_bounds.has_area():
			draw_rect(movement_bounds, Color("9cd8ff"), false, 1.0)
