extends Control
class_name MonitorScreenUI

## 单块显示器 2x 高清 2D 应用 + 跨八屏复古弹跳屏保 + 分批 BIOS 开机自检 + M-06 空白账户登录与右上角黄色密码便签(angelkawaii)

var spec: Dictionary = {}
var _clock: float = 0.0
var _cursor_blink: bool = true
var _blink_acc: float = 0.0

var _zoom_root: Control
var _app_root: Control
var _cur_zoom: float = 1.0
var _target_zoom: float = 1.0
var _cur_focus_uv: Vector2 = Vector2(0.5, 0.5)
var _target_focus_uv: Vector2 = Vector2(0.5, 0.5)

# 桌面 8 屏电源/屏保/自检覆层 + M-06 专属登录与黄色便签
var _power_overlay: Control
var _m06_login_layer: Control
var _m06_pass_label: Label
var _m06_err_label: Label
var _m06_sticky_note: Control

# 监控画面元素
var _cctv_feed_rect: TextureRect
var _cctv_entity_layer: Control
var _cctv_overlay: Control
var _cctv_time_label: Label
var _cctv_zoom_label: Label
var _cctv_power_box_btn: Button
var _wiring_ui: WiringMiniGameUI
var _cam01_unlit_tex: Texture2D
var _cam01_lit_tex: Texture2D
var _cctv_cabinet_btn: Button
var _screw_ui: ScrewCalibrationUI
var _note_ui: NoteInspectUI
var _pipe_story_ui: PipeStoryUI
var _battle_ui: BattleOverlayUI
var _radar_task_modal: PanelContainer

# M-03 雷达
var _radar_canvas: Control
var _radar_pipe_lines: Array[PackedVector2Array] = []
var _radar_zoom_label: Label

# M-05 独立桌面组件（支持多窗口置顶、拖拽移动、自由缩放与滚轮滚动）
var _desktop_ui: VigilDesktopUI

# M-06 主终端
var _status_label: Label
var _term_labels: Array[Label] = []
var _cmd_label: Label

# LT-09 登录 & 独立终端
var _lt_login_box: Control
var _lt_pass_label: Label
var _lt_err_label: Label
var _lt_term_box: Control
var _lt_term_labels: Array[Label] = []
var _lt_cmd_label: Label
var _lt_header_status: Label

func setup(monitor_spec: Dictionary) -> void:
	spec = monitor_spec
	custom_minimum_size = Vector2(spec.px_size)
	size = Vector2(spec.px_size)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true

	_zoom_root = Control.new()
	_zoom_root.size = Vector2(spec.px_size)
	_zoom_root.custom_minimum_size = Vector2(spec.px_size)
	add_child(_zoom_root)

	_app_root = Control.new()
	_app_root.size = Vector2(spec.px_size)
	_zoom_root.add_child(_app_root)

	_build_ui()

	# 仅桌面 8 屏添加电源/跨屏屏保/BIOS 自检层；M-06 额外添加登录界面与右上角黄色便签
	if int(spec.id) < 8:
		_build_desk_power_layers()

	GameState.state_changed.connect(refresh)
	refresh()

func zoom_in_at(uv: Vector2) -> void:
	if not bool(spec.get("allow_zoom", false)):
		return
	_target_zoom = clampf(_target_zoom + 0.55, 1.0, 2.8)
	_target_focus_uv = Vector2(clampf(uv.x, 0.05, 0.95), clampf(uv.y, 0.05, 0.95))

func update_zoom_focus_uv(uv: Vector2) -> void:
	if _target_zoom > 1.02:
		_target_focus_uv = _target_focus_uv.lerp(Vector2(clampf(uv.x, 0.05, 0.95), clampf(uv.y, 0.05, 0.95)), 0.14)

func reset_zoom() -> void:
	_target_zoom = 1.0
	_target_focus_uv = Vector2(0.5, 0.5)

func is_zoomed() -> bool:
	return _target_zoom > 1.02 or _cur_zoom > 1.03

func handle_scroll_wheel(uv: Vector2, dir_step: float) -> bool:
	if _desktop_ui != null and _app_root != null and _app_root.visible:
		return _desktop_ui.handle_scroll_wheel(uv, dir_step)
	return false

func is_dragging_desktop_window() -> bool:
	if _desktop_ui != null and _app_root != null and _app_root.visible:
		return _desktop_ui.is_dragging_window()
	return false

func _make_box_style(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _style_chip(btn: Button, bg: Color, border: Color = Color("#4c5944")) -> void:
	btn.add_theme_stylebox_override("normal", _make_box_style(bg, border))
	btn.add_theme_stylebox_override("hover", _make_box_style(bg.lightened(0.14), Color("#d49a45")))
	btn.add_theme_stylebox_override("pressed", _make_box_style(bg.darkened(0.12), Color("#72c97e")))
	btn.add_theme_stylebox_override("focus", _make_box_style(bg, border))
	btn.add_theme_color_override("font_color", Config.PAL.text_main)
	btn.add_theme_color_override("font_hover_color", Color("#f2e5c6"))
	btn.add_theme_font_size_override("font_size", 20)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

# =============================================================================
# 桌面 8 屏电源覆层：跨八屏弹跳复古屏保 / 关屏黑态 / BIOS 自检动画 / M-06 登录与黄色便签
# =============================================================================
func _build_desk_power_layers() -> void:
	_power_overlay = Control.new()
	_power_overlay.size = size
	_power_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_overlay.draw.connect(_draw_power_overlay)
	_zoom_root.add_child(_power_overlay)

	if int(spec.id) == 5:
		# M-06 专属登录界面（账户空白、光标直接落在密码行）
		_m06_login_layer = Control.new()
		_m06_login_layer.size = size
		_m06_login_layer.visible = false
		_zoom_root.add_child(_m06_login_layer)

		var bg := ColorRect.new()
		bg.color = Color("#070c09")
		bg.size = size
		_m06_login_layer.add_child(bg)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 18)
		_m06_login_layer.add_child(vb)

		var title := Label.new()
		title.text = "M-06 CORE // TERMINAL LOGIN"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 24)
		title.add_theme_color_override("font_color", Config.PAL.glow_cyan)
		vb.add_child(title)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(540, 0)
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card.add_theme_stylebox_override("panel", _make_box_style(Color("#0d1510"), Color("#425846"), 2))
		vb.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 14)
		card.add_child(cv)

		# 账户为空白
		var acc_panel := PanelContainer.new()
		acc_panel.custom_minimum_size = Vector2(0, 46)
		acc_panel.add_theme_stylebox_override("panel", _make_box_style(Color("#080d0a"), Color("#2c3c31"), 2))
		cv.add_child(acc_panel)

		var acc_lbl := Label.new()
		acc_lbl.text = "ACCOUNT  :"
		acc_lbl.add_theme_font_size_override("font_size", 21)
		acc_lbl.add_theme_color_override("font_color", Config.PAL.text_muted)
		acc_panel.add_child(acc_lbl)

		# 密码行（高亮焦点框，玩家光标直接停留于此）
		var pass_panel := PanelContainer.new()
		pass_panel.custom_minimum_size = Vector2(0, 52)
		pass_panel.add_theme_stylebox_override("panel", _make_box_style(Color("#060a08"), Color("#72c97e"), 2))
		cv.add_child(pass_panel)

		_m06_pass_label = Label.new()
		_m06_pass_label.add_theme_font_size_override("font_size", 22)
		_m06_pass_label.add_theme_color_override("font_color", Config.PAL.glow_cyan)
		pass_panel.add_child(_m06_pass_label)

		_m06_err_label = Label.new()
		_m06_err_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_m06_err_label.add_theme_font_size_override("font_size", 18)
		_m06_err_label.add_theme_color_override("font_color", Config.PAL.glow_rose)
		cv.add_child(_m06_err_label)

		var btn_login := Button.new()
		btn_login.text = "登录  [Enter]"
		btn_login.custom_minimum_size = Vector2(220, 44)
		btn_login.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_style_chip(btn_login, Config.PAL.screen_panel, Config.PAL.glow_cyan)
		btn_login.pressed.connect(func(): GameState.submit_m06_password())
		cv.add_child(btn_login)

		# 贴在 M-06 右上角的黄色便签（位于 _zoom_root 最上层：常驻可见，大小克制不挡画面，放大后清晰可见 angelkawaii）
		_m06_sticky_note = Control.new()
		_m06_sticky_note.position = Vector2(size.x - 148.0, 12.0)
		_m06_sticky_note.size = Vector2(134.0, 74.0)
		_m06_sticky_note.rotation_degrees = -3.2
		_m06_sticky_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_m06_sticky_note.draw.connect(_draw_m06_sticky_note)
		_zoom_root.add_child(_m06_sticky_note)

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

