extends Control
class_name VigilDesktopUI

## M-05 VIGIL-OS 复古桌面：支持多窗口并存、点击置顶、拖拽移动、右下角自由缩放、滚轮文档滚动与受保护备忘录

const TASKBAR_H: float = 48.0
const MIN_WIN_W: float = 320.0
const MIN_WIN_H: float = 220.0

var _window_layer: Control
var _win_folder: PanelContainer
var _win_dossier: PanelContainer
var _win_memo: PanelContainer

var _dossier_scroll: ScrollContainer
var _memo_scroll: ScrollContainer
var _memo_locked_btn: Button
var _memo_user_lbl: Label

var _denied_backdrop: ColorRect
var _denied_modal: PanelContainer
var _clock_label: Label

# 右上角常态隐藏、靠近滑出的工作清单
var _checklist_panel: PanelContainer
var _checklist_title_lbl: Label
var _checklist_pin_btn: Button
var _checklist_rows: Array[Dictionary] = []
var _checklist_clockout_wrap: Control
var _checklist_clockout_btn: Button
var _checklist_slide: float = 0.0
var _checklist_hint_tab: PanelContainer
var _day2_warning_backdrop: ColorRect
var _win_lian_call: PanelContainer
var _lian_call_bg_rect: TextureRect
var _lian_call_tex_rect: TextureRect
var _lian_call_status_lbl: Label
var _lian_cmd_lbl: Label
var _lian_normal_tex: Texture2D
var _lian_wave_tex: Texture2D
var _lian_peek_tex: Texture2D
var _lian_angry_tex: Texture2D
var _lian_fx_overlay: Control
var _lian_anim_t: float = 0.0
var _lian_pose_idx: int = 0
var _lian_next_action: int = 1
var _lian_pose_timer: float = 10.0
var _lian_pop_t: float = 0.0
var _room_bg_textures: Dictionary = {}

var _drag_win: PanelContainer = null
var _drag_mode: String = "" # "move" | "resize"
var _drag_start_mouse: Vector2 = Vector2.ZERO
var _drag_start_pos: Vector2 = Vector2.ZERO
var _drag_start_size: Vector2 = Vector2.ZERO

var _last_memo_len: int = -1

func setup(vp_size: Vector2) -> void:
	size = vp_size
	custom_minimum_size = vp_size
	clip_contents = true
	_build_desktop()
	refresh(false, false)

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

func _style_chip(btn: Button, bg: Color, border: Color = Color("#4c5944"), fsize: int = 18) -> void:
	btn.add_theme_stylebox_override("normal", _make_box_style(bg, border))
	btn.add_theme_stylebox_override("hover", _make_box_style(bg.lightened(0.14), Color("#d49a45")))
	btn.add_theme_stylebox_override("pressed", _make_box_style(bg.darkened(0.12), Color("#72c97e")))
	btn.add_theme_stylebox_override("focus", _make_box_style(bg, border))
	btn.add_theme_color_override("font_color", Config.PAL.text_main)
	btn.add_theme_color_override("font_hover_color", Color("#f2e5c6"))
	btn.add_theme_font_size_override("font_size", fsize)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _build_desktop() -> void:
	var wall := TextureRect.new()
	if ResourceLoader.exists("res://assets/textures/desktop_wallpaper.png"):
		wall.texture = load("res://assets/textures/desktop_wallpaper.png")
	wall.size = size
	wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wall.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(wall)

	var sb_n := _make_box_style(Color(0.08, 0.12, 0.10, 0.35), Color(0.45, 0.79, 0.49, 0.25), 1)
	var sb_h := _make_box_style(Color(0.14, 0.22, 0.17, 0.72), Color(0.83, 0.60, 0.27, 0.85), 2)

	# 桌面图标 1：资料档案
	var folder_btn := _create_desktop_icon(Vector2(36, 36), "资料档案", sb_n, sb_h, true)
	folder_btn.pressed.connect(func():
		GameState.toggle_desktop_folder(true)
		_bring_to_front(_win_folder)
	)
	add_child(folder_btn)

	# 桌面图标 2：备忘录.txt
	var memo_btn := _create_desktop_icon(Vector2(36, 186), "备忘录.txt", sb_n, sb_h, false)
	memo_btn.pressed.connect(func():
		GameState.toggle_desktop_memo(true)
		_bring_to_front(_win_memo)
	)
	add_child(memo_btn)

	# 多窗口独立图层（支持任意点击置顶、拖拽移动与右下角调整尺寸）
	_window_layer = Control.new()
	_window_layer.position = Vector2.ZERO
	_window_layer.size = Vector2(size.x, size.y - TASKBAR_H)
	_window_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window_layer.clip_contents = true
	add_child(_window_layer)

	_build_folder_window()
	_build_dossier_window()
	_build_memo_window()
	_build_lian_call_window()
	_build_checklist_drawer()
	_build_denied_modal()
	_build_day2_warning_modal()
	_build_taskbar()

func _create_desktop_icon(pos: Vector2, label_text: String, sb_n: StyleBoxFlat, sb_h: StyleBoxFlat, is_folder: bool) -> Button:
	var btn := Button.new()
	btn.position = pos
	btn.size = Vector2(142, 132)
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vb)

	var icon_box := Control.new()
	icon_box.custom_minimum_size = Vector2(80, 64)
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_folder:
		icon_box.draw.connect(func():
			icon_box.draw_rect(Rect2(10, 12, 28, 12), Color("#c99542"))
			icon_box.draw_rect(Rect2(10, 20, 62, 38), Color("#9c7232"))
			icon_box.draw_rect(Rect2(10, 20, 62, 38), Color("#090a08"), false, 2.5)
		)
	else:
		icon_box.draw.connect(func():
			icon_box.draw_rect(Rect2(18, 8, 44, 52), Color("#c7c1aa"))
			icon_box.draw_rect(Rect2(18, 8, 44, 52), Color("#090a08"), false, 2.5)
			for ly: int in [22, 32, 42, 50]:
				icon_box.draw_line(Vector2(25, ly), Vector2(54, ly), Color("#2b3229"), 2.0)
		)
	vb.add_child(icon_box)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", Color("#e2ead8"))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lbl)
	return btn

