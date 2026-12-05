extends Control
## Premium arcade UI controller for StoneShot 2D using shared UITheme, CanyonBackdrop, and UiIcons.

const UiIcons := preload("res://scripts/ui/UiIcons.gd")
const UITheme := preload("res://scripts/ui/UITheme.gd")
const CanyonBackdrop := preload("res://scripts/ui/CanyonBackdrop.gd")

@onready var main_menu: Control = $MainMenu
@onready var level_select: Control = $LevelSelect
@onready var hud: Control = $HUD
@onready var win_panel: Control = $WinPanel
@onready var fail_panel: Control = $FailPanel

@onready var level_grid: GridContainer = $LevelSelect/Card/VBox/Scroll/LevelGrid
@onready var continue_btn: Button = $MainMenu/Card/VBox/ContinueBtn

@onready var hud_stats_label: Label = $HUD/TopBar/StatsLabel
@onready var hud_level_name: Label = $HUD/BottomBar/Left/LevelName
@onready var hud_hint_label: Label = $HUD/BottomBar/Left/HintLabel
@onready var retry_btn: Button = $HUD/BottomBar/RetryBtn

@onready var win_stars_label: Label = $WinPanel/Card/VBox/StarsLabel
@onready var win_info_label: Label = $WinPanel/Card/VBox/InfoLabel
@onready var win_next_btn: Button = $WinPanel/Card/VBox/Buttons/NextBtn
@onready var fail_reason_label: Label = $FailPanel/Card/VBox/ReasonLabel

var _star_on_tex: Texture2D
var _star_off_tex: Texture2D
var _music_btn: Button = null
var _win_stars_row: HBoxContainer = null
var _tutorial_panel: Control = null
var _loading_screen: Control = null
var _loading_bar: ProgressBar = null
var _loading_orb: Control = null
var _loading_t: float = 0.0

var _selected_level_idx: int = 1
var _ls_scroll: ScrollContainer = null
var _ls_total_stars_lbl: Label = null
var _ls_preview_title: Label = null
var _ls_preview_sub: Label = null
var _ls_preview_dist: Label = null
var _ls_preview_shots: Label = null
var _ls_preview_diff_badge: Label = null
var _ls_selected_btn: Button = null
var _ls_custom_built: bool = false
var _glow_pulse: float = 0.0

var _settings_panel: Control = null
var _settings_tab_btns: Array[Button] = []
var _settings_tab_pages: Array[Control] = []
var _confirm_reset_dialog: Control = null
var _privacy_dialog: Control = null
var _quit_dialog: Control = null
var _back_debounce_ms: int = 0
var _nav_bar: Control = null
var _nav_power_input: LineEdit = null
var _nav_rot_dir: float = 0.0
var _nav_power_val: int = 60
var _nav_speed_mult: float = 1.0
var _nav_level_name: Label = null
var _nav_hint_label: Label = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().quit_on_go_back = false
	if get_window().has_signal("go_back_requested"):
		get_window().go_back_requested.connect(_handle_back_action)
	_star_on_tex = UiIcons.make_star(true, 26)
	_star_off_tex = UiIcons.make_star(false, 26)
	_apply_theme()
	_rebuild_main_menu()
	_upgrade_hud()
	_upgrade_result_panels()
	_build_tutorial_panel()
	_build_settings_panel()
	_build_confirm_reset_dialog()
	_build_privacy_dialog()
	_build_quit_dialog()
	_build_loading_screen()
	GameManager.state_changed.connect(_on_state_changed)
	LevelManager.level_loaded.connect(_on_level_loaded)
	LevelManager.shots_updated.connect(_on_shots_updated)
	LevelManager.level_won.connect(_on_level_won)
	LevelManager.level_lost.connect(_on_level_lost)
	_refresh_screens(GameManager.current_state)

func _process(delta: float) -> void:
	if _loading_screen and _loading_screen.visible and is_instance_valid(_loading_orb):
		_loading_t += delta
		_loading_orb.queue_redraw()
	if _nav_rot_dir != 0.0 and _nav_bar and _nav_bar.visible:
		var ag := _get_aim_guide()
		if ag:
			ag.rotate_manual_aim(_nav_rot_dir * 0.45 * _nav_speed_mult * delta)
	if level_select.visible and is_instance_valid(_ls_selected_btn):
		_glow_pulse += delta * 3.4
		var st := _ls_selected_btn.get_theme_stylebox("normal") as StyleBoxFlat
		if st:
			var w := 0.5 + 0.5 * sin(_glow_pulse)
			st.border_color = UITheme.GOLD_PRIMARY.lerp(UITheme.GOLD_HIGHLIGHT, w)

func _apply_theme() -> void:
	var t := Theme.new()
	t.set_stylebox("panel", "PanelContainer", UITheme.make_panel_style())
	t.set_stylebox("normal", "Button", UITheme.make_gold_style("normal"))
	t.set_stylebox("hover", "Button", UITheme.make_gold_style("hover"))
	t.set_stylebox("pressed", "Button", UITheme.make_gold_style("pressed"))
	t.set_stylebox("disabled", "Button", UITheme.make_gold_style("disabled"))
	t.set_color("font_color", "Button", UITheme.BG_PRIMARY)
	t.set_color("font_hover_color", "Button", UITheme.BG_PRIMARY)
	t.set_color("font_pressed_color", "Button", UITheme.BG_PRIMARY)
	t.set_color("font_disabled_color", "Button", UITheme.TEXT_SECONDARY)
	t.set_font_size("font_size", "Button", 18)
	theme = t

func _on_state_changed(_old_s: GameManager.State, new_s: GameManager.State) -> void:
	_refresh_screens(new_s)

func _refresh_screens(s: GameManager.State) -> void:
	main_menu.visible = (s == GameManager.State.MAIN_MENU)
	level_select.visible = (s == GameManager.State.LEVEL_SELECT)
	hud.visible = s in [GameManager.State.READY, GameManager.State.AIMING, GameManager.State.STONE_MOVING]
	win_panel.visible = (s == GameManager.State.COMPLETE)
	fail_panel.visible = (s == GameManager.State.FAILED)
	_sync_nav_controls()
	if _loading_screen and not (s in [GameManager.State.BOOT, GameManager.State.MAIN_MENU]):
		_loading_screen.visible = false

	if s == GameManager.State.MAIN_MENU and is_instance_valid(continue_btn):
		var unlocked := mini(SaveManager.get_highest_unlocked_level(), LevelManager.get_level_count())
		continue_btn.text = "Play (Level %d)" % unlocked
		_fade_in(main_menu)
	elif s == GameManager.State.LEVEL_SELECT:
		_selected_level_idx = clampi(mini(SaveManager.get_highest_unlocked_level(), LevelManager.get_level_count()), 1, LevelManager.get_level_count())
		_rebuild_level_grid()
		_fade_in(level_select)
		call_deferred("_scroll_to_selected_level")
	elif s == GameManager.State.COMPLETE:
		_fade_in(win_panel)
	elif s == GameManager.State.FAILED:
		_fade_in(fail_panel)

