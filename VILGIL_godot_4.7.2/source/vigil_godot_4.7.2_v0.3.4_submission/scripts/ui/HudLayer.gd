extends CanvasLayer
class_name HudLayer

## Vigil 主菜单（Cry of Fear 无框横向散光风格）与局内暗室 HUD（含缩放说明更新与笔记本密码/终端输入适配）

signal start_pressed
signal back_pressed
signal prev_monitor_pressed
signal next_monitor_pressed
signal menu_pressed
signal monitor_chip_pressed(monitor_id: int)

var _smear_shader: Shader
var _menu_root: Control
var _settings_overlay: Control
var _settings_scroll: ScrollContainer
var _mix_sliders: Dictionary = {}
var _mix_values: Dictionary = {}
var _mute_menu_btn: Button
var _top_bar: HBoxContainer
var _btn_back: Button
var _status_label: Label
var _btn_prev: Button
var _btn_next: Button
var _btn_sound_top: Button
var _seated_bar: PanelContainer
var _cmd_bar: PanelContainer
var cmd_input: LineEdit
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0
var _cur_mode: String = "MENU_OVERVIEW"
var _cur_mon_id: int = -1
var _keyboard_badge: Label
var _menu_top_btn: Button
var _cmd_send_btn: Button
var _compact_hud := false
const VisualStyle = preload("res://scripts/ui/MonitorVisualStyle.gd")
var _cutscene_overlay: Control
var _cutscene_active: bool = false
var _cutscene_t: float = 0.0
var _cutscene_from: int = 1
var _cutscene_to: int = 2
var _cutscene_tick_played: bool = false
var _snow_overlay: Control
var _snow_timer: float = 0.0
var _snow_rng := RandomNumberGenerator.new()

func _ready() -> void:
	layer = 12
	_smear_shader = load("res://shaders/cof_smear_text.gdshader")
	_build_hud()
	get_viewport().size_changed.connect(_refresh_hud_density)
	_refresh_hud_density()
	GameState.toast_requested.connect(show_toast)
	GameState.toast_timed_requested.connect(show_toast_timed)
	GameState.state_changed.connect(_on_state_changed)
	AudioManager.mute_changed.connect(_on_mute_changed)
	GameState.day_cutscene_requested.connect(_start_day_cutscene)
	GameState.time_rewind_snow_requested.connect(_start_snow_rewind)
	GameState.lian_input_focus_requested.connect(_on_lian_input_focus_requested)
	sync_mode("MENU_OVERVIEW", -1)

func _create_smear_text_node(
	text_str: String,
	vp_size: Vector2i,
	font_size: int,
	radius_px: float,
	strength: float
) -> TextureRect:
	var vp := SubViewport.new()
	vp.size = vp_size
	vp.disable_3d = true
	vp.transparent_bg = true
	add_child(vp)

	var lbl := Label.new()
	lbl.text = text_str
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	lbl.offset_left = 36.0
	vp.add_child(lbl)

	var tex_rect := TextureRect.new()
	tex_rect.texture = vp.get_texture()
	tex_rect.custom_minimum_size = Vector2(vp_size)
	tex_rect.size = Vector2(vp_size)
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var mat := ShaderMaterial.new()
	mat.shader = _smear_shader
	mat.set_shader_parameter("text_tint", Color(0.92, 0.92, 0.90, 1.0))
	mat.set_shader_parameter("smear_tint", Color(0.84, 0.86, 0.84, 0.95))
	mat.set_shader_parameter("smear_radius_px", radius_px)
	mat.set_shader_parameter("smear_strength", strength)
	mat.set_shader_parameter("shimmer_amount", 0.05)
	tex_rect.material = mat

	return tex_rect

func _create_cof_button(text_str: String, on_click: Callable) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(280, 56)
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_sb := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_sb)
	btn.add_theme_stylebox_override("hover", empty_sb)
	btn.add_theme_stylebox_override("pressed", empty_sb)
	btn.add_theme_stylebox_override("focus", empty_sb)

	var rect := _create_smear_text_node(text_str, Vector2i(280, 56), 24, 24.0, 0.62)
	var mat := rect.material as ShaderMaterial
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.add_child(rect)

	btn.mouse_entered.connect(func():
		AudioManager.play_ui_beep(510.0)
		mat.set_shader_parameter("text_tint", Color(0.88, 0.08, 0.08, 1.0))
		mat.set_shader_parameter("smear_tint", Color(0.78, 0.06, 0.06, 0.95))
		mat.set_shader_parameter("smear_radius_px", 32.0)
		mat.set_shader_parameter("smear_strength", 0.86)
	)
	btn.mouse_exited.connect(func():
		mat.set_shader_parameter("text_tint", Color(0.92, 0.92, 0.90, 1.0))
		mat.set_shader_parameter("smear_tint", Color(0.84, 0.86, 0.84, 0.92))
		mat.set_shader_parameter("smear_radius_px", 24.0)
		mat.set_shader_parameter("smear_strength", 0.62)
	)
	btn.pressed.connect(on_click)
	return btn