func _draw_power_overlay() -> void:
	var mon_id: int = int(spec.id)
	var st_info: Dictionary = GameState.get_desk_monitor_stage(mon_id)
	var stage: String = str(st_info.stage)
	if stage == "ONLINE" or stage == "LOGIN":
		return

	# 纯黑关屏背景
	_power_overlay.draw_rect(Rect2(Vector2.ZERO, size), Color(0.014, 0.019, 0.016, 1.0))

	if stage == "SCREENSAVER":
		# 4×2 虚拟墙坐标系：本屏占据 [col*880 .. (col+1)*880, row*576 .. (row+1)*576]
		var col_i: int = mon_id % 4
		var row_i: int = int(mon_id / 4)
		var tile_origin := Vector2(float(col_i) * 880.0, float(row_i) * 576.0)
		var local_pos: Vector2 = GameState.ss_pos - tile_origin
		var icon_sz: Vector2 = GameState.SS_ICON_SIZE
		var icon_rect := Rect2(local_pos, icon_sz)
		if icon_rect.intersects(Rect2(Vector2.ZERO, size)):
			var col: Color = GameState.get_screensaver_color()
			var dim_col := Color(col.r, col.g, col.b, 0.24)
			# 复古双层线框 + 脉冲信号眼图标 + VIGIL 字样
			_power_overlay.draw_rect(icon_rect, Color(col.r * 0.12, col.g * 0.14, col.b * 0.12, 0.92))
			_power_overlay.draw_rect(icon_rect, col, false, 3.0)
			_power_overlay.draw_rect(icon_rect.grow(-6.0), dim_col, false, 1.5)
			var ic := local_pos + Vector2(54.0, icon_sz.y * 0.5)
			_power_overlay.draw_arc(ic, 24.0, 0.0, TAU, 32, col, 2.5, true)
			_power_overlay.draw_arc(ic, 12.0, 0.0, TAU, 24, dim_col, 2.0, true)
			_power_overlay.draw_circle(ic, 5.5, col)
			var fnt: Font = ThemeDB.fallback_font
			_power_overlay.draw_string(fnt, local_pos + Vector2(94.0, 52.0), "VIGIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, col)
			_power_overlay.draw_string(fnt, local_pos + Vector2(94.0, 78.0), "STANDBY", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col.r, col.g, col.b, 0.72))
	elif stage == "POST":
		# 电脑开机 BIOS / POST 自检逐行点亮动画
		var prog: float = float(st_info.post_progress)
		var fnt: Font = ThemeDB.fallback_font
		var g_hi := Color("#72c97e")
		var g_mid := Color("#a8bca4")
		var g_dim := Color("#5b6e5c")

		# 开机瞬间微弱 CRT 水平亮线展开感
		if prog < 0.14:
			var band_h: float = lerpf(4.0, size.y * 0.4, prog / 0.14)
			_power_overlay.draw_rect(Rect2(0, size.y * 0.5 - band_h * 0.5, size.x, band_h), Color(0.45, 0.85, 0.55, 0.25))

		var post_lines: Array[String] = [
			"VIGIL-BIOS v4.72  //  UNIT %s" % str(spec.code),
			"POST CHECK: VRAM 640K ........ [ OK ]",
			"BUS MATRIX: SECTOR-B SYNC .... [ OK ]",
			"LINK FEED : %s" % str(spec.title),
			"CALIBRATING CRT PHOSPHOR ..... [ OK ]",
			"HANDOFF TO LIVE CHANNEL ...... READY",
		]
		var vis_count: int = clampi(int(floor(prog * float(post_lines.size() + 1))), 1, post_lines.size())
		for i in range(vis_count):
			var c: Color = g_hi if i == 0 else g_mid
			_power_overlay.draw_string(fnt, Vector2(44, 96 + i * 44), post_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, c)

		# 底部自检进度条
		var bar_rect := Rect2(44, size.y - 96, size.x - 88, 22)
		_power_overlay.draw_rect(bar_rect, g_dim, false, 2.0)
		_power_overlay.draw_rect(Rect2(bar_rect.position + Vector2(3, 3), Vector2((bar_rect.size.x - 6) * prog, bar_rect.size.y - 6)), g_hi)
		_power_overlay.draw_string(fnt, Vector2(44, size.y - 110), "SELF-TEST %d%%" % int(prog * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, g_hi)

func _build_ui() -> void:
	var app: String = str(spec.app)
	match app:
		"cctv":
			_build_cctv_app()
		"radar_map":
			_build_radar_map_app()
		"desktop":
			_build_desktop_app()
		"terminal":
			_build_terminal_app()
		"laptop_login":
			_build_laptop_login_app()

# =============================================================================
# 1. 五路监控画面
# =============================================================================
func _build_cctv_app() -> void:
	_cctv_feed_rect = TextureRect.new()
	var tex_path: String = "res://assets/textures/%s.png" % str(spec.cctv_tex)
	if ResourceLoader.exists(tex_path):
		_cctv_feed_rect.texture = load(tex_path)
	_cctv_feed_rect.size = size
	_cctv_feed_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cctv_feed_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_app_root.add_child(_cctv_feed_rect)

	_cctv_entity_layer = Control.new()
	_cctv_entity_layer.size = size
	_cctv_entity_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cctv_entity_layer.draw.connect(_draw_cctv_entity)
	_app_root.add_child(_cctv_entity_layer)

	_cctv_overlay = Control.new()
	_cctv_overlay.size = size
	_cctv_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cctv_overlay.draw.connect(_draw_cctv_fx)
	add_child(_cctv_overlay)

	var cam_lbl := Label.new()
	cam_lbl.text = "%s  //  %s" % [str(spec.cam_code), str(spec.room_name)]
	cam_lbl.position = Vector2(26, 20)
	cam_lbl.add_theme_font_size_override("font_size", 22)
	cam_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 0.88, 0.92))
	_cctv_overlay.add_child(cam_lbl)

	_cctv_time_label = Label.new()
	_cctv_time_label.position = Vector2(26, size.y - 44)
	_cctv_time_label.add_theme_font_size_override("font_size", 18)
	_cctv_time_label.add_theme_color_override("font_color", Color(0.76, 0.86, 0.80, 0.86))
	_cctv_overlay.add_child(_cctv_time_label)

	_cctv_zoom_label = Label.new()
	_cctv_zoom_label.position = Vector2(size.x - 196, size.y - 44)
	_cctv_zoom_label.size = Vector2(170, 28)
	_cctv_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cctv_zoom_label.add_theme_font_size_override("font_size", 18)
	_cctv_zoom_label.add_theme_color_override("font_color", Color(0.72, 0.88, 0.78, 0.86))
	_cctv_overlay.add_child(_cctv_zoom_label)

	if int(spec.id) == 0:
		_cam01_unlit_tex = load("res://assets/textures/cctv_cam01.png")
		_cam01_lit_tex = load("res://assets/textures/cctv_cam01_lit.png")
		# M-01 左侧门禁电源箱隐形热区（靠近泛橙光时点击直接进入连线修理）
		_cctv_power_box_btn = Button.new()
		_cctv_power_box_btn.position = Vector2(484.0, 266.0)
		_cctv_power_box_btn.size = Vector2(68.0, 82.0)
		_cctv_power_box_btn.flat = true
		var esb := StyleBoxEmpty.new()
		_cctv_power_box_btn.add_theme_stylebox_override("normal", esb)
		_cctv_power_box_btn.add_theme_stylebox_override("hover", esb)
		_cctv_power_box_btn.add_theme_stylebox_override("pressed", esb)
		_cctv_power_box_btn.add_theme_stylebox_override("focus", esb)
		_cctv_power_box_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_cctv_power_box_btn.visible = false
		_cctv_power_box_btn.pressed.connect(func(): GameState.open_wiring_minigame())
		_app_root.add_child(_cctv_power_box_btn)

		_wiring_ui = WiringMiniGameUI.new()
		_wiring_ui.setup(size)
		add_child(_wiring_ui)
	elif int(spec.id) == 3:
		# CAM-04 右侧斜墙控电柜隐形点击热区
		_cctv_cabinet_btn = Button.new()
		_cctv_cabinet_btn.position = Vector2(582.0, 232.0)
		_cctv_cabinet_btn.size = Vector2(96.0, 198.0)
		_cctv_cabinet_btn.flat = true
		var esb4 := StyleBoxEmpty.new()
		_cctv_cabinet_btn.add_theme_stylebox_override("normal", esb4)
		_cctv_cabinet_btn.add_theme_stylebox_override("hover", esb4)
		_cctv_cabinet_btn.add_theme_stylebox_override("pressed", esb4)
		_cctv_cabinet_btn.add_theme_stylebox_override("focus", esb4)
		_cctv_cabinet_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_cctv_cabinet_btn.visible = false
		_cctv_cabinet_btn.pressed.connect(func(): GameState.open_screw_minigame())
		_app_root.add_child(_cctv_cabinet_btn)

		_screw_ui = ScrewCalibrationUI.new()
		_screw_ui.setup(size)
		add_child(_screw_ui)
		GameState.screw_calibrate_requested.connect(func():
			if _screw_ui != null and _screw_ui.visible:
				_screw_ui.trigger_calibrate()
		)

	_note_ui = NoteInspectUI.new()
	_note_ui.setup(size)
	add_child(_note_ui)

	_pipe_story_ui = PipeStoryUI.new()
	_pipe_story_ui.setup(size)
	add_child(_pipe_story_ui)

	_battle_ui = BattleOverlayUI.new()
	_battle_ui.setup(size)
	add_child(_battle_ui)