func _fade_in(ctrl: Control) -> void:
	ctrl.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(ctrl, "modulate:a", 1.0, 0.18)

# ---------------- MAIN MENU ----------------
func _rebuild_main_menu() -> void:
	for c in main_menu.get_children():
		c.queue_free()

	var backdrop := CanyonBackdrop.new("menu")
	main_menu.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_menu.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(680, 0)
	vbox.add_theme_constant_override("separation", 18)
	center.add_child(vbox)

	# Official Stone Shot Logo
	var logo_tex := load("res://assets/images/game_logo.png") as Texture2D
	if logo_tex:
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.custom_minimum_size = Vector2(520, 246)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(logo)

	var sub_pill := PanelContainer.new()
	var sp_style := StyleBoxFlat.new()
	sp_style.bg_color = Color(0.024, 0.114, 0.161, 0.90)
	sp_style.border_color = UITheme.GOLD_PRIMARY
	sp_style.set_border_width_all(1)
	sp_style.set_corner_radius_all(18)
	sp_style.set_content_margin_all(7)
	sub_pill.add_theme_stylebox_override("panel", sp_style)
	sub_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sub := Label.new()
	sub.text = "    2D Trick-Shot Challenge    "
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	sub_pill.add_child(sub)
	vbox.add_child(sub_pill)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	vbox.add_child(spacer)

	# Stacked Play & Select Level buttons with larger icons
	var btn_stack := VBoxContainer.new()
	btn_stack.custom_minimum_size = Vector2(520, 0)
	btn_stack.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_stack.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_stack)

	continue_btn = Button.new()
	continue_btn.custom_minimum_size = Vector2(520, 62)
	continue_btn.text = "  Play (Level 1)"
	continue_btn.icon = UiIcons.make_play_icon(UITheme.BG_PRIMARY, 28)
	UITheme.style_gold_button(continue_btn, 21, 12)
	continue_btn.pressed.connect(_on_continue_pressed)
	btn_stack.add_child(continue_btn)

	var levels_btn := Button.new()
	levels_btn.custom_minimum_size = Vector2(520, 60)
	levels_btn.text = "  Select Level (%d Courses)" % LevelManager.get_level_count()
	levels_btn.icon = UiIcons.make_grid_icon(UITheme.TEXT_PRIMARY, 26)
	UITheme.style_blue_button(levels_btn, 19, 12)
	levels_btn.pressed.connect(_on_levels_pressed)
	btn_stack.add_child(levels_btn)

	# Bottom Privacy Policy link
	var footer := HBoxContainer.new()
	footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -46.0
	footer.offset_bottom = -12.0
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	main_menu.add_child(footer)

	var privacy_btn := Button.new()
	privacy_btn.text = "Privacy Policy"
	privacy_btn.flat = true
	privacy_btn.add_theme_font_size_override("font_size", 15)
	privacy_btn.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	privacy_btn.add_theme_color_override("font_hover_color", UITheme.GOLD_HIGHLIGHT)
	privacy_btn.add_theme_color_override("font_pressed_color", UITheme.GOLD_PRIMARY)
	privacy_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		if _privacy_dialog:
			_privacy_dialog.visible = true
			_fade_in(_privacy_dialog)
	)
	footer.add_child(privacy_btn)

# ---------------- LEVEL SELECT ----------------
func _ensure_modern_level_select() -> void:
	if _ls_custom_built:
		return
	_ls_custom_built = true
	for c in level_select.get_children():
		c.queue_free()

	level_select.add_child(CanyonBackdrop.new())

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.offset_left = 34.0
	root_vbox.offset_top = 22.0
	root_vbox.offset_right = -34.0
	root_vbox.offset_bottom = -26.0
	root_vbox.add_theme_constant_override("separation", 18)
	level_select.add_child(root_vbox)

	# Header Bar
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	root_vbox.add_child(header)

	var back_btn := UITheme.make_circle_button(UiIcons.make_back_icon(Color.WHITE, 22), 46)
	back_btn.pressed.connect(_on_back_menu_pressed)
	header.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 4)
	var title := Label.new()
	title.text = "StoneShot Courses"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	title_box.add_child(title)
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(220, 2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	line.color = UITheme.GOLD_PRIMARY
	title_box.add_child(line)
	header.add_child(title_box)

	var star_pill := PanelContainer.new()
	star_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.GOLD_PRIMARY, 20, 8))
	var star_box := HBoxContainer.new()
	star_box.add_theme_constant_override("separation", 8)
	var star_ic := TextureRect.new()
	star_ic.texture = UiIcons.make_star(true, 26)
	star_ic.custom_minimum_size = Vector2(26, 26)
	star_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star_box.add_child(star_ic)
	_ls_total_stars_lbl = Label.new()
	_ls_total_stars_lbl.add_theme_font_size_override("font_size", 20)
	_ls_total_stars_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	star_box.add_child(_ls_total_stars_lbl)
	star_pill.add_child(star_box)
	header.add_child(star_pill)

	# Body
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 22)
	root_vbox.add_child(body)

	_ls_scroll = ScrollContainer.new()
	_ls_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ls_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ls_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_ls_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_ls_scroll.follow_focus = false
	_ls_scroll.scroll_deadzone = 12
	body.add_child(_ls_scroll)

	level_grid = GridContainer.new()
	level_grid.columns = 5
	level_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_grid.add_theme_constant_override("h_separation", 14)
	level_grid.add_theme_constant_override("v_separation", 14)
	_ls_scroll.add_child(level_grid)

	# Right Details Panel
	var preview_panel := PanelContainer.new()
	preview_panel.custom_minimum_size = Vector2(340, 0)
	preview_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.15, 0.79, 0.96, 0.75), 18, 18))
	body.add_child(preview_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	preview_panel.add_child(pv)

	_ls_preview_title = Label.new()
	_ls_preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ls_preview_title.add_theme_font_size_override("font_size", 24)
	_ls_preview_title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	pv.add_child(_ls_preview_title)

	var thumb_tex := load("res://assets/images/splash_screen.png") as Texture2D
	if thumb_tex:
		var thumb := TextureRect.new()
		thumb.texture = thumb_tex
		thumb.custom_minimum_size = Vector2(0, 145)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pv.add_child(thumb)

	_ls_preview_sub = Label.new()
	_ls_preview_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ls_preview_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ls_preview_sub.add_theme_font_size_override("font_size", 18)
	_ls_preview_sub.add_theme_color_override("font_color", UITheme.GOLD_PRIMARY)
	pv.add_child(_ls_preview_sub)

	var stats_box := VBoxContainer.new()
	stats_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats_box.add_theme_constant_override("separation", 8)
	pv.add_child(stats_box)

	var r_dist := _make_stat_row(UiIcons.make_pin_icon(UITheme.TEXT_SECONDARY, 20), "Distance:")
	_ls_preview_dist = r_dist.get_meta("val_lbl")
	stats_box.add_child(r_dist)

	var r_shots := _make_stat_row(UiIcons.make_target_icon(UITheme.TEXT_SECONDARY, 20), "Shots:")
	_ls_preview_shots = r_shots.get_meta("val_lbl")
	stats_box.add_child(r_shots)

	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	var d_ic := TextureRect.new()
	d_ic.texture = UiIcons.make_bars_icon(UITheme.TEXT_SECONDARY, 20)
	d_ic.custom_minimum_size = Vector2(20, 20)
	d_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	diff_row.add_child(d_ic)
	var d_lbl := Label.new()
	d_lbl.text = "Difficulty:"
	d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_lbl.add_theme_font_size_override("font_size", 16)
	d_lbl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	diff_row.add_child(d_lbl)
	_ls_preview_diff_badge = Label.new()
	_ls_preview_diff_badge.add_theme_font_size_override("font_size", 15)
	diff_row.add_child(_ls_preview_diff_badge)
	stats_box.add_child(diff_row)

	var play_btn := Button.new()
	play_btn.text = "Play"
	play_btn.icon = UiIcons.make_play_icon(UITheme.BG_PRIMARY, 22)
	play_btn.custom_minimum_size = Vector2(0, 54)
	UITheme.style_gold_button(play_btn, 20, 27)
	play_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		LevelManager.load_level(_selected_level_idx)
	)
	pv.add_child(play_btn)

