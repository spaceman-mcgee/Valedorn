extends StaticBody2D
## Each rectangle defines an uninterrupted line of trees and a matching solid barrier.

const TREE = preload("res://assets/props/tree1.png")
@export var rows: Array[Rect2]

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	for row in rows:
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = row.size
		collider.shape = shape
		collider.position = row.get_center()
		add_child(collider)
		var horizontal := row.size.x > row.size.y
		var count := maxi(1, ceili(maxf(row.size.x, row.size.y) / 42.0))
		for index in count:
			var ratio := (index + 0.5) / count
			var tree := Sprite2D.new()
			tree.texture = TREE
			tree.scale = Vector2(2, 2)
			tree.position = (Vector2(row.position.x + row.size.x * ratio, row.get_center().y)
				if horizontal else Vector2(row.get_center().x, row.position.y + row.size.y * ratio))
			tree.position.y -= 13.0
			tree.z_index = 2
			add_child(tree)
