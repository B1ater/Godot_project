class_name MonitorScreenUI
extends Control

## 各屏幕共享供电、缩放和光标时钟。屏内应用由 MonitorRig 按配置创建。

const VisualStyle = preload("res://scripts/ui/MonitorVisualStyle.gd")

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

var _power_overlay: Control
var _blackout_rect: ColorRect
# 缩放区域外、随桌面供电显隐的应用控件。
var _online_overlay: Control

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

	_build_app()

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

func handle_scroll_wheel(_uv: Vector2, _dir_step: float) -> bool:
	return false

func get_selected_text() -> String:
	return ""

func is_dragging_desktop_window() -> bool:
	return false

func use_checklist_shortcut(_toggle: bool) -> void:
	pass

func set_checklist_intro_preview(_active: bool) -> void:
	pass

func seal_next_vent_side() -> void:
	pass

func _build_app() -> void:
	pass

func _refresh_app(_is_focused: bool) -> void:
	pass

func _update_app() -> void:
	pass

func _build_desk_power_layers() -> void:
	_blackout_rect = ColorRect.new()
	_blackout_rect.color = Color("#030404")
	_blackout_rect.size = size
	_blackout_rect.visible = false
	add_child(_blackout_rect)
	_power_overlay = Control.new()
	_power_overlay.size = size
	_power_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_overlay.draw.connect(_draw_power_overlay)
	_zoom_root.add_child(_power_overlay)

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

func _sync_power_visibility() -> void:
	var mon_id: int = int(spec.id)
	var in_ctrl00: bool = (GameState.finale_phase == "CTRL00_ROOM" or GameState.finale_phase == "RED_TUI_PIP")
	var lian_solo_m06: bool = GameState.m06_red_terminal and (mon_id != 5)
	if _blackout_rect != null:
		_blackout_rect.visible = (in_ctrl00 and (mon_id != 5)) or lian_solo_m06
		if _blackout_rect.visible:
			_blackout_rect.move_to_front()
	if in_ctrl00 or lian_solo_m06:
		_app_root.visible = false
		if _power_overlay != null:
			_power_overlay.visible = false
		return
	if mon_id >= 8:
		_app_root.visible = true
		return
	var st_info: Dictionary = GameState.get_desk_monitor_stage(mon_id)
	var stage: String = str(st_info.stage)
	var is_online: bool = (stage == "ONLINE")
	_app_root.visible = is_online
	if _online_overlay != null:
		_online_overlay.visible = is_online
	if _power_overlay != null:
		_power_overlay.visible = (stage == "SCREENSAVER" or stage == "OFF" or stage == "POST")

func refresh() -> void:
	if spec.is_empty():
		return
	_sync_power_visibility()
	_refresh_app(GameState.focused_monitor_id == int(spec.id))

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

	_update_app()

	if _blink_acc >= 0.5:
		_blink_acc = 0.0
		_cursor_blink = not _cursor_blink
		if spec.app in ["terminal", "laptop_login", "desktop"]:
			refresh()