func _make_stat_row(ic: Texture2D, key_txt: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var tr := TextureRect.new()
	tr.texture = ic
	tr.custom_minimum_size = Vector2(20, 20)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(tr)
	var kl := Label.new()
	kl.text = key_txt
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kl.add_theme_font_size_override("font_size", 16)
	kl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	row.add_child(kl)
	var vl := Label.new()
	vl.add_theme_font_size_override("font_size", 16)
	vl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	row.add_child(vl)
	row.set_meta("val_lbl", vl)
	return row

func _rebuild_level_grid() -> void:
	_ensure_modern_level_select()
	_ls_selected_btn = null
	for c in level_grid.get_children():
		c.queue_free()
	var total_stars := 0
	var max_stars_total := LevelManager.get_level_count() * 3
	for i in range(1, LevelManager.get_level_count() + 1):
		var def := LevelManager.get_level_def(i)
		var unlocked := LevelManager.is_unlocked(i)
		var stars := SaveManager.get_best_stars(String(def["id"]))
		total_stars += stars

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 108)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.disabled = not unlocked
		btn.text = ""
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.focus_mode = Control.FOCUS_NONE

		var tile_style := StyleBoxFlat.new()
		if not unlocked:
			tile_style.bg_color = UITheme.BG_SECONDARY
			tile_style.border_color = Color(0.18, 0.36, 0.46, 0.7)
		elif i == _selected_level_idx:
			tile_style.bg_color = UITheme.LEVEL_DONE if stars > 0 else Color("#247448")
			tile_style.border_color = UITheme.GOLD_PRIMARY
			_ls_selected_btn = btn
		else:
			tile_style.bg_color = UITheme.LEVEL_DONE if stars > 0 else Color("#1D5E3A")
			tile_style.border_color = Color(0.55, 0.85, 0.45, 0.8)
		tile_style.set_border_width_all(4 if i == _selected_level_idx else 2)
		tile_style.set_corner_radius_all(16)
		btn.add_theme_stylebox_override("normal", tile_style)
		btn.add_theme_stylebox_override("hover", tile_style)
		btn.add_theme_stylebox_override("pressed", tile_style)
		btn.add_theme_stylebox_override("disabled", tile_style)

		var vbox := VBoxContainer.new()
		vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 6)

		var num_lbl := Label.new()
		num_lbl.text = str(i)
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_lbl.add_theme_font_size_override("font_size", 30)
		num_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY if unlocked else UITheme.TEXT_SECONDARY)
		vbox.add_child(num_lbl)

		if unlocked:
			vbox.add_child(_make_stars_row(stars, 22))
		else:
			var lock_ic := TextureRect.new()
			lock_ic.texture = UiIcons.make_lock_icon(UITheme.TEXT_SECONDARY, 20)
			lock_ic.custom_minimum_size = Vector2(20, 20)
			lock_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lock_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vbox.add_child(lock_ic)

		btn.add_child(vbox)
		var idx := i
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click")
			_selected_level_idx = idx
			_rebuild_level_grid()
		)
		level_grid.add_child(btn)

	if _ls_total_stars_lbl:
		_ls_total_stars_lbl.text = "%d/%d" % [total_stars, max_stars_total]
	_update_level_preview()

func _scroll_to_selected_level() -> void:
	if _ls_scroll == null or not is_instance_valid(_ls_selected_btn):
		return
	var row_idx := int((_selected_level_idx - 1) / 5)
	_ls_scroll.scroll_vertical = maxi(0, row_idx * 122 - 80)

func _update_level_preview() -> void:
	var def := LevelManager.get_level_def(_selected_level_idx)
	if _ls_preview_title:
		_ls_preview_title.text = "Level %d" % _selected_level_idx
	if _ls_preview_sub:
		_ls_preview_sub.text = String(def["name"])
	if _ls_preview_dist:
		_ls_preview_dist.text = "%d m" % int(def["distance_m"])
	if _ls_preview_shots:
		_ls_preview_shots.text = str(int(def.get("max_shots", 3)))
	if _ls_preview_diff_badge:
		var is_hard := String(def.get("hint", "")).begins_with("HARD")
		_ls_preview_diff_badge.text = " HARD " if is_hard else " Normal "
		_ls_preview_diff_badge.add_theme_color_override("font_color", UITheme.GOLD_PRIMARY if is_hard else UITheme.CYAN_ACCENT)

