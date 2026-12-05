class_name MovingBlocker2D
extends AnimatableBody2D
## Sliding obstacle that moves smoothly between two endpoints.

var start_pos: Vector2 = Vector2.ZERO
var end_pos: Vector2 = Vector2.ZERO
var block_size: Vector2 = Vector2(46, 130)
var cycle_duration: float = 2.4
var _t: float = 0.0

func setup(p_start: Vector2, p_end: Vector2, size: Vector2, duration: float) -> void:
	collision_layer = 4
	collision_mask = 2
	sync_to_physics = true
	start_pos = p_start
	end_pos = p_end
	block_size = size
	cycle_duration = maxf(0.6, duration)
	position = start_pos

	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = block_size
	cs.shape = shape
	add_child(cs)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_t += delta
	var alpha := (sin(_t * TAU / cycle_duration) + 1.0) * 0.5
	position = start_pos.lerp(end_pos, alpha)

func _draw() -> void:
	var half := block_size * 0.5
	var r := Rect2(-half, block_size)
	draw_rect(Rect2(-half + Vector2(4, 5), block_size), Color(0, 0, 0, 0.32), true)
	draw_rect(r, Color(0.82, 0.22, 0.20, 1.0), true)
	# Hazard accent stripe down center
	var inner_w := maxf(4.0, block_size.x * 0.28)
	draw_rect(Rect2(Vector2(-inner_w * 0.5, -half.y + 6), Vector2(inner_w, maxf(4.0, block_size.y - 12))), Color(1.0, 0.72, 0.24, 0.45), true)
	draw_rect(r, Color(1.0, 0.88, 0.82, 0.95), false, 2.0)
