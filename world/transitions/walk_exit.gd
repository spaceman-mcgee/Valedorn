class_name ValWalkExit
extends Area2D

@export_file("*.tscn") var destination: String
@export var arrival := ""
@export var resume_checkpoint := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_travel.call_deferred(body)

func _travel(body: Node2D) -> void:
	if is_inside_tree() and is_instance_valid(body) and body == GameState.active_player:
		GameState.travel_to(destination, arrival, resume_checkpoint)

static func add_exit(parent: Node2D, point: Vector2, size: Vector2, scene: String,
		spawn: String, resume := false) -> void:
	var portal := ValWalkExit.new()
	portal.position = point
	portal.destination = scene
	portal.arrival = spawn
	portal.resume_checkpoint = resume
	var shape := RectangleShape2D.new()
	shape.size = size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	portal.add_child(collider)
	parent.add_child(portal)