func _build_hud() -> void:
	_menu_root = Control.new()
	_menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_root)

	var menu_col := VBoxContainer.new()
	menu_col.anchor_left = 0.0
	menu_col.anchor_top = 0.5
	menu_col.anchor_bottom = 0.5
	menu_col.offset_left = 44.0
	menu_col.offset_right = 460.0
	menu_col.offset_top = -188.0
	menu_col.offset_bottom = 188.0
	menu_col.add_theme_constant_override("separation", 12)
	_menu_root.add_child(menu_col)

	var title_smear := _create_smear_text_node("V I G I L", Vector2i(420, 108), 58, 44.0, 0.84)
	menu_col.add_child(title_smear)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 26)
	menu_col.add_child(spacer)

	menu_col.add_child(_create_cof_button("继续游戏", func(): start_pressed.emit()))
	menu_col.add_child(_create_cof_button("设置", func(): _set_settings_visible(true)))
	menu_col.add_child(_create_cof_button("退出游戏", func(): get_tree().quit()))

	_mute_menu_btn = Button.new()
	_mute_menu_btn.text = "音效: 开"
	_mute_menu_btn.anchor_left = 1.0
	_mute_menu_btn.anchor_right = 1.0
	_mute_menu_btn.offset_left = -114
	_mute_menu_btn.offset_right = -22
	_mute_menu_btn.offset_top = 18
	_mute_menu_btn.offset_bottom = 52
	_mute_menu_btn.pressed.connect(func(): AudioManager.toggle_mute())
	_menu_root.add_child(_mute_menu_btn)

	# 无框暗幕设置界面（含桌面 8 屏滚轮放大聚焦 / 还原与 LT-09 登录说明）
	_settings_overlay = Control.new()
	_settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.visible = false
	add_child(_settings_overlay)

	var scrim := ColorRect.new()
	scrim.color = Color(0.015, 0.018, 0.015, 0.84)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.add_child(scrim)

	_settings_scroll = ScrollContainer.new()
	_settings_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_scroll.offset_left = 28.0
	_settings_scroll.offset_right = -28.0
	_settings_scroll.offset_top = 24.0
	_settings_scroll.offset_bottom = -24.0
	_settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings_scroll.follow_focus = true
	_settings_overlay.add_child(_settings_scroll)

	var set_col := VBoxContainer.new()
	set_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_col.add_theme_constant_override("separation", 9)
	_settings_scroll.add_child(set_col)

	var set_title := _create_smear_text_node("设 置  //  操 作 说 明", Vector2i(520, 68), 34, 30.0, 0.72)
	set_col.add_child(set_title)
	_add_settings_mix(set_col)
	var effects := CheckButton.new()
	effects.text = "减少闪烁与抖动"
	effects.button_pressed = GameState.reduced_effects
	effects.tooltip_text = "减弱切屏、雪花和部分演出的闪光与晃动，不改变玩法。"
	effects.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	effects.toggled.connect(GameState.set_reduced_effects)
	set_col.add_child(effects)

	var guide_lines: Array[String] = [
		"【视角与屏幕交互】",
		"  • 鼠标移动：触发 3D 视差；坐姿移向左右边缘可转头扫视机柜与右侧笔记本",
		"  • 左键点击：坐姿下点击任意屏幕推镜特写；特写下点击屏内按钮/文件夹或邻屏切台",
		"  • 鼠标右键 / Esc：特写若已放大则先还原 1.0x，未放大则返回桌前；桌前右键/Esc 起身回主菜单；设置界面右键返回",
		"",
		"【桌面 8 屏画面放大 / 缩小（M-01 ~ M-08）】",
		"  • 鼠标滚轮上滚：向鼠标指针方向聚焦放大（监控、M-03 建筑雷达、M-05 桌面与 M-06 终端均支持）",
		"  • 鼠标滚轮下滚（或放大状态下点右键）：立即直接返回默认屏幕视角（1.0x）",
		"",
		"【快捷按键与终端】",
		"  • 数字键 1 ~ 9：坐姿下切换至 M-01~M-08 与右侧 LT-09 笔记本；特写下按 Tab 轮切下一屏",
		"  • 开机/关机：桌前按任意键唤醒 M-06 输入便签密码解锁 8 屏；终端输入 halt 可关闭 8 台电脑；左下角本子可存档与记事",
		"  • LT-09 笔记本：默认屏保登录界面（账户 whoami），直接输入密码按 Enter 解锁",
	]
	for ln: String in guide_lines:
		var l := Label.new()
		l.text = "      " + ln
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var is_head: bool = ln.begins_with("【")
		l.add_theme_font_size_override("font_size", 16 if is_head else 14)
		l.add_theme_color_override("font_color", Color(0.85, 0.18, 0.18, 0.95) if is_head else Color(0.84, 0.86, 0.82, 0.92))
		set_col.add_child(l)

	var sp_ret := Control.new()
	sp_ret.custom_minimum_size = Vector2(0, 10)
	set_col.add_child(sp_ret)

	set_col.add_child(_create_cof_button("返回", func(): _set_settings_visible(false)))

	# 顶部导航栏
	_top_bar = HBoxContainer.new()
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.offset_left = 22
	_top_bar.offset_right = -22
	_top_bar.offset_top = 18
	_top_bar.offset_bottom = 56
	_top_bar.add_theme_constant_override("separation", 10)
	add_child(_top_bar)

	_btn_back = Button.new()
	_btn_back.text = "< 退回桌前"
	_btn_back.focus_mode = Control.FOCUS_NONE
	_btn_back.pressed.connect(func(): back_pressed.emit())
	_top_bar.add_child(_btn_back)

	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_bar.add_child(pill)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.clip_text = true
	pill.add_child(_status_label)

	_keyboard_badge = Label.new()
	_keyboard_badge.name = "KeyboardMode"
	_keyboard_badge.add_theme_font_size_override("font_size", 14)
	_keyboard_badge.hide()
	_top_bar.add_child(_keyboard_badge)

	_btn_prev = Button.new()
	_btn_prev.text = "< 上一屏"
	_btn_prev.focus_mode = Control.FOCUS_NONE
	_btn_prev.pressed.connect(func(): prev_monitor_pressed.emit())
	_top_bar.add_child(_btn_prev)

	_btn_next = Button.new()
	_btn_next.text = "下一屏 >"
	_btn_next.focus_mode = Control.FOCUS_NONE
	_btn_next.pressed.connect(func(): next_monitor_pressed.emit())
	_top_bar.add_child(_btn_next)

	var btn_menu := Button.new()
	_menu_top_btn = btn_menu
	btn_menu.text = "起身回主菜单"
	btn_menu.focus_mode = Control.FOCUS_NONE
	btn_menu.pressed.connect(func(): menu_pressed.emit())
	_top_bar.add_child(btn_menu)

	_btn_sound_top = Button.new()
	_btn_sound_top.text = "音效: 开"
	_btn_sound_top.focus_mode = Control.FOCUS_NONE
	_btn_sound_top.pressed.connect(func(): AudioManager.toggle_mute())
	_top_bar.add_child(_btn_sound_top)

	# 坐姿底部 9 屏快捷切换条
	_seated_bar = PanelContainer.new()
	_seated_bar.anchor_left = 0.5
	_seated_bar.anchor_right = 0.5
	_seated_bar.anchor_top = 1.0
	_seated_bar.anchor_bottom = 1.0
	_seated_bar.offset_left = -350
	_seated_bar.offset_right = 350
	_seated_bar.offset_top = -64
	_seated_bar.offset_bottom = -16
	add_child(_seated_bar)

	var shb := HBoxContainer.new()
	shb.alignment = BoxContainer.ALIGNMENT_CENTER
	shb.add_theme_constant_override("separation", 8)
	_seated_bar.add_child(shb)

	for spec: Dictionary in Config.monitor_specs:
		var b := Button.new()
		b.text = str(spec.code)
		b.focus_mode = Control.FOCUS_NONE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#131612")
		sb.border_color = spec.accent as Color
		sb.set_border_width_all(1)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		b.add_theme_stylebox_override("normal", sb)
		var id: int = int(spec.id)
		b.pressed.connect(func(): monitor_chip_pressed.emit(id))
		shb.add_child(b)

	# 特写底部指令/密码栏（仅在 M-06 主终端或 LT-09 笔记本时显示）
	_cmd_bar = PanelContainer.new()
	_cmd_bar.anchor_left = 0.5
	_cmd_bar.anchor_right = 0.5
	_cmd_bar.anchor_top = 1.0
	_cmd_bar.anchor_bottom = 1.0
	_cmd_bar.offset_left = -320
	_cmd_bar.offset_right = 320
	_cmd_bar.offset_top = -66
	_cmd_bar.offset_bottom = -16
	add_child(_cmd_bar)

	var chb := HBoxContainer.new()
	chb.add_theme_constant_override("separation", 10)
	_cmd_bar.add_child(chb)

	cmd_input = LineEdit.new()
	cmd_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_input.text_changed.connect(_on_cmd_text_changed)
	cmd_input.text_submitted.connect(_on_cmd_submitted)
	cmd_input.focus_entered.connect(func(): GameState.set_keyboard_navigation(-1))
	chb.add_child(cmd_input)

	var btn_send := Button.new()
	_cmd_send_btn = btn_send
	btn_send.text = "执行 Enter"
	btn_send.focus_mode = Control.FOCUS_NONE
	btn_send.pressed.connect(func(): _on_cmd_submitted(cmd_input.text))
	chb.add_child(btn_send)

	# Toast 浮动提示条
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 1.0
	_toast_panel.anchor_bottom = 1.0
	_toast_panel.offset_left = -310
	_toast_panel.offset_right = 310
	_toast_panel.offset_top = -134
	_toast_panel.offset_bottom = -78
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_color_override("font_color", Color("#e8e2d5"))
	_toast_label.add_theme_font_size_override("font_size", 13)
	_toast_panel.add_child(_toast_label)

	_cutscene_overlay = Control.new()
	_cutscene_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cutscene_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_cutscene_overlay.visible = false
	_cutscene_overlay.draw.connect(_draw_day_cutscene)
	add_child(_cutscene_overlay)

	_snow_overlay = Control.new()
	_snow_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_snow_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_snow_overlay.visible = false
	_snow_overlay.draw.connect(_draw_white_snow)
	var finale_ui := FinaleOverlayUI.new()
	add_child(finale_ui)
	add_child(_snow_overlay)

