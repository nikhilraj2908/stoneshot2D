class_name Target2D
extends Area2D
## Concentric gold-and-stone target matching the Stone Shot 2D style.

signal target_hit

@export var outer_radius: float = 34.0
@export var inner_radius: float = 16.0

var _hit: bool = false
var _pulse: float = 0.0
var _burst: Array[Dictionary] = []

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	queue_redraw()

func reset_target() -> void:
	_hit = false
	_burst.clear()
	scale = Vector2.ONE

func _process(delta: float) -> void:
	_pulse += delta
	for i in range(_burst.size() - 1, -1, -1):
		var b := _burst[i]
		b["life"] = float(b["life"]) - delta
		if float(b["life"]) <= 0.0:
			_burst.remove_at(i)
		else:
			b["pos"] = Vector2(b["pos"]) + Vector2(b["vel"]) * delta
	queue_redraw()

func _draw() -> void:
	var pulse_r := outer_radius + sin(_pulse * 3.2) * 2.0
	# Subtle golden halo
	draw_circle(Vector2.ZERO, pulse_r + 6.0, Color(1.0, 0.78, 0.20, 0.22))
	# Outer warm gold ring
	draw_circle(Vector2.ZERO, pulse_r, Color("#FFBE24"))
	# Cream inner ring
	draw_circle(Vector2.ZERO, outer_radius * 0.72, Color("#FFF4D4"))
	# Dark stone center
	draw_circle(Vector2.ZERO, inner_radius, Color(0.16, 0.18, 0.20, 1.0))

	for b in _burst:
		var life := float(b["life"]) / 0.45
		draw_circle(b["pos"], 4.5 * life, Color(1.0, 0.85, 0.30, life))

	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(-30, -outer_radius - 10), "TARGET", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#FFE48A"))

func _on_body_entered(body: Node2D) -> void:
	if _hit:
		return
	if body is Stone2D:
		_hit = true
		for i in range(14):
			var a := float(i) / 14.0 * TAU
			_burst.append({"pos": Vector2.ZERO, "vel": Vector2(cos(a), sin(a)) * randf_range(70.0, 150.0), "life": 0.45})
		var audio := get_node_or_null("/root/AudioManager")
		if audio:
			audio.play_sfx("target_hit")
		var sm := get_node_or_null("/root/SaveManager")
		if sm and bool(sm.get_setting("vibration", true)):
			Input.vibrate_handheld(45)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.25, 1.25), 0.08)
		tw.tween_property(self, "scale", Vector2.ONE, 0.16)
		target_hit.emit()
