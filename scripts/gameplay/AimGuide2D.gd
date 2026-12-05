class_name AimGuide2D
extends Node2D
## Golf-style drag-back aim controller with POWER % label and multi-bounce dotted trajectory preview.

signal throw_released(launch_vel: Vector2)
signal aim_updated(power_pct: int)

@export var min_drag_px: float = 18.0
@export var max_drag_px: float = 190.0
@export var min_speed: float = 240.0
@export var max_speed: float = 1220.0
@export var preview_length_px: float = 520.0
@export var dot_spacing_px: float = 28.0
@export var max_bounces_preview: int = 2

var _is_dragging: bool = false
var _manual_preview: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _drag_current: Vector2 = Vector2.ZERO
var _power_ratio: float = 0.6
var _aim_dir: Vector2 = Vector2.RIGHT
var _stone: Stone2D = null
var _preview_dots: Array[Vector2] = []

func setup(stone: Stone2D) -> void:
	_stone = stone
	_aim_dir = Vector2.RIGHT
	_power_ratio = 0.6
	sync_manual_mode()

func sync_manual_mode() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	_manual_preview = bool(sm.get_setting("nav_controls", false)) if sm else false
	if _manual_preview and _stone != null:
		_compute_dotted_preview()
		aim_updated.emit(int(round(_power_ratio * 100.0)))
	elif not _is_dragging:
		_preview_dots.clear()
	queue_redraw()

func rotate_manual_aim(delta_rad: float) -> void:
	_aim_dir = _aim_dir.rotated(delta_rad).normalized()
	_manual_preview = true
	_compute_dotted_preview()
	queue_redraw()

func set_manual_power_pct(pct: float) -> void:
	_power_ratio = clampf(pct / 100.0, 0.05, 1.0)
	_manual_preview = true
	_compute_dotted_preview()
	aim_updated.emit(int(round(_power_ratio * 100.0)))
	queue_redraw()

func fire_manual_shot() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm and not gm.can_aim():
		return
	var speed := lerpf(min_speed, max_speed, clampf(_power_ratio, 0.05, 1.0))
	var vel := _aim_dir * speed
	_preview_dots.clear()
	queue_redraw()
	throw_released.emit(vel)

func _unhandled_input(event: InputEvent) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm and not gm.can_aim():
		if _is_dragging:
			_cancel_drag()
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_drag(event.position)
		elif _is_dragging:
			_end_drag()
	elif event is InputEventMouseMotion and _is_dragging:
		_update_drag(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed and not _is_dragging:
			_begin_drag(event.position)
		elif not event.pressed and _is_dragging:
			_end_drag()
	elif event is InputEventScreenDrag and _is_dragging:
		_update_drag(event.position)

func _begin_drag(pos: Vector2) -> void:
	_is_dragging = true
	_drag_start = pos
	_drag_current = pos
	_power_ratio = 0.0
	var gm := get_node_or_null("/root/GameManager")
	if gm:
		gm.transition_to(gm.State.AIMING)
	queue_redraw()

func _update_drag(pos: Vector2) -> void:
	_drag_current = pos
	var pull := _drag_start - _drag_current
	var len_px := pull.length()
	if len_px < min_drag_px:
		_power_ratio = 0.0
		_preview_dots.clear()
	else:
		_power_ratio = clampf((len_px - min_drag_px) / (max_drag_px - min_drag_px), 0.0, 1.0)
		_aim_dir = pull.normalized()
		_compute_dotted_preview()
		aim_updated.emit(int(round(_power_ratio * 100.0)))
	queue_redraw()

func _end_drag() -> void:
	_is_dragging = false
	_preview_dots.clear()
	queue_redraw()
	if _power_ratio <= 0.02:
		var gm := get_node_or_null("/root/GameManager")
		if gm and gm.current_state == gm.State.AIMING:
			gm.transition_to(gm.State.READY)
		return
	var speed := lerpf(min_speed, max_speed, _power_ratio)
	var vel := _aim_dir * speed
	if not _manual_preview:
		_power_ratio = 0.0
	throw_released.emit(vel)

func _cancel_drag() -> void:
	_is_dragging = false
	_power_ratio = 0.0
	_preview_dots.clear()
	queue_redraw()

func _compute_dotted_preview() -> void:
	_preview_dots.clear()
	if _stone == null:
		return
	var sm := get_node_or_null("/root/SaveManager")
	if sm and not bool(sm.get_setting("aim_assist", true)):
		return
	var space := get_world_2d().direct_space_state
	var total_len := preview_length_px * lerpf(0.45, 1.05, _power_ratio)
	var pos := _stone.global_position
	var dir := _aim_dir
	var remaining := total_len
	var bounces := 0
	var accum := dot_spacing_px

	while remaining > 4.0 and bounces <= max_bounces_preview:
		var query := PhysicsRayQueryParameters2D.create(pos, pos + dir * remaining)
		# Collide with ArenaWall (1) and Obstacle (4)
		query.collision_mask = 1 | 4
		query.exclude = [_stone.get_rid()]
		var hit := space.intersect_ray(query)
		var seg_end := pos + dir * remaining
		if not hit.is_empty():
			seg_end = hit["position"] - dir * 2.0

		var seg_len := pos.distance_to(seg_end)
		var d := accum
		while d <= seg_len:
			_preview_dots.append(pos + dir * d)
			d += dot_spacing_px
		accum = d - seg_len
		remaining -= seg_len

		if hit.is_empty():
			break
		dir = dir.bounce(hit["normal"]).normalized()
		pos = hit["position"] + hit["normal"] * 3.0
		bounces += 1

func _draw() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var can_show_manual: bool = _manual_preview and (gm == null or bool(gm.can_aim()))
	if (not _is_dragging and not can_show_manual) or _stone == null or _power_ratio <= 0.02:
		return
	var stone_local := to_local(_stone.global_position)
	# Pull-back white line
	var pull_end := stone_local - _aim_dir * lerpf(24.0, 125.0, _power_ratio)
	draw_line(stone_local, pull_end, Color(1, 1, 1, 0.92), 3.0, true)

	# Dotted bounce trajectory
	for pt in _preview_dots:
		draw_circle(to_local(pt), 3.6, Color(1, 1, 1, 0.92))

	# POWER XX% label
	var font := ThemeDB.fallback_font
	if font:
		var pct_text := "POWER %d%%" % roundi(_power_ratio * 100.0)
		draw_string(font, stone_local + Vector2(-42, -26), pct_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.96))
