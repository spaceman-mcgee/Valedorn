class_name ValPassiveCreature
extends CharacterBody2D

signal defeated(creature: ValPassiveCreature)

const HURTBOX := preload("res://actors/enemies/enemy_hurtbox.gd")
enum State { IDLE, WANDER, FORAGE, STARTLED, FLEE, RETURN, HURT, DEFEATED, INVESTIGATE }

var start_foraging := false
var species: ValPassiveSpecies
var identity := ""
var variant_index := -1
var home: Vector2
var radius: float
var area: Rect2
var walkable: Callable
var random := RandomNumberGenerator.new()
var state := State.IDLE
var health: int
var destination: Vector2
var threat: Vector2
var seconds: float
var direction := Vector2.RIGHT
var sprite := AnimatedSprite2D.new()
var static_sprite := Sprite2D.new()
var tint := Color.WHITE
var hurtbox: Area2D

func _ready() -> void:
	add_to_group("passive_wildlife")
	health = maxi(1, species.max_health)
	collision_layer = 0
	collision_mask = 1
	var shape := CircleShape2D.new()
	shape.radius = species.collision_radius
	add_child(_shape(shape))
	if species.can_take_damage():
		hurtbox = Area2D.new()
		hurtbox.name = "Hurtbox"
		hurtbox.set_script(HURTBOX)
		hurtbox.collision_layer = 2
		hurtbox.collision_mask = 0
		hurtbox.monitoring = false
		hurtbox.add_child(_shape(shape))
		add_child(hurtbox)

	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var variant: Dictionary = species.variants[variant_index] if variant_index >= 0 and variant_index < species.variants.size() else {}
	tint = Color(variant.get("color", Color.WHITE))
	sprite.sprite_frames = variant.get("frames", species.frames)
	static_sprite.texture = variant.get("texture", species.texture)
	sprite.position.y = -species.sprite_dimensions.y / 2.0
	static_sprite.position = sprite.position
	sprite.modulate = tint
	static_sprite.modulate = tint
	add_child(sprite)
	add_child(static_sprite)
	_enter_idle()
	if start_foraging:
		_enter_forage()
	_update_visual()

func _shape(shape: Shape2D) -> CollisionShape2D:
	var result := CollisionShape2D.new()
	result.shape = shape
	return result

func _enter_idle() -> void:
	state = State.IDLE
	seconds = random.randf_range(species.idle_seconds.x, species.idle_seconds.y)

func _enter_forage() -> void:
	state = State.FORAGE
	seconds = random.randf_range(species.forage_seconds.x, species.forage_seconds.y)

func _valid_step(point: Vector2) -> bool:
	return home.distance_squared_to(point) <= radius * radius \
		and (not area.has_area() or area.has_point(point)) \
		and (not walkable.is_valid() or walkable.call(point))

func _choose_destination(fleeing: bool) -> bool:
	for attempt in 12:
		var heading := Vector2.from_angle(random.randf_range(0.0, TAU))
		var distance := sqrt(random.randf()) * radius
		var point := home + heading * distance
		if fleeing:
			var away := (global_position - threat).normalized()
			if away.is_zero_approx():
				away = direction
			point = global_position + away.rotated(random.randf_range(-1.1, 1.1)) \
				* random.randf_range(8.0, maxf(8.0, minf(species.flee_distance, radius)))
		if not _valid_step(point) or global_position.distance_squared_to(point) < 36.0:
			continue
		var motion := point - global_position
		if not _valid_step(global_position + motion * 0.5) or test_move(global_transform, motion):
			continue
		destination = point
		return true
	return false

func _physics_process(delta: float) -> void:
	seconds -= delta
	var speed := species.speed
	match state:
		State.IDLE:
			if seconds <= 0:
				if ValChance.roll(random, species.forage_chance.x, species.forage_chance.y):
					_enter_forage()
				elif _choose_destination(false):
					state = State.WANDER
					seconds = random.randf_range(species.wander_seconds.x, species.wander_seconds.y)
				else:
					_enter_idle()
		State.HURT, State.STARTLED, State.FORAGE:
			if seconds <= 0:
				if state == State.HURT and _choose_destination(true):
					state = State.FLEE
					seconds = species.flee_seconds
				else:
					_enter_idle()
		State.FLEE:
			speed = species.flee_speed
			if seconds <= 0 or global_position.distance_squared_to(destination) < 9.0:
				state = State.RETURN
				destination = home
				seconds = 4.0
		State.WANDER, State.RETURN, State.INVESTIGATE:
			if seconds <= 0 or global_position.distance_squared_to(destination) < 9.0:
				_enter_idle()
	var moving := state in [State.WANDER, State.FLEE, State.RETURN, State.INVESTIGATE]
	var desired := global_position.direction_to(destination) * speed if moving else Vector2.ZERO
	velocity = velocity.move_toward(desired, species.acceleration * delta)
	if moving and not desired.is_zero_approx():
		direction = desired.normalized()
	if not velocity.is_zero_approx():
		if not _valid_step(global_position + velocity * delta) or move_and_collide(velocity * delta) != null:
			velocity = Vector2.ZERO
			if moving:
				_enter_idle()
	_update_visual()