func _should_show_cmd_bar(mode: String, mon_id: int) -> bool:
	if mode != "FOCUS_MONITOR" or not GameState.finale_phase.is_empty() or GameState.is_hard_locked_input():
		return false
	if mon_id == 5:
		return GameState.desk_power_phase != "SCREENSAVER"
	if mon_id == 8:
		return true
	if mon_id == 4:
		return GameState.is_lian_call_typing_active()
	return false

func _on_lian_input_focus_requested() -> void:
	if _cur_mode == "FOCUS_MONITOR" and _cur_mon_id == 4 and _should_show_cmd_bar(_cur_mode, _cur_mon_id):
		_cmd_bar.visible = true
		_refresh_cmd_bar_mode()
		call_deferred("_focus_cmd_input_deferred")

func _focus_cmd_input_deferred() -> void:
	if _cmd_bar != null and _cmd_bar.visible and cmd_input != null and not GameState.is_hard_locked_input():
		cmd_input.grab_focus()
		cmd_input.caret_column = cmd_input.text.length()

func _on_cmd_text_changed(t: String) -> void:
	if _cur_mon_id == 4 and GameState.is_lian_call_typing_active():
		if t != GameState.lian_cmd_buffer:
			GameState.set_lian_cmd_buffer(t)
	elif _cur_mon_id == 8:
		if not GameState.laptop_unlocked:
			if t != GameState.laptop_pass_buffer:
				GameState.set_laptop_pass_buffer(t)
		else:
			if t != GameState.laptop_cmd_buffer:
				GameState.set_laptop_cmd_buffer(t)
	elif _cur_mon_id == 5 and GameState.desk_power_phase == "M06_LOGIN":
		if GameState.m06_account_unlocked and GameState.m06_focus_field == 0:
			if t != GameState.m06_acc_buffer:
				GameState.set_m06_acc_buffer(t)
		else:
			if t != GameState.m06_pass_buffer:
				GameState.set_m06_pass_buffer(t)
	else:
		if t != GameState.input_buffer:
			GameState.set_input_buffer(t)

