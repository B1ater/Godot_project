extends MonitorScreenUI

var _m06_login_layer: Control
var _m06_login_bg: ColorRect
var _m06_login_title: Label
var _m06_login_card: PanelContainer
var _m06_login_btn: Button
var _m06_acc_label: Label
var _m06_acc_panel: PanelContainer
var _m06_pass_panel: PanelContainer
var _m06_pass_label: Label
var _m06_err_label: Label
var _m06_sticky_note: Control
var _m06_ctrl00_layer: Control
var _m06_ctrl00_card: PanelContainer
var _m06_ctrl00_acc_lbl: Label
var _m06_ctrl00_pass_lbl: Label
var _m06_ctrl00_err_lbl: Label

var _status_label: Label
var _term_labels: Array[RichTextLabel] = []
var _term_bg: ColorRect
var _term_header: PanelContainer
var _term_title_lbl: Label
var _term_cmd_panel: PanelContainer
var _term_btns: Array[Button] = []
var _cmd_label: Label

func _build_app() -> void:
	_term_bg = ColorRect.new()
	_term_bg.color = Config.PAL.screen_bg
	_term_bg.size = size
	_app_root.add_child(_term_bg)

	var root_vbox := VBoxContainer.new()
	root_vbox.size = size
	root_vbox.add_theme_constant_override("separation", 0)
	_app_root.add_child(root_vbox)

	_term_header = PanelContainer.new()
	_term_header.custom_minimum_size = Vector2(0, 56)
	_term_header.add_theme_stylebox_override("panel", VisualStyle.box(Config.PAL.screen_panel, Color(0.45, 0.79, 0.49, 0.35), 2))
	root_vbox.add_child(_term_header)

	var hbox := HBoxContainer.new()
	_term_header.add_child(hbox)

	_term_title_lbl = Label.new()
	_term_title_lbl.text = "%s   %s" % [str(spec.code), str(spec.title)]
	_term_title_lbl.add_theme_color_override("font_color", spec.accent as Color)
	_term_title_lbl.add_theme_font_size_override("font_size", 24)
	_term_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(_term_title_lbl)

	_status_label = Label.new()
	_status_label.text = "[IDLE]"
	_status_label.add_theme_color_override("font_color", Config.PAL.text_muted)
	_status_label.add_theme_font_size_override("font_size", 20)
	hbox.add_child(_status_label)

	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	root_vbox.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var log_box := VBoxContainer.new()
	log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_box.add_theme_constant_override("separation", 6)
	vb.add_child(log_box)

	for _i in range(7):
		var l := RichTextLabel.new()
		l.bbcode_enabled = false
		l.scroll_active = false
		l.selection_enabled = true
		l.deselect_on_focus_loss_enabled = false
		l.context_menu_enabled = false
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.custom_minimum_size = Vector2(0, 30)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("normal_font_size", 21)
		l.add_theme_color_override("selection_color", Color(0.28, 0.62, 0.36, 0.55))
		log_box.add_child(l)
		_term_labels.append(l)

	_term_cmd_panel = PanelContainer.new()
	_term_cmd_panel.custom_minimum_size = Vector2(0, 52)
	_term_cmd_panel.add_theme_stylebox_override("panel", VisualStyle.box(Color("#080d0b"), Color("#2e4838"), 2))
	vb.add_child(_term_cmd_panel)

	_cmd_label = Label.new()
	_cmd_label.add_theme_color_override("font_color", Config.PAL.glow_cyan)
	_cmd_label.add_theme_font_size_override("font_size", 22)
	_term_cmd_panel.add_child(_cmd_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)

	var btn_defs: Array[Dictionary] = [
		{ "label": "help",   "bg": Config.PAL.screen_panel,  "cmd": "help" },
		{ "label": "status", "bg": Config.PAL.screen_panel,  "cmd": "status" },
		{ "label": "light",  "bg": Config.PAL.book_burgundy, "cmd": "light_toggle" },
		{ "label": "clear",  "bg": Config.PAL.screen_panel,  "cmd": "clear" },
	]
	for bdef: Dictionary in btn_defs:
		var b := Button.new()
		b.text = str(bdef.label)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 48)
		VisualStyle.style_chip(b, bdef.bg as Color)
		var cmd_name: String = str(bdef.cmd)
		b.pressed.connect(func():
			if cmd_name == "light_toggle":
				GameState.execute_command("light glow" if GameState.ambient_mode == "dim" else "light dim")
			else:
				GameState.execute_command(cmd_name)
		)
		row.add_child(b)
		_term_btns.append(b)