func _create_window_shell(title_text: String, border_col: Color, title_col: Color, init_pos: Vector2, init_size: Vector2, on_close: Callable) -> Dictionary:
	var win := PanelContainer.new()
	win.position = init_pos
	win.size = init_size
	win.clip_contents = true
	win.visible = false
	win.add_theme_stylebox_override("panel", _make_box_style(Color(0.055, 0.085, 0.072, 0.97), border_col, 2))
	win.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_bring_to_front(win)
	)
	_window_layer.add_child(win)

	var root_v := VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 6)
	win.add_child(root_v)

	# 可拖拽标题栏
	var title_bar := PanelContainer.new()
	title_bar.custom_minimum_size = Vector2(0, 38)
	title_bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	title_bar.add_theme_stylebox_override("panel", _make_box_style(Color(0.09, 0.14, 0.11, 0.95), border_col.darkened(0.35), 1))
	title_bar.gui_input.connect(func(ev: InputEvent): _on_titlebar_gui_input(win, ev))
	root_v.add_child(title_bar)

	var th := HBoxContainer.new()
	th.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_bar.add_child(th)

	var tlbl := Label.new()
	tlbl.text = title_text
	tlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tlbl.clip_text = true
	tlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tlbl.add_theme_font_size_override("font_size", 17)
	tlbl.add_theme_color_override("font_color", title_col)
	th.add_child(tlbl)

	var close_btn := Button.new()
	close_btn.text = " × "
	close_btn.custom_minimum_size = Vector2(36, 28)
	_style_chip(close_btn, Config.PAL.book_burgundy, Color("#96423d"), 16)
	close_btn.pressed.connect(on_close)
	th.add_child(close_btn)

	# 主体内容容器
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	root_v.add_child(body)

	# 底部微细状态条 + 右下角缩放手柄
	var footer := HBoxContainer.new()
	footer.custom_minimum_size = Vector2(0, 18)
	root_v.add_child(footer)

	var hint_l := Label.new()
	hint_l.text = "拖动顶栏移动 · 拖动右下角缩放"
	hint_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_l.add_theme_font_size_override("font_size", 12)
	hint_l.add_theme_color_override("font_color", Color(0.55, 0.64, 0.58, 0.72))
	hint_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(hint_l)

	var grip := Control.new()
	grip.custom_minimum_size = Vector2(22, 18)
	grip.mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
	grip.draw.connect(func():
		var gc: Color = border_col.lightened(0.12)
		grip.draw_line(Vector2(6, 16), Vector2(18, 4), gc, 1.8)
		grip.draw_line(Vector2(11, 16), Vector2(18, 9), gc, 1.8)
		grip.draw_line(Vector2(16, 16), Vector2(18, 14), gc, 1.8)
	)
	grip.gui_input.connect(func(ev: InputEvent): _on_resize_grip_gui_input(win, ev))
	footer.add_child(grip)

	return { "win": win, "body": body }

func _build_folder_window() -> void:
	var sh: Dictionary = _create_window_shell(
		"文件夹 // 资料档案（只读归档）",
		Color("#59634e"),
		Config.PAL.glow_cyan,
		Vector2(196, 38),
		Vector2(510, 310),
		func(): GameState.toggle_desktop_folder(false)
	)
	_win_folder = sh.win as PanelContainer
	var body: VBoxContainer = sh.body as VBoxContainer

	var file_btn := Button.new()
	file_btn.text = "  [只读档案]  实体档案_01_瘦高黑影.txt"
	file_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	file_btn.custom_minimum_size = Vector2(0, 54)
	_style_chip(file_btn, Color("#141e18"), Color("#4c6452"), 18)
	file_btn.pressed.connect(func():
		GameState.toggle_desktop_dossier(true)
		_bring_to_front(_win_dossier)
	)
	body.add_child(file_btn)

	var f_hint := Label.new()
	f_hint.text = "共 1 个归档文件 · 点击打开阅读（只读档案不提供写入权限）"
	f_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f_hint.add_theme_font_size_override("font_size", 15)
	f_hint.add_theme_color_override("font_color", Config.PAL.text_muted)
	body.add_child(f_hint)

func _build_dossier_window() -> void:
	var sh: Dictionary = _create_window_shell(
		"实体档案_01_瘦高黑影.txt  [只读]",
		Color("#c99542"),
		Config.PAL.glow_amber,
		Vector2(226, 26),
		Vector2(616, 446),
		func(): GameState.toggle_desktop_dossier(false)
	)
	_win_dossier = sh.win as PanelContainer
	var body: VBoxContainer = sh.body as VBoxContainer

	_dossier_scroll = ScrollContainer.new()
	_dossier_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dossier_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dossier_scroll.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_bring_to_front(_win_dossier)
	)
	body.add_child(_dossier_scroll)

	var dossier_lbl := Label.new()
	dossier_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dossier_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier_lbl.add_theme_font_size_override("font_size", 17)
	dossier_lbl.add_theme_color_override("font_color", Color("#d8e0d0"))
	dossier_lbl.text = """编号：ENT-01（非正式代号：瘦高黑影）
活跃区域：Sector-B 地下层（CAM-01 / 02 / 04 / 07 / 08）

【外形特征】
高度异常的人形纯黑剪影，躯干极窄、双臂垂过膝盖、颈部细长微驼。
在低照度冷光监控下仅双目处可见两点极细微的惨白反光。

【行动与管道规律】
1. 该实体可钻入墙面金属通风管道，在相邻两个监控房间之间单向穿行。
2. 管道仅连接外圈两两房间（1↔2、1↔8、2↔4、4↔7、7↔8），未与中央主控室 CTRL-00 连通，因此实体无法借由管道进入主控室。
3. 进入管道后不会折返，每次穿行固定耗时约 5 秒；穿行期间监控画面不可见，但 M-03 建筑雷达上的红色坐标仍会沿灰色实线管道实时追踪其位置。
4. 抵达房间后会随机停留 10 秒、20 秒或 60 秒，期间会呆立在原地直视空处，或缓慢在室内随意踱步。

【异常警告】
该实体偶发极低概率的近距离镜头干扰（贴脸异常），监控画面会瞬间伴随强信号撕裂。保持冷静，切勿擅自开启 Lv.3 红色隔离门。"""
	_dossier_scroll.add_child(dossier_lbl)