func _draw_cam04_cabinet() -> void:
	# CAM-04 右侧斜墙控电柜（严格贴合右墙透视斜率：左远矮、右近高，底边紧贴右墙地缝）
	var poly := PackedVector2Array([
		Vector2(592.0, 266.0), # 左上（较远）
		Vector2(656.0, 238.0), # 右上（较近）
		Vector2(656.0, 412.0), # 右下（地缝）
		Vector2(592.0, 382.0), # 左下（地缝）
	])
	var glowing: bool = (GameState.robot_powered and not GameState.cam04_screw_repaired and GameState.robot_near_interactable == "cam04_cabinet")
	if glowing:
		var pulse: float = 0.65 + 0.35 * sin(_clock * 6.5)
		var g_outer := PackedVector2Array([
			Vector2(586.0, 262.0), Vector2(662.0, 231.0), Vector2(662.0, 419.0), Vector2(586.0, 387.0)
		])
		_cctv_entity_layer.draw_polyline(g_outer + PackedVector2Array([g_outer[0]]), Color(1.0, 0.56, 0.14, 0.40 * pulse), 6.0, true)
		_cctv_entity_layer.draw_polyline(poly + PackedVector2Array([poly[0]]), Color(1.0, 0.68, 0.22, 0.96 * pulse), 3.2, true)

	_cctv_entity_layer.draw_colored_polygon(poly, Color("#1f2824"))
	_cctv_entity_layer.draw_polyline(poly + PackedVector2Array([poly[0]]), Color("#0b100e"), 2.4, true)

	# 柜面仪表内框（同样按右墙透视倾斜）
	var inner := PackedVector2Array([
		Vector2(601.0, 282.0), Vector2(646.0, 262.0), Vector2(646.0, 326.0), Vector2(601.0, 336.0)
	])
	_cctv_entity_layer.draw_colored_polygon(inner, Color("#121916"))
	_cctv_entity_layer.draw_polyline(inner + PackedVector2Array([inner[0]]), Color("#3a4b42"), 1.6, true)

	# 状态指示灯 + 3 颗老旧生锈螺丝点位
	var led_c: Color = Color("#46e068") if GameState.cam04_screw_repaired else Color("#e63e32")
	_cctv_entity_layer.draw_circle(Vector2(634.0, 282.0), 4.2, led_c)
	var screw_c: Color = Color("#6c8272") if GameState.cam04_screw_repaired else Color("#8f5538")
	_cctv_entity_layer.draw_circle(Vector2(608.0, 354.0), 3.4, screw_c)
	_cctv_entity_layer.draw_circle(Vector2(624.0, 362.0), 3.4, screw_c)
	_cctv_entity_layer.draw_circle(Vector2(640.0, 370.0), 3.4, screw_c)

	# 重绘右侧第一根竖直粗挡板/管道作为前景遮挡，让控电柜右侧被自然遮住处于挡板后面
	var pipe_rc := Rect2(649.0, 218.0, 28.0, 224.0)
	_cctv_entity_layer.draw_rect(pipe_rc, Color("#24302d"))
	_cctv_entity_layer.draw_line(Vector2(649.0, 218.0), Vector2(649.0, 442.0), Color("#080b0a"), 2.6)
	_cctv_entity_layer.draw_line(Vector2(677.0, 218.0), Vector2(677.0, 442.0), Color("#080b0a"), 2.6)

	if glowing:
		var fnt: Font = ThemeDB.fallback_font
		_cctv_entity_layer.draw_rect(Rect2(506.0, 202.0, 212.0, 25.0), Color(0.08, 0.05, 0.02, 0.90))
		_cctv_entity_layer.draw_rect(Rect2(506.0, 202.0, 212.0, 25.0), Color("#ff9a2e"), false, 1.5)
		_cctv_entity_layer.draw_string(fnt, Vector2(514.0, 220.0), "[E / 点击] 润滑修复老旧螺丝", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ffbe6b"))

func _draw_m01_power_box() -> void:
	# 门禁电源箱紧贴后墙门右侧摆放
	var bx: float = 494.0
	var by: float = 276.0
	var bw: float = 46.0
	var bh: float = 62.0
	var rc := Rect2(bx, by, bw, bh)
	var glowing: bool = (GameState.robot_powered and not GameState.m01_door_repaired and GameState.robot_near_interactable == "m01_power_box")

	if glowing:
		var pulse: float = 0.65 + 0.35 * sin(_clock * 6.5)
		_cctv_entity_layer.draw_rect(rc.grow(7.0), Color(1.0, 0.56, 0.14, 0.30 * pulse), false, 5.5)
		_cctv_entity_layer.draw_rect(rc.grow(2.5), Color(1.0, 0.66, 0.22, 0.96 * pulse), false, 2.8)

	_cctv_entity_layer.draw_rect(rc, Color("#1b231e"))
	_cctv_entity_layer.draw_rect(rc, Color("#4c5d52"), false, 1.8)
	_cctv_entity_layer.draw_rect(Rect2(bx + 7, by + 8, bw - 14, 18), Color("#0d1310"))
	var led_col: Color = Color("#46e068") if GameState.m01_door_repaired else Color("#e63e32")
	_cctv_entity_layer.draw_circle(Vector2(bx + bw - 13, by + 17), 3.8, led_col)
	if not GameState.m01_door_repaired:
		_cctv_entity_layer.draw_line(Vector2(bx + 10, by + 40), Vector2(bx + 21, by + 50), Color("#d99a3a"), 2.2, true)
		_cctv_entity_layer.draw_line(Vector2(bx + 36, by + 42), Vector2(bx + 26, by + 51), Color("#d94c3a"), 2.2, true)
		if fmod(_clock, 1.1) < 0.22:
			_cctv_entity_layer.draw_circle(Vector2(bx + 23, by + 50), 3.6, Color(1.0, 0.85, 0.35, 0.92))
	else:
		_cctv_entity_layer.draw_line(Vector2(bx + 10, by + 45), Vector2(bx + 36, by + 45), Color("#5ee872"), 2.5, true)

	if glowing:
		var fnt: Font = ThemeDB.fallback_font
		_cctv_entity_layer.draw_rect(Rect2(bx - 56, by - 32, 186, 24), Color(0.08, 0.05, 0.02, 0.90))
		_cctv_entity_layer.draw_rect(Rect2(bx - 56, by - 32, 186, 24), Color("#ff9a2e"), false, 1.5)
		_cctv_entity_layer.draw_string(fnt, Vector2(bx - 48, by - 14), "[E / 点击] 修理门禁电源", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ffbe6b"))

func _draw_robot_bubble(head_top: Vector2, sf: float) -> void:
	if GameState.robot_bubble_timer <= 0.0 or GameState.robot_bubble_type.is_empty():
		return
	var a: float = clampf(GameState.robot_bubble_timer / 0.35, 0.0, 1.0)
	var bw: float = 68.0 * sf
	var bh: float = 42.0 * sf
	var float_y: float = sin(_clock * 5.0) * 3.0 * sf
	var bc := Vector2(head_top.x + 12.0 * sf, head_top.y - bh * 0.65 - 14.0 * sf + float_y)
	var rc := Rect2(bc - Vector2(bw * 0.5, bh * 0.5), Vector2(bw, bh))

	# 手绘漫画气泡框 + 底部小尖角
	var bg := Color(0.95, 0.94, 0.88, 0.95 * a)
	var ink := Color(0.10, 0.11, 0.10, 0.95 * a)
	_cctv_entity_layer.draw_rect(rc, bg)
	_cctv_entity_layer.draw_rect(rc, ink, false, 2.2)
	var tail := PackedVector2Array([
		Vector2(bc.x - 8.0 * sf, rc.end.y),
		Vector2(bc.x + 4.0 * sf, rc.end.y),
		Vector2(bc.x - 6.0 * sf, rc.end.y + 10.0 * sf),
	])
	_cctv_entity_layer.draw_colored_polygon(tail, bg)
	_cctv_entity_layer.draw_line(tail[0], tail[2], ink, 2.0, true)
	_cctv_entity_layer.draw_line(tail[1], tail[2], ink, 2.0, true)

	var btype: String = GameState.robot_bubble_type
	var fnt: Font = ThemeDB.fallback_font
	if btype == "MESSY":
		# 乱糟糟毛线团旋涡涂鸦（10s 无操作心情乱糟糟）
		var sc := Color(0.18, 0.14, 0.16, 0.95 * a)
		var pts := PackedVector2Array()
		for i in range(28):
			var ang: float = float(i) * 0.72 + _clock * 2.5
			var rad: float = (3.5 + float(i) * 0.52) * sf
			var ox: float = cos(ang) * rad * 1.15 + sin(ang * 2.3) * 2.5 * sf
			var oy: float = sin(ang) * rad * 0.62 + cos(ang * 1.9) * 2.0 * sf
			pts.append(bc + Vector2(ox, oy))
		_cctv_entity_layer.draw_polyline(pts, sc, 2.0, true)
	elif btype == "HAPPY":
		# 开心表情 (^▽^) + 小红心
		_cctv_entity_layer.draw_string(fnt, Vector2(rc.position.x + 9.0 * sf, bc.y + 6.0 * sf), "^▽^", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(12, int(17.0 * sf)), Color(0.16, 0.58, 0.28, a))
		_cctv_entity_layer.draw_circle(Vector2(rc.end.x - 12.0 * sf, rc.position.y + 11.0 * sf), 3.4 * sf, Color(0.92, 0.28, 0.34, a))
	elif btype == "PUSHED":
		# 被小黑顶走时的惊慌气泡 (> < !)
		_cctv_entity_layer.draw_string(fnt, Vector2(rc.position.x + 8.0 * sf, bc.y + 6.0 * sf), "> < !", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(12, int(16.0 * sf)), Color(0.86, 0.24, 0.18, a))

func _draw_cctv_robot() -> void:
	var rp: Vector2 = GameState.robot_pos
	var depth: float = clampf(rp.y, 0.34, 0.86)
	var sf: float = lerpf(0.62, 1.18, (depth - 0.34) / 0.52)
	var fx: float = lerpf(size.x * 0.16, size.x * 0.84, rp.x)
	var fy: float = lerpf(size.y * 0.66, size.y * 0.93, (depth - 0.34) / 0.52)
	var dir: float = GameState.robot_facing
	var on: bool = GameState.robot_powered
	var bob: float = sin(_clock * 4.5) * 1.4 * sf if on else 0.0

	_cctv_entity_layer.draw_circle(Vector2(fx, fy + 2.0), 46.0 * sf, Color(0.01, 0.015, 0.014, 0.48))

	var chassis_col := Color("#46523b")
	var chassis_dark := Color("#2a3223")
	var outline := Color("#0d110c")
	var wheel_r: float = 16.0 * sf
	var wheel_xs: Array[float] = [-30.0, -4.0, 26.0]
	for wx_off: float in wheel_xs:
		var wc := Vector2(fx + wx_off * dir * sf, fy - wheel_r)
		_cctv_entity_layer.draw_circle(wc, wheel_r, Color("#1b1f1c"))
		_cctv_entity_layer.draw_arc(wc, wheel_r, 0.0, TAU, 18, outline, 2.2, true)
		_cctv_entity_layer.draw_circle(wc, wheel_r * 0.45, Color("#3a4238"))
		var ang: float = GameState.robot_wheel_phase
		_cctv_entity_layer.draw_line(wc + Vector2(cos(ang), sin(ang)) * (wheel_r * 0.72), wc - Vector2(cos(ang), sin(ang)) * (wheel_r * 0.72), Color("#626e5e"), 2.0, true)

	var base_rc := Rect2(fx - 46.0 * sf, fy - 48.0 * sf - bob, 92.0 * sf, 24.0 * sf)
	_cctv_entity_layer.draw_rect(base_rc, chassis_col)
	_cctv_entity_layer.draw_rect(base_rc, outline, false, 2.2)

	for t_i in range(3):
		var tx: float = fx - (34.0 - float(t_i) * 7.5) * dir * sf
		var tp0 := Vector2(tx, fy - 46.0 * sf - bob)
		var tp1 := tp0 + Vector2(-8.0 * dir * sf, -24.0 * sf)
		_cctv_entity_layer.draw_line(tp0, tp1, Color("#262b27"), 5.0 * sf, true)

	var tower_rc := Rect2(fx - 26.0 * sf, fy - 122.0 * sf - bob, 54.0 * sf, 76.0 * sf)
	_cctv_entity_layer.draw_rect(tower_rc, chassis_col)
	_cctv_entity_layer.draw_rect(tower_rc, outline, false, 2.2)

	var ant_x: float = fx - 18.0 * dir * sf
	_cctv_entity_layer.draw_line(Vector2(ant_x, tower_rc.position.y), Vector2(ant_x, tower_rc.position.y - 26.0 * sf), Color("#181c18"), 2.0, true)

	var visor_x: float = fx + (6.0 * sf if dir > 0.0 else -24.0 * sf)
	var visor_rc := Rect2(visor_x, tower_rc.position.y + 10.0 * sf, 20.0 * sf, 16.0 * sf)
	_cctv_entity_layer.draw_rect(visor_rc, Color("#1a221d"))
	_cctv_entity_layer.draw_rect(visor_rc, outline, false, 1.5)
	var eye_col: Color = Color("#e8382e") if on else Color("#4a1e1c")
	_cctv_entity_layer.draw_circle(visor_rc.get_center() + Vector2(3.0 * dir * sf, 0), 4.5 * sf, eye_col)

	var slot_rc := Rect2(fx - 18.0 * sf, fy - 88.0 * sf - bob, 36.0 * sf, 34.0 * sf)
	if GameState.robot_terminal_attached:
		_cctv_entity_layer.draw_rect(slot_rc, Color("#dfe3dc"))
		_cctv_entity_layer.draw_rect(slot_rc, outline, false, 2.0)
		var scr_rc := slot_rc.grow(-4.5 * sf)
		var scr_col: Color = Color("#e88c2c") if on else Color("#3b2814")
		_cctv_entity_layer.draw_rect(scr_rc, scr_col)
		if on:
			var ec := scr_rc.get_center()
			_cctv_entity_layer.draw_circle(ec + Vector2(-5.5 * sf, -2.5 * sf), 2.1 * sf, Color("#fff2cc"))
			_cctv_entity_layer.draw_circle(ec + Vector2(5.5 * sf, -2.5 * sf), 2.1 * sf, Color("#fff2cc"))
			_cctv_entity_layer.draw_line(ec + Vector2(-4.0 * sf, 4.0 * sf), ec + Vector2(4.0 * sf, 4.0 * sf), Color("#fff2cc"), 1.8 * sf)
	else:
		_cctv_entity_layer.draw_rect(slot_rc, chassis_dark)
		_cctv_entity_layer.draw_rect(slot_rc, outline, false, 2.0)
		_cctv_entity_layer.draw_rect(slot_rc.grow(-5.0 * sf), Color("#151916"))
		_cctv_entity_layer.draw_rect(Rect2(slot_rc.position.x + 6.0 * sf, slot_rc.position.y + 10.0 * sf, 4.0 * sf, 12.0 * sf), Color("#c29b3e"))

	# 气泡表情包
	_draw_robot_bubble(Vector2(fx, tower_rc.position.y), sf)

func _draw_cctv_shadow() -> void:
	var rpos: Vector2 = GameState.entity_room_pos
	var depth: float = clampf(rpos.y, 0.25, 0.82)
	var scale_f: float = lerpf(0.62, 1.32, (depth - 0.25) / 0.57)
	var foot_x: float = lerpf(size.x * 0.24, size.x * 0.76, rpos.x)
	var foot_y: float = lerpf(size.y * 0.68, size.y * 0.92, (depth - 0.25) / 0.57)

	var is_walking: bool = (GameState.entity_behavior == "WANDER")
	var wp: float = GameState.entity_walk_phase
	var is_fleeing: bool = (GameState.entity_behavior == "FLEE")
	var hop_p: float = clampf(GameState.entity_hop_timer / 0.42, 0.0, 1.0)
	var hop_y: float = sin(hop_p * PI) * 28.0 * scale_f
	var bob: float = (absf(sin(wp)) * 6.0 * scale_f if (is_walking or is_fleeing) else sin(_clock * 1.4) * 1.5 * scale_f) + hop_y
	var leg_swing: float = sin(wp) * 16.0 * scale_f if is_walking else 0.0
	var arm_swing: float = -sin(wp) * 14.0 * scale_f if is_walking else sin(_clock * 0.9) * 2.5 * scale_f
	var head_tilt: float = sin(_clock * 0.65) * 4.5 * scale_f if not is_walking else 0.0

	var body_col := Color(0.025, 0.032, 0.030, 0.96)
	var edge_col := Color(0.07, 0.095, 0.088, 0.55)
	var h_total: float = 225.0 * scale_f

	_cctv_entity_layer.draw_circle(Vector2(foot_x, foot_y + 2.0), 26.0 * scale_f, Color(0.01, 0.015, 0.014, 0.45))

	var hip := Vector2(foot_x, foot_y - h_total * 0.48 - bob)
	var shoulder := Vector2(foot_x + head_tilt * 0.3, foot_y - h_total * 0.82 - bob)
	var head := Vector2(shoulder.x + head_tilt, shoulder.y - 24.0 * scale_f)

	var l_foot := Vector2(foot_x - 10.0 * scale_f - leg_swing, foot_y)
	var r_foot := Vector2(foot_x + 10.0 * scale_f + leg_swing, foot_y)
	var l_knee := (hip + l_foot) * 0.5 + Vector2(-4.0 * scale_f, -6.0 * scale_f)
	var r_knee := (hip + r_foot) * 0.5 + Vector2(4.0 * scale_f, -6.0 * scale_f)
	_cctv_entity_layer.draw_line(hip + Vector2(-5.0 * scale_f, 0), l_knee, body_col, 7.0 * scale_f, true)
	_cctv_entity_layer.draw_line(l_knee, l_foot, body_col, 5.5 * scale_f, true)
	_cctv_entity_layer.draw_line(hip + Vector2(5.0 * scale_f, 0), r_knee, body_col, 7.0 * scale_f, true)
	_cctv_entity_layer.draw_line(r_knee, r_foot, body_col, 5.5 * scale_f, true)

	var torso := PackedVector2Array([
		shoulder + Vector2(-15.0 * scale_f, 0),
		shoulder + Vector2(15.0 * scale_f, 0),
		hip + Vector2(8.0 * scale_f, 0),
		hip + Vector2(-8.0 * scale_f, 0),
	])
	_cctv_entity_layer.draw_colored_polygon(torso, body_col)
	_cctv_entity_layer.draw_polyline(torso, edge_col, 1.5, true)

	var l_sh := shoulder + Vector2(-14.0 * scale_f, 4.0 * scale_f)
	var r_sh := shoulder + Vector2(14.0 * scale_f, 4.0 * scale_f)
	var l_hand := Vector2(l_sh.x - 8.0 * scale_f + arm_swing, foot_y - h_total * 0.24)
	var r_hand := Vector2(r_sh.x + 8.0 * scale_f - arm_swing, foot_y - h_total * 0.24)
	_cctv_entity_layer.draw_line(l_sh, l_hand, body_col, 5.2 * scale_f, true)
	_cctv_entity_layer.draw_line(r_sh, r_hand, body_col, 5.2 * scale_f, true)

	_cctv_entity_layer.draw_line(shoulder, head, body_col, 5.5 * scale_f, true)
	_cctv_entity_layer.draw_circle(head, 12.5 * scale_f, body_col)
	_cctv_entity_layer.draw_circle(head + Vector2(-3.8 * scale_f, -1.0 * scale_f), 1.8 * scale_f, Color(0.86, 0.94, 0.90, 0.72))
	_cctv_entity_layer.draw_circle(head + Vector2(3.8 * scale_f, -1.0 * scale_f), 1.8 * scale_f, Color(0.86, 0.94, 0.90, 0.72))

	# 小车靠近小黑可按 E 击飞时，小黑周围冒出橙色边框提示
	if GameState.robot_can_knock_entity and int(spec.id) == GameState.robot_room_id:
		var kp: float = 0.65 + 0.35 * sin(_clock * 7.5)
		var krc := Rect2(foot_x - 32.0 * scale_f, head.y - 22.0 * scale_f, 64.0 * scale_f, (foot_y - head.y) + 28.0 * scale_f)
		_cctv_entity_layer.draw_rect(krc.grow(4.0), Color(1.0, 0.54, 0.12, 0.30 * kp), false, 5.0)
		_cctv_entity_layer.draw_rect(krc, Color(1.0, 0.66, 0.20, 0.95 * kp), false, 2.5)
		var kfnt: Font = ThemeDB.fallback_font
		_cctv_entity_layer.draw_rect(Rect2(foot_x - 52.0, krc.position.y - 26.0, 108.0, 22.0), Color(0.08, 0.05, 0.02, 0.88))
		_cctv_entity_layer.draw_rect(Rect2(foot_x - 52.0, krc.position.y - 26.0, 108.0, 22.0), Color("#ff9a2e"), false, 1.4)
		_cctv_entity_layer.draw_string(kfnt, Vector2(foot_x - 44.0, krc.position.y - 10.0), "[E] 击飞小黑", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ffbe6b"))

func _draw_dropped_note() -> void:
	var np: Vector2 = GameState.day2_note_pos
	var depth: float = clampf(np.y, 0.34, 0.86)
	var sf: float = lerpf(0.68, 1.15, (depth - 0.34) / 0.52)
	var nx: float = lerpf(size.x * 0.18, size.x * 0.82, np.x)
	var ny: float = lerpf(size.y * 0.66, size.y * 0.90, (depth - 0.34) / 0.52)
	var rc := Rect2(nx - 18.0 * sf, ny - 10.0 * sf, 36.0 * sf, 20.0 * sf)
	var glowing: bool = (GameState.robot_powered and GameState.robot_near_interactable == "dropped_note")
	if glowing:
		var p: float = 0.65 + 0.35 * sin(_clock * 7.0)
		_cctv_entity_layer.draw_rect(rc.grow(6.0), Color(1.0, 0.56, 0.14, 0.35 * p), false, 5.0)
		_cctv_entity_layer.draw_rect(rc.grow(2.5), Color(1.0, 0.68, 0.22, 0.96 * p), false, 2.5)
	_cctv_entity_layer.draw_rect(rc, Color("#d4cca8"))
	_cctv_entity_layer.draw_rect(rc, Color("#1a1610"), false, 1.8)
	_cctv_entity_layer.draw_line(rc.position + Vector2(5, 7) * sf, rc.position + Vector2(28, 7) * sf, Color("#3a3226"), 1.5)
	_cctv_entity_layer.draw_line(rc.position + Vector2(5, 13) * sf, rc.position + Vector2(22, 13) * sf, Color("#3a3226"), 1.5)
	if glowing:
		var fnt: Font = ThemeDB.fallback_font
		_cctv_entity_layer.draw_rect(Rect2(nx - 56.0, ny - 42.0, 118.0, 22.0), Color(0.08, 0.05, 0.02, 0.90))
		_cctv_entity_layer.draw_rect(Rect2(nx - 56.0, ny - 42.0, 118.0, 22.0), Color("#ff9a2e"), false, 1.4)
		_cctv_entity_layer.draw_string(fnt, Vector2(nx - 48.0, ny - 26.0), "[E] 查看纸条", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ffbe6b"))

func _draw_room_pipe_glow(mon_id: int) -> void:
	if not GameState.day2_pipe_task_added or GameState.lian_has_terminal:
		return
	if mon_id != GameState.robot_room_id or GameState.robot_near_interactable != "room_pipe":
		return
	var vp: Vector2 = GameState.get_room_vent_pos(mon_id)
	var vx: float = lerpf(size.x * 0.16, size.x * 0.84, vp.x)
	var vy: float = lerpf(size.y * 0.42, size.y * 0.68, (vp.y - 0.35) / 0.45)
	var rc := Rect2(vx - 38.0, vy - 44.0, 76.0, 82.0)
	var pulse: float = 0.65 + 0.35 * sin(_clock * 7.0)
	_cctv_entity_layer.draw_rect(rc.grow(5.0), Color(1.0, 0.56, 0.14, 0.32 * pulse), false, 5.5)
	_cctv_entity_layer.draw_rect(rc, Color(1.0, 0.68, 0.22, 0.96 * pulse), false, 2.8)
	var fnt: Font = ThemeDB.fallback_font
	_cctv_entity_layer.draw_rect(Rect2(vx - 58.0, rc.position.y - 28.0, 122.0, 24.0), Color(0.08, 0.05, 0.02, 0.90))
	_cctv_entity_layer.draw_rect(Rect2(vx - 58.0, rc.position.y - 28.0, 122.0, 24.0), Color("#ff9a2e"), false, 1.5)
	_cctv_entity_layer.draw_string(fnt, Vector2(vx - 48.0, rc.position.y - 10.0), "[E] 进入管道", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ffbe6b"))

func _draw_cctv_lian() -> void:
	var lp: Vector2 = GameState.lian_pos
	var depth: float = clampf(lp.y, 0.30, 0.84)
	var sf: float = lerpf(0.60, 1.24, (depth - 0.30) / 0.54)
	var fx: float = lerpf(size.x * 0.20, size.x * 0.80, lp.x)
	var fy: float = lerpf(size.y * 0.66, size.y * 0.92, (depth - 0.30) / 0.54)
	var bob: float = sin(_clock * 2.2) * 1.6 * sf
	var h_tot: float = 178.0 * sf

	_cctv_entity_layer.draw_circle(Vector2(fx, fy + 2.0), 22.0 * sf, Color(0.01, 0.015, 0.014, 0.45))
	# 双腿
	_cctv_entity_layer.draw_line(Vector2(fx - 6.0 * sf, fy - h_tot * 0.38 - bob), Vector2(fx - 7.0 * sf, fy), Color("#1e2226"), 6.0 * sf, true)
	_cctv_entity_layer.draw_line(Vector2(fx + 6.0 * sf, fy - h_tot * 0.38 - bob), Vector2(fx + 7.0 * sf, fy), Color("#1e2226"), 6.0 * sf, true)
	# 深色西装外套 + 白领带
	var coat_rc := Rect2(fx - 15.0 * sf, fy - h_tot * 0.78 - bob, 30.0 * sf, h_tot * 0.44)
	_cctv_entity_layer.draw_rect(coat_rc, Color("#242830"))
	_cctv_entity_layer.draw_rect(coat_rc, Color("#0a0c0f"), false, 1.8)
	_cctv_entity_layer.draw_rect(Rect2(fx - 4.0 * sf, coat_rc.position.y + 2.0, 8.0 * sf, 16.0 * sf), Color("#d6dcd8"))
	_cctv_entity_layer.draw_line(Vector2(fx, coat_rc.position.y + 4.0), Vector2(fx, coat_rc.position.y + 22.0 * sf), Color("#1b1e24"), 3.0 * sf)
	# 手持便携橙屏终端（当已拿到终端时）
	if GameState.lian_has_terminal:
		var trc := Rect2(fx + 10.0 * sf, fy - h_tot * 0.56 - bob, 16.0 * sf, 13.0 * sf)
		_cctv_entity_layer.draw_rect(trc, Color("#dfe3dc"))
		_cctv_entity_layer.draw_rect(trc.grow(-2.5 * sf), Color("#e88c2c"))
	# 头部 + 青绿色马尾与刘海
	var hc := Vector2(fx, fy - h_tot * 0.87 - bob)
	_cctv_entity_layer.draw_circle(hc + Vector2(12.0 * sf, 4.0 * sf), 10.0 * sf, Color("#3f827c"))
	_cctv_entity_layer.draw_circle(hc, 13.5 * sf, Color("#e8d4c4"))
	_cctv_entity_layer.draw_arc(hc, 14.0 * sf, PI * 0.85, TAU + 0.15, 18, Color("#4ea09a"), 7.0 * sf, true)
	# 右眼露出深青眼眸，左眼戴上白色医用眼罩与细绑带（与鱼眼/通话立绘完全一致）
	_cctv_entity_layer.draw_circle(hc + Vector2(-4.2 * sf, 1.0 * sf), 1.9 * sf, Color("#1b2b2a"))
	_cctv_entity_layer.draw_line(hc + Vector2(-11.5 * sf, -4.5 * sf), hc + Vector2(10.5 * sf, 2.5 * sf), Color("#f2f4f0"), 1.3 * sf, true)
	var ep_rc := Rect2(hc.x + 0.5 * sf, hc.y - 2.6 * sf, 8.2 * sf, 6.8 * sf)
	_cctv_entity_layer.draw_rect(ep_rc, Color("#f4f6f2"))
	_cctv_entity_layer.draw_rect(ep_rc, Color("#242a28"), false, 1.1)

func _draw_cctv_entity() -> void:
	var mon_id: int = int(spec.id)
	if mon_id == 0:
		_draw_m01_power_box()
	elif mon_id == 3:
		_draw_cam04_cabinet()
	_draw_room_pipe_glow(mon_id)
	if GameState.day2_note_dropped and not GameState.day2_note_inspected and mon_id == GameState.day2_note_room_id:
		_draw_dropped_note()

	var actors: Array[Dictionary] = []
	if mon_id == GameState.robot_room_id and not GameState.pipe_mode_active:
		actors.append({ "kind": "bot", "y": GameState.robot_pos.y })
	if GameState.lian_active and mon_id == GameState.lian_room_id:
		actors.append({ "kind": "lian", "y": GameState.lian_pos.y })
	if GameState.is_entity_visible_in_room(mon_id):
		actors.append({ "kind": "shadow", "y": GameState.entity_room_pos.y })
	actors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.y) < float(b.y))
	for act: Dictionary in actors:
		var k: String = str(act.kind)
		if k == "bot":
			_draw_cctv_robot()
		elif k == "lian":
			_draw_cctv_lian()
		elif k == "shadow":
			_draw_cctv_shadow()

func _draw_cctv_fx() -> void:
	if GameState.jumpscare_timer > 0.0:
		var intensity: float = clampf(GameState.jumpscare_timer / 1.15, 0.0, 1.0)
		var jitter_x: float = sin(_clock * 95.0) * 18.0 * intensity
		var jitter_y: float = cos(_clock * 112.0) * 14.0 * intensity
		var fc := Vector2(size.x * 0.5 + jitter_x, size.y * 0.52 + jitter_y)

		_cctv_overlay.draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.01, 0.01, 0.62 * intensity))
		_cctv_overlay.draw_circle(fc + Vector2(0, 220), 260.0, Color(0.01, 0.01, 0.01, 0.96))
		_cctv_overlay.draw_circle(fc + Vector2(0, -18), 162.0, Color(0.01, 0.01, 0.01, 0.98))
		_cctv_overlay.draw_circle(fc + Vector2(-56, -42), 18.0, Color(0.95, 0.96, 0.94, 0.95 * intensity))
		_cctv_overlay.draw_circle(fc + Vector2(56, -42), 18.0, Color(0.95, 0.96, 0.94, 0.95 * intensity))
		_cctv_overlay.draw_circle(fc + Vector2(-56, -42), 5.0, Color(0.02, 0.02, 0.02, 1.0))
		_cctv_overlay.draw_circle(fc + Vector2(56, -42), 5.0, Color(0.02, 0.02, 0.02, 1.0))
		_cctv_overlay.draw_rect(Rect2(fc.x - 42, fc.y + 24, 84, 96), Color(0.0, 0.0, 0.0, 0.98))
		for s in range(9):
			var sy: float = fmod(_clock * 420.0 + float(s) * 67.0, size.y)
			_cctv_overlay.draw_rect(Rect2(0, sy, size.x, 7.0), Color(0.92, 0.14, 0.14, 0.35 * intensity))
		return

	var rec_on: bool = fmod(_clock, 1.2) < 0.75
	var rec_col := Color(0.92, 0.16, 0.16, 0.95) if rec_on else Color(0.45, 0.10, 0.10, 0.45)
	_cctv_overlay.draw_circle(Vector2(size.x - 86, 33), 7.5, rec_col)
	_cctv_overlay.draw_string(ThemeDB.fallback_font, Vector2(size.x - 70, 39), "REC", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.92, 0.94, 0.90, 0.9))

	var bc := Color(0.76, 0.90, 0.84, 0.36)
	var m := 16.0
	var L := 26.0
	_cctv_overlay.draw_line(Vector2(m, m), Vector2(m + L, m), bc, 2.0)
	_cctv_overlay.draw_line(Vector2(m, m), Vector2(m, m + L), bc, 2.0)
	_cctv_overlay.draw_line(Vector2(size.x - m, m), Vector2(size.x - m - L, m), bc, 2.0)
	_cctv_overlay.draw_line(Vector2(size.x - m, m), Vector2(size.x - m, m + L), bc, 2.0)
	_cctv_overlay.draw_line(Vector2(m, size.y - m), Vector2(m + L, size.y - m), bc, 2.0)
	_cctv_overlay.draw_line(Vector2(m, size.y - m), Vector2(m, size.y - m - L), bc, 2.0)
	_cctv_overlay.draw_line(Vector2(size.x - m, size.y - m), Vector2(size.x - m - L, size.y - m), bc, 2.0)
	_cctv_overlay.draw_line(Vector2(size.x - m, size.y - m), Vector2(size.x - m, size.y - m - L), bc, 2.0)

	var has_ent: bool = GameState.is_entity_visible_in_room(int(spec.id))
	var scan_y: float = fmod(_clock * (110.0 if has_ent else 64.0) + float(spec.id) * 90.0, size.y)
	_cctv_overlay.draw_rect(Rect2(0, scan_y, size.x, 14.0 if has_ent else 10.0), Color(0.72, 0.92, 0.85, 0.095 if has_ent else 0.045))