func _build_desk_power_layers() -> void:
	super()
	# M-06 专属登录界面（账户空白、光标直接落在密码行）
	_m06_login_layer = Control.new()
	_m06_login_layer.size = size
	_m06_login_layer.visible = false
	_zoom_root.add_child(_m06_login_layer)

	_m06_login_bg = ColorRect.new()
	_m06_login_bg.color = Color("#070c09")
	_m06_login_bg.size = size
	_m06_login_layer.add_child(_m06_login_bg)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	_m06_login_layer.add_child(vb)

	_m06_login_title = Label.new()
	_m06_login_title.text = "M-06 CORE // TERMINAL LOGIN"
	_m06_login_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_m06_login_title.add_theme_font_size_override("font_size", 24)
	_m06_login_title.add_theme_color_override("font_color", Config.PAL.glow_cyan)
	vb.add_child(_m06_login_title)

	_m06_login_card = PanelContainer.new()
	_m06_login_card.custom_minimum_size = Vector2(540, 0)
	_m06_login_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_m06_login_card.add_theme_stylebox_override("panel", VisualStyle.box(Color("#0d1510"), Color("#425846"), 2))
	vb.add_child(_m06_login_card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 14)
	_m06_login_card.add_child(cv)

	# 账户行（初周目空白锁定；经历终章第 2 天轮回后解锁可输入 lian）
	_m06_acc_panel = PanelContainer.new()
	_m06_acc_panel.custom_minimum_size = Vector2(0, 46)
	_m06_acc_panel.add_theme_stylebox_override("panel", VisualStyle.box(Color("#080d0a"), Color("#2c3c31"), 2))
	cv.add_child(_m06_acc_panel)

	_m06_acc_label = Label.new()
	_m06_acc_label.text = "ACCOUNT  :"
	_m06_acc_label.add_theme_font_size_override("font_size", 21)
	_m06_acc_label.add_theme_color_override("font_color", Config.PAL.text_muted)
	_m06_acc_panel.add_child(_m06_acc_label)

	var acc_hit := Button.new()
	acc_hit.set_anchors_preset(Control.PRESET_FULL_RECT)
	acc_hit.flat = true
	acc_hit.pressed.connect(func(): GameState.set_m06_focus_field(0))
	_m06_acc_panel.add_child(acc_hit)

	# 密码行（高亮焦点框，玩家光标直接停留于此）
	_m06_pass_panel = PanelContainer.new()
	_m06_pass_panel.custom_minimum_size = Vector2(0, 52)
	_m06_pass_panel.add_theme_stylebox_override("panel", VisualStyle.box(Color("#060a08"), Color("#72c97e"), 2))
	cv.add_child(_m06_pass_panel)

	_m06_pass_label = Label.new()
	_m06_pass_label.add_theme_font_size_override("font_size", 22)
	_m06_pass_label.add_theme_color_override("font_color", Config.PAL.glow_cyan)
	_m06_pass_panel.add_child(_m06_pass_label)
	var pass_hit := Button.new()
	pass_hit.set_anchors_preset(Control.PRESET_FULL_RECT)
	pass_hit.flat = true
	pass_hit.pressed.connect(func(): GameState.set_m06_focus_field(1))
	_m06_pass_panel.add_child(pass_hit)

	_m06_err_label = Label.new()
	_m06_err_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_m06_err_label.add_theme_font_size_override("font_size", 18)
	_m06_err_label.add_theme_color_override("font_color", Config.PAL.glow_rose)
	cv.add_child(_m06_err_label)

	_m06_login_btn = Button.new()
	_m06_login_btn.text = "登录  [Enter]"
	_m06_login_btn.custom_minimum_size = Vector2(220, 44)
	_m06_login_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	VisualStyle.style_chip(_m06_login_btn, Config.PAL.screen_panel, Config.PAL.glow_cyan)
	_m06_login_btn.pressed.connect(func(): GameState.submit_m06_password())
	cv.add_child(_m06_login_btn)

	# 贴在 M-06 右上角的黄色便签（位于 _zoom_root 最上层：常驻可见，大小克制不挡画面，放大后清晰可见 angelkawaii）
	_m06_sticky_note = Control.new()
	_m06_sticky_note.position = Vector2(size.x - 148.0, 12.0)
	_m06_sticky_note.size = Vector2(134.0, 74.0)
	_m06_sticky_note.rotation_degrees = -3.2
	_m06_sticky_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m06_sticky_note.draw.connect(_draw_m06_sticky_note)
	_zoom_root.add_child(_m06_sticky_note)
	_build_m06_ctrl00_inscreen()