func _build_memo_window() -> void:
	var sh: Dictionary = _create_window_shell(
		"记事本 // 备忘录.txt（底部可追加，滚轮上下翻阅）",
		Color("#72c97e"),
		Config.PAL.glow_cyan,
		Vector2(182, 44),
		Vector2(624, 444),
		func(): GameState.toggle_desktop_memo(false)
	)
	_win_memo = sh.win as PanelContainer
	var body: VBoxContainer = sh.body as VBoxContainer

	_memo_scroll = ScrollContainer.new()
	_memo_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_memo_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_memo_scroll.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_bring_to_front(_win_memo)
	)
	body.add_child(_memo_scroll)

	var m_content := VBoxContainer.new()
	m_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_content.add_theme_constant_override("separation", 8)
	_memo_scroll.add_child(m_content)

	# 受保护系统指令区（点击企图修改或退格触碰触发权限不足弹窗）
	_memo_locked_btn = Button.new()
	var locked_btn: Button = _memo_locked_btn
	locked_btn.flat = true
	locked_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	locked_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var locked_sb := _make_box_style(Color(0.08, 0.11, 0.09, 0.65), Color(0.30, 0.38, 0.32, 0.5), 1)
	locked_btn.add_theme_stylebox_override("normal", locked_sb)
	locked_btn.add_theme_stylebox_override("hover", locked_sb)
	locked_btn.add_theme_stylebox_override("pressed", locked_sb)
	locked_btn.add_theme_stylebox_override("focus", locked_sb)
	locked_btn.add_theme_font_size_override("font_size", 15)
	locked_btn.add_theme_color_override("font_color", Color("#a9b8a5"))
	locked_btn.text = """=== M-06 终端指令备忘（系统归档·只读锁定）===
help            列出全部终端指令
check           执行当日设备自检（完成工作清单任务）
wol bot         远程激活 M-01 六轮机器人（雷达显绿标）
halt bot        远程关闭机器人电源（雷达绿标消失）
bot eject/dock  拆卸 / 装回机器人外置橙屏终端（含Lv.2门禁）
status          查询监控、实体、机器人与笔记本状态
open 1 ~ 9      切换镜头至指定显示器（9 为右侧笔记本）
light dim|glow  切换房间极暗模式 / 微光模式
flicker         开关显示器 CRT 呼吸微闪
rack / pump     切换服务器机柜高频 / 液冷强排模式
halt            关闭桌上全部 8 台电脑（关机指令）
clear / exit    清空终端日志 / 退回桌前视角
------------------------------------------------"""
	locked_btn.pressed.connect(func():
		_bring_to_front(_win_memo)
		GameState.trigger_memo_denied_popup()
	)
	m_content.add_child(locked_btn)

	# 玩家自由追加区（仅随当前世界线存档保存）
	var user_header := Label.new()
	user_header.text = "▼ 个人追加记录（直接打字写入，仅随当前存档世界线保存）"
	user_header.add_theme_font_size_override("font_size", 13)
	user_header.add_theme_color_override("font_color", Color("#6b8c72"))
	m_content.add_child(user_header)

	_memo_user_lbl = Label.new()
	_memo_user_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_memo_user_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_memo_user_lbl.custom_minimum_size = Vector2(0, 72)
	_memo_user_lbl.add_theme_font_size_override("font_size", 17)
	_memo_user_lbl.add_theme_color_override("font_color", Color("#72c97e"))
	m_content.add_child(_memo_user_lbl)