# =============================================================================
# 2. M-03 建筑俯视图 2D 示波器雷达
# =============================================================================
func _build_radar_map_app() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.015, 0.018, 0.016, 1.0)
	bg.size = size
	_app_root.add_child(bg)

	_radar_canvas = Control.new()
	_radar_canvas.size = size
	_radar_canvas.draw.connect(_draw_oscilloscope_floor_radar)
	_app_root.add_child(_radar_canvas)
	resized.connect(_rebuild_radar_pipe_lines)
	_rebuild_radar_pipe_lines()

	_radar_zoom_label = Label.new()
	_radar_zoom_label.position = Vector2(22, size.y - 36)
	_radar_zoom_label.add_theme_font_size_override("font_size", 16)
	_radar_zoom_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.84, 0.84))
	add_child(_radar_zoom_label)

	_radar_task_modal = PanelContainer.new()
	_radar_task_modal.size = Vector2(540, 188)
	_radar_task_modal.position = (size - _radar_task_modal.size) * 0.5
	_radar_task_modal.visible = false
	_radar_task_modal.add_theme_stylebox_override("panel", _make_box_style(Color(0.05, 0.08, 0.06, 0.98), Color("#5ee872"), 3))
	add_child(_radar_task_modal)

	var rmv := VBoxContainer.new()
	rmv.alignment = BoxContainer.ALIGNMENT_CENTER
	rmv.add_theme_constant_override("separation", 18)
	_radar_task_modal.add_child(rmv)

	var rml := Label.new()
	rml.text = "追加任务：操控小车检查管道排除隐患"
	rml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rml.add_theme_font_size_override("font_size", 22)
	rml.add_theme_color_override("font_color", Color("#e8f4e6"))
	rmv.add_child(rml)

	var rmb := Button.new()
	rmb.text = "知道了"
	rmb.custom_minimum_size = Vector2(160, 44)
	rmb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_chip(rmb, Color("#193322"), Color("#72c97e"))
	rmb.pressed.connect(func(): GameState.close_day2_radar_modal())
	rmv.add_child(rmb)