func _build_m06_ctrl00_inscreen() -> void:
	# 直接渲染在真实 3D M-06 屏幕内部的 CTRL-00 明文红屏登录 + 红色黑客 TUI + 右上角画中画监控
	_m06_ctrl00_layer = Control.new()
	_m06_ctrl00_layer.size = size
	_m06_ctrl00_layer.visible = false
	_m06_ctrl00_layer.draw.connect(_draw_m06_ctrl00_screen)
	add_child(_m06_ctrl00_layer)

	_m06_ctrl00_card = PanelContainer.new()
	_m06_ctrl00_card.size = Vector2(560.0, 320.0)
	_m06_ctrl00_card.position = (size - _m06_ctrl00_card.size) * 0.5
	_m06_ctrl00_card.add_theme_stylebox_override("panel", VisualStyle.box(Color(0.06, 0.015, 0.02, 0.96), Color("#e04848"), 3))
	_m06_ctrl00_layer.add_child(_m06_ctrl00_card)

	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 12)
	_m06_ctrl00_card.add_child(cv)

	var ct := Label.new()
	ct.text = "CTRL-00 CORE // OVERRIDE LOGIN"
	ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ct.add_theme_font_size_override("font_size", 22)
	ct.add_theme_color_override("font_color", Color("#ff6b6b"))
	cv.add_child(ct)

	var csub := Label.new()
	csub.text = "AUTO OVERRIDE // 正在自动验证身份..."
	csub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	csub.add_theme_font_size_override("font_size", 14)
	csub.add_theme_color_override("font_color", Color("#d8b0b0"))
	cv.add_child(csub)

	var acc_b := Button.new()
	acc_b.custom_minimum_size = Vector2(0, 46)
	acc_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	acc_b.focus_mode = Control.FOCUS_NONE
	VisualStyle.style_chip(acc_b, Color("#14080a"), Color("#b84040"))
	acc_b.pressed.connect(func():
		GameState.ctrl00_focus_field = 0
		GameState.state_changed.emit()
	)
	cv.add_child(acc_b)
	_m06_ctrl00_acc_lbl = Label.new()
	_m06_ctrl00_acc_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_m06_ctrl00_acc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_m06_ctrl00_acc_lbl.add_theme_font_size_override("font_size", 20)
	_m06_ctrl00_acc_lbl.add_theme_color_override("font_color", Color("#ffd6d6"))
	acc_b.add_child(_m06_ctrl00_acc_lbl)

	var pass_b := Button.new()
	pass_b.custom_minimum_size = Vector2(0, 46)
	pass_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass_b.focus_mode = Control.FOCUS_NONE
	VisualStyle.style_chip(pass_b, Color("#14080a"), Color("#b84040"))
	pass_b.pressed.connect(func():
		GameState.ctrl00_focus_field = 1
		GameState.state_changed.emit()
	)
	cv.add_child(pass_b)
	_m06_ctrl00_pass_lbl = Label.new()
	_m06_ctrl00_pass_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_m06_ctrl00_pass_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_m06_ctrl00_pass_lbl.add_theme_font_size_override("font_size", 20)
	_m06_ctrl00_pass_lbl.add_theme_color_override("font_color", Color("#ffd6d6"))
	pass_b.add_child(_m06_ctrl00_pass_lbl)

	_m06_ctrl00_err_lbl = Label.new()
	_m06_ctrl00_err_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_m06_ctrl00_err_lbl.add_theme_font_size_override("font_size", 14)
	_m06_ctrl00_err_lbl.add_theme_color_override("font_color", Color("#ff8a80"))
	cv.add_child(_m06_ctrl00_err_lbl)

	var sub_b := Button.new()
	sub_b.text = "解除小车限制器  [AUTO]"
	sub_b.custom_minimum_size = Vector2(240, 44)
	sub_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sub_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_b.focus_mode = Control.FOCUS_NONE
	VisualStyle.style_chip(sub_b, Color("#3a1014"), Color("#ff5454"))
	sub_b.pressed.connect(func(): GameState.submit_ctrl00_login())
	cv.add_child(sub_b)