func _build_checklist_drawer() -> void:
	# 顶部右上角极细微的常态触发提示条（提示鼠标靠近此处可呼出工作清单）
	_checklist_hint_tab = PanelContainer.new()
	_checklist_hint_tab.size = Vector2(126, 22)
	_checklist_hint_tab.position = Vector2(size.x - 142.0, 0.0)
	_checklist_hint_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_checklist_hint_tab.add_theme_stylebox_override("panel", _make_box_style(Color(0.06, 0.10, 0.08, 0.86), Color("#4a6650"), 1))
	add_child(_checklist_hint_tab)

	var htab_lbl := Label.new()
	htab_lbl.text = "▼ 工作清单"
	htab_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	htab_lbl.add_theme_font_size_override("font_size", 12)
	htab_lbl.add_theme_color_override("font_color", Color("#8eb894"))
	_checklist_hint_tab.add_child(htab_lbl)

	_checklist_panel = PanelContainer.new()
	_checklist_panel.size = Vector2(336, 178)
	_checklist_panel.position = Vector2(size.x - 352.0, -182.0)
	_checklist_panel.clip_contents = true
	_checklist_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.055, 0.085, 0.072, 0.96), Color("#72c97e"), 2))
	add_child(_checklist_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	_checklist_panel.add_child(cv)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	cv.add_child(head)

	_checklist_title_lbl = Label.new()
	_checklist_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_checklist_title_lbl.add_theme_font_size_override("font_size", 17)
	_checklist_title_lbl.add_theme_color_override("font_color", Config.PAL.glow_cyan)
	head.add_child(_checklist_title_lbl)

	_checklist_pin_btn = Button.new()
	_checklist_pin_btn.text = "固定"
	_checklist_pin_btn.custom_minimum_size = Vector2(68, 28)
	_style_chip(_checklist_pin_btn, Color("#142119"), Color("#56735d"), 14)
	_checklist_pin_btn.pressed.connect(func(): GameState.toggle_checklist_pin())
	head.add_child(_checklist_pin_btn)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color("#2e4434")
	cv.add_child(sep)

	# 4 条任务行容器（第 1 天显示 4 项，第 2 天仅显示第 1 项）
	_checklist_rows.clear()
	var default_texts: Array[String] = [
		"完成设备的自检",
		"用指令启动小车",
		"控制小车修复门禁电源",
		"前往CAM-04房间修复控电柜螺丝",
		"给小车关机",
	]
	for t_str: String in default_texts:
		var task_row := HBoxContainer.new()
		task_row.custom_minimum_size = Vector2(0, 34)
		task_row.add_theme_constant_override("separation", 8)
		cv.add_child(task_row)

		var t_lbl := Label.new()
		t_lbl.text = t_str
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_size_override("font_size", 15)
		t_lbl.add_theme_color_override("font_color", Color("#dce6d8"))
		task_row.add_child(t_lbl)

		var chk_box := PanelContainer.new()
		chk_box.custom_minimum_size = Vector2(28, 28)
		chk_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chk_box.add_theme_stylebox_override("panel", _make_box_style(Color("#080e0a"), Color("#6d8a73"), 2))
		task_row.add_child(chk_box)

		var c_lbl := Label.new()
		c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c_lbl.add_theme_font_size_override("font_size", 18)
		c_lbl.add_theme_color_override("font_color", Color("#5ee872"))
		chk_box.add_child(c_lbl)

		_checklist_rows.append({ "row": task_row, "lbl": t_lbl, "chk": c_lbl })

	# 清单左下角打卡下班滑出区（仅第 1 天完成全部任务时滑出）
	_checklist_clockout_wrap = Control.new()
	_checklist_clockout_wrap.custom_minimum_size = Vector2(0, 38)
	_checklist_clockout_wrap.visible = false
	cv.add_child(_checklist_clockout_wrap)

	_checklist_clockout_btn = Button.new()
	_checklist_clockout_btn.text = "打卡下班"
	_checklist_clockout_btn.position = Vector2(0, 0)
	_checklist_clockout_btn.size = Vector2(138, 36)
	_style_chip(_checklist_clockout_btn, Color("#193022"), Color("#72c97e"), 16)
	_checklist_clockout_btn.pressed.connect(func(): GameState.trigger_clock_out())
	_checklist_clockout_wrap.add_child(_checklist_clockout_btn)

func _build_lian_call_window() -> void:
	if ResourceLoader.exists("res://assets/textures/lian_call_normal.png"):
		_lian_normal_tex = load("res://assets/textures/lian_call_normal.png")
	if ResourceLoader.exists("res://assets/textures/lian_call_angry.png"):
		_lian_angry_tex = load("res://assets/textures/lian_call_angry.png")
	if ResourceLoader.exists("res://assets/textures/lian_call_wave.png"):
		_lian_wave_tex = load("res://assets/textures/lian_call_wave.png")
	if ResourceLoader.exists("res://assets/textures/lian_call_peek.png"):
		_lian_peek_tex = load("res://assets/textures/lian_call_peek.png")

	var room_tex_map: Dictionary = {
		0: "res://assets/textures/cctv_cam01_lit.png",
		1: "res://assets/textures/cctv_cam02.png",
		3: "res://assets/textures/cctv_cam04.png",
		6: "res://assets/textures/cctv_cam07.png",
		7: "res://assets/textures/cctv_cam08.png",
	}
	for rid_v: Variant in room_tex_map.keys():
		var rid: int = int(rid_v)
		var pth: String = str(room_tex_map[rid_v])
		if ResourceLoader.exists(pth):
			_room_bg_textures[rid] = load(pth)

	var sh: Dictionary = _create_window_shell(
		"视频通话 // LIAN（便携终端）",
		Color("#e88c2c"),
		Color("#ffbe6b"),
		Vector2(474, 62),
		Vector2(382, 396),
		func(): GameState.request_close_lian_call()
	)
	_win_lian_call = sh.win as PanelContainer
	var body: VBoxContainer = sh.body as VBoxContainer

	# 双层视频画面：底层实时同步 Lian 当前所在房间监控场景，上层叠加透明背景的左眼眼罩 Lian 立绘
	var cam_stage := Control.new()
	cam_stage.custom_minimum_size = Vector2(0, 212)
	cam_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cam_stage.clip_contents = true
	body.add_child(cam_stage)

	_lian_call_bg_rect = TextureRect.new()
	_lian_call_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lian_call_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lian_call_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cam_stage.add_child(_lian_call_bg_rect)

	_lian_call_tex_rect = TextureRect.new()
	_lian_call_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lian_call_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lian_call_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lian_call_tex_rect.texture = _lian_normal_tex
	cam_stage.add_child(_lian_call_tex_rect)

	_lian_fx_overlay = Control.new()
	_lian_fx_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lian_fx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lian_fx_overlay.draw.connect(_draw_lian_webcam_fx)
	cam_stage.add_child(_lian_fx_overlay)

	_lian_call_status_lbl = Label.new()
	_lian_call_status_lbl.text = "当前位置：CAM-01 · 直接打字输入房间号按 Enter"
	_lian_call_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lian_call_status_lbl.add_theme_font_size_override("font_size", 13)
	_lian_call_status_lbl.add_theme_color_override("font_color", Color("#f2d8b4"))
	body.add_child(_lian_call_status_lbl)

	# 右下角房间指令输入条（直连 KeyboardInputController，彻底解决 SubViewport LineEdit 无法打字问题）
	var cmd_row := HBoxContainer.new()
	cmd_row.add_theme_constant_override("separation", 6)
	cmd_row.alignment = BoxContainer.ALIGNMENT_END
	body.add_child(cmd_row)

	var cmd_box := PanelContainer.new()
	cmd_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_box.custom_minimum_size = Vector2(0, 34)
	cmd_box.add_theme_stylebox_override("panel", _make_box_style(Color("#070d0a"), Color("#5ea86a"), 2))
	cmd_row.add_child(cmd_box)

	_lian_cmd_lbl = Label.new()
	_lian_cmd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lian_cmd_lbl.add_theme_font_size_override("font_size", 15)
	_lian_cmd_lbl.add_theme_color_override("font_color", Color("#72c97e"))
	cmd_box.add_child(_lian_cmd_lbl)

	var go_btn := Button.new()
	go_btn.text = "前往"
	go_btn.custom_minimum_size = Vector2(64, 34)
	_style_chip(go_btn, Color("#24382a"), Color("#72c97e"), 14)
	go_btn.pressed.connect(func(): GameState.submit_lian_cmd())
	cmd_row.add_child(go_btn)

func _build_day2_warning_modal() -> void:
	# 仿图一黑底暗红细框 WARNING 强制弹窗（双 Continue 按钮，不可缩放、不可用 Esc/右键关闭）
	_day2_warning_backdrop = ColorRect.new()
	_day2_warning_backdrop.position = Vector2.ZERO
	_day2_warning_backdrop.size = size
	_day2_warning_backdrop.color = Color(0.02, 0.01, 0.012, 0.96)
	_day2_warning_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_day2_warning_backdrop.visible = false
	add_child(_day2_warning_backdrop)

	var frame := PanelContainer.new()
	frame.position = Vector2(46, 44)
	frame.size = Vector2(size.x - 92, size.y - 88)
	frame.add_theme_stylebox_override("panel", _make_box_style(Color("#070405"), Color("#9e2a32"), 2))
	_day2_warning_backdrop.add_child(frame)

	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 18)
	frame.add_child(wv)

	var patch_l := Label.new()
	patch_l.text = "PATCH // SECTOR-B MONITOR"
	patch_l.add_theme_font_size_override("font_size", 16)
	patch_l.add_theme_color_override("font_color", Color("#b86b70"))
	wv.add_child(patch_l)

	var warn_l := Label.new()
	warn_l.text = "WARNING / 警告"
	warn_l.add_theme_font_size_override("font_size", 26)
	warn_l.add_theme_color_override("font_color", Color("#d93238"))
	wv.add_child(warn_l)

	var sep_r := ColorRect.new()
	sep_r.custom_minimum_size = Vector2(0, 2)
	sep_r.color = Color("#6e2228")
	wv.add_child(sep_r)

	var body_l := Label.new()
	body_l.text = "\n检测到雷达内出现异常目标 请前往检查\n\nANOMALY DETECTED IN SECTOR-B RADAR.\nINSPECTION REQUIRED BEFORE CLOCK-OUT."
	body_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_l.add_theme_font_size_override("font_size", 22)
	body_l.add_theme_color_override("font_color", Color("#f2f0ee"))
	wv.add_child(body_l)

	var btn_bar := PanelContainer.new()
	btn_bar.custom_minimum_size = Vector2(0, 62)
	btn_bar.add_theme_stylebox_override("panel", _make_box_style(Color("#0c0607"), Color("#9e2a32"), 2))
	wv.add_child(btn_bar)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 120)
	btn_bar.add_child(bh)

	for _b in range(2):
		var cbtn := Button.new()
		cbtn.text = "Continue / 继续"
		cbtn.custom_minimum_size = Vector2(210, 44)
		_style_chip(cbtn, Color("#1a0b0d"), Color("#b83a42"), 19)
		cbtn.pressed.connect(func(): GameState.close_day2_warning_modal())
		bh.add_child(cbtn)

