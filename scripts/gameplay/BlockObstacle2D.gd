class_name BlockObstacle2D
extends StaticBody2D
## Grey stone blocker with cream border and subtle drop shadow matching Stone Shot 2D.

var block_size: Vector2 = Vector2(120, 120)

func setup(rect: Rect2, angle_deg: float = 0.0) -> void:
	collision_layer = 4
	collision_mask = 2
	block_size = rect.size
	position = rect.get_center()
	rotation_degrees = angle_deg

	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = block_size
	cs.shape = shape
	add_child(cs)
	queue_redraw()

func _draw() -> void:
	var half := block_size * 0.5
	var local_rect := Rect2(-half, block_size)
	# Drop shadow
	draw_rect(Rect2(-half + Vector2(5, 6), block_size), Color(0, 0, 0, 0.32), true)
	# Stone/concrete base
	draw_rect(local_rect, Color(0.58, 0.60, 0.62, 1.0), true)
	# Bevel highlights (top & left light, bottom & right dark)
	draw_line(Vector2(-half.x, -half.y + 1), Vector2(half.x, -half.y + 1), Color(0.84, 0.87, 0.90, 0.85), 3.0)
	draw_line(Vector2(-half.x + 1, -half.y), Vector2(-half.x + 1, half.y), Color(0.80, 0.83, 0.86, 0.75), 3.0)
	draw_line(Vector2(-half.x, half.y - 1), Vector2(half.x, half.y - 1), Color(0.32, 0.35, 0.38, 0.90), 3.0)
	draw_line(Vector2(half.x - 1, -half.y), Vector2(half.x - 1, half.y), Color(0.32, 0.35, 0.38, 0.90), 3.0)
	# Crisp border
	draw_rect(local_rect, Color(0.90, 0.92, 0.94, 0.85), false, 1.5)
