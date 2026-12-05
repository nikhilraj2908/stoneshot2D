class_name SurfaceZone2D
extends Area2D
## Parameterized 2D surface zone supporting Sand (high drag), Ice (low friction), and Water (hazard).

enum ZoneType { SAND, ICE, WATER }

var zone_type: ZoneType = ZoneType.SAND
var zone_size: Vector2 = Vector2(180, 120)

func setup(rect: Rect2, ztype: ZoneType) -> void:
	collision_layer = 16
	collision_mask = 2
	zone_type = ztype
	zone_size = rect.size
	position = rect.get_center()

	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = zone_size
	cs.shape = shape
	add_child(cs)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	queue_redraw()

var _t: float = 0.0

func _process(delta: float) -> void:
	if zone_type in [ZoneType.WATER, ZoneType.ICE]:
		_t += delta
		queue_redraw()

func _draw() -> void:
	var half := zone_size * 0.5
	var r := Rect2(-half, zone_size)
	match zone_type:
		ZoneType.SAND:
			draw_rect(r, Color(0.86, 0.72, 0.40, 0.94), true)
			for i in range(4):
				var sy := -half.y + zone_size.y * (0.2 + float(i) * 0.2)
				draw_line(Vector2(-half.x + 12, sy), Vector2(half.x - 12, sy + 4), Color(0.74, 0.58, 0.28, 0.45), 2.0)
			draw_rect(r, Color(0.96, 0.86, 0.58, 0.8), false, 2.0)
		ZoneType.ICE:
			draw_rect(r, Color(0.42, 0.88, 0.98, 0.72), true)
			var sheen_x := fmod(_t * 40.0, zone_size.x + 40.0) - half.x - 20.0
			var x0 := clampf(sheen_x, -half.x + 4, half.x - 4)
			var x1 := clampf(sheen_x + 28.0, -half.x + 4, half.x - 4)
			draw_line(Vector2(x0, half.y - 6), Vector2(x1, -half.y + 6), Color(0.90, 0.99, 1.0, 0.42), 5.0)
			draw_rect(r, Color(0.82, 0.98, 1.0, 0.92), false, 2.5)
		ZoneType.WATER:
			draw_rect(r, Color(0.08, 0.48, 0.78, 0.92), true)
			for i in range(4):
				var ry := -half.y + zone_size.y * (0.20 + float(i) * 0.20)
				var shift := sin(_t * 2.6 + float(i) * 1.4) * 8.0
				draw_line(Vector2(-half.x + 14 + shift, ry), Vector2(half.x - 14 + shift, ry), Color(0.55, 0.88, 1.0, 0.48), 2.0)
			draw_rect(r, Color(0.55, 0.90, 1.0, 0.92), false, 2.5)

func _on_body_entered(body: Node2D) -> void:
	if not (body is Stone2D):
		return
	match zone_type:
		ZoneType.SAND:
			body.surface_friction_mult = 3.6
		ZoneType.ICE:
			body.surface_friction_mult = 0.25
		ZoneType.WATER:
			body.trigger_water_hazard()

func _on_body_exited(body: Node2D) -> void:
	if body is Stone2D and zone_type in [ZoneType.SAND, ZoneType.ICE]:
		body.surface_friction_mult = 1.0
