class_name BoostPad2D
extends Area2D
## Blue directional speed booster pad ("» BOOST »") with cooldown.

var pad_size: Vector2 = Vector2(120, 68)
var boost_dir: Vector2 = Vector2.RIGHT
var boost_power: float = 520.0
var _cd: float = 0.0

func setup(pos: Vector2, size: Vector2, dir: Vector2, power: float) -> void:
	collision_layer = 16
	collision_mask = 2
	position = pos
	pad_size = size
	boost_dir = dir.normalized()
	boost_power = power

	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = pad_size
	cs.shape = shape
	add_child(cs)
	body_entered.connect(_on_body_entered)
	queue_redraw()

var _t: float = 0.0

func _process(delta: float) -> void:
	if _cd > 0.0:
		_cd -= delta
	_t += delta
	queue_redraw()

func _draw() -> void:
	var half := pad_size * 0.5
	var r := Rect2(-half, pad_size)
	var glow := 0.22 + 0.10 * sin(_t * 4.5)
	draw_rect(Rect2(-half - Vector2(3, 3), pad_size + Vector2(6, 6)), Color(0.15, 0.79, 0.96, glow), true)
	draw_rect(r, Color(0.05, 0.48, 0.72, 1.0), true)
	draw_rect(r, Color(0.35, 0.88, 1.0, 0.92), false, 2.5)
	var font := ThemeDB.fallback_font
	if font:
		var arrow_txt := "» BOOST »"
		if absf(boost_dir.y) > absf(boost_dir.x):
			arrow_txt = "v BOOST v" if boost_dir.y > 0 else "^ BOOST ^"
		elif boost_dir.x < 0:
			arrow_txt = "« BOOST «"
		draw_string(font, Vector2(-38, 6), arrow_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.96, 0.99, 1.0, 0.98))

func _on_body_entered(body: Node2D) -> void:
	if _cd > 0.0:
		return
	if body is Stone2D and body.is_moving:
		_cd = 0.45
		body.apply_boost(boost_dir * boost_power)
		var audio := get_node_or_null("/root/AudioManager")
		if audio:
			audio.play_sfx("boost")