func _build_denied_modal() -> void:
	# 全屏拦截遮罩，防止弹窗出现时误触底层窗口
	_denied_backdrop = ColorRect.new()
	_denied_backdrop.position = Vector2.ZERO
	_denied_backdrop.size = size
	_denied_backdrop.color = Color(0.02, 0.01, 0.01, 0.48)
	_denied_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_denied_backdrop.visible = false
	add_child(_denied_backdrop)

	_denied_modal = PanelContainer.new()
	_denied_modal.size = Vector2(360, 156)
	_denied_modal.position = (size - _denied_modal.size) * 0.5
	_denied_modal.add_theme_stylebox_override("panel", _make_box_style(Color(0.14, 0.05, 0.05, 0.98), Color("#c9423a"), 3))
	_denied_backdrop.add_child(_denied_modal)

	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 16)
	_denied_modal.add_child(pv)

	var plbl := Label.new()
	plbl.text = "权限不足 无法修改"
	plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plbl.add_theme_font_size_override("font_size", 22)
	plbl.add_theme_color_override("font_color", Color("#f2d6d4"))
	pv.add_child(plbl)

	var pok := Button.new()
	pok.text = "确定  [Enter]"
	pok.custom_minimum_size = Vector2(148, 40)
	pok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_chip(pok, Config.PAL.book_burgundy, Color("#e86c64"), 17)
	pok.pressed.connect(func(): GameState.close_memo_denied_popup())
	pv.add_child(pok)

func _build_taskbar() -> void:
	var bar := PanelContainer.new()
	bar.position = Vector2(0, size.y - TASKBAR_H)
	bar.size = Vector2(size.x, TASKBAR_H)
	bar.add_theme_stylebox_override("panel", _make_box_style(Color(0.05, 0.07, 0.06, 0.96), Color("#3b4a3e"), 1))
	add_child(bar)

	var bh := HBoxContainer.new()
	bar.add_child(bh)

	var start_lbl := Label.new()
	start_lbl.text = " [ VIGIL-OS ]   DESKTOP // LOCAL"
	start_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_lbl.add_theme_font_size_override("font_size", 18)
	start_lbl.add_theme_color_override("font_color", Config.PAL.glow_cyan)
	bh.add_child(start_lbl)

	_clock_label = Label.new()
	_clock_label.add_theme_font_size_override("font_size", 18)
	_clock_label.add_theme_color_override("font_color", Config.PAL.text_main)
	bh.add_child(_clock_label)