# ---------------- HUD & POPUPS ----------------
func _upgrade_hud() -> void:
	var top_bar: HBoxContainer = $HUD/TopBar
	top_bar.add_theme_constant_override("separation", 10)

	# Add Official Stone Shot logo on the left of TitleBox
	var logo_tex := load("res://assets/images/game_logo.png") as Texture2D
	if logo_tex:
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.custom_minimum_size = Vector2(118, 56)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top_bar.add_child(logo)
		top_bar.move_child(logo, 0)
		var title_lbl: Control = get_node_or_null("HUD/TopBar/TitleBox/Title")
		if title_lbl:
			title_lbl.visible = false

	hud_stats_label.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)

	var levels_btn: Button = $HUD/TopBar/LevelsBtn
	levels_btn.icon = UiIcons.make_grid_icon(UITheme.BG_PRIMARY, 18)
	UITheme.style_gold_button(levels_btn, 16, 10)

	var hud_help := UITheme.make_circle_button(UiIcons.make_help_icon(UITheme.TEXT_PRIMARY, 20), 42)
	hud_help.tooltip_text = "How to Play"
	hud_help.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud_help.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_show_tutorial()
	)
	top_bar.add_child(hud_help)

	_music_btn = UITheme.make_circle_button(UiIcons.make_music_icon(true, UITheme.TEXT_PRIMARY, 20), 42)
	_music_btn.tooltip_text = "Toggle Music"
	_music_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_music_btn.pressed.connect(_on_music_toggled)
	top_bar.add_child(_music_btn)
	_refresh_music_icon()

	var hud_set := UITheme.make_circle_button(UiIcons.make_gear_icon(UITheme.TEXT_PRIMARY, 20), 42)
	hud_set.tooltip_text = "Settings"
	hud_set.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud_set.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_open_settings()
	)
	top_bar.add_child(hud_set)

	# Bottom Bar styling
	var bottom_bar: HBoxContainer = $HUD/BottomBar
	bottom_bar.add_theme_constant_override("separation", 14)
	var crys := TextureRect.new()
	crys.texture = UiIcons.make_crystal_icon(44)
	crys.custom_minimum_size = Vector2(44, 44)
	crys.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crys.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom_bar.add_child(crys)
	bottom_bar.move_child(crys, 0)

	hud_level_name.add_theme_color_override("font_color", UITheme.GOLD_PRIMARY)
	hud_hint_label.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)

	retry_btn.icon = UiIcons.make_retry_icon(UITheme.BG_PRIMARY, 20)
	UITheme.style_gold_button(retry_btn, 18, 24)

	_build_nav_bar()
	var ag := _get_aim_guide()
	if ag:
		ag.aim_updated.connect(func(pct: int):
			_nav_power_val = pct
			if _nav_power_input and not _nav_power_input.has_focus():
				_nav_power_input.text = str(pct)
		)
	_sync_nav_controls()

func _get_aim_guide() -> AimGuide2D:
	var main_node := get_tree().current_scene
	if main_node:
		return main_node.get_node_or_null("AimGuide2D") as AimGuide2D
	return get_node_or_null("/root/Main2D/AimGuide2D") as AimGuide2D

func _build_nav_bar() -> void:
	_nav_bar = Control.new()
	_nav_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_nav_bar.offset_left = 36.0
	_nav_bar.offset_right = -36.0
	_nav_bar.offset_top = -90.0
	_nav_bar.offset_bottom = -14.0
	_nav_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_nav_bar)

	var main_row := HBoxContainer.new()
	main_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_row.add_theme_constant_override("separation", 14)
	main_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav_bar.add_child(main_row)

	# 1. Left Pill: Angle ◀ ▶ + 1x / 5x speed toggle
	var left_pill := PanelContainer.new()
	left_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.15, 0.79, 0.96, 0.72), 18, 10))
	main_row.add_child(left_pill)

	var l_row := HBoxContainer.new()
	l_row.add_theme_constant_override("separation", 8)
	left_pill.add_child(l_row)

	var rot_l := Button.new()
	rot_l.text = "◀"
	rot_l.tooltip_text = "Aim Counter-Clockwise"
	rot_l.custom_minimum_size = Vector2(46, 46)
	UITheme.style_blue_button(rot_l, 18, 12)
	rot_l.button_down.connect(func(): _nav_rot_dir = -1.0)
	rot_l.button_up.connect(func(): _nav_rot_dir = 0.0)
	rot_l.pressed.connect(func():
		var ag := _get_aim_guide()
		if ag:
			ag.rotate_manual_aim(deg_to_rad(-1.0 * _nav_speed_mult))
	)
	l_row.add_child(rot_l)

	var rot_r := Button.new()
	rot_r.text = "▶"
	rot_r.tooltip_text = "Aim Clockwise"
	rot_r.custom_minimum_size = Vector2(46, 46)
	UITheme.style_blue_button(rot_r, 18, 12)
	rot_r.button_down.connect(func(): _nav_rot_dir = 1.0)
	rot_r.button_up.connect(func(): _nav_rot_dir = 0.0)
	rot_r.pressed.connect(func():
		var ag := _get_aim_guide()
		if ag:
			ag.rotate_manual_aim(deg_to_rad(1.0 * _nav_speed_mult))
	)
	l_row.add_child(rot_r)

	var speed_1x := Button.new()
	var speed_5x := Button.new()
	speed_1x.text = "1x"
	speed_5x.text = "5x"
	speed_1x.custom_minimum_size = Vector2(48, 42)
	speed_5x.custom_minimum_size = Vector2(48, 42)
	var apply_spd := func(mult: float):
		_nav_speed_mult = mult
		if mult < 2.0:
			UITheme.style_gold_button(speed_1x, 15, 10)
			UITheme.style_blue_button(speed_5x, 15, 10)
		else:
			UITheme.style_blue_button(speed_1x, 15, 10)
			UITheme.style_gold_button(speed_5x, 15, 10)
	apply_spd.call(1.0)
	speed_1x.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		apply_spd.call(1.0)
	)
	speed_5x.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		apply_spd.call(5.0)
	)
	l_row.add_child(speed_1x)
	l_row.add_child(speed_5x)

	# 2. Center Pill: Course Name & Hint
	var mid_pill := PanelContainer.new()
	mid_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.15, 0.79, 0.96, 0.65), 18, 10))
	main_row.add_child(mid_pill)

	var m_row := HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 10)
	mid_pill.add_child(m_row)

	var crys := TextureRect.new()
	crys.texture = UiIcons.make_crystal_icon(36)
	crys.custom_minimum_size = Vector2(36, 36)
	crys.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crys.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m_row.add_child(crys)

	var m_txt := VBoxContainer.new()
	m_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m_txt.add_theme_constant_override("separation", 2)
	m_row.add_child(m_txt)

	_nav_level_name = Label.new()
	_nav_level_name.add_theme_font_size_override("font_size", 17)
	_nav_level_name.add_theme_color_override("font_color", UITheme.GOLD_PRIMARY)
	m_txt.add_child(_nav_level_name)

	_nav_hint_label = Label.new()
	_nav_hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_nav_hint_label.add_theme_font_size_override("font_size", 13)
	_nav_hint_label.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	m_txt.add_child(_nav_hint_label)

	# 3. Right Pill: - Power % + | Gold HIT | Retry
	var right_pill := PanelContainer.new()
	right_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.15, 0.79, 0.96, 0.72), 18, 10))
	main_row.add_child(right_pill)

	var r_row := HBoxContainer.new()
	r_row.add_theme_constant_override("separation", 8)
	right_pill.add_child(r_row)

	var p_minus := Button.new()
	p_minus.text = "-"
	p_minus.custom_minimum_size = Vector2(40, 44)
	UITheme.style_blue_button(p_minus, 20, 12)
	p_minus.pressed.connect(func():
		_set_nav_power(_nav_power_val - int(_nav_speed_mult))
	)
	r_row.add_child(p_minus)

	_nav_power_input = LineEdit.new()
	_nav_power_input.text = str(_nav_power_val)
	_nav_power_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nav_power_input.custom_minimum_size = Vector2(56, 42)
	_nav_power_input.max_length = 3
	_nav_power_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_nav_power_input.add_theme_font_size_override("font_size", 17)
	_nav_power_input.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	_nav_power_input.text_submitted.connect(func(txt: String):
		_apply_power_text(txt)
		_nav_power_input.release_focus()
	)
	_nav_power_input.focus_exited.connect(func():
		_apply_power_text(_nav_power_input.text)
	)
	r_row.add_child(_nav_power_input)

	var pct_lbl := Label.new()
	pct_lbl.text = "%"
	pct_lbl.add_theme_font_size_override("font_size", 16)
	pct_lbl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	r_row.add_child(pct_lbl)

	var p_plus := Button.new()
	p_plus.text = "+"
	p_plus.custom_minimum_size = Vector2(40, 44)
	UITheme.style_blue_button(p_plus, 20, 12)
	p_plus.pressed.connect(func():
		_set_nav_power(_nav_power_val + int(_nav_speed_mult))
	)
	r_row.add_child(p_plus)

	var hit_btn := Button.new()
	hit_btn.text = " HIT"
	hit_btn.icon = UiIcons.make_play_icon(UITheme.BG_PRIMARY, 18)
	hit_btn.custom_minimum_size = Vector2(106, 46)
	UITheme.style_gold_button(hit_btn, 18, 22)
	hit_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		var ag := _get_aim_guide()
		if ag:
			ag.fire_manual_shot()
	)
	r_row.add_child(hit_btn)

	var nav_retry := UITheme.make_circle_button(UiIcons.make_retry_icon(UITheme.TEXT_PRIMARY, 20), 44)
	nav_retry.tooltip_text = "Retry"
	nav_retry.pressed.connect(_on_retry_pressed)
	r_row.add_child(nav_retry)

