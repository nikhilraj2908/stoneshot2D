class_name Arena2D
extends Node2D
## Draws the striped green grass arena with cream border and creates the 4 physics boundary walls.

@export var arena_rect: Rect2 = Rect2(40, 96, 1200, 510)
@export var stripe_width: float = 48.0

func _ready() -> void:
	_build_boundary_walls()
	queue_redraw()

func _draw() -> void:
	# Outer dark frame shadow
	draw_rect(Rect2(arena_rect.position - Vector2(6, 6), arena_rect.size + Vector2(12, 12)), Color(0.02, 0.08, 0.12, 0.85), true)

	# Alternating vertical grass stripes with subtle grass texture ticks
	var x := arena_rect.position.x
	var idx := 0
	while x < arena_rect.end.x:
		var w := minf(stripe_width, arena_rect.end.x - x)
		var col := Color(0.41, 0.62, 0.28, 1.0) if (idx % 2 == 0) else Color(0.36, 0.56, 0.24, 1.0)
		draw_rect(Rect2(x, arena_rect.position.y, w, arena_rect.size.y), col, true)
		var gx := x + w * 0.5
		for gy_idx in range(6):
			var gy := arena_rect.position.y + 42.0 + float(gy_idx) * 82.0 + float((idx % 2) * 28)
			if gy < arena_rect.end.y - 16.0:
				draw_line(Vector2(gx - 3, gy), Vector2(gx - 5, gy - 6), Color(0.55, 0.76, 0.38, 0.32), 1.4)
				draw_line(Vector2(gx + 2, gy), Vector2(gx + 4, gy - 5), Color(0.55, 0.76, 0.38, 0.32), 1.4)
		x += stripe_width
		idx += 1

	# Crisp inner cream/gold-tinted border
	draw_rect(arena_rect, Color(0.92, 0.96, 0.85, 0.90), false, 3.0)
	draw_rect(Rect2(arena_rect.position - Vector2(3, 3), arena_rect.size + Vector2(6, 6)), Color(0.15, 0.79, 0.96, 0.35), false, 2.0)

func _build_boundary_walls() -> void:
	var wall_body := StaticBody2D.new()
	wall_body.name = "ArenaBounds"
	wall_body.collision_layer = 1
	wall_body.collision_mask = 2
	add_child(wall_body)

	var t := 32.0
	var r := arena_rect
	_add_wall_rect(wall_body, Rect2(r.position.x - t, r.position.y - t, r.size.x + t * 2, t)) # Top
	_add_wall_rect(wall_body, Rect2(r.position.x - t, r.end.y, r.size.x + t * 2, t))        # Bottom
	_add_wall_rect(wall_body, Rect2(r.position.x - t, r.position.y, t, r.size.y))           # Left
	_add_wall_rect(wall_body, Rect2(r.end.x, r.position.y, t, r.size.y))                    # Right

func _add_wall_rect(parent: StaticBody2D, rect: Rect2) -> void:
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	cs.shape = shape
	cs.position = rect.get_center()
	parent.add_child(cs)
