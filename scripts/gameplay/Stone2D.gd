class_name Stone2D
extends CharacterBody2D
## Deterministic 2D arcade stone physics with sub-stepped bounce, friction zones, and water recovery.

signal launched
signal settled(pos: Vector2)
signal recovered(pos: Vector2, reason: String)
signal bounced(pos: Vector2)

@export var radius: float = 14.0
@export var bounce_restitution: float = 0.84
@export var base_friction: float = 0.95
@export var max_speed: float = 1550.0
@export var settle_speed: float = 16.0

var is_moving: bool = false
var last_safe_pos: Vector2 = Vector2.ZERO
var surface_friction_mult: float = 1.0
var _bounce_sfx_cd: float = 0.0
var _motion_timer: float = 0.0
var _vfx_particles: Array[Dictionary] = []

func _ready() -> void:
	last_safe_pos = global_position
	queue_redraw()

func _draw() -> void:
	# Lightweight impact & splash VFX (drawn in local space relative to stone)
	for p in _vfx_particles:
		var life := float(p["life"]) / float(p["max_life"])
		var col: Color = p["col"]
		col.a *= clampf(life, 0.0, 1.0)
		draw_circle(p["pos"], float(p["r"]) * life, col)

	# Soft drop shadow
	draw_circle(Vector2(3.0, 4.5), radius + 0.5, Color(0, 0, 0, 0.34))
	# Rim & 3D shaded stone body
	draw_circle(Vector2.ZERO, radius, Color(0.78, 0.78, 0.74, 1.0))
	draw_circle(Vector2(-1.2, -1.2), radius * 0.88, Color(0.96, 0.95, 0.91, 1.0))
	# Specular highlight
	draw_circle(Vector2(-radius * 0.32, -radius * 0.32), radius * 0.34, Color(1, 1, 1, 0.75))

func _spawn_burst(world_pos: Vector2, col: Color, count: int = 8) -> void:
	var local_origin := world_pos - global_position
	for i in range(count):
		var a := float(i) / float(count) * TAU + randf_range(-0.2, 0.2)
		var spd := randf_range(45.0, 125.0)
		_vfx_particles.append({
			"pos": local_origin,
			"vel": Vector2(cos(a), sin(a)) * spd,
			"r": randf_range(2.5, 5.0),
			"life": 0.28,
			"max_life": 0.28,
			"col": col,
		})

func reset_to(pos: Vector2) -> void:
	global_position = pos
	last_safe_pos = pos
	velocity = Vector2.ZERO
	is_moving = false
	_motion_timer = 0.0

func launch(launch_vel: Vector2) -> void:
	last_safe_pos = global_position
	velocity = launch_vel.limit_length(max_speed)
	is_moving = true
	_motion_timer = 0.0
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx("throw")
	launched.emit()

func apply_boost(boost_vel: Vector2) -> void:
	if not is_moving:
		return
	velocity = (velocity + boost_vel).limit_length(max_speed)

func trigger_water_hazard() -> void:
	if not is_moving:
		return
	var splash_pos := global_position
	is_moving = false
	velocity = Vector2.ZERO
	global_position = last_safe_pos
	_spawn_burst(splash_pos, Color(0.45, 0.88, 1.0, 0.95), 12)
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx("splash")
	recovered.emit(last_safe_pos, "Splashed into water!")

func _physics_process(delta: float) -> void:
	if not _vfx_particles.is_empty():
		for i in range(_vfx_particles.size() - 1, -1, -1):
			var pt := _vfx_particles[i]
			pt["life"] = float(pt["life"]) - delta
			if float(pt["life"]) <= 0.0:
				_vfx_particles.remove_at(i)
			else:
				pt["pos"] = Vector2(pt["pos"]) + Vector2(pt["vel"]) * delta
		queue_redraw()
	if _bounce_sfx_cd > 0.0:
		_bounce_sfx_cd -= delta
	if not is_moving:
		return

	_motion_timer += delta
	var remaining := delta
	for _step in range(3):
		var col := move_and_collide(velocity * remaining)
		if col == null:
			break
		velocity = velocity.bounce(col.get_normal()) * bounce_restitution
		if _bounce_sfx_cd <= 0.0:
			_bounce_sfx_cd = 0.08
			_spawn_burst(col.get_position(), Color(1.0, 0.85, 0.45, 0.95), 6)
			var audio := get_node_or_null("/root/AudioManager")
			if audio:
				audio.play_sfx("bounce")
			var lm := get_node_or_null("/root/LevelManager")
			if lm:
				lm.bounces_this_level += 1
			bounced.emit(col.get_position())
		remaining *= (1.0 - col.get_travel().length() / maxf(0.001, velocity.length() * remaining))
		if remaining <= 0.0001:
			break

	# Surface drag
	var drag := base_friction * surface_friction_mult
	velocity *= maxf(0.0, 1.0 - drag * delta)

	if velocity.length() < settle_speed or _motion_timer > 10.0:
		is_moving = false
		velocity = Vector2.ZERO
		settled.emit(global_position)
