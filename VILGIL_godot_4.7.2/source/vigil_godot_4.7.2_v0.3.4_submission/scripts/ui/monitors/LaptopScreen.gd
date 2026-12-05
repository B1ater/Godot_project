extends MonitorScreenUI

var _lt_login_box: Control
var _lt_pass_label: Label
var _lt_err_label: Label
var _lt_term_box: Control
var _lt_term_labels: Array[RichTextLabel] = []
var _lt_cmd_label: Label
var _lt_header_status: Label
var _lt_upgrade_btn: Button
var _lt_tui_layer: Control
var _lt_upgrade_modal: PanelContainer

func _build_app() -> void:
	_blackout_rect = ColorRect.new()
	_blackout_rect.color = Color("#030404")
	_blackout_rect.size = size
	_blackout_rect.visible = false
	add_child(_blackout_rect)
	var bg := ColorRect.new()
	bg.color = Color("#070b09")
	bg.size = size
	_app_root.add_child(bg)

	var root_vbox := VBoxContainer.new()
	root_vbox.size = size
	root_vbox.add_theme_constant_override("separation", 0)
	_app_root.add_child(root_vbox)

	var header := PanelContainer.new()
	header.custom_minimum_size = Vector2(0, 50)
	header.add_theme_stylebox_override("panel", VisualStyle.box(Config.PAL.screen_panel, Color(0.45, 0.79, 0.49, 0.35), 2))
	root_vbox.add_child(header)

	var hbox := HBoxContainer.new()
	header.add_child(hbox)

	var tlbl := Label.new()
	tlbl.text = "LT-09   NODE://LAPTOP"
	tlbl.add_theme_color_override("font_color", Config.PAL.glow_cyan)
	tlbl.add_theme_font_size_override("font_size", 22)
	tlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(tlbl)

	_lt_header_status = Label.new()
	_lt_header_status.add_theme_font_size_override("font_size", 18)
	hbox.add_child(_lt_header_status)

	var body_host := Control.new()
	body_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(body_host)

	_lt_login_box = VBoxContainer.new()
	_lt_login_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lt_login_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_lt_login_box.add_theme_constant_override("separation", 18)
	body_host.add_child(_lt_login_box)

	var lock_title := Label.new()
	lock_title.text = "SYSTEM LOCKED // AUTHENTICATION REQUIRED"
	lock_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_title.add_theme_font_size_override("font_size", 22)
	lock_title.add_theme_color_override("font_color", Config.PAL.glow_amber)
	_lt_login_box.add_child(lock_title)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", VisualStyle.box(Color("#0d1410"), Color("#425846"), 2))
	_lt_login_box.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 14)
	card.add_child(cv)

	var user_lbl := Label.new()
	user_lbl.text = "ACCOUNT  :  whoami"
	user_lbl.add_theme_font_size_override("font_size", 22)
	user_lbl.add_theme_color_override("font_color", Config.PAL.text_main)
	cv.add_child(user_lbl)

	var pass_panel := PanelContainer.new()
	pass_panel.custom_minimum_size = Vector2(0, 50)
	pass_panel.add_theme_stylebox_override("panel", VisualStyle.box(Color("#060a08"), Color("#72c97e"), 2))
	cv.add_child(pass_panel)

	_lt_pass_label = Label.new()
	_lt_pass_label.add_theme_font_size_override("font_size", 22)
	_lt_pass_label.add_theme_color_override("font_color", Config.PAL.glow_cyan)
	pass_panel.add_child(_lt_pass_label)

	_lt_err_label = Label.new()
	_lt_err_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lt_err_label.add_theme_font_size_override("font_size", 18)
	_lt_err_label.add_theme_color_override("font_color", Config.PAL.glow_rose)
	cv.add_child(_lt_err_label)

	var login_btn := Button.new()
	login_btn.text = "登录  [Enter]"
	login_btn.custom_minimum_size = Vector2(220, 44)
	login_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	VisualStyle.style_chip(login_btn, Config.PAL.screen_panel, Config.PAL.glow_cyan)
	login_btn.pressed.connect(func(): GameState.submit_laptop_password())
	cv.add_child(login_btn)

	var term_margin := MarginContainer.new()
	term_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	term_margin.add_theme_constant_override("margin_left", 22)
	term_margin.add_theme_constant_override("margin_right", 22)
	term_margin.add_theme_constant_override("margin_top", 16)
	term_margin.add_theme_constant_override("margin_bottom", 16)
	body_host.add_child(term_margin)
	_lt_term_box = term_margin

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 10)
	term_margin.add_child(tv)

	var tlog := VBoxContainer.new()
	tlog.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tlog.add_theme_constant_override("separation", 6)
	tv.add_child(tlog)

	for _i in range(7):
		var l := RichTextLabel.new()
		l.bbcode_enabled = false
		l.scroll_active = false
		l.selection_enabled = true
		l.deselect_on_focus_loss_enabled = false
		l.context_menu_enabled = false
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.custom_minimum_size = Vector2(0, 28)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("normal_font_size", 20)
		l.add_theme_color_override("selection_color", Color(0.28, 0.62, 0.36, 0.55))
		tlog.add_child(l)
		_lt_term_labels.append(l)

	var lt_cmd_panel := PanelContainer.new()
	lt_cmd_panel.custom_minimum_size = Vector2(0, 48)
	lt_cmd_panel.add_theme_stylebox_override("panel", VisualStyle.box(Color("#080d0b"), Color("#2e4838"), 2))
	tv.add_child(lt_cmd_panel)

	_lt_cmd_label = Label.new()
	_lt_cmd_label.add_theme_font_size_override("font_size", 20)
	_lt_cmd_label.add_theme_color_override("font_color", Config.PAL.glow_cyan)
	lt_cmd_panel.add_child(_lt_cmd_label)

	_lt_upgrade_btn = Button.new()
	_lt_upgrade_btn.text = "▶ 执行 Lv.3 红色门禁权限升级"
	_lt_upgrade_btn.custom_minimum_size = Vector2(0, 42)
	_lt_upgrade_btn.visible = false
	VisualStyle.style_chip(_lt_upgrade_btn, Color("#1a3424"), Color("#72c97e"))
	_lt_upgrade_btn.pressed.connect(func(): GameState.start_lt09_hacker_tui())
	tv.add_child(_lt_upgrade_btn)

	# LT-09 黑客风格 TUI 登录与权限提升动画层
	_lt_tui_layer = Control.new()
	_lt_tui_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lt_tui_layer.visible = false
	_lt_tui_layer.draw.connect(_draw_lt09_hacker_tui)
	body_host.add_child(_lt_tui_layer)

	# LT-09 权限升级确认弹窗
	_lt_upgrade_modal = PanelContainer.new()
	_lt_upgrade_modal.size = Vector2(520, 224)
	_lt_upgrade_modal.position = Vector2((size.x - 520.0) * 0.5, (size.y - 50.0 - 224.0) * 0.5)
	_lt_upgrade_modal.visible = false
	_lt_upgrade_modal.add_theme_stylebox_override("panel", VisualStyle.box(Color(0.04, 0.08, 0.06, 0.98), Color("#62e88a"), 3))
	body_host.add_child(_lt_upgrade_modal)

	var uv := VBoxContainer.new()
	uv.alignment = BoxContainer.ALIGNMENT_CENTER
	uv.add_theme_constant_override("separation", 16)
	_lt_upgrade_modal.add_child(uv)

	var ut := Label.new()
	ut.text = "【 权 限 升 级 】"
	ut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ut.add_theme_font_size_override("font_size", 28)
	ut.add_theme_color_override("font_color", Color("#72f09a"))
	uv.add_child(ut)

	var usub := Label.new()
	usub.text = "CLEARANCE: LV.2  >>>  LV.3 [RED_DOOR_ACCESS]\n已获得打开红色门禁（CTRL-00）的最高权限"
	usub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	usub.add_theme_font_size_override("font_size", 17)
	usub.add_theme_color_override("font_color", Color("#dcece0"))
	uv.add_child(usub)

	var ubtn := Button.new()
	ubtn.text = "确认"
	ubtn.custom_minimum_size = Vector2(180, 46)
	ubtn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	VisualStyle.style_chip(ubtn, Color("#173a24"), Color("#72f09a"))
	ubtn.pressed.connect(func(): GameState.confirm_lv3_upgrade())
	uv.add_child(ubtn)