func _rebuild_radar_pipe_lines() -> void:
	_radar_pipe_lines.clear()
	var pipe_edges: Array[Array] = [[0, 1], [1, 3], [3, 6], [6, 7], [7, 0]]
	for edge: Array in pipe_edges:
		var line := PackedVector2Array()
		for point: Vector2 in GameState.get_pipe_waypoints(int(edge[0]), int(edge[1])):
			line.append(_n2p(point))
		_radar_pipe_lines.append(line)

func _n2p(norm: Vector2) -> Vector2:
	return Vector2(norm.x * size.x, norm.y * size.y)

func _draw_jitter_segment(p0: Vector2, p1: Vector2, col: Color, step_px: float, jitter: float, seed_off: float, width: float = 2.0) -> void:
	var d: float = p0.distance_to(p1)
	var count: int = maxi(2, int(d / step_px))
	var perp: Vector2 = (p1 - p0).normalized().orthogonal()
	var prev: Vector2 = p0
	for i in range(1, count + 1):
		var t: float = float(i) / float(count)
		var base_p: Vector2 = p0.lerp(p1, t)
		var j: float = sin(_clock * 14.0 + float(i) * 2.7 + seed_off) * jitter
		var cur_p: Vector2 = base_p + perp * j
		if (i % 3) != 0:
			_radar_canvas.draw_line(prev, cur_p, col, width, true)
		prev = cur_p