func _set_nav_power(val: int) -> void:
	_nav_power_val = clampi(val, 5, 100)
	if _nav_power_input:
		_nav_power_input.text = str(_nav_power_val)
	var ag := _get_aim_guide()
	if ag:
		ag.set_manual_power_pct(float(_nav_power_val))

func _apply_power_text(txt: String) -> void:
	if txt.is_valid_int():
		_set_nav_power(txt.to_int())
	elif _nav_power_input:
		_nav_power_input.text = str(_nav_power_val)

func _sync_nav_controls() -> void:
	if _nav_bar == null:
		return
	var enabled := bool(SaveManager.get_setting("nav_controls", false))
	_nav_bar.visible = enabled
	var bottom_bar: Control = get_node_or_null("HUD/BottomBar")
	if bottom_bar:
		bottom_bar.visible = not enabled

func _upgrade_result_panels() -> void:
	var win_card: PanelContainer = $WinPanel/Card
	win_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.GOLD_PRIMARY, 20, 24))
	var win_vbox: VBoxContainer = $WinPanel/Card/VBox
	_win_stars_row = _make_stars_row(3, 40)
	win_vbox.add_child(_win_stars_row)
	win_vbox.move_child(_win_stars_row, 1)

	var replay_btn: Button = $WinPanel/Card/VBox/Buttons/ReplayBtn
	replay_btn.icon = UiIcons.make_retry_icon(UITheme.TEXT_PRIMARY, 20)
	UITheme.style_blue_button(replay_btn, 17, 14)
	win_next_btn.icon = UiIcons.make_play_icon(UITheme.BG_PRIMARY, 20)
	UITheme.style_gold_button(win_next_btn, 18, 14)
	var win_lvls: Button = $WinPanel/Card/VBox/Buttons/LevelsBtn
	win_lvls.icon = UiIcons.make_grid_icon(UITheme.TEXT_PRIMARY, 20)
	UITheme.style_blue_button(win_lvls, 17, 14)

	var fail_card: PanelContainer = $FailPanel/Card
	fail_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.95, 0.35, 0.30, 0.85), 20, 24))
	var fail_retry: Button = $FailPanel/Card/VBox/Buttons/RetryBtn
	fail_retry.icon = UiIcons.make_retry_icon(UITheme.BG_PRIMARY, 20)
	UITheme.style_gold_button(fail_retry, 18, 14)
	var fail_lvls: Button = $FailPanel/Card/VBox/Buttons/LevelsBtn
	fail_lvls.icon = UiIcons.make_grid_icon(UITheme.TEXT_PRIMARY, 20)
	UITheme.style_blue_button(fail_lvls, 17, 14)

func _on_level_loaded(def: Dictionary) -> void:
	if hud_level_name:
		hud_level_name.text = String(def["name"])
	if hud_hint_label:
		hud_hint_label.text = String(def["hint"])
	if _nav_level_name:
		_nav_level_name.text = String(def["name"])
	if _nav_hint_label:
		_nav_hint_label.text = String(def["hint"])
	_update_stats_header()
	if int(def.get("index", 1)) == 1 and not bool(SaveManager.get_setting("seen_tutorial", false)):
		_show_tutorial()

func _on_shots_updated(_used: int, _max_s: int) -> void:
	_update_stats_header()

func _update_stats_header() -> void:
	var def := LevelManager.get_level_def(LevelManager.current_index)
	if hud_stats_label:
		hud_stats_label.text = "LEVEL %d/%d · %d m · SHOTS %d/%d" % [
			LevelManager.current_index,
			LevelManager.get_level_count(),
			int(def["distance_m"]),
			LevelManager.shots_used,
			LevelManager.max_shots,
		]

func _on_level_won(res: Dictionary) -> void:
	var stars := int(res.get("stars", 1))
	_update_win_stars(stars)
	win_stars_label.text = "%d / 3 Stars" % stars
	win_info_label.text = "Shots: %d/%d  |  Wall Bounces: %d  |  Distance: %d m" % [
		int(res["shots_used"]), int(res["max_shots"]), int(res["bounces"]), int(res["distance_m"])
	]
	win_next_btn.visible = LevelManager.current_index < LevelManager.get_level_count()

func _on_level_lost(reason: String) -> void:
	fail_reason_label.text = reason

func _on_continue_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	var unlocked := mini(SaveManager.get_highest_unlocked_level(), LevelManager.get_level_count())
	LevelManager.load_level(unlocked)

func _on_levels_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	GameManager.transition_to(GameManager.State.LEVEL_SELECT)

func _on_back_menu_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	GameManager.transition_to(GameManager.State.MAIN_MENU)

func _on_retry_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	LevelManager.restart_level()

func _on_next_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	LevelManager.load_level(LevelManager.current_index + 1)