func _on_cmd_submitted(t: String) -> void:
	GameState.key_flashed.emit("ENTER")
	AudioManager.play_key_click()
	if _cur_mon_id == 4 and GameState.is_lian_call_typing_active():
		GameState.set_lian_cmd_buffer(t)
		GameState.submit_lian_cmd()
	elif _cur_mon_id == 8:
		if not GameState.laptop_unlocked:
			GameState.submit_laptop_password(t)
		else:
			GameState.execute_laptop_command(t)
	elif _cur_mon_id == 5 and GameState.desk_power_phase == "M06_LOGIN":
		if GameState.m06_account_unlocked and GameState.m06_focus_field == 0:
			GameState.set_m06_acc_buffer(t)
			if GameState.m06_pass_buffer.is_empty():
				GameState.set_m06_focus_field(1)
				cmd_input.text = ""
				return
			GameState.submit_m06_password()
			_refresh_cmd_bar_mode()
			return
		else:
			GameState.submit_m06_password(t)
	else:
		# The HUD has submitted this draft; do not leave it behind on the shell.
		GameState.set_input_buffer("")
		GameState.execute_command(t)
	cmd_input.text = ""

func _add_settings_mix(parent: VBoxContainer) -> void:
	var title := Label.new()
	title.text = "【音量】"
	title.add_theme_color_override("font_color", Color("#dc746d"))
	parent.add_child(title)
	_add_mix_slider(parent, AudioManager.BUS_ENV, "环境声")
	_add_mix_slider(parent, AudioManager.BUS_SFX, "操作与提示音")
	_add_mix_slider(parent, AudioManager.BUS_MUSIC, "音乐")
	AudioManager.mix_changed.connect(_refresh_mix_slider)
	var reset := Button.new()
	reset.text = "恢复默认音量"
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(AudioManager.reset_mix_levels)
	parent.add_child(reset)