func _draw_jitter_rect(rect: Rect2, col: Color, seed_off: float, jitter: float = 1.5, width: float = 2.1) -> void:
	var tl := rect.position
	var tr := Vector2(rect.end.x, rect.position.y)
	var br := rect.end
	var bl := Vector2(rect.position.x, rect.end.y)
	_draw_jitter_segment(tl, tr, col, 9.0, jitter, seed_off + 1.0, width)
	_draw_jitter_segment(tr, br, col, 9.0, jitter, seed_off + 2.0, width)
	_draw_jitter_segment(br, bl, col, 9.0, jitter, seed_off + 3.0, width)
	_draw_jitter_segment(bl, tl, col, 9.0, jitter, seed_off + 4.0, width)

func _draw_dotted_ring(center: Vector2, radius: float, col: Color, segments: int, jitter: float, seed_off: float) -> void:
	for i in range(segments):
		if (i % 2) == 1:
			continue
		var a0: float = (float(i) / float(segments)) * TAU
		var a1: float = (float(i) + 0.62) / float(segments) * TAU
		var r0: float = radius + sin(_clock * 9.0 + float(i) * 1.9 + seed_off) * jitter
		var r1: float = radius + sin(_clock * 9.0 + float(i + 1) * 1.9 + seed_off) * jitter
		_radar_canvas.draw_line(center + Vector2(cos(a0), sin(a0)) * r0, center + Vector2(cos(a1), sin(a1)) * r1, col, 1.6, true)

func _draw_door_bar(pos: Vector2, vertical: bool, is_lv3: bool) -> void:
	var col := Color(0.94, 0.22, 0.20, 0.98) if is_lv3 else Color(0.24, 0.88, 0.56, 0.98)
	var half: float = 13.0
	if vertical:
		_radar_canvas.draw_line(pos + Vector2(0, -half), pos + Vector2(0, half), col, 5.5, true)
	else:
		_radar_canvas.draw_line(pos + Vector2(-half, 0), pos + Vector2(half, 0), col, 5.5, true)