func _make_stars_row(stars: int, icon_sz: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for idx in range(3):
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(icon_sz, icon_sz)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.texture = _star_on_tex if idx < stars else _star_off_tex
		row.add_child(tr)
	return row

func _update_win_stars(stars: int) -> void:
	if _win_stars_row == null:
		return
	var on_tex := UiIcons.make_star(true, 40)
	var off_tex := UiIcons.make_star(false, 40)
	var children := _win_stars_row.get_children()
	for i in range(children.size()):
		if children[i] is TextureRect:
			var tr: TextureRect = children[i]
			tr.texture = on_tex if i < stars else off_tex
			if i < stars:
				tr.scale = Vector2(0.3, 0.3)
				var tw := tr.create_tween()
				tw.tween_interval(float(i) * 0.12)
				tw.tween_property(tr, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _refresh_music_icon() -> void:
	if _music_btn == null:
		return
	var enabled := bool(SaveManager.get_setting("music_enabled", true))
	_music_btn.icon = UiIcons.make_music_icon(enabled, UITheme.TEXT_PRIMARY, 20)

func _on_music_toggled() -> void:
	AudioManager.play_sfx("ui_click")
	AudioManager.toggle_music()
	_refresh_music_icon()

# ---------------- TUTORIAL ----------------
func _build_tutorial_panel() -> void:
	_tutorial_panel = Control.new()
	_tutorial_panel.visible = false
	_tutorial_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	_tutorial_panel.add_child(bg)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -300.0
	card.offset_top = -210.0
	card.offset_right = 300.0
	card.offset_bottom = 210.0
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CYAN_ACCENT, 20, 24))
	_tutorial_panel.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "HOW TO PLAY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UITheme.GOLD_PRIMARY)
	vbox.add_child(title)

	var lines := [
		"1. Drag backwards anywhere on the screen to aim & set power.",
		"2. Use the dotted trajectory line to bank shots off walls.",
		"3. Hit the Gold Target within 3 shots (1 shot = 3 Stars!).",
		"4. Surfaces:",
		"   • Blue BOOST pads launch your stone faster.",
		"   • Yellow SAND slows you down; Cyan ICE glides fast.",
		"   • Deep Blue WATER resets your stone to its last spot.",
	]
	for line in lines:
		var l := Label.new()
		l.text = line
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
		vbox.add_child(l)

	var ok_btn := Button.new()
	ok_btn.text = "Got it! Let's Play"
	ok_btn.icon = UiIcons.make_play_icon(UITheme.BG_PRIMARY, 20)
	ok_btn.custom_minimum_size = Vector2(230, 48)
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_gold_button(ok_btn, 18, 24)
	ok_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		SaveManager.set_setting("seen_tutorial", true)
		_tutorial_panel.visible = false
	)
	vbox.add_child(ok_btn)
	add_child(_tutorial_panel)

func _show_tutorial() -> void:
	if _tutorial_panel:
		_tutorial_panel.visible = true
		_fade_in(_tutorial_panel)

# ---------------- SETTINGS ----------------
func _open_settings() -> void:
	if _settings_panel == null:
		return
	_select_settings_tab(0)
	_settings_panel.visible = true
	_fade_in(_settings_panel)

func _build_settings_panel() -> void:
	_settings_panel = Control.new()
	_settings_panel.visible = false
	_settings_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_panel.add_child(CanyonBackdrop.new())

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.offset_left = 40.0
	root_vbox.offset_top = 24.0
	root_vbox.offset_right = -40.0
	root_vbox.offset_bottom = -32.0
	root_vbox.add_theme_constant_override("separation", 22)
	_settings_panel.add_child(root_vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	root_vbox.add_child(header)

	var back_btn := UITheme.make_circle_button(UiIcons.make_back_icon(Color.WHITE, 22), 46)
	back_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_settings_panel.visible = false
	)
	header.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 4)
	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	title_box.add_child(title)
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(140, 2)
	line.color = UITheme.GOLD_PRIMARY
	title_box.add_child(line)
	header.add_child(title_box)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	root_vbox.add_child(body)

	var tab_col := VBoxContainer.new()
	tab_col.custom_minimum_size = Vector2(260, 0)
	tab_col.add_theme_constant_override("separation", 10)
	body.add_child(tab_col)

	var content_panel := PanelContainer.new()
	content_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.15, 0.79, 0.96, 0.70), 18, 26))
	body.add_child(content_panel)

	var pages_root := Control.new()
	pages_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_panel.add_child(pages_root)

	_settings_tab_btns.clear()
	_settings_tab_pages.clear()
	var tab_specs := [
		{"name": "General", "icon_on": UiIcons.make_gear_icon(UITheme.BG_PRIMARY, 22), "icon_off": UiIcons.make_gear_icon(UITheme.TEXT_PRIMARY, 22)},
		{"name": "Audio", "icon_on": UiIcons.make_music_icon(true, UITheme.BG_PRIMARY, 22), "icon_off": UiIcons.make_music_icon(true, UITheme.TEXT_PRIMARY, 22)},
		{"name": "About", "icon_on": UiIcons.make_help_icon(UITheme.BG_PRIMARY, 22), "icon_off": UiIcons.make_help_icon(UITheme.TEXT_PRIMARY, 22)},
	]
	for idx in range(tab_specs.size()):
		var spec: Dictionary = tab_specs[idx]
		var tbtn := Button.new()
		tbtn.text = "  " + String(spec["name"])
		tbtn.set_meta("icon_on", spec["icon_on"])
		tbtn.set_meta("icon_off", spec["icon_off"])
		tbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tbtn.custom_minimum_size = Vector2(0, 56)
		var tidx := idx
		tbtn.pressed.connect(func():
			AudioManager.play_sfx("ui_click")
			_select_settings_tab(tidx)
		)
		tab_col.add_child(tbtn)
		_settings_tab_btns.append(tbtn)

		var page := VBoxContainer.new()
		page.set_anchors_preset(Control.PRESET_FULL_RECT)
		page.add_theme_constant_override("separation", 18)
		page.visible = (idx == 0)
		pages_root.add_child(page)
		_settings_tab_pages.append(page)

	# Page 0: General
	var p_gen := _settings_tab_pages[0]
	p_gen.add_child(_make_toggle_row(UiIcons.make_target_icon(UITheme.TEXT_PRIMARY, 22), "Aiming Assistance", bool(SaveManager.get_setting("aim_assist", true)), func(v: bool):
		SaveManager.set_setting("aim_assist", v)
	))
	p_gen.add_child(_make_toggle_row(UiIcons.make_bars_icon(UITheme.TEXT_PRIMARY, 22), "Navigation Keys & Hit Control", bool(SaveManager.get_setting("nav_controls", false)), func(v: bool):
		SaveManager.set_setting("nav_controls", v)
		_sync_nav_controls()
		var ag := _get_aim_guide()
		if ag:
			ag.sync_manual_mode()
	))
	p_gen.add_child(_make_toggle_row(UiIcons.make_vibrate_icon(UITheme.TEXT_PRIMARY, 22), "Vibration", bool(SaveManager.get_setting("vibration", true)), func(v: bool):
		SaveManager.set_setting("vibration", v)
	))
	p_gen.add_child(_make_toggle_row(UiIcons.make_play_icon(UITheme.TEXT_PRIMARY, 20), "Show Tutorial on Start", not bool(SaveManager.get_setting("seen_tutorial", false)), func(v: bool):
		SaveManager.set_setting("seen_tutorial", not v)
	))
	var reset_btn := Button.new()
	reset_btn.text = "  Reset Level Progress"
	reset_btn.icon = UiIcons.make_retry_icon(UITheme.TEXT_PRIMARY, 20)
	reset_btn.custom_minimum_size = Vector2(260, 48)
	reset_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UITheme.style_blue_button(reset_btn, 16, 14)
	reset_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		if _confirm_reset_dialog:
			_confirm_reset_dialog.visible = true
			_fade_in(_confirm_reset_dialog)
	)
	p_gen.add_child(reset_btn)

	# Page 1: Audio
	var p_aud := _settings_tab_pages[1]
	p_aud.add_child(_make_toggle_row(UiIcons.make_music_icon(true, UITheme.TEXT_PRIMARY, 22), "Sound Effects", bool(SaveManager.get_setting("sfx_enabled", true)), func(v: bool):
		SaveManager.set_setting("sfx_enabled", v)
	))
	p_aud.add_child(_make_slider_row("SFX Volume", float(SaveManager.get_setting("sfx_volume", 1.0)), func(v: float):
		AudioManager.set_sfx_volume(v)
	))
	p_aud.add_child(_make_toggle_row(UiIcons.make_music_icon(true, UITheme.TEXT_PRIMARY, 22), "Background Music", bool(SaveManager.get_setting("music_enabled", true)), func(v: bool):
		SaveManager.set_setting("music_enabled", v)
		AudioManager._sync_music_state()
		_refresh_music_icon()
	))
	p_aud.add_child(_make_slider_row("Music Volume", float(SaveManager.get_setting("music_volume", 0.7)), func(v: float):
		AudioManager.set_music_volume(v)
	))

	# Page 2: About
	var p_abt := _settings_tab_pages[2]
	var abt := Label.new()
	abt.text = "StoneShot 2D  (v0.1.0)\n\n• 35 Hand-Crafted Trick-Shot Courses\n• Drag backwards anywhere to aim & set power\n• Bank shots off walls & angled bumpers\n• Use Boost pads & Ice; avoid Sand & Water!"
	abt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	abt.add_theme_font_size_override("font_size", 19)
	abt.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	p_abt.add_child(abt)

	add_child(_settings_panel)

