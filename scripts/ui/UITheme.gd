class_name UITheme
extends RefCounted
## Shared visual theme constants, StyleBox builders, pill toggles, and button feedback.

const BG_PRIMARY := Color("#061D29")
const BG_SECONDARY := Color("#0B3548")
const BG_PANEL := Color("#0C4056")
const GOLD_PRIMARY := Color("#FFBE24")
const GOLD_HIGHLIGHT := Color("#FFE48A")
const CYAN_ACCENT := Color("#27C9F5")
const TEXT_PRIMARY := Color("#F5FAFF")
const TEXT_SECONDARY := Color("#A5BCCC")
const LEVEL_DONE := Color("#398F23")

static func make_gold_style(state: String = "normal", radius: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	match state:
		"hover":
			s.bg_color = Color("#FFD04D")
			s.border_color = Color("#FFF0B8")
		"pressed":
			s.bg_color = Color("#D99B10")
			s.border_color = GOLD_PRIMARY
		"disabled":
			s.bg_color = Color(0.22, 0.28, 0.32, 0.75)
			s.border_color = Color(0.35, 0.42, 0.46, 0.6)
		_:
			s.bg_color = GOLD_PRIMARY
			s.border_color = GOLD_HIGHLIGHT
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(12)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	return s

static func make_blue_style(state: String = "normal", radius: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	match state:
		"hover":
			s.bg_color = Color("#125370")
			s.border_color = Color("#6BE0FF")
		"pressed":
			s.bg_color = Color("#082C3D")
			s.border_color = CYAN_ACCENT
		"disabled":
			s.bg_color = Color(0.07, 0.16, 0.22, 0.7)
			s.border_color = Color(0.20, 0.34, 0.42, 0.5)
		_:
			s.bg_color = BG_PANEL
			s.border_color = Color(0.15, 0.79, 0.96, 0.75)
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(12)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, 2)
	return s

static func make_panel_style(border_col: Color = Color(0.15, 0.79, 0.96, 0.65), radius: int = 18, pad: int = 20) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.047, 0.251, 0.337, 0.94)
	s.border_color = border_col
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	return s

static func style_gold_button(btn: Button, font_sz: int = 18, radius: int = 14) -> void:
	btn.add_theme_stylebox_override("normal", make_gold_style("normal", radius))
	btn.add_theme_stylebox_override("hover", make_gold_style("hover", radius))
	btn.add_theme_stylebox_override("pressed", make_gold_style("pressed", radius))
	btn.add_theme_stylebox_override("disabled", make_gold_style("disabled", radius))
	btn.add_theme_color_override("font_color", BG_PRIMARY)
	btn.add_theme_color_override("font_hover_color", BG_PRIMARY)
	btn.add_theme_color_override("font_pressed_color", BG_PRIMARY)
	btn.add_theme_color_override("font_disabled_color", TEXT_SECONDARY)
	btn.add_theme_font_size_override("font_size", font_sz)
	attach_press_anim(btn)

static func style_blue_button(btn: Button, font_sz: int = 17, radius: int = 14) -> void:
	btn.add_theme_stylebox_override("normal", make_blue_style("normal", radius))
	btn.add_theme_stylebox_override("hover", make_blue_style("hover", radius))
	btn.add_theme_stylebox_override("pressed", make_blue_style("pressed", radius))
	btn.add_theme_stylebox_override("disabled", make_blue_style("disabled", radius))
	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_pressed_color", GOLD_HIGHLIGHT)
	btn.add_theme_color_override("font_disabled_color", TEXT_SECONDARY)
	btn.add_theme_font_size_override("font_size", font_sz)
	attach_press_anim(btn)

static func attach_press_anim(btn: Button) -> void:
	if btn.has_meta("_anim_hooked"):
		return
	btn.set_meta("_anim_hooked", true)
	btn.resized.connect(func(): btn.pivot_offset = btn.size * 0.5)
	btn.mouse_entered.connect(func():
		if not btn.disabled:
			btn.pivot_offset = btn.size * 0.5
			var tw := btn.create_tween()
			tw.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.08)
	)
	btn.mouse_exited.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.08)
	)
	btn.button_down.connect(func():
		if not btn.disabled:
			btn.pivot_offset = btn.size * 0.5
			var tw := btn.create_tween()
			tw.tween_property(btn, "scale", Vector2(0.96, 0.96), 0.06)
	)
	btn.button_up.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.08)
	)

static func make_circle_button(ic: Texture2D, sz: int = 46) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(sz, sz)
	btn.icon = ic
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var r := int(sz * 0.5)
	style_blue_button(btn, 16, r)
	return btn

static func make_pill_toggle(initial: bool, on_change: Callable) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(88, 36)
	btn.toggle_mode = true
	btn.button_pressed = initial
	btn.text = ""
	var apply_visual := func(on: bool):
		var st := StyleBoxFlat.new()
		st.bg_color = GOLD_PRIMARY if on else Color(0.28, 0.36, 0.42, 0.95)
		st.border_color = GOLD_HIGHLIGHT if on else Color(0.45, 0.55, 0.62, 0.8)
		st.set_border_width_all(2)
		st.set_corner_radius_all(18)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_stylebox_override("pressed", st)
		btn.queue_redraw()
	apply_visual.call(initial)
	btn.draw.connect(func():
		var on := btn.button_pressed
		var font := ThemeDB.fallback_font
		var h := btn.size.y
		var w := btn.size.x
		var knob_r := h * 0.34
		var knob_x := (w - h * 0.5) if on else (h * 0.5)
		btn.draw_circle(Vector2(knob_x, h * 0.5), knob_r, Color.WHITE)
		if font:
			var txt := "ON" if on else "OFF"
			var tx := 14.0 if on else (w - 38.0)
			var tc := BG_PRIMARY if on else TEXT_PRIMARY
			btn.draw_string(font, Vector2(tx, h * 0.64), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tc)
	)
	btn.toggled.connect(func(pressed: bool):
		apply_visual.call(pressed)
		on_change.call(pressed)
	)
	attach_press_anim(btn)
	return btn