func _draw_oscilloscope_floor_radar() -> void:
	var center := _n2p(Vector2(0.5, 0.5))
	var line_bright := Color(0.86, 0.90, 0.86, 0.88)
	var line_dim := Color(0.68, 0.74, 0.70, 0.26)
	var pipe_grey := Color(0.52, 0.56, 0.55, 0.82)
	var red_hot := Color(0.96, 0.16, 0.14, 0.96)
	var red_soft := Color(0.92, 0.14, 0.12, 0.42)

	for r_i in range(1, 5):
		_draw_dotted_ring(center, float(r_i) * 68.0, line_dim, 64, 1.6, float(r_i) * 3.1)
	var wave_r: float = fposmod(_clock * 78.0, 290.0)
	var wave_a: float = (1.0 - wave_r / 290.0) * 0.48
	_draw_dotted_ring(center, wave_r, Color(0.84, 0.92, 0.86, wave_a), 54, 2.5, 12.0)

	for line: PackedVector2Array in _radar_pipe_lines:
		_radar_canvas.draw_polyline(line, pipe_grey, 3.0, true)

	var p1 := _n2p(Vector2(0.22, 0.22))
	var p2 := _n2p(Vector2(0.50, 0.22))
	var p4 := _n2p(Vector2(0.78, 0.22))
	var p7 := _n2p(Vector2(0.78, 0.78))
	var p8 := _n2p(Vector2(0.22, 0.78))
	var p0 := _n2p(Vector2(0.50, 0.50))

	var corridors: Array[Array] = [
		[p1 + Vector2(60, 0), p2 - Vector2(64, 0)],
		[p2 + Vector2(64, 0), p4 - Vector2(60, 0)],
		[p1 + Vector2(0, 42), p8 - Vector2(0, 42)],
		[p4 + Vector2(0, 42), p7 - Vector2(0, 42)],
		[p8 + Vector2(60, 0), p7 - Vector2(60, 0)],
		[p0 - Vector2(0, 34), p2 + Vector2(0, 42)],
		[p0 - Vector2(56, 0), Vector2(p1.x, p0.y)],
		[p0 + Vector2(56, 0), Vector2(p4.x, p0.y)],
		[p0 + Vector2(0, 34), Vector2(p0.x, p8.y)],
	]
	for idx in range(corridors.size()):
		var seg: Array = corridors[idx]
		_draw_jitter_segment(seg[0] as Vector2, seg[1] as Vector2, line_bright, 8.5, 1.8, float(idx * 5), 2.3)

	_draw_door_bar((p1 + p2) * 0.5, true, false)
	_draw_door_bar((p2 + p4) * 0.5, true, false)
	_draw_door_bar(Vector2(p1.x, lerpf(p1.y, p0.y, 0.62)), false, false)
	_draw_door_bar(Vector2(p4.x, lerpf(p4.y, p0.y, 0.62)), false, false)
	_draw_door_bar(Vector2(lerpf(p8.x, p0.x, 0.52), p8.y), true, false)

	_draw_door_bar(Vector2(p0.x, lerpf(p0.y, p2.y, 0.52)), false, true)
	_draw_door_bar(Vector2(lerpf(p0.x, p1.x, 0.52), p0.y), true, true)
	_draw_door_bar(Vector2(lerpf(p0.x, p4.x, 0.52), p0.y), true, true)
	_draw_door_bar(Vector2(p0.x, lerpf(p0.y, p8.y, 0.52)), false, true)

	var fnt: Font = ThemeDB.fallback_font
	var room_boxes: Array[Dictionary] = [
		{ "code": "CAM-01", "sub": "NORTH",   "pos": p1, "sz": Vector2(120, 84) },
		{ "code": "CAM-02", "sub": "AIRLOCK", "pos": p2, "sz": Vector2(128, 84) },
		{ "code": "CAM-04", "sub": "POWER",   "pos": p4, "sz": Vector2(120, 84) },
		{ "code": "CAM-07", "sub": "EAST",    "pos": p7, "sz": Vector2(120, 84) },
		{ "code": "CAM-08", "sub": "LIFT",    "pos": p8, "sz": Vector2(120, 84) },
	]
	for i in range(room_boxes.size()):
		var rb: Dictionary = room_boxes[i]
		var rpos: Vector2 = rb.pos as Vector2
		var rsz: Vector2 = rb.sz as Vector2
		var rc := Rect2(rpos - rsz * 0.5, rsz)
		_radar_canvas.draw_rect(rc, Color(0.02, 0.026, 0.024, 0.92))
		_draw_jitter_rect(rc, line_bright, float(i) * 4.3, 1.5, 2.0)
		_radar_canvas.draw_string(fnt, rc.position + Vector2(10, 24), str(rb.code), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, line_bright)
		_radar_canvas.draw_string(fnt, rc.position + Vector2(10, 44), str(rb.sub), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.72, 0.78, 0.74, 0.75))

	var ctrl_rc := Rect2(p0 - Vector2(56, 34), Vector2(112, 68))
	_radar_canvas.draw_rect(ctrl_rc, Color(0.02, 0.032, 0.026, 0.95))
	_draw_jitter_rect(ctrl_rc, Color(0.68, 0.92, 0.74, 0.90), 0.7, 1.1, 2.2)
	var tri := PackedVector2Array([p0 + Vector2(0, -10), p0 + Vector2(-7, 7), p0 + Vector2(7, 7)])
	_radar_canvas.draw_colored_polygon(tri, Color(0.86, 0.96, 0.88, 0.95))
	_radar_canvas.draw_string(fnt, p0 + Vector2(-32, 24), "CTRL-00", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.68, 0.92, 0.74, 0.9))

	_radar_canvas.draw_string(fnt, Vector2(size.x - 320, 28), "■ LV2  ■ LV3  ━ PIPE  ◆ BOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.78, 0.84, 0.80, 0.78))
	_radar_canvas.draw_rect(Rect2(size.x - 322, 17, 10, 10), Color(0.24, 0.88, 0.56, 0.95))
	_radar_canvas.draw_rect(Rect2(size.x - 268, 17, 10, 10), Color(0.94, 0.22, 0.20, 0.95))

	var epos: Vector2 = _n2p(GameState.entity_radar_norm)
	var pulse_r: float = 16.0 + sin(_clock * 7.0) * 4.0
	_radar_canvas.draw_arc(epos, pulse_r, 0.0, TAU, 32, red_hot, 3.0, true)
	_radar_canvas.draw_arc(epos, pulse_r + 7.0, 0.0, TAU, 32, red_soft, 1.8, true)
	_radar_canvas.draw_circle(epos, 6.0, red_hot)

	var bs: float = 24.0
	var blen: float = 9.0
	_radar_canvas.draw_line(epos + Vector2(-bs, -bs), epos + Vector2(-bs + blen, -bs), red_hot, 2.2)
	_radar_canvas.draw_line(epos + Vector2(-bs, -bs), epos + Vector2(-bs, -bs + blen), red_hot, 2.2)
	_radar_canvas.draw_line(epos + Vector2(bs, -bs), epos + Vector2(bs - blen, -bs), red_hot, 2.2)
	_radar_canvas.draw_line(epos + Vector2(bs, -bs), epos + Vector2(bs, -bs + blen), red_hot, 2.2)
	_radar_canvas.draw_line(epos + Vector2(-bs, bs), epos + Vector2(-bs + blen, bs), red_hot, 2.2)
	_radar_canvas.draw_line(epos + Vector2(-bs, bs), epos + Vector2(-bs, bs - blen), red_hot, 2.2)
	_radar_canvas.draw_line(epos + Vector2(bs, bs), epos + Vector2(bs - blen, bs), red_hot, 2.2)
	_radar_canvas.draw_line(epos + Vector2(bs, bs), epos + Vector2(bs, bs - blen), red_hot, 2.2)

	# 机器人开机后，雷达实时扫出绿色标记；关机后立即消失
	if GameState.robot_powered:
		var bpos: Vector2 = _n2p(GameState.robot_radar_norm)
		var g_hot := Color(0.28, 0.94, 0.46, 0.96)
		var g_soft := Color(0.24, 0.88, 0.42, 0.40)
		var bp_r: float = 13.0 + sin(_clock * 6.0) * 3.0
		_radar_canvas.draw_arc(bpos, bp_r, 0.0, TAU, 28, g_hot, 2.6, true)
		_radar_canvas.draw_arc(bpos, bp_r + 6.0, 0.0, TAU, 28, g_soft, 1.5, true)
		var dia := PackedVector2Array([bpos + Vector2(0, -7), bpos + Vector2(7, 0), bpos + Vector2(0, 7), bpos + Vector2(-7, 0)])
		_radar_canvas.draw_colored_polygon(dia, g_hot)
		_radar_canvas.draw_string(fnt, bpos + Vector2(14, 5), "BOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, g_hot)

	# 第 2 天管道异常额外绿色目标（闪现 3 次后锁定第 4 处，直至 Lian 离开管道）
	if GameState.day2_anomaly_stage >= 1 and not GameState.lian_active and not GameState.lian_has_terminal:
		var apos: Vector2 = _n2p(GameState.day2_anomaly_norm)
		var a_hot := Color(0.28, 0.94, 0.46, 0.96)
		var ap_r: float = 13.0 + sin(_clock * 8.0) * 3.5
		_radar_canvas.draw_arc(apos, ap_r, 0.0, TAU, 28, a_hot, 2.8, true)
		var adia := PackedVector2Array([apos + Vector2(0, -7), apos + Vector2(7, 0), apos + Vector2(0, 7), apos + Vector2(-7, 0)])
		_radar_canvas.draw_colored_polygon(adia, a_hot)
		_radar_canvas.draw_string(fnt, apos + Vector2(14, 5), "???", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, a_hot)

	# Lian 携带便携终端后，雷达持续扫出绿色 LIAN 图标
	if GameState.lian_active and GameState.lian_room_id >= 0:
		var lpos: Vector2 = _n2p(GameState.lian_radar_norm)
		var lg_hot := Color(0.28, 0.94, 0.46, 0.96)
		var lg_soft := Color(0.24, 0.88, 0.42, 0.40)
		var lp_r: float = 13.0 + sin(_clock * 6.0) * 3.0
		_radar_canvas.draw_arc(lpos, lp_r, 0.0, TAU, 28, lg_hot, 2.6, true)
		_radar_canvas.draw_arc(lpos, lp_r + 6.0, 0.0, TAU, 28, lg_soft, 1.5, true)
		var ldia := PackedVector2Array([lpos + Vector2(0, -7), lpos + Vector2(7, 0), lpos + Vector2(0, 7), lpos + Vector2(-7, 0)])
		_radar_canvas.draw_colored_polygon(ldia, lg_hot)
		_radar_canvas.draw_string(fnt, lpos + Vector2(14, 5), "LIAN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, lg_hot)

# =============================================================================
# 3. M-05 复古工业电脑桌面（资料档案[含只读实体档案] + 备忘录.txt[原记录受保护+可追加+上滑滚动]）
# =============================================================================
func _build_desktop_app() -> void:
	_desktop_ui = VigilDesktopUI.new()
	_app_root.add_child(_desktop_ui)
	_desktop_ui.setup(size)

# =============================================================================
# 4. M-06 唯一桌面主终端
# =============================================================================
func _build_terminal_app() -> void:
	var bg := ColorRect.new()
	bg.color = Config.PAL.screen_bg
	bg.size = size
	_app_root.add_child(bg)

	var root_vbox := VBoxContainer.new()
	root_vbox.size = size
	root_vbox.add_theme_constant_override("separation", 0)
	_app_root.add_child(root_vbox)

	var header := PanelContainer.new()
	header.custom_minimum_size = Vector2(0, 56)
	header.add_theme_stylebox_override("panel", _make_box_style(Config.PAL.screen_panel, Color(0.45, 0.79, 0.49, 0.35), 2))
	root_vbox.add_child(header)

	var hbox := HBoxContainer.new()
	header.add_child(hbox)

	var title_lbl := Label.new()
	title_lbl.text = "%s   %s" % [str(spec.code), str(spec.title)]
	title_lbl.add_theme_color_override("font_color", spec.accent as Color)
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(title_lbl)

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
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 21)
		l.clip_text = true
		log_box.add_child(l)
		_term_labels.append(l)

	var cmd_panel := PanelContainer.new()
	cmd_panel.custom_minimum_size = Vector2(0, 52)
	cmd_panel.add_theme_stylebox_override("panel", _make_box_style(Color("#080d0b"), Color("#2e4838"), 2))
	vb.add_child(cmd_panel)

	_cmd_label = Label.new()
	_cmd_label.add_theme_color_override("font_color", Config.PAL.glow_cyan)
	_cmd_label.add_theme_font_size_override("font_size", 22)
	cmd_panel.add_child(_cmd_label)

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
		_style_chip(b, bdef.bg as Color)
		var cmd_name: String = str(bdef.cmd)
		b.pressed.connect(func():
			if cmd_name == "light_toggle":
				GameState.execute_command("light glow" if GameState.ambient_mode == "dim" else "light dim")
			else:
				GameState.execute_command(cmd_name)
		)
		row.add_child(b)

# =============================================================================
# 5. LT-09 右侧笔记本（保留现状）
# =============================================================================
func _build_laptop_login_app() -> void:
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
	header.add_theme_stylebox_override("panel", _make_box_style(Config.PAL.screen_panel, Color(0.45, 0.79, 0.49, 0.35), 2))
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
	card.add_theme_stylebox_override("panel", _make_box_style(Color("#0d1410"), Color("#425846"), 2))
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
	pass_panel.add_theme_stylebox_override("panel", _make_box_style(Color("#060a08"), Color("#72c97e"), 2))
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
	_style_chip(login_btn, Config.PAL.screen_panel, Config.PAL.glow_cyan)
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
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 20)
		l.clip_text = true
		tlog.add_child(l)
		_lt_term_labels.append(l)

	var lt_cmd_panel := PanelContainer.new()
	lt_cmd_panel.custom_minimum_size = Vector2(0, 48)
	lt_cmd_panel.add_theme_stylebox_override("panel", _make_box_style(Color("#080d0b"), Color("#2e4838"), 2))
	tv.add_child(lt_cmd_panel)

	_lt_cmd_label = Label.new()
	_lt_cmd_label.add_theme_font_size_override("font_size", 20)
	_lt_cmd_label.add_theme_color_override("font_color", Config.PAL.glow_cyan)
	lt_cmd_panel.add_child(_lt_cmd_label)

func _sync_power_visibility() -> void:
	var mon_id: int = int(spec.id)
	if mon_id >= 8:
		return
	var st_info: Dictionary = GameState.get_desk_monitor_stage(mon_id)
	var stage: String = str(st_info.stage)
	var is_online: bool = (stage == "ONLINE")
	var is_login: bool = (stage == "LOGIN")
	_app_root.visible = is_online
	if _cctv_overlay != null:
		_cctv_overlay.visible = is_online
	if _radar_zoom_label != null:
		_radar_zoom_label.visible = is_online
	if _power_overlay != null:
		_power_overlay.visible = (stage == "SCREENSAVER" or stage == "OFF" or stage == "POST")
	if _m06_login_layer != null:
		_m06_login_layer.visible = is_login

func refresh() -> void:
	if spec.is_empty():
		return
	_sync_power_visibility()

	var mon_id: int = int(spec.id)
	var is_focused: bool = (GameState.focused_monitor_id == mon_id)
	if _note_ui != null:
		var want_note: bool = (GameState.note_inspect_active and mon_id == GameState.day2_note_room_id and GameState.desk_power_phase == "ONLINE")
		_note_ui.visible = want_note
		if want_note and _cctv_overlay != null:
			_cctv_overlay.visible = false
	if _pipe_story_ui != null:
		_pipe_story_ui.sync_state(mon_id)
		if _pipe_story_ui.visible and _cctv_overlay != null and (GameState.pipe_mode_active or GameState.story_phase == "SHADOW_CRAWL_MAD"):
			_cctv_overlay.visible = false
	if _battle_ui != null:
		_battle_ui.sync_state(mon_id)
		if _battle_ui.visible and _cctv_overlay != null:
			_cctv_overlay.visible = false
	if _radar_task_modal != null:
		_radar_task_modal.visible = GameState.day2_radar_modal_open and GameState.desk_power_phase == "ONLINE"

	if mon_id == 0:
		if _cctv_feed_rect != null and _cam01_lit_tex != null and _cam01_unlit_tex != null:
			_cctv_feed_rect.texture = _cam01_lit_tex if GameState.m01_door_repaired else _cam01_unlit_tex
		if _cctv_power_box_btn != null:
			_cctv_power_box_btn.visible = (GameState.robot_powered and not GameState.m01_door_repaired and GameState.robot_near_interactable == "m01_power_box" and not GameState.robot_minigame_active)
		if _wiring_ui != null:
			var want_mg: bool = GameState.robot_minigame_active and GameState.desk_power_phase == "ONLINE"
			if want_mg and not _wiring_ui.visible:
				_wiring_ui.reset_puzzle()
			_wiring_ui.visible = want_mg
			if _cctv_overlay != null:
				_cctv_overlay.visible = (not want_mg) and _app_root.visible
	elif mon_id == 3:
		if _cctv_cabinet_btn != null:
			_cctv_cabinet_btn.visible = (GameState.robot_powered and not GameState.cam04_screw_repaired and GameState.robot_near_interactable == "cam04_cabinet" and not GameState.screw_minigame_active)
		if _screw_ui != null:
			var want_sc: bool = GameState.screw_minigame_active and GameState.desk_power_phase == "ONLINE"
			if want_sc and not _screw_ui.visible:
				_screw_ui.reset_puzzle()
			_screw_ui.visible = want_sc
			if _cctv_overlay != null:
				_cctv_overlay.visible = (not want_sc) and _app_root.visible
	var app: String = str(spec.app)

	if mon_id == 5 and _m06_pass_label != null:
		var caret_m: String = "_" if (is_focused and _cursor_blink) else ""
		var masked_m: String = "*".repeat(GameState.m06_pass_buffer.length())
		_m06_pass_label.text = "PASSWORD :  %s%s" % [masked_m, caret_m]
		_m06_err_label.text = GameState.m06_login_error

	if app == "desktop" and _desktop_ui != null:
		_desktop_ui.refresh(is_focused, _cursor_blink)
	elif app == "terminal":
		_status_label.text = "[ACTIVE]" if is_focused else "[IDLE]"
		_status_label.add_theme_color_override("font_color", Config.PAL.glow_cyan if is_focused else Config.PAL.text_muted)
		for i in range(_term_labels.size()):
			if i < GameState.terminal_lines.size():
				var line: String = GameState.terminal_lines[i]
				_term_labels[i].text = line
				_term_labels[i].add_theme_color_override("font_color", (spec.accent as Color) if line.begins_with(">") else Config.PAL.text_main)
			else:
				_term_labels[i].text = ""
		var caret: String = "_" if (is_focused and _cursor_blink) else ""
		_cmd_label.text = "> %s%s" % [GameState.input_buffer, caret]
	elif app == "laptop_login":
		_lt_login_box.visible = not GameState.laptop_unlocked
		_lt_term_box.visible = GameState.laptop_unlocked
		_lt_header_status.text = "[UNLOCKED]" if GameState.laptop_unlocked else "[LOCKED]"
		_lt_header_status.add_theme_color_override("font_color", Config.PAL.glow_cyan if GameState.laptop_unlocked else Config.PAL.glow_amber)
		var caret_l: String = "_" if (is_focused and _cursor_blink) else ""
		if not GameState.laptop_unlocked:
			var masked: String = "*".repeat(GameState.laptop_pass_buffer.length())
			_lt_pass_label.text = "PASSWORD :  %s%s" % [masked, caret_l]
			_lt_err_label.text = GameState.laptop_login_error
		else:
			for i in range(_lt_term_labels.size()):
				if i < GameState.laptop_term_lines.size():
					var ln: String = GameState.laptop_term_lines[i]
					_lt_term_labels[i].text = ln
					_lt_term_labels[i].add_theme_color_override("font_color", Config.PAL.glow_amber if ln == "loading..." else Config.PAL.text_main)
				else:
					_lt_term_labels[i].text = ""
			_lt_cmd_label.text = "whoami@lt-09:~$ %s%s" % [GameState.laptop_cmd_buffer, caret_l]

func _process(delta: float) -> void:
	if GameState.is_world_frozen():
		return
	_clock += delta
	_blink_acc += delta

	_sync_power_visibility()
	if _power_overlay != null and _power_overlay.visible:
		_power_overlay.queue_redraw()

	if bool(spec.get("allow_zoom", false)):
		var k: float = minf(1.0, delta * 10.5)
		_cur_zoom = lerpf(_cur_zoom, _target_zoom, k)
		_cur_focus_uv = _cur_focus_uv.lerp(_target_focus_uv, k)
		if absf(_cur_zoom - 1.0) < 0.002 and _target_zoom <= 1.001:
			_cur_zoom = 1.0
			_zoom_root.scale = Vector2.ONE
			_zoom_root.position = Vector2.ZERO
		else:
			_zoom_root.scale = Vector2(_cur_zoom, _cur_zoom)
			var raw_x: float = size.x * (0.5 - _cur_focus_uv.x * _cur_zoom)
			var raw_y: float = size.y * (0.5 - _cur_focus_uv.y * _cur_zoom)
			var min_x: float = size.x * (1.0 - _cur_zoom)
			var min_y: float = size.y * (1.0 - _cur_zoom)
			_zoom_root.position = Vector2(clampf(raw_x, min_x, 0.0), clampf(raw_y, min_y, 0.0))

	var app: String = str(spec.get("app", ""))
	if app == "cctv" and _app_root.visible:
		if _cctv_entity_layer != null:
			_cctv_entity_layer.queue_redraw()
		if _cctv_overlay != null:
			_cctv_overlay.queue_redraw()
		if _cctv_feed_rect != null:
			var flk: float = 0.96 + 0.04 * sin(_clock * (3.1 + float(spec.id)) + float(spec.id))
			_cctv_feed_rect.modulate = Color(flk, flk, flk, 1.0)
		if _cctv_time_label != null:
			_cctv_time_label.text = "%s  FPS:24" % GameState.get_current_day_date_time_str()
		if _cctv_zoom_label != null:
			_cctv_zoom_label.text = "ZOOM %.1fx" % _cur_zoom if _cur_zoom > 1.03 else "1.0x"
	elif app == "radar_map" and _app_root.visible:
		if _radar_canvas != null:
			_radar_canvas.queue_redraw()
		if _radar_zoom_label != null:
			var st_txt: String = "IN PIPE" if GameState.entity_state == "IN_PIPE" else "TRACKING"
			_radar_zoom_label.text = "SECTOR-B // %s // ZOOM %.1fx" % [st_txt, _cur_zoom]
	elif app == "desktop" and _app_root.visible:
		if _desktop_ui != null:
			_desktop_ui.update_clock()

	if _blink_acc >= 0.5:
		_blink_acc = 0.0
		_cursor_blink = not _cursor_blink
		if app == "terminal" or app == "laptop_login" or app == "desktop":
			refresh()