func _add_mix_slider(parent: VBoxContainer, bus_name: StringName, caption: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var title := Label.new()
	title.text = caption
	title.custom_minimum_size.x = 112.0
	row.add_child(title)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(175, 24)
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.accessibility_name = caption
	row.add_child(slider)
	var amount := Label.new()
	amount.custom_minimum_size.x = 52.0
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(amount)
	_mix_sliders[bus_name] = slider
	_mix_values[bus_name] = amount
	_refresh_mix_slider(bus_name, AudioManager.get_mix_level(bus_name))
	slider.value_changed.connect(func(value: float): AudioManager.set_mix_level(bus_name, value / 100.0))

func _refresh_mix_slider(bus_name: StringName, level: float) -> void:
	if not _mix_sliders.has(bus_name):
		return
	var slider: HSlider = _mix_sliders[bus_name]
	var amount: Label = _mix_values[bus_name]
	var percent := roundi(level * 100.0)
	slider.set_value_no_signal(percent)
	amount.text = "%d%%" % percent

func _set_settings_visible(v: bool) -> void:
	if not v:
		AudioManager.flush_mix_settings()
	AudioManager.play_ui_beep(580.0 if v else 440.0)
	_settings_overlay.visible = v
	_menu_root.visible = not v

func is_settings_open() -> bool:
	return _settings_overlay != null and _settings_overlay.visible

func close_settings() -> void:
	if is_settings_open():
		_set_settings_visible(false)

func sync_mode(mode: String, mon_id: int) -> void:
	_cur_mode = mode
	_cur_mon_id = mon_id
	_sync_keyboard_badge()
	if mode != "MENU_OVERVIEW":
		_settings_overlay.visible = false
	_menu_root.visible = (mode == "MENU_OVERVIEW" and not _settings_overlay.visible)
	var in_fin: bool = not GameState.finale_phase.is_empty()
	_top_bar.visible = (not in_fin) and (mode == "SEATED" or mode == "FOCUS_MONITOR" or mode == "FOCUS_NOTEBOOK")
	_seated_bar.visible = (not in_fin) and (mode == "SEATED")

	var show_cmd: bool = _should_show_cmd_bar(mode, mon_id)
	_cmd_bar.visible = show_cmd
	if show_cmd:
		_refresh_cmd_bar_mode()
	elif cmd_input != null and cmd_input.has_focus():
		cmd_input.release_focus()

	if mode == "SEATED":
		_btn_back.visible = false
		_btn_prev.visible = false
		_btn_next.visible = false
		_status_label.text = "SEATED · 点击任意屏幕推镜特写（按 1~9 快捷切换）"
	elif mode == "FOCUS_NOTEBOOK":
		_btn_back.visible = true
		_btn_prev.visible = false
		_btn_next.visible = false
		_status_label.text = "存档日记本 · 左页手动存档/读取（共10页×5槽） · 右页直接打字记事 · 右键/Esc 返回桌前"
	elif mode == "FOCUS_MONITOR" and mon_id >= 0 and mon_id < Config.monitor_specs.size():
		var m: Dictionary = Config.monitor_specs[mon_id]
		_btn_back.visible = true
		_btn_prev.visible = true
		_btn_next.visible = true
		if _compact_hud:
			_status_label.text = "%s · %s" % [str(m.code), str(VisualStyle.screen_profile(str(m.app)).name)]
		elif bool(m.allow_zoom):
			_status_label.text = "%s  %s · %s  |  滚轮上滚聚焦放大 · 下滚/右键还原" % [str(m.code), str(m.title), str(m.subtitle)]
		else:
			_status_label.text = "%s  %s · %s" % [str(m.code), str(m.title), str(m.subtitle)]

func _refresh_cmd_bar_mode() -> void:
	if cmd_input == null:
		return
	if _cur_mon_id == 4 and GameState.is_lian_call_typing_active():
		cmd_input.secret = false
		cmd_input.placeholder_text = "便携终端 · 输入房间号（01 / 02 / 04 / 07 / 08）后按 Enter..."
		if _cmd_send_btn != null:
			_cmd_send_btn.text = "前往 Enter"
		if cmd_input.text != GameState.lian_cmd_buffer:
			cmd_input.text = GameState.lian_cmd_buffer
	elif _cur_mon_id == 8:
		if _cmd_send_btn != null:
			_cmd_send_btn.text = "执行 Enter"
		if not GameState.laptop_unlocked:
			cmd_input.secret = true
			cmd_input.placeholder_text = "账户 whoami · 直接输入密码后按 Enter 登录..."
			if cmd_input.text != GameState.laptop_pass_buffer:
				cmd_input.text = GameState.laptop_pass_buffer
		else:
			cmd_input.secret = false
			cmd_input.placeholder_text = "whoami@lt-09:~$ 输入任意指令后按 Enter..."
			if cmd_input.text != GameState.laptop_cmd_buffer:
				cmd_input.text = GameState.laptop_cmd_buffer
	elif _cur_mon_id == 5 and GameState.desk_power_phase == "M06_LOGIN":
		if _cmd_send_btn != null:
			_cmd_send_btn.text = "执行 Enter"
		if GameState.m06_account_unlocked and GameState.m06_focus_field == 0:
			cmd_input.secret = false
			cmd_input.placeholder_text = "M-06 账户 · 输入账号（Tab 切换密码，Enter 继续）..."
			if cmd_input.text != GameState.m06_acc_buffer:
				cmd_input.text = GameState.m06_acc_buffer
		else:
			cmd_input.secret = true
			cmd_input.placeholder_text = "M-06 登录 · 输入密码后按 Enter（提示：查看右上角黄色便签）..."
			if cmd_input.text != GameState.m06_pass_buffer:
				cmd_input.text = GameState.m06_pass_buffer
	else:
		if _cmd_send_btn != null:
			_cmd_send_btn.text = "执行 Enter"
		cmd_input.secret = false
		cmd_input.placeholder_text = "输入指令（help / check / wol bot / halt bot / bot eject|dock / status / halt）..."
		if cmd_input.text != GameState.input_buffer:
			cmd_input.text = GameState.input_buffer
	cmd_input.caret_column = cmd_input.text.length()

func _refresh_hud_density() -> void:
	_apply_hud_density(get_window().size)

func _apply_hud_density(pixel_size: Vector2i) -> void:
	if _status_label == null:
		return
	_compact_hud = pixel_size.x <= 1366 or pixel_size.y <= 768
	_status_label.add_theme_font_size_override("font_size", 19 if _compact_hud else 13)
	_keyboard_badge.add_theme_font_size_override("font_size", 19 if _compact_hud else 14)
	_btn_back.text = "返回" if _compact_hud else "< 退回桌前"
	_btn_prev.text = "上一屏" if _compact_hud else "< 上一屏"
	_btn_next.text = "下一屏" if _compact_hud else "下一屏 >"
	_menu_top_btn.text = "菜单" if _compact_hud else "起身回主菜单"
	for btn: Button in [_btn_back, _btn_prev, _btn_next, _menu_top_btn, _btn_sound_top, _cmd_send_btn]:
		if _compact_hud:
			btn.add_theme_font_size_override("font_size", 18)
		else:
			btn.remove_theme_font_size_override("font_size")
	if _compact_hud:
		cmd_input.add_theme_font_size_override("font_size", 20)
	else:
		cmd_input.remove_theme_font_size_override("font_size")
	_cmd_bar.offset_left = -420.0 if _compact_hud else -320.0
	_cmd_bar.offset_right = 420.0 if _compact_hud else 320.0
	if _cur_mode == "FOCUS_MONITOR":
		sync_mode(_cur_mode, _cur_mon_id)
	else:
		_sync_keyboard_badge()

func _sync_keyboard_badge() -> void:
	if _keyboard_badge == null:
		return
	_keyboard_badge.visible = _cur_mode == "FOCUS_MONITOR"
	if not _keyboard_badge.visible:
		return
	var text_surface := GameState.is_monitor_text_surface(_cur_mon_id)
	var typing := GameState.is_monitor_text_input(_cur_mon_id)
	if typing:
		_keyboard_badge.text = "正在输入 · ↑↓ 历史 · F4 切屏" if GameState.terminal_accepts_history(_cur_mon_id) else "正在输入 · F4 切屏"
	else:
		_keyboard_badge.text = "切屏 · 1–9 · F4 返回输入" if text_surface else "切屏 · 1–9"
	_keyboard_badge.modulate = Color("#f1cf90") if typing else Color("#a6d9b8")

func _on_state_changed() -> void:
	_sync_keyboard_badge()
	var locked: bool = GameState.is_hard_locked_input()
	if _btn_back != null:
		_btn_back.disabled = locked
	if _btn_prev != null:
		_btn_prev.disabled = locked
	if _btn_next != null:
		_btn_next.disabled = locked
	var in_fin_s: bool = not GameState.finale_phase.is_empty()
	if in_fin_s:
		_top_bar.visible = false
		_seated_bar.visible = false
		_cmd_bar.visible = false
		if cmd_input != null and cmd_input.has_focus():
			cmd_input.release_focus()
	else:
		var show_cmd_s: bool = _should_show_cmd_bar(_cur_mode, _cur_mon_id)
		_cmd_bar.visible = show_cmd_s
		if show_cmd_s:
			_refresh_cmd_bar_mode()
		elif cmd_input != null and cmd_input.has_focus():
			cmd_input.release_focus()

func _on_mute_changed(muted: bool) -> void:
	var txt: String = "音效: %s" % ("关" if muted else "开")
	_mute_menu_btn.text = txt
	_btn_sound_top.text = txt

func show_toast(msg: String) -> void:
	show_toast_timed(msg, 2.3)

func show_toast_timed(msg: String, duration: float) -> void:
	_toast_label.text = msg
	_toast_panel.offset_top = -138 if msg.contains("\n") else -114
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = duration

func is_cmd_focused() -> bool:
	return cmd_input != null and cmd_input.has_focus()

func _start_snow_rewind() -> void:
	_snow_rng.randomize()
	_snow_timer = 1.75
	_snow_overlay.visible = true
	_snow_overlay.move_to_front()
	_snow_overlay.queue_redraw()

func _draw_white_snow() -> void:
	if _snow_timer <= 0.0:
		return
	var vp_sz: Vector2 = _snow_overlay.size
	if GameState.reduced_effects:
		_snow_overlay.draw_rect(Rect2(Vector2.ZERO, vp_sz), Color("#101714"))
		var label := "时间重塑中…"
		var font := _snow_overlay.get_theme_default_font()
		_snow_overlay.draw_string(font, Vector2(0.0, vp_sz.y * 0.5), label, HORIZONTAL_ALIGNMENT_CENTER, int(vp_sz.x), 26, Color("#b9c9bf"))
		return
	_snow_overlay.draw_rect(Rect2(Vector2.ZERO, vp_sz), Color(0.92, 0.94, 0.95, 0.96))
	for _i in range(280):
		var sx: float = _snow_rng.randf_range(0.0, vp_sz.x)
		var sy: float = _snow_rng.randf_range(0.0, vp_sz.y)
		var sw: float = _snow_rng.randf_range(12.0, 96.0)
		var sh: float = _snow_rng.randf_range(2.0, 9.0)
		var v: float = _snow_rng.randf_range(0.68, 1.0)
		_snow_overlay.draw_rect(Rect2(sx, sy, sw, sh), Color(v, v, v, 0.85))
	var fnt: Font = ThemeDB.fallback_font
	var msg: String = "TIME REWIND // 时间重塑中..."
	var mw: float = fnt.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	_snow_overlay.draw_string(fnt, Vector2((vp_sz.x - mw) * 0.5, vp_sz.y * 0.5), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0.12, 0.14, 0.16, 0.85))