func react(point: Vector2) -> void:
	if state == State.DEFEATED or not is_physics_processing() or species.awareness_radius <= 0 \
			or global_position.distance_squared_to(point) > species.awareness_radius ** 2:
		return
	threat = point
	match species.nearby_reaction:
		ValPassiveSpecies.Reaction.IGNORE:
			return
		ValPassiveSpecies.Reaction.FLEE:
			state = State.HURT
			seconds = species.hurt_seconds
		ValPassiveSpecies.Reaction.INVESTIGATE:
			var step := (point - global_position).limit_length(radius / 2.0)
			if not _valid_step(global_position + step) or test_move(global_transform, step):
				return
			destination = global_position + step
			state = State.INVESTIGATE
			seconds = species.investigation_seconds
		_:
			state = State.STARTLED
			seconds = species.startled_seconds
	if species.reaction_sound != null:
		var audio := AudioStreamPlayer2D.new()
		audio.stream = species.reaction_sound
		audio.bus = &"Effects"
		audio.finished.connect(audio.queue_free)
		add_child(audio)
		audio.play()

func take_damage(amount: int) -> void:
	if not species.can_take_damage() or state == State.DEFEATED or amount <= 0:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var point := player.global_position if player != null else global_position
	state = State.HURT
	seconds = species.hurt_seconds
	threat = point
	# Hits are infrequent. Only currently loaded wildlife receives this local event.
	for other: ValPassiveCreature in get_tree().get_nodes_in_group("passive_wildlife"):
		if other != self:
			other.react(global_position)
	health = maxi(0, health - amount)
	if health > 0:
		return
	state = State.DEFEATED
	velocity = Vector2.ZERO
	hurtbox.set_deferred("collision_layer", 0)
	set_physics_process(false)
	defeated.emit(self)
	if species.defeat_animation_seconds > 0.0 and _update_visual():
		await get_tree().create_timer(species.defeat_animation_seconds, false).timeout
	queue_free()

func _update_visual() -> bool:
	var stems := ["idle", "walk", species.forage_animation, "startled", "flee", "walk", "hurt", "defeat", "investigate"]
	var stem: String = species.animations.get(stems[state], stems[state])
	var facing := _direction_suffix()
	var mirror := false
	var animation := StringName(stem + facing)
	var frames := sprite.sprite_frames
	if frames != null and not frames.has_animation(animation):
		if species.mirror_west and "w" in facing:
			animation = StringName(stem + facing.replace("w", "e"))
			mirror = frames.has_animation(animation)
		if not frames.has_animation(animation):
			animation = StringName(stem if frames.has_animation(stem) or state == State.DEFEATED else "idle")
	var animated := frames != null and frames.has_animation(animation) and frames.get_frame_count(animation) > 0
	sprite.visible = animated
	static_sprite.visible = not animated and static_sprite.texture != null
	sprite.flip_h = mirror
	static_sprite.flip_h = species.mirror_west and direction.x < -0.1
	if animated and (sprite.animation != animation or not sprite.is_playing()):
		sprite.play(animation)
	queue_redraw()
	return animated

func _direction_suffix() -> String:
	if species.directions <= 1:
		return ""
	var suffixes := ["_e", "_s", "_w", "_n"] if species.directions == 4 else ["_e", "_se", "_s", "_sw", "_w", "_nw", "_n", "_ne"]
	return suffixes[posmod(roundi(direction.angle() * suffixes.size() / TAU), suffixes.size())]

func _draw() -> void:
	if sprite.visible or static_sprite.visible:
		return
	# Temporary silhouettes sized independently of player art.
	var size := species.sprite_dimensions
	var face := signf(direction.x) if absf(direction.x) > 0.1 else 1.0
	var body := Vector2(0, -size.y * 0.4)
	var head := Vector2(face * size.x * 0.35, -size.y * (0.30 if state == State.FORAGE else 0.72))
	draw_circle(body, size.y * 0.36, tint)
	draw_circle(head, size.y * 0.22, tint.lightened(0.1))
	draw_circle(head + Vector2(face * size.x * 0.09, -1), 1.5, Color("#262323"))
	if species.category == ValPassiveSpecies.Category.HARVESTABLE:
		draw_circle(head + Vector2(face * 5, 2), 2.3, Color("#f0b649"))
		draw_circle(head + Vector2(0, -4), 2.0, Color("#e96252"))
	else:
		draw_line(body + Vector2(-6, 3), Vector2(-6, 0), tint.darkened(0.35), 3)
		draw_line(body + Vector2(6, 3), Vector2(6, 0), tint.darkened(0.35), 3)