func _bring_to_front(win: PanelContainer) -> void:
	if win != null and win.get_parent() == _window_layer:
		win.move_to_front()
	if _denied_backdrop != null:
		_denied_backdrop.move_to_front()

func _on_titlebar_gui_input(win: PanelContainer, ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_bring_to_front(win)
				_drag_win = win
				_drag_mode = "move"
				_drag_start_mouse = mb.global_position
				_drag_start_pos = win.position
			elif _drag_win == win:
				_drag_win = null
				_drag_mode = ""

func _on_resize_grip_gui_input(win: PanelContainer, ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_bring_to_front(win)
				_drag_win = win
				_drag_mode = "resize"
				_drag_start_mouse = mb.global_position
				_drag_start_size = win.size
			elif _drag_win == win:
				_drag_win = null
				_drag_mode = ""

func _input(ev: InputEvent) -> void:
	if _drag_win == null:
		return
	if ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		var delta_m: Vector2 = mm.global_position - _drag_start_mouse
		var desk_w: float = size.x
		var desk_h: float = size.y - TASKBAR_H
		if _drag_mode == "move":
			var nx: float = clampf(_drag_start_pos.x + delta_m.x, 0.0, maxf(0.0, desk_w - _drag_win.size.x))
			var ny: float = clampf(_drag_start_pos.y + delta_m.y, 0.0, maxf(0.0, desk_h - _drag_win.size.y))
			_drag_win.position = Vector2(nx, ny)
		elif _drag_mode == "resize":
			var max_w: float = maxf(MIN_WIN_W, desk_w - _drag_win.position.x)
			var max_h: float = maxf(MIN_WIN_H, desk_h - _drag_win.position.y)
			var nw: float = clampf(_drag_start_size.x + delta_m.x, MIN_WIN_W, max_w)
			var nh: float = clampf(_drag_start_size.y + delta_m.y, MIN_WIN_H, max_h)
			_drag_win.size = Vector2(nw, nh)
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_drag_win = null
			_drag_mode = ""

func has_open_text_window() -> bool:
	return GameState.desktop_dossier_open or GameState.desktop_memo_open

func is_dragging_window() -> bool:
	return _drag_win != null

func handle_scroll_wheel(uv: Vector2, dir_step: float) -> bool:
	if GameState.desktop_memo_denied_popup:
		return true
	if not has_open_text_window():
		return false

	var p := Vector2(uv.x * size.x, uv.y * size.y)
	var children: Array[Node] = _window_layer.get_children()
	var hit_scroll: ScrollContainer = null
	var fallback_scroll: ScrollContainer = null

	# 从最顶层窗口往下查找命中的文本滚动区
	for idx in range(children.size() - 1, -1, -1):
		var n: Node = children[idx]
		if n == _win_dossier and _win_dossier.visible:
			if fallback_scroll == null:
				fallback_scroll = _dossier_scroll
			if Rect2(_win_dossier.position, _win_dossier.size).has_point(p):
				hit_scroll = _dossier_scroll
				break
		elif n == _win_memo and _win_memo.visible:
			if fallback_scroll == null:
				fallback_scroll = _memo_scroll
			if Rect2(_win_memo.position, _win_memo.size).has_point(p):
				hit_scroll = _memo_scroll
				break

	var target: ScrollContainer = hit_scroll if hit_scroll != null else fallback_scroll
	if target != null:
		target.scroll_vertical = maxi(0, target.scroll_vertical + int(dir_step * 46.0))
		return true
	return false

func update_clock() -> void:
	if _clock_label != null:
		_clock_label.text = GameState.get_current_day_date_time_str() + " "

func _draw_lian_webcam_fx() -> void:
	if _lian_fx_overlay == null:
		return
	var w: float = _lian_fx_overlay.size.x
	var h: float = _lian_fx_overlay.size.y
	var fnt: Font = ThemeDB.fallback_font
	# 左上角 LIVE 直播角标
	var blink_on: bool = fmod(_lian_anim_t, 1.1) < 0.65
	_lian_fx_overlay.draw_rect(Rect2(8, 8, 72, 20), Color(0.06, 0.08, 0.07, 0.78))
	_lian_fx_overlay.draw_circle(Vector2(20, 18), 4.2, Color("#f23842") if blink_on else Color("#6e1a20"))
	_lian_fx_overlay.draw_string(fnt, Vector2(30, 23), "LIVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f0f4ee"))
	# 超天酱风格活泼漂浮情绪贴纸（生气时冒红气团，比耶/常态时飘闪星）
	if GameState.lian_call_angry:
		var ax: float = w - 34.0 + sin(_lian_anim_t * 14.0) * 3.0
		var ay: float = 28.0 + cos(_lian_anim_t * 12.0) * 2.5
		_lian_fx_overlay.draw_string(fnt, Vector2(ax, ay), "💢", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#ff6868"))
		_lian_fx_overlay.draw_string(fnt, Vector2(18, h - 14), "哼!", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ff9890"))
	elif _lian_pose_idx == 1:
		var sy: float = 34.0 + sin(_lian_anim_t * 5.0) * 4.0
		_lian_fx_overlay.draw_string(fnt, Vector2(w - 36.0, sy), "✦", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#ffdf73"))
		_lian_fx_overlay.draw_string(fnt, Vector2(22.0, h - 24.0 - sin(_lian_anim_t * 4.5) * 3.0), "✧", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#98f5c4"))
	elif _lian_pose_idx == 2:
		var qy: float = 36.0 + sin(_lian_anim_t * 4.2) * 3.5
		_lian_fx_overlay.draw_string(fnt, Vector2(w - 32.0, qy), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#a8e6ff"))

func _update_lian_webcam_anim(delta: float) -> void:
	if GameState.is_world_frozen():
		return
	if _win_lian_call == null or not _win_lian_call.visible or _lian_call_tex_rect == null:
		return
	_lian_anim_t += delta
	if _lian_pop_t > 0.0:
		_lian_pop_t = maxf(0.0, _lian_pop_t - delta)

	var sz: Vector2 = _lian_call_tex_rect.size
	_lian_call_tex_rect.pivot_offset = Vector2(sz.x * 0.5, sz.y * 0.92)

	if GameState.lian_call_angry:
		_lian_call_tex_rect.texture = _lian_angry_tex
		var jx: float = sin(_lian_anim_t * 15.0) * 2.0
		var jy: float = absf(sin(_lian_anim_t * 7.0)) * -3.8
		_lian_call_tex_rect.position = Vector2(jx, jy)
		_lian_call_tex_rect.rotation_degrees = sin(_lian_anim_t * 10.0) * 1.8
		_lian_call_tex_rect.scale = Vector2(1.02, 1.02)
	else:
		# 常态每 10s 摆一次动作（比耶 / 歪头思索交替），每次动作持续 3s 后恢复原态；平时轻微身体左右晃动
		_lian_pose_timer -= delta
		if _lian_pose_timer <= 0.0:
			if _lian_pose_idx == 0:
				_lian_pose_idx = _lian_next_action
				_lian_next_action = 2 if _lian_next_action == 1 else 1
				_lian_pose_timer = 3.0
			else:
				_lian_pose_idx = 0
				_lian_pose_timer = 10.0
			_lian_pop_t = 0.22
		var tex_pick: Texture2D = _lian_normal_tex
		if _lian_pose_idx == 1 and _lian_wave_tex != null:
			tex_pick = _lian_wave_tex
		elif _lian_pose_idx == 2 and _lian_peek_tex != null:
			tex_pick = _lian_peek_tex
		_lian_call_tex_rect.texture = tex_pick

		var pop_p: float = clampf(_lian_pop_t / 0.22, 0.0, 1.0)
		var sx: float = 1.0 + sin(pop_p * PI) * 0.045
		var sy: float = 1.0 - sin(pop_p * PI) * 0.038 + sin(_lian_anim_t * 2.1) * 0.010
		var sway_x: float = sin(_lian_anim_t * 1.15) * 2.8
		var bob_y: float = sin(_lian_anim_t * 2.3) * 1.4
		_lian_call_tex_rect.position = Vector2(sway_x, bob_y)
		_lian_call_tex_rect.rotation_degrees = sin(_lian_anim_t * 1.15) * 1.25
		_lian_call_tex_rect.scale = Vector2(sx, sy)

	if _lian_fx_overlay != null:
		_lian_fx_overlay.queue_redraw()

func _process(delta: float) -> void:
	_update_lian_webcam_anim(delta)
	if _checklist_panel == null:
		return
	var mpos: Vector2 = get_local_mouse_position()
	var in_trigger: bool = (mpos.x >= size.x - 190.0 and mpos.x <= size.x and mpos.y >= 0.0 and mpos.y <= 56.0)
	var panel_rect := Rect2(_checklist_panel.position, _checklist_panel.size).grow(8.0)
	var in_panel: bool = (_checklist_slide > 0.08 and panel_rect.has_point(mpos))
	var want_open: bool = GameState.checklist_pinned or in_trigger or in_panel
	var target_s: float = 1.0 if want_open else 0.0
	_checklist_slide = lerpf(_checklist_slide, target_s, minf(1.0, delta * 9.5))
	if absf(_checklist_slide - target_s) < 0.005:
		_checklist_slide = target_s
	var d2_rows: int = 1 + (1 if GameState.day2_radar_task_added else 0) + (1 if GameState.day2_pipe_task_added else 0)
	var base_h: float = 298.0 if GameState.current_day == 1 else (92.0 + float(d2_rows) * 40.0)
	var target_h: float = (base_h + 48.0) if GameState.can_clock_out_today() else base_h
	_checklist_panel.size = Vector2(368.0, target_h)
	_checklist_panel.position = Vector2(size.x - 380.0, lerpf(-target_h - 6.0, 10.0, _checklist_slide))
	if _checklist_hint_tab != null:
		_checklist_hint_tab.modulate.a = clampf(1.0 - _checklist_slide * 1.4, 0.0, 1.0)

func refresh(is_focused: bool, cursor_blink: bool) -> void:
	if _win_folder == null:
		return

	if GameState.desktop_folder_open and not _win_folder.visible:
		_bring_to_front(_win_folder)
	if GameState.desktop_dossier_open and not _win_dossier.visible:
		_bring_to_front(_win_dossier)
	if GameState.desktop_memo_open and not _win_memo.visible:
		_bring_to_front(_win_memo)

	_win_folder.visible = GameState.desktop_folder_open
	_win_dossier.visible = GameState.desktop_dossier_open
	_win_memo.visible = GameState.desktop_memo_open
	_denied_backdrop.visible = GameState.desktop_memo_denied_popup
	if _denied_backdrop.visible:
		_denied_backdrop.move_to_front()

	if _memo_locked_btn != null:
		var base_locked: String = """=== M-06 终端指令备忘（系统归档·只读锁定）===
help            列出全部终端指令
check           执行当日设备自检（完成工作清单任务）
wol bot         远程激活 M-01 六轮机器人（雷达显绿标）
halt bot        远程关闭机器人电源（雷达绿标消失）
bot eject/dock  拆卸 / 装回机器人外置橙屏终端（含Lv.2门禁）
status          查询监控、实体、机器人与笔记本状态
open 1 ~ 9      切换镜头至指定显示器（9 为右侧笔记本）
light dim|glow  切换房间极暗模式 / 微光模式
flicker         开关显示器 CRT 呼吸微闪
rack / pump     切换服务器机柜高频 / 液冷强排模式
halt            关闭桌上全部 8 台电脑（关机指令）
clear / exit    清空终端日志 / 退回桌前视角"""
		if GameState.day2_note_inspected:
			base_locked += "\n------------------------------------------------\n密码：2147483648"
		base_locked += "\n------------------------------------------------"
		_memo_locked_btn.text = base_locked

	var caret_d: String = "_" if (is_focused and GameState.desktop_memo_open and cursor_blink and not GameState.desktop_memo_denied_popup) else ""
	_memo_user_lbl.text = GameState.desktop_memo_user_text + caret_d

	# 仅当玩家实际打字或删除改变了备忘录长度时才自动滚到底部，彻底修复每 0.5 秒闪烁强行滚回底部的 bug
	var cur_len: int = GameState.desktop_memo_user_text.length()
	if cur_len != _last_memo_len:
		_last_memo_len = cur_len
		if _memo_scroll != null and GameState.desktop_memo_open:
			_memo_scroll.call_deferred("set", "scroll_vertical", 999999)

	if _day2_warning_backdrop != null:
		_day2_warning_backdrop.visible = GameState.day2_warning_modal_open
		if _day2_warning_backdrop.visible:
			_day2_warning_backdrop.move_to_front()

	if _win_lian_call != null:
		var show_call: bool = GameState.lian_has_terminal and GameState.lian_call_open
		var was_vis: bool = _win_lian_call.visible
		_win_lian_call.visible = show_call
		if show_call and not was_vis:
			_bring_to_front(_win_lian_call)
		if show_call:
			if _room_bg_textures.has(GameState.lian_room_id):
				_lian_call_bg_rect.texture = _room_bg_textures[GameState.lian_room_id] as Texture2D
			if GameState.lian_call_angry:
				_lian_call_tex_rect.texture = _lian_angry_tex
			var cur_cam: String = str(Config.monitor_specs[GameState.lian_room_id].cam_code) if GameState.lian_room_id >= 0 else "UNKNOWN"
			if _lian_cmd_lbl != null:
				var lcaret: String = "_" if (is_focused and not GameState.desktop_memo_open and cursor_blink) else ""
				if GameState.lian_cmd_buffer.is_empty():
					_lian_cmd_lbl.text = "> CAM-01/02/04/07/08%s" % lcaret
					_lian_cmd_lbl.add_theme_color_override("font_color", Color("#5c7863"))
				else:
					_lian_cmd_lbl.text = "> %s%s" % [GameState.lian_cmd_buffer, lcaret]
					_lian_cmd_lbl.add_theme_color_override("font_color", Color("#72c97e"))
			if GameState.lian_call_angry:
				_lian_call_status_lbl.text = "Lian：喂！不许随便挂我视频呀！(｀へ´)  [当前: %s]" % cur_cam
				_lian_call_status_lbl.add_theme_color_override("font_color", Color("#ff8a80"))
			else:
				_lian_call_status_lbl.text = "当前位置：%s · 输入房间号指挥 Lian 前往" % cur_cam
				_lian_call_status_lbl.add_theme_color_override("font_color", Color("#f2d8b4"))

	if _checklist_panel != null:
		_checklist_title_lbl.text = "工作清单 // 第 %d 天" % GameState.current_day
		_checklist_pin_btn.text = "已固定" if GameState.checklist_pinned else "固定"
		if GameState.current_day == 1:
			var d1_texts: Array[String] = ["完成设备的自检", "用指令启动小车", "控制小车修复门禁电源", "前往CAM-04房间修复控电柜螺丝", "给小车关机"]
			var d1_states: Array[bool] = [GameState.is_current_day_selfcheck_done(), GameState.day1_task_bot_boot, GameState.m01_door_repaired, GameState.cam04_screw_repaired, GameState.day1_task_bot_shutdown]
			for idx in range(_checklist_rows.size()):
				var item: Dictionary = _checklist_rows[idx]
				(item.row as Control).visible = true
				var tl: Label = item.lbl as Label
				var cl: Label = item.chk as Label
				tl.text = d1_texts[idx]
				cl.text = "✓" if d1_states[idx] else ""
				tl.add_theme_color_override("font_color", Color("#8de898") if d1_states[idx] else Color("#dce6d8"))
		else:
			var d2_texts: Array[String] = ["完成设备的自检", "观察雷达", "操控小车检查管道排除隐患", "", ""]
			var d2_vis: Array[bool] = [true, GameState.day2_radar_task_added, GameState.day2_pipe_task_added, false, false]
			var d2_states: Array[bool] = [GameState.is_current_day_selfcheck_done(), GameState.day2_radar_task_done, GameState.day2_pipe_task_done, false, false]
			for idx in range(_checklist_rows.size()):
				var item: Dictionary = _checklist_rows[idx]
				(item.row as Control).visible = d2_vis[idx]
				var tl: Label = item.lbl as Label
				var cl: Label = item.chk as Label
				tl.text = d2_texts[idx]
				cl.text = "✓" if d2_states[idx] else ""
				tl.add_theme_color_override("font_color", Color("#8de898") if d2_states[idx] else Color("#dce6d8"))
		_checklist_clockout_wrap.visible = GameState.can_clock_out_today()
		var co_disabled: bool = (GameState.current_day == 2 and GameState.day2_clockout_clicked)
		if _checklist_clockout_btn.disabled != co_disabled:
			_checklist_clockout_btn.disabled = co_disabled
			if co_disabled:
				_style_chip(_checklist_clockout_btn, Color("#181c1a"), Color("#3a423d"), 16)
				_checklist_clockout_btn.add_theme_color_override("font_color", Color("#6c756e"))
			else:
				_style_chip(_checklist_clockout_btn, Color("#193022"), Color("#72c97e"), 16)
