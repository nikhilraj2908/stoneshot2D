class_name CanyonBackdrop
extends Control
## Renders the Mystic Canyon / Crystal Cavern background image edge-to-edge with ambient dust motes.

const BG_MENU := preload("res://assets/images/bg_canyon_menu.png")
const BG_CAVERN := preload("res://assets/images/bg_crystal_cavern.png")

var _variant: String = "cavern"
var _bg_tex: Texture2D = null
var _t: float = 0.0
var _motes: Array[Dictionary] = []

func _init(variant: String = "cavern") -> void:
	_variant = variant

func _ready() -> void:
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_tex = BG_MENU if _variant == "menu" else BG_CAVERN

	for i in range(18):
		_motes.append({
			"x": fmod(float(i * 197 + 43), 1280.0),
			"y": fmod(float(i * 131 + 89), 720.0),
			"spd": 10.0 + float(i % 5) * 4.5,
			"r": 1.4 + float(i % 3) * 0.9,
			"gold": (i % 3 == 0),
		})
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	for m in _motes:
		m["y"] = float(m["y"]) - float(m["spd"]) * delta
		if float(m["y"]) < -10.0:
			m["y"] = 730.0
	queue_redraw()

func _draw() -> void:
	var rect_sz := get_viewport_rect().size
	var w := rect_sz.x
	var h := rect_sz.y
	if w <= 1.0 or h <= 1.0:
		return

	draw_rect(Rect2(Vector2.ZERO, rect_sz), Color("#061D29"), true)

	if _bg_tex:
		var tw := float(_bg_tex.get_width())
		var th := float(_bg_tex.get_height())
		if tw > 0.0 and th > 0.0:
			var sc := maxf(w / tw, h / th)
			var dw := tw * sc
			var dh := th * sc
			var dst := Rect2((w - dw) * 0.5, (h - dh) * 0.5, dw, dh)
			draw_texture_rect(_bg_tex, dst, false)

	var shade_alpha := 0.22 if _variant == "menu" else 0.44
	draw_rect(Rect2(Vector2.ZERO, rect_sz), Color(0.024, 0.114, 0.161, shade_alpha), true)

	for m in _motes:
		var mx := float(m["x"]) * (w / 1280.0) + sin(_t * 1.3 + float(m["x"])) * 6.0
		var my := float(m["y"]) * (h / 720.0)
		var col := Color(1.0, 0.75, 0.22, 0.42) if bool(m["gold"]) else Color(0.15, 0.79, 0.96, 0.38)
		draw_circle(Vector2(mx, my), float(m["r"]), col)