func _start_day_cutscene(from_day: int, to_day: int) -> void:
	_cutscene_from = from_day
	_cutscene_to = to_day
	_cutscene_t = 0.0
	_cutscene_tick_played = false
	_cutscene_active = true
	_cutscene_overlay.visible = true
	_cutscene_overlay.move_to_front()
	_cutscene_overlay.queue_redraw()

func _draw_day_cutscene() -> void:
	if not _cutscene_active:
		return
	var vp_sz: Vector2 = _cutscene_overlay.size
	var dur: float = 3.1
	var fade_in: float = clampf(_cutscene_t / 0.35, 0.0, 1.0)
	var fade_out: float = 1.0 - clampf((_cutscene_t - (dur - 0.45)) / 0.45, 0.0, 1.0)
	var alpha: float = minf(fade_in, fade_out)

	_cutscene_overlay.draw_rect(Rect2(Vector2.ZERO, vp_sz), Color(0.05, 0.05, 0.06, clampf(_cutscene_t / 0.25, 0.0, 1.0)))

	var fnt: Font = ThemeDB.fallback_font
	var slide_p: float = clampf((_cutscene_t - 0.55) / 1.45, 0.0, 1.0)
	var smooth_p: float = slide_p * slide_p * (3.0 - 2.0 * slide_p)
	var show_new_day: bool = (_cutscene_t >= 1.35)
	var day_num: int = _cutscene_to if show_new_day else _cutscene_from
	var title_txt: String = "第%d天" % day_num

	var title_col := Color(0.95, 0.96, 0.94, alpha)
	var tw: float = fnt.get_string_size(title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
	_cutscene_overlay.draw_string(fnt, Vector2((vp_sz.x - tw) * 0.5, vp_sz.y * 0.34), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, title_col)

	# 仿《主播女孩重度依赖》对称像素时间轴：...  ▶ ▶ ▶  1  ▶ ▶ ▶  2  ▶ ▶ ▶  ...
	var y_line: float = vp_sz.y * 0.62
	var x0: float = vp_sz.x * 0.20
	var x1: float = vp_sz.x * 0.40
	var x2: float = vp_sz.x * 0.60
	var x3: float = vp_sz.x * 0.80

	var nodes: Array[Dictionary] = [
		{ "x": x0, "txt": "..." },
		{ "x": x1, "txt": "1" },
		{ "x": x2, "txt": "2" },
		{ "x": x3, "txt": "..." },
	]
	for nd: Dictionary in nodes:
		var nx: float = float(nd.x)
		var ntxt: String = str(nd.txt)
		var nsz: float = fnt.get_string_size(ntxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		_cutscene_overlay.draw_string(fnt, Vector2(nx - nsz * 0.5, y_line), ntxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.92, 0.93, 0.91, alpha))

	var spans: Array[Array] = [[x0 + 42.0, x1 - 34.0], [x1 + 34.0, x2 - 34.0], [x2 + 34.0, x3 - 42.0]]
	for sp: Array in spans:
		var sx0: float = float(sp[0])
		var sx1: float = float(sp[1])
		for k in range(5):
			var px: float = lerpf(sx0, sx1, float(k + 1) / 6.0)
			var py: float = y_line - 11.0
			var tri_s := PackedVector2Array([Vector2(px - 4, py - 5), Vector2(px + 5, py), Vector2(px - 4, py + 5)])
			_cutscene_overlay.draw_colored_polygon(tri_s, Color(0.55, 0.58, 0.56, 0.85 * alpha))

	var cur_x: float = lerpf(x1, x2, smooth_p)
	var ay: float = y_line + 38.0
	var ptr := PackedVector2Array([Vector2(cur_x, ay - 14.0), Vector2(cur_x - 11.0, ay + 8.0), Vector2(cur_x + 11.0, ay + 8.0)])
	_cutscene_overlay.draw_colored_polygon(ptr, Color(0.96, 0.97, 0.95, alpha))

func _process(delta: float) -> void:
	if _snow_timer > 0.0:
		_snow_timer -= delta
		_snow_overlay.queue_redraw()
		if _snow_timer <= 0.0:
			_snow_overlay.visible = false
			GameState.finish_time_rewind()
	if _cutscene_active:
		_cutscene_t += delta
		if _cutscene_t >= 1.35 and not _cutscene_tick_played:
			_cutscene_tick_played = true
			AudioManager.play_ui_beep(720.0)
		_cutscene_overlay.queue_redraw()
		if _cutscene_t >= 3.1:
			_cutscene_active = false
			_cutscene_overlay.visible = false
			GameState.finish_day_cutscene()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.3:
			_toast_panel.modulate.a = maxf(0.0, _toast_timer / 0.3)
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