func _draw_lt09_hacker_tui() -> void:
	var sz: Vector2 = _lt_tui_layer.size
	var fnt: Font = ThemeDB.fallback_font
	var p: float = clampf(GameState.lt09_tui_timer / 3.6, 0.0, 1.0)
	_lt_tui_layer.draw_rect(Rect2(Vector2.ZERO, sz), Color("#030806"))
	# TUI double ASCII-style frame
	_lt_tui_layer.draw_rect(Rect2(18.0, 14.0, sz.x - 36.0, sz.y - 28.0), Color("#3ea862"), false, 2.0)
	_lt_tui_layer.draw_rect(Rect2(24.0, 20.0, sz.x - 48.0, sz.y - 40.0), Color("#1f5a34"), false, 1.0)
	_lt_tui_layer.draw_string(fnt, Vector2(36.0, 48.0), "╔══ VIGIL_KERNEL // ROOT_PRIVILEGE_ESCALATOR v4.7 ══╗", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#72f09a"))

	var tui_lines: Array[String] = [
		"[00.12] AUTH_TOKEN: whoami@2147483648 ............ [VERIFIED]",
		"[00.48] MOUNTING /dev/vigil_sec_bus .............. [OK]",
		"[00.89] BYPASSING SECTOR-B DOOR LOCK DAEMON ...... [INJECTED]",
		"[01.34] PATCHING RFID_TABLE (0x7FFF -> 0xFFFF) ... [DONE]",
		"[01.92] SYNCING KEYCARD TO PORTABLE_TERM_LIAN .... [200 OK]",
		"[02.45] ELEVATING CLEARANCE: LV.2 -> LV.3 ........ [GRANTED]",
		"[03.05] UNLOCKING RED DOOR PROTOCOL [CTRL-00] .... [COMPLETE]",
	]
	var shown_cnt: int = mini(tui_lines.size(), int(p * float(tui_lines.size()) + 1.0))
	for i in range(shown_cnt):
		var col: Color = Color("#8cf5aa") if i == shown_cnt - 1 else Color("#4fa86c")
		_lt_tui_layer.draw_string(fnt, Vector2(40.0, 92.0 + float(i) * 32.0), tui_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col)

	# Hex matrix side telemetry
	for h in range(8):
		var hv: int = int(fmod(_clock * 913.0 + float(h) * 137.0, 65535.0))
		_lt_tui_layer.draw_string(fnt, Vector2(sz.x - 190.0, 92.0 + float(h) * 28.0), "0x%04X :: %02X" % [hv, hv % 256], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#2b7244"))

	# Bottom TUI progress bar
	var bar_rc := Rect2(40.0, sz.y - 84.0, sz.x - 80.0, 28.0)
	_lt_tui_layer.draw_rect(bar_rc, Color("#0a1910"))
	_lt_tui_layer.draw_rect(Rect2(bar_rc.position, Vector2(bar_rc.size.x * p, bar_rc.size.y)), Color("#58e082"))
	_lt_tui_layer.draw_rect(bar_rc, Color("#72f09a"), false, 2.0)
	_lt_tui_layer.draw_string(fnt, Vector2(40.0, sz.y - 94.0), "ROOT ESCALATION PROGRESS: %3d%%" % int(p * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#a8f5be"))

func _refresh_app(is_focused: bool) -> void:
	var show_tui: bool = GameState.lt09_tui_active
	var show_up_modal: bool = GameState.lt09_upgrade_modal_open
	_lt_login_box.visible = (not GameState.laptop_unlocked) and (not show_tui) and (not show_up_modal)
	_lt_term_box.visible = GameState.laptop_unlocked and (not show_tui) and (not show_up_modal)
	if _lt_tui_layer != null:
		_lt_tui_layer.visible = show_tui
	if _lt_upgrade_modal != null:
		_lt_upgrade_modal.visible = show_up_modal
	if _lt_upgrade_btn != null:
		_lt_upgrade_btn.visible = GameState.laptop_unlocked and GameState.danmaku_won and (not GameState.lv3_red_door_unlocked) and (not show_tui) and (not show_up_modal)
	_lt_header_status.text = "[UNLOCKED]" if GameState.laptop_unlocked else "[LOCKED]"
	_lt_header_status.add_theme_color_override("font_color", Config.PAL.glow_cyan if GameState.laptop_unlocked else Config.PAL.glow_amber)
	var caret_l: String = "_" if (is_focused and _cursor_blink) else ""
	if not GameState.laptop_unlocked:
		var masked: String = "*".repeat(GameState.laptop_pass_buffer.length())
		_lt_pass_label.text = "PASSWORD :  %s%s" % [masked, caret_l]
		_lt_err_label.text = GameState.laptop_login_error
	else:
		for i in range(_lt_term_labels.size()):
			var want_l: String = GameState.laptop_term_lines[i] if i < GameState.laptop_term_lines.size() else ""
			if _lt_term_labels[i].text != want_l:
				_lt_term_labels[i].text = want_l
			if not want_l.is_empty():
				_lt_term_labels[i].add_theme_color_override("default_color", Config.PAL.glow_amber if want_l == "loading..." else Config.PAL.text_main)
		_lt_cmd_label.text = "whoami@lt-09:~$ %s%s" % [GameState.laptop_cmd_buffer, caret_l]

func _update_app() -> void:
	if _app_root.visible and _lt_tui_layer != null and _lt_tui_layer.visible:
		_lt_tui_layer.queue_redraw()

func get_selected_text() -> String:
	for line: RichTextLabel in _lt_term_labels:
		var selected := line.get_selected_text()
		if not selected.is_empty():
			return selected
	return ""