func _draw_m06_ctrl00_screen() -> void:
	var fnt: Font = ThemeDB.fallback_font
	if GameState.finale_phase == "CTRL00_ROOM" and GameState.finale_timer < Config.CTRL00_M06_WAKE:
		_m06_ctrl00_layer.draw_rect(Rect2(Vector2.ZERO, size), Color("#020203"))
		return
	_m06_ctrl00_layer.draw_rect(Rect2(Vector2.ZERO, size), Color("#090203"))
	_m06_ctrl00_layer.draw_rect(Rect2(14.0, 14.0, size.x - 28.0, size.y - 28.0), Color("#c23034"), false, 2.0)
	if GameState.finale_phase == "RED_TUI_PIP":
		var t: float = GameState.finale_timer
		_m06_ctrl00_layer.draw_string(fnt, Vector2(28.0, 48.0), "╔══ RED_TERMINAL // DEFENSE SYSTEM OVERRIDE [AUTH: LIAN] ══╗", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ff5c5c"))
		var lines: Array[String] = [
			"[00.12] ROOT SHELL ESTABLISHED : lian@ctrl-00",
			"[00.48] > OVERRIDE DEFENSE_SYS --UNLOCK --ALL",
			"[01.02] BYPASSING SECTOR-B2 SAFETY INTERLOCK ... [OK]",
			"[01.58] RELEASING FACILITY DEFENSE LIMITERS ... [OK]",
			"[02.15] SECTOR-B2 DEFENSE SYSTEM : UNLOCKED",
		]
		var cnt: int = mini(lines.size(), int(t * 2.2) + 1)
		for i in range(cnt):
			_m06_ctrl00_layer.draw_string(fnt, Vector2(30.0, 96.0 + float(i) * 38.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ff9c9c") if i == cnt - 1 else Color("#cf5254"))
		var prog: float = clampf((t - 0.55) / 1.75, 0.0, 1.0)
		var bar := Rect2(30.0, 310.0, size.x - 60.0, 30.0)
		_m06_ctrl00_layer.draw_rect(bar, Color("#1a0406"))
		_m06_ctrl00_layer.draw_rect(bar, Color("#e03c40"), false, 2.0)
		if prog > 0.0:
			_m06_ctrl00_layer.draw_rect(Rect2(bar.position + Vector2(4.0, 4.0), Vector2((bar.size.x - 8.0) * prog, bar.size.y - 8.0)), Color("#e0282e"))
		_m06_ctrl00_layer.draw_string(fnt, Vector2(30.0, 300.0), "DEFENSE UNLOCK PROGRESS : %d%%" % int(prog * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ff8a8a"))
		if t >= 2.30:
			var ok_box := Rect2(30.0, 370.0, size.x - 60.0, 68.0)
			_m06_ctrl00_layer.draw_rect(ok_box, Color("#9e181e"))
			_m06_ctrl00_layer.draw_rect(ok_box, Color("#ffd0d0"), false, 2.5)
			_m06_ctrl00_layer.draw_string(fnt, Vector2(0.0, 412.0), "[OK] DEFENSE SYSTEM UNLOCKED // 防御系统已解锁", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 20, Color("#fff5f5"))

func _draw_m06_sticky_note() -> void:
	var w: float = _m06_sticky_note.size.x
	var h: float = _m06_sticky_note.size.y
	# 便签投影 + 做旧淡黄色便签纸 + 顶边半透明胶带 + 手写风密码 angelkawaii
	_m06_sticky_note.draw_rect(Rect2(4, 5, w, h), Color(0.0, 0.0, 0.0, 0.48))
	_m06_sticky_note.draw_rect(Rect2(0, 0, w, h), Color("#cfc06a"))
	_m06_sticky_note.draw_rect(Rect2(0, 0, w, 14), Color("#bfb05b"))
	_m06_sticky_note.draw_rect(Rect2(0, 0, w, h), Color("#262212"), false, 2.0)
	# 顶部半透明胶带
	_m06_sticky_note.draw_rect(Rect2(w * 0.34, -7, w * 0.32, 14), Color(0.88, 0.86, 0.76, 0.52))
	var fnt: Font = ThemeDB.fallback_font
	_m06_sticky_note.draw_string(fnt, Vector2(12, 28), "PASS:", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#3a321a"))
	_m06_sticky_note.draw_string(fnt, Vector2(12, 52), "angelkawaii", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#17150b"))

func _sync_power_visibility() -> void:
	super()
	var in_ctrl00 := GameState.finale_phase in ["CTRL00_ROOM", "RED_TUI_PIP"]
	if _m06_ctrl00_layer != null:
		_m06_ctrl00_layer.visible = in_ctrl00
		if _m06_ctrl00_layer.visible:
			_m06_ctrl00_layer.move_to_front()
			_m06_ctrl00_card.visible = (GameState.finale_phase == "CTRL00_ROOM" and GameState.finale_timer >= Config.CTRL00_M06_WAKE)
			if _m06_ctrl00_card.visible:
				var ac_c: String = "_" if (GameState.ctrl00_focus_field == 0 and _cursor_blink) else ""
				var pc_c: String = "_" if (GameState.ctrl00_focus_field == 1 and _cursor_blink) else ""
				_m06_ctrl00_acc_lbl.text = "  ACCOUNT  :  %s%s" % [GameState.ctrl00_acc_buffer, ac_c]
				_m06_ctrl00_pass_lbl.text = "  PASSWORD :  %s%s" % [GameState.ctrl00_pass_buffer, pc_c]
				_m06_ctrl00_err_lbl.text = GameState.ctrl00_login_error
			_m06_ctrl00_layer.queue_redraw()
	if _m06_login_layer != null:
		_m06_login_layer.visible = not in_ctrl00 and GameState.get_desk_monitor_stage(int(spec.id)).stage == "LOGIN"

func _refresh_app(is_focused: bool) -> void:
	_refresh_login(is_focused)
	var is_lian: bool = GameState.m06_red_terminal
	if _term_bg != null:
		_term_bg.color = Color("#110904") if is_lian else Config.PAL.screen_bg
	if _term_header != null:
		_term_header.add_theme_stylebox_override("panel", VisualStyle.box(Color("#1f1006") if is_lian else Config.PAL.screen_panel, Color("#ff9438") if is_lian else Color(0.45, 0.79, 0.49, 0.35), 2))
	if _term_title_lbl != null:
		_term_title_lbl.add_theme_color_override("font_color", Color("#ffaa48") if is_lian else (spec.accent as Color))
	if _term_cmd_panel != null:
		_term_cmd_panel.add_theme_stylebox_override("panel", VisualStyle.box(Color("#150b04") if is_lian else Color("#080d0b"), Color("#d47426") if is_lian else Color("#2e4838"), 2))
	for bi in range(_term_btns.size()):
		var tb: Button = _term_btns[bi]
		if is_lian:
			VisualStyle.style_chip(tb, Color("#3a1b08") if bi == 2 else Color("#241206"), Color("#ff9438"))
		else:
			VisualStyle.style_chip(tb, Config.PAL.book_burgundy if bi == 2 else Config.PAL.screen_panel)
	_status_label.text = "[ACTIVE]" if is_focused else "[IDLE]"
	_status_label.add_theme_color_override("font_color", (Color("#ffaa48") if is_lian else Config.PAL.glow_cyan) if is_focused else (Color("#9c6434") if is_lian else Config.PAL.text_muted))
	for i in range(_term_labels.size()):
		var want_t: String = GameState.terminal_lines[i] if i < GameState.terminal_lines.size() else ""
		if _term_labels[i].text != want_t:
			_term_labels[i].text = want_t
		_term_labels[i].add_theme_color_override("selection_color", Color(0.88, 0.48, 0.14, 0.50) if is_lian else Color(0.28, 0.62, 0.36, 0.55))
		if not want_t.is_empty():
			var tcol: Color = (Color("#ff9636") if want_t.begins_with(">") or want_t.begins_with("[OVERRIDE") else Color("#ffd29e")) if is_lian else ((spec.accent as Color) if want_t.begins_with(">") else Config.PAL.text_main)
			_term_labels[i].add_theme_color_override("default_color", tcol)
	var caret: String = "_" if (is_focused and _cursor_blink) else ""
	_cmd_label.text = ("lian@core:~$ %s%s" if is_lian else "> %s%s") % [GameState.input_buffer, caret]
	_cmd_label.add_theme_color_override("font_color", Color("#ffaa44") if is_lian else Config.PAL.glow_cyan)

func _refresh_login(is_focused: bool) -> void:
	if _m06_pass_label == null:
		return
	var acc_focus: bool = GameState.m06_account_unlocked and GameState.m06_focus_field == 0
	var lian_orange: bool = GameState.m06_account_unlocked and GameState.m06_acc_buffer.strip_edges().to_lower() == "lian"
	var caret_a: String = "_" if (is_focused and _cursor_blink and acc_focus) else ""
	var caret_p: String = "_" if (is_focused and _cursor_blink and not acc_focus) else ""
	if _m06_login_bg != null:
		_m06_login_bg.color = Color("#130a04") if lian_orange else Color("#070c09")
	if _m06_login_title != null:
		_m06_login_title.add_theme_color_override("font_color", Color("#ffaa48") if lian_orange else Config.PAL.glow_cyan)
	if _m06_login_card != null:
		_m06_login_card.add_theme_stylebox_override("panel", VisualStyle.box(Color("#1d0f06") if lian_orange else Color("#0d1510"), Color("#ff9438") if lian_orange else Color("#425846"), 2))
	if _m06_login_btn != null:
		VisualStyle.style_chip(_m06_login_btn, Color("#2b1507") if lian_orange else Config.PAL.screen_panel, Color("#ff9438") if lian_orange else Config.PAL.glow_cyan)
	if _m06_acc_label != null:
		if GameState.m06_account_unlocked:
			_m06_acc_label.text = "ACCOUNT  :  %s%s" % [GameState.m06_acc_buffer, caret_a]
			_m06_acc_label.add_theme_color_override("font_color", (Color("#ffbe6b") if lian_orange else Config.PAL.glow_cyan) if acc_focus else (Color("#d68e4a") if lian_orange else Config.PAL.text_muted))
		else:
			_m06_acc_label.text = "ACCOUNT  :"
			_m06_acc_label.add_theme_color_override("font_color", Config.PAL.text_muted)
	if _m06_acc_panel != null and _m06_pass_panel != null:
		var focus_bd: Color = Color("#ff9a3c") if lian_orange else Color("#72c97e")
		var idle_bd: Color = Color("#6b3b16") if lian_orange else Color("#2c3c31")
		var field_bg: Color = Color("#120903") if lian_orange else Color("#080d0a")
		_m06_acc_panel.add_theme_stylebox_override("panel", VisualStyle.box(field_bg, focus_bd if acc_focus else idle_bd, 2))
		_m06_pass_panel.add_theme_stylebox_override("panel", VisualStyle.box(field_bg, focus_bd if not acc_focus else idle_bd, 2))
	var masked_m: String = "*".repeat(GameState.m06_pass_buffer.length())
	_m06_pass_label.text = "PASSWORD :  %s%s" % [masked_m, caret_p]
	_m06_pass_label.add_theme_color_override("font_color", Color("#ffbe6b") if lian_orange else Config.PAL.glow_cyan)
	var trace := "CTRL-00 残留授权：LIAN · 登录记录未完全清除"
	var show_trace := GameState.day2_loop_unlocked and GameState.desk_power_phase == "M06_LOGIN" and GameState.m06_login_error.is_empty()
	_m06_err_label.text = trace if show_trace else GameState.m06_login_error
	_m06_err_label.add_theme_color_override("font_color", Color("#d6ae7c") if show_trace else Config.PAL.glow_rose)

func get_selected_text() -> String:
	for line: RichTextLabel in _term_labels:
		var selected := line.get_selected_text()
		if not selected.is_empty():
			return selected
	return ""