func _select_settings_tab(active_idx: int) -> void:
	for i in range(_settings_tab_btns.size()):
		var is_active := (i == active_idx)
		var btn := _settings_tab_btns[i]
		if is_active:
			UITheme.style_gold_button(btn, 18, 12)
			btn.icon = btn.get_meta("icon_on")
		else:
			UITheme.style_blue_button(btn, 18, 12)
			btn.icon = btn.get_meta("icon_off")
		_settings_tab_pages[i].visible = is_active

func _make_toggle_row(ic: Texture2D, label_txt: String, initial: bool, on_change: Callable) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 48)
	row.add_theme_constant_override("separation", 14)
	var tr := TextureRect.new()
	tr.texture = ic
	tr.custom_minimum_size = Vector2(24, 24)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tr)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	row.add_child(lbl)

	var toggle := UITheme.make_pill_toggle(initial, func(pressed: bool):
		AudioManager.play_sfx("ui_click")
		on_change.call(pressed)
	)
	toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(toggle)
	return row

func _make_slider_row(label_txt: String, initial: float, on_change: Callable) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 48)
	row.add_theme_constant_override("separation", 16)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = initial
	slider.custom_minimum_size = Vector2(240, 32)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(val: float):
		on_change.call(val)
	)
	row.add_child(slider)
	return row

func _build_confirm_reset_dialog() -> void:
	_confirm_reset_dialog = Control.new()
	_confirm_reset_dialog.visible = false
	_confirm_reset_dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	_confirm_reset_dialog.add_child(bg)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -240.0
	card.offset_top = -120.0
	card.offset_right = 240.0
	card.offset_bottom = 120.0
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.GOLD_PRIMARY, 18, 22))
	_confirm_reset_dialog.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(vbox)

	var t := Label.new()
	t.text = "Reset Level Progress?"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", UITheme.GOLD_PRIMARY)
	vbox.add_child(t)

	var msg := Label.new()
	msg.text = "This will clear all earned stars and unlocked levels. Your settings will be kept."
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_font_size_override("font_size", 16)
	msg.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	vbox.add_child(msg)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	vbox.add_child(btns)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.custom_minimum_size = Vector2(140, 44)
	UITheme.style_blue_button(cancel_btn, 16, 12)
	cancel_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_confirm_reset_dialog.visible = false
	)
	btns.add_child(cancel_btn)

	var ok_btn := Button.new()
	ok_btn.text = "Reset"
	ok_btn.custom_minimum_size = Vector2(140, 44)
	UITheme.style_gold_button(ok_btn, 16, 12)
	ok_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		SaveManager.reset_progress()
		_confirm_reset_dialog.visible = false
		if is_instance_valid(continue_btn):
			continue_btn.text = "Play (Level 1)"
	)
	btns.add_child(ok_btn)
	add_child(_confirm_reset_dialog)

func _build_privacy_dialog() -> void:
	_privacy_dialog = Control.new()
	_privacy_dialog.visible = false
	_privacy_dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	_privacy_dialog.add_child(bg)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -280.0
	card.offset_top = -155.0
	card.offset_right = 280.0
	card.offset_bottom = 155.0
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CYAN_ACCENT, 18, 24))
	_privacy_dialog.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var t := Label.new()
	t.text = "Privacy Policy"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", UITheme.GOLD_PRIMARY)
	vbox.add_child(t)

	var msg := Label.new()
	msg.text = "StoneShot 2D respects your privacy.\n\n• All level progress, stars, and audio/aiming preferences are stored locally on your device only.\n• We do not collect, share, or transmit any personal data or analytics."
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_font_size_override("font_size", 16)
	msg.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	vbox.add_child(msg)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(160, 44)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_gold_button(close_btn, 16, 12)
	close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_privacy_dialog.visible = false
	)
	vbox.add_child(close_btn)
	add_child(_privacy_dialog)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_action()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_BACK]:
			get_viewport().set_input_as_handled()
			_handle_back_action()

