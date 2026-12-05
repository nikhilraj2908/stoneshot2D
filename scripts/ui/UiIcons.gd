class_name UiIcons
extends RefCounted
## Generates crisp procedural ImageTexture icons for buttons and star ratings.

static func make_star(filled: bool, sz: int = 28) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(sz * 0.5, sz * 0.52)
	var r_out := sz * 0.44
	var r_in := sz * 0.19
	var pts: Array[Vector2] = []
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * PI / 5.0
		var r := r_out if (i % 2 == 0) else r_in
		pts.append(c + Vector2(cos(ang), sin(ang)) * r)
	var fill_col := Color(0.96, 0.78, 0.28, 1.0) if filled else Color(0.28, 0.36, 0.34, 0.75)
	var border_col := Color(1.0, 0.90, 0.55, 1.0) if filled else Color(0.45, 0.54, 0.51, 0.8)
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(x + 0.5, y + 0.5)
			if Geometry2D.is_point_in_polygon(p, pts):
				img.set_pixel(x, y, fill_col)
	for i in range(pts.size()):
		_draw_line(img, pts[i], pts[(i + 1) % pts.size()], border_col, 1.3)
	return ImageTexture.create_from_image(img)

static func make_back_icon(col: Color = Color(0.06, 0.11, 0.09, 1.0), sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var mid := sz * 0.5
	_draw_line(img, Vector2(sz * 0.80, mid), Vector2(sz * 0.22, mid), col, 2.2)
	_draw_line(img, Vector2(sz * 0.48, sz * 0.24), Vector2(sz * 0.20, mid), col, 2.2)
	_draw_line(img, Vector2(sz * 0.48, sz * 0.76), Vector2(sz * 0.20, mid), col, 2.2)
	return ImageTexture.create_from_image(img)

static func make_play_icon(col: Color = Color(0.06, 0.11, 0.09, 1.0), sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var pts: Array[Vector2] = [
		Vector2(sz * 0.26, sz * 0.18),
		Vector2(sz * 0.82, sz * 0.50),
		Vector2(sz * 0.26, sz * 0.82),
	]
	for y in range(sz):
		for x in range(sz):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

static func make_retry_icon(col: Color = Color(0.06, 0.11, 0.09, 1.0), sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(sz * 0.5, sz * 0.5)
	var r := sz * 0.31
	var start_a := -PI * 0.20
	var end_a := start_a - PI * 1.52
	var steps := 28
	var prev := Vector2.ZERO
	for i in range(steps + 1):
		var a := lerpf(start_a, end_a, float(i) / float(steps))
		var pt := c + Vector2(cos(a), sin(a)) * r
		if i > 0:
			_draw_line(img, prev, pt, col, 2.3)
		prev = pt
	# Crisp filled clockwise arrowhead at start_a
	var tip_base := c + Vector2(cos(start_a), sin(start_a)) * r
	var tangent := Vector2(-sin(start_a), cos(start_a))
	var outward := Vector2(cos(start_a), sin(start_a))
	var head_len := sz * 0.22
	var head_w := sz * 0.17
	var tri := PackedVector2Array([
		tip_base + tangent * (head_len * 0.65),
		tip_base - tangent * (head_len * 0.35) + outward * head_w,
		tip_base - tangent * (head_len * 0.35) - outward * head_w,
	])
	for y in range(sz):
		for x in range(sz):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), tri):
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

static func make_grid_icon(col: Color = Color(0.06, 0.11, 0.09, 1.0), sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var pad := int(sz * 0.18)
	var box := int(sz * 0.26)
	var gap := int(sz * 0.12)
	for gy in range(2):
		for gx in range(2):
			var ox := pad + gx * (box + gap)
			var oy := pad + gy * (box + gap)
			for y in range(oy, mini(sz, oy + box)):
				for x in range(ox, mini(sz, ox + box)):
					img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

static func make_help_icon(col: Color = Color(0.06, 0.11, 0.09, 1.0), sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(sz * 0.5, sz * 0.5)
	var r := sz * 0.40
	var steps := 28
	var prev := Vector2.ZERO
	for i in range(steps + 1):
		var a := float(i) / float(steps) * TAU
		var pt := c + Vector2(cos(a), sin(a)) * r
		if i > 0:
			_draw_line(img, prev, pt, col, 1.8)
		prev = pt
	# Question mark stroke
	_draw_line(img, Vector2(sz * 0.40, sz * 0.36), Vector2(sz * 0.50, sz * 0.28), col, 1.9)
	_draw_line(img, Vector2(sz * 0.50, sz * 0.28), Vector2(sz * 0.60, sz * 0.36), col, 1.9)
	_draw_line(img, Vector2(sz * 0.60, sz * 0.36), Vector2(sz * 0.50, sz * 0.52), col, 1.9)
	_draw_line(img, Vector2(sz * 0.50, sz * 0.52), Vector2(sz * 0.50, sz * 0.58), col, 1.9)
	_draw_dot(img, Vector2(sz * 0.50, sz * 0.71), 1.6, col)
	return ImageTexture.create_from_image(img)

static func make_music_icon(enabled: bool, col: Color = Color(0.06, 0.11, 0.09, 1.0), sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_draw_dot(img, Vector2(sz * 0.34, sz * 0.72), 2.8, col)
	_draw_dot(img, Vector2(sz * 0.68, sz * 0.65), 2.8, col)
	_draw_line(img, Vector2(sz * 0.42, sz * 0.70), Vector2(sz * 0.42, sz * 0.26), col, 2.0)
	_draw_line(img, Vector2(sz * 0.76, sz * 0.63), Vector2(sz * 0.76, sz * 0.20), col, 2.0)
	_draw_line(img, Vector2(sz * 0.42, sz * 0.26), Vector2(sz * 0.76, sz * 0.20), col, 2.5)
	if not enabled:
		_draw_line(img, Vector2(sz * 0.18, sz * 0.20), Vector2(sz * 0.84, sz * 0.84), Color(0.85, 0.22, 0.20, 1.0), 2.3)
	return ImageTexture.create_from_image(img)

static func make_gear_icon(col: Color = Color(0.06, 0.11, 0.09, 1.0), sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(sz * 0.5, sz * 0.5)
	for i in range(8):
		var a := float(i) * TAU / 8.0
		_draw_line(img, c + Vector2(cos(a), sin(a)) * (sz * 0.24), c + Vector2(cos(a), sin(a)) * (sz * 0.41), col, 3.0)
	var steps := 24
	for i in range(steps):
		var a0 := float(i) / float(steps) * TAU
		var a1 := float(i + 1) / float(steps) * TAU
		_draw_line(img, c + Vector2(cos(a0), sin(a0)) * (sz * 0.25), c + Vector2(cos(a1), sin(a1)) * (sz * 0.25), col, 2.8)
	return ImageTexture.create_from_image(img)

static func make_lock_icon(col: Color = Color(0.70, 0.78, 0.76, 1.0), sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(sz * 0.5, sz * 0.42)
	var r := sz * 0.18
	for i in range(13):
		var a0 := PI + float(i) / 12.0 * PI
		var a1 := PI + float(i + 1) / 12.0 * PI
		_draw_line(img, c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r, col, 2.2)
	_draw_line(img, Vector2(sz * 0.32, sz * 0.42), Vector2(sz * 0.32, sz * 0.52), col, 2.2)
	_draw_line(img, Vector2(sz * 0.68, sz * 0.42), Vector2(sz * 0.68, sz * 0.52), col, 2.2)
	for y in range(int(sz * 0.50), int(sz * 0.82)):
		for x in range(int(sz * 0.25), int(sz * 0.75)):
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

static func make_target_icon(col: Color = Color.WHITE, sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(sz * 0.5, sz * 0.5)
	_draw_circle_outline(img, c, sz * 0.36, col, 1.8)
	_draw_dot(img, c, sz * 0.12, col)
	_draw_line(img, Vector2(sz * 0.5, sz * 0.06), Vector2(sz * 0.5, sz * 0.26), col, 1.8)
	_draw_line(img, Vector2(sz * 0.5, sz * 0.74), Vector2(sz * 0.5, sz * 0.94), col, 1.8)
	_draw_line(img, Vector2(sz * 0.06, sz * 0.5), Vector2(sz * 0.26, sz * 0.5), col, 1.8)
	_draw_line(img, Vector2(sz * 0.74, sz * 0.5), Vector2(sz * 0.94, sz * 0.5), col, 1.8)
	return ImageTexture.create_from_image(img)

static func make_vibrate_icon(col: Color = Color.WHITE, sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(int(sz * 0.24), int(sz * 0.76)):
		for x in range(int(sz * 0.36), int(sz * 0.64)):
			img.set_pixel(x, y, col)
	_draw_line(img, Vector2(sz * 0.24, sz * 0.32), Vector2(sz * 0.18, sz * 0.50), col, 1.8)
	_draw_line(img, Vector2(sz * 0.18, sz * 0.50), Vector2(sz * 0.24, sz * 0.68), col, 1.8)
	_draw_line(img, Vector2(sz * 0.76, sz * 0.32), Vector2(sz * 0.82, sz * 0.50), col, 1.8)
	_draw_line(img, Vector2(sz * 0.82, sz * 0.50), Vector2(sz * 0.76, sz * 0.68), col, 1.8)
	return ImageTexture.create_from_image(img)

static func make_pin_icon(col: Color = Color.WHITE, sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(sz * 0.5, sz * 0.38)
	_draw_circle_outline(img, c, sz * 0.22, col, 2.0)
	_draw_line(img, Vector2(sz * 0.30, sz * 0.46), Vector2(sz * 0.50, sz * 0.86), col, 2.0)
	_draw_line(img, Vector2(sz * 0.70, sz * 0.46), Vector2(sz * 0.50, sz * 0.86), col, 2.0)
	return ImageTexture.create_from_image(img)

static func make_bars_icon(col: Color = Color.WHITE, sz: int = 22) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_draw_line(img, Vector2(sz * 0.25, sz * 0.78), Vector2(sz * 0.25, sz * 0.56), col, 3.0)
	_draw_line(img, Vector2(sz * 0.50, sz * 0.78), Vector2(sz * 0.50, sz * 0.38), col, 3.0)
	_draw_line(img, Vector2(sz * 0.75, sz * 0.78), Vector2(sz * 0.75, sz * 0.20), col, 3.0)
	return ImageTexture.create_from_image(img)

static func make_crystal_icon(sz: int = 44) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var pts1 := PackedVector2Array([
		Vector2(sz * 0.22, sz * 0.85), Vector2(sz * 0.14, sz * 0.38),
		Vector2(sz * 0.32, sz * 0.22), Vector2(sz * 0.44, sz * 0.85)
	])
	var pts2 := PackedVector2Array([
		Vector2(sz * 0.38, sz * 0.88), Vector2(sz * 0.38, sz * 0.14),
		Vector2(sz * 0.58, sz * 0.10), Vector2(sz * 0.64, sz * 0.88)
	])
	var pts3 := PackedVector2Array([
		Vector2(sz * 0.60, sz * 0.85), Vector2(sz * 0.68, sz * 0.34),
		Vector2(sz * 0.84, sz * 0.42), Vector2(sz * 0.76, sz * 0.85)
	])
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(x + 0.5, y + 0.5)
			if Geometry2D.is_point_in_polygon(p, pts2):
				img.set_pixel(x, y, Color("#27C9F5"))
			elif Geometry2D.is_point_in_polygon(p, pts1) or Geometry2D.is_point_in_polygon(p, pts3):
				img.set_pixel(x, y, Color("#0E7DA8"))
	return ImageTexture.create_from_image(img)

static func _draw_circle_outline(img: Image, c: Vector2, r: float, col: Color, width: float) -> void:
	var steps := 24
	for i in range(steps):
		var a0 := float(i) / float(steps) * TAU
		var a1 := float(i + 1) / float(steps) * TAU
		_draw_line(img, c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r, col, width)

static func _draw_line(img: Image, a: Vector2, b: Vector2, col: Color, width: float) -> void:
	var dist := a.distance_to(b)
	var steps := maxi(1, int(ceil(dist * 2.0)))
	var rad := width * 0.5
	for i in range(steps + 1):
		var p := a.lerp(b, float(i) / float(steps))
		_draw_dot(img, p, rad, col)

static func _draw_dot(img: Image, center: Vector2, radius: float, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var r_ceil := int(ceil(radius))
	var cx := int(center.x)
	var cy := int(center.y)
	for y in range(maxi(0, cy - r_ceil), mini(h, cy + r_ceil + 1)):
		for x in range(maxi(0, cx - r_ceil), mini(w, cx + r_ceil + 1)):
			if Vector2(x + 0.5, y + 0.5).distance_to(center) <= radius + 0.25:
				img.set_pixel(x, y, col)