func _handle_back_action() -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - _back_debounce_ms < 180:
		return
	_back_debounce_ms = now_ms

	if _quit_dialog and _quit_dialog.visible:
		_quit_dialog.visible = false
	elif _confirm_reset_dialog and _confirm_reset_dialog.visible:
		_confirm_reset_dialog.visible = false
	elif _privacy_dialog and _privacy_dialog.visible:
		_privacy_dialog.visible = false
	elif _tutorial_panel and _tutorial_panel.visible:
		_tutorial_panel.visible = false
	elif _settings_panel and _settings_panel.visible:
		_settings_panel.visible = false
	elif GameManager.current_state == GameManager.State.LEVEL_SELECT:
		GameManager.transition_to(GameManager.State.MAIN_MENU)
	elif _quit_dialog:
		_quit_dialog.visible = true
		_fade_in(_quit_dialog)

func _build_quit_dialog() -> void:
	_quit_dialog = Control.new()
	_quit_dialog.visible = false
	_quit_dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	_quit_dialog.add_child(bg)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -230.0
	card.offset_top = -115.0
	card.offset_right = 230.0
	card.offset_bottom = 115.0
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.GOLD_PRIMARY, 18, 24))
	_quit_dialog.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(vbox)

	var t := Label.new()
	t.text = "Quit Game"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", UITheme.GOLD_PRIMARY)
	vbox.add_child(t)

	var msg := Label.new()
	msg.text = "Are you sure you want to exit?"
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_font_size_override("font_size", 17)
	msg.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	vbox.add_child(msg)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	vbox.add_child(btns)

	var no_btn := Button.new()
	no_btn.text = "No"
	no_btn.custom_minimum_size = Vector2(140, 44)
	UITheme.style_blue_button(no_btn, 17, 12)
	no_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_quit_dialog.visible = false
	)
	btns.add_child(no_btn)

	var yes_btn := Button.new()
	yes_btn.text = "Yes"
	yes_btn.custom_minimum_size = Vector2(140, 44)
	UITheme.style_gold_button(yes_btn, 17, 12)
	yes_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		get_tree().quit()
	)
	btns.add_child(yes_btn)
	add_child(_quit_dialog)

# ---------------- LANDING LOADER ----------------
func _build_loading_screen() -> void:
	_loading_screen = Control.new()
	_loading_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	_loading_screen.add_child(CanyonBackdrop.new("menu"))

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 120.0
	vbox.offset_right = -120.0
	vbox.offset_top = 26.0
	vbox.offset_bottom = -28.0
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	_loading_screen.add_child(vbox)

	var logo_tex := load("res://assets/images/game_logo.png") as Texture2D
	if logo_tex:
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.custom_minimum_size = Vector2(440, 208)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(logo)

	var sub_pill := PanelContainer.new()
	var sp_style := StyleBoxFlat.new()
	sp_style.bg_color = Color(0.024, 0.114, 0.161, 0.90)
	sp_style.border_color = UITheme.GOLD_PRIMARY
	sp_style.set_border_width_all(1)
	sp_style.set_corner_radius_all(18)
	sp_style.set_content_margin_all(6)
	sub_pill.add_theme_stylebox_override("panel", sp_style)
	sub_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sub := Label.new()
	sub.text = "    2D Trick-Shot Challenge    "
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	sub_pill.add_child(sub)
	vbox.add_child(sub_pill)

	# Animated orbital stone centerpiece
	_loading_orb = Control.new()
	_loading_orb.custom_minimum_size = Vector2(220, 155)
	_loading_orb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_loading_orb.draw.connect(_draw_loading_orb)
	vbox.add_child(_loading_orb)

	var lbl := Label.new()
	lbl.text = "LOADING..."
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	vbox.add_child(lbl)

	_loading_bar = ProgressBar.new()
	_loading_bar.custom_minimum_size = Vector2(560, 22)
	_loading_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_loading_bar.min_value = 0.0
	_loading_bar.max_value = 100.0
	_loading_bar.value = 0.0
	_loading_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.024, 0.114, 0.161, 0.92)
	bar_bg.border_color = UITheme.TEXT_SECONDARY
	bar_bg.set_border_width_all(2)
	bar_bg.set_corner_radius_all(11)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = UITheme.CYAN_ACCENT
	bar_fill.border_color = UITheme.GOLD_HIGHLIGHT
	bar_fill.set_border_width_all(1)
	bar_fill.set_corner_radius_all(9)
	_loading_bar.add_theme_stylebox_override("background", bar_bg)
	_loading_bar.add_theme_stylebox_override("fill", bar_fill)
	vbox.add_child(_loading_bar)

	var tips := [
		"TIP: Use ricochets and crystal walls to reach hidden targets!",
		"TIP: Hit blue BOOST pads to launch your stone across the arena!",
		"TIP: Cyan ICE lanes let your stone glide much farther!",
	]
	var tip_lbl := Label.new()
	tip_lbl.text = tips[randi() % tips.size()]
	tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_lbl.add_theme_font_size_override("font_size", 15)
	tip_lbl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	vbox.add_child(tip_lbl)

	add_child(_loading_screen)
	var tw := create_tween()
	tw.tween_property(_loading_bar, "value", 100.0, 1.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_loading_screen, "modulate:a", 0.0, 0.30)
	tw.tween_callback(func():
		if is_instance_valid(_loading_screen):
			_loading_screen.visible = false
	)

func _draw_loading_orb() -> void:
	if _loading_orb == null:
		return
	var c := _loading_orb.size * 0.5
	# Soft cyan/gold ambient glow
	_loading_orb.draw_circle(c, 58.0, Color(0.15, 0.79, 0.96, 0.16))
	_loading_orb.draw_circle(c, 42.0, Color(1.0, 0.75, 0.14, 0.14))
	# Rotating orbital rings (cyan + gold)
	for ring_idx in range(2):
		var col := UITheme.CYAN_ACCENT if ring_idx == 0 else UITheme.GOLD_PRIMARY
		var tilt := 0.48 if ring_idx == 0 else -0.48
		var phase := _loading_t * (2.2 if ring_idx == 0 else -1.8)
		var prev := Vector2.ZERO
		for s in range(37):
			var a := float(s) / 36.0 * TAU + phase
			var pt := Vector2(cos(a) * 62.0, sin(a) * 24.0).rotated(tilt) + c
			if s > 0:
				_loading_orb.draw_line(prev, pt, Color(col.r, col.g, col.b, 0.85), 2.5)
			prev = pt
	# Shaded floating stone sphere
	_loading_orb.draw_circle(c + Vector2(2, 4), 28.0, Color(0, 0, 0, 0.35))
	_loading_orb.draw_circle(c, 28.0, Color(0.42, 0.45, 0.48, 1.0))
	_loading_orb.draw_circle(c + Vector2(-3, -3), 24.0, Color(0.68, 0.71, 0.74, 1.0))
	_loading_orb.draw_circle(c + Vector2(-9, -9), 9.0, Color(0.95, 0.97, 1.0, 0.75))
