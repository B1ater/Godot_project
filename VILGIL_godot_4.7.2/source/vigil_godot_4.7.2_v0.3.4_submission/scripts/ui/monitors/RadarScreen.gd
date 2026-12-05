extends MonitorScreenUI

var _radar_task_modal: PanelContainer
var _radar_canvas: Control
var _radar_pipe_lines: Array[PackedVector2Array] = []
var _radar_zoom_label: Label
var _radar_echo_history: PanelContainer
var _radar_echo_label: Label
var _radar_investigate_label: Label
var _day2_scan_header: Control
var _day2_scan_text: Label
var _day2_scan_bar: ProgressBar
var _day2_history_toggle: Button
var _day2_history_panel: PanelContainer
var _day2_history_rows: Array[Label] = []
var _day2_history_open := false
var _day1_vent_dispatch: Button

func _build_app() -> void:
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
	_online_overlay = _radar_zoom_label
	_radar_zoom_label.position = Vector2(22, size.y - 36)
	_radar_zoom_label.add_theme_font_size_override("font_size", 16)
	_radar_zoom_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.84, 0.84))
	add_child(_radar_zoom_label)

	_radar_echo_history = PanelContainer.new()
	_radar_echo_history.name = "ShiftRadarHistory"
	_radar_echo_history.position = Vector2(22.0, size.y - 76.0)
	_radar_echo_history.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar_echo_history.add_theme_stylebox_override("panel", VisualStyle.box(Color("#171913"), Color("#706346"), 1))
	_radar_echo_history.hide()
	add_child(_radar_echo_history)
	_radar_echo_label = Label.new()
	_radar_echo_label.add_theme_font_size_override("font_size", 16)
	_radar_echo_label.add_theme_color_override("font_color", Color("#ded1ad"))
	_radar_echo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar_echo_history.add_child(_radar_echo_label)

	_day1_vent_dispatch = Button.new()
	_day1_vent_dispatch.name = "Day1VentDispatch"
	_day1_vent_dispatch.position = Vector2(22, 38)
	_day1_vent_dispatch.custom_minimum_size = Vector2(320, 38)
	_day1_vent_dispatch.add_theme_font_size_override("font_size", 17)
	_day1_vent_dispatch.focus_mode = Control.FOCUS_NONE
	_day1_vent_dispatch.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_day1_vent_dispatch.pressed.connect(func(): GameState.focus_monitor_requested.emit(GameState.get_day1_vent_dispatch_monitor()))
	_day1_vent_dispatch.hide()
	add_child(_day1_vent_dispatch)
	_build_day2_scan_strip()

	_radar_task_modal = PanelContainer.new()
	_radar_task_modal.size = Vector2(540, 188)
	_radar_task_modal.position = (size - _radar_task_modal.size) * 0.5
	_radar_task_modal.visible = false
	_radar_task_modal.add_theme_stylebox_override("panel", VisualStyle.box(Color(0.05, 0.08, 0.06, 0.98), Color("#5ee872"), 3))
	add_child(_radar_task_modal)

	var rmv := VBoxContainer.new()
	rmv.alignment = BoxContainer.ALIGNMENT_CENTER
	rmv.add_theme_constant_override("separation", 18)
	_radar_task_modal.add_child(rmv)

	var rml := Label.new()
	_radar_investigate_label = rml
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
	VisualStyle.style_chip(rmb, Color("#193322"), Color("#72c97e"))
	rmb.pressed.connect(func(): GameState.close_day2_radar_modal())
	rmv.add_child(rmb)

func _refresh_app(_is_focused: bool) -> void:
	if _day1_vent_dispatch != null:
		var stage := GameState.get_day1_vent_stage()
		_day1_vent_dispatch.visible = stage != GameState.Day1VentStage.INACTIVE and _app_root.visible
		if _day1_vent_dispatch.visible:
			var done := stage == GameState.Day1VentStage.COMPLETE
			var target := GameState.get_day1_vent_dispatch_monitor()
			var action := "查看 M-05 清单" if done else ("去 M-06 输入 wol bot" if target == 5 else "切到小车所在的 %s" % str(Config.monitor_specs[target].cam_code))
			_day1_vent_dispatch.text = "%s  ›  %s" % ["CAM-02 已加固" if done else "CAM-02 挡板脱落", action]
			VisualStyle.style_chip(_day1_vent_dispatch, Color("#182b21") if done else Color("#2a2116"), Color("#a6edbe") if done else Color("#ffcf8a"))
	_sync_day2_radar_scan()
	if _radar_echo_history != null:
		var history := GameState.get_shift_radar_history()
		_radar_echo_history.visible = _app_root.visible and not history.is_empty()
		if _radar_echo_history.visible:
			_radar_echo_label.text = history
	if _radar_task_modal != null:
		_radar_task_modal.visible = GameState.day2_radar_modal_open and GameState.desk_power_phase == "ONLINE"
		if _radar_task_modal.visible:
			_radar_investigate_label.text = "追加任务：操控小车检查管道排除隐患" if GameState.day1_radar_echo_at.is_empty() else "本次信号疑似与昨班 E-01 同源。\n追加任务：操控小车检查管道排除隐患"

func _update_app() -> void:
	if not _app_root.visible:
		return
	_sync_day2_radar_scan()
	if _radar_canvas != null:
		_radar_canvas.queue_redraw()
	if _radar_zoom_label != null:
		var st_txt: String = "IN PIPE" if GameState.entity_state == "IN_PIPE" else "TRACKING"
		_radar_zoom_label.text = "SECTOR-B // %s // ZOOM %.1fx" % [st_txt, _cur_zoom]

func _build_day2_scan_strip() -> void:
	_day2_scan_header = Control.new()
	_day2_scan_header.name = "Day2RadarScan"
	_day2_scan_header.size = size
	_day2_scan_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_day2_scan_header.hide()
	add_child(_day2_scan_header)

	_day2_scan_text = Label.new()
	_day2_scan_text.position = Vector2(22, 39)
	_day2_scan_text.add_theme_font_size_override("font_size", 17)
	_day2_scan_text.add_theme_color_override("font_color", Color("#d9eee0"))
	_day2_scan_header.add_child(_day2_scan_text)

	_day2_scan_bar = ProgressBar.new()
	_day2_scan_bar.position = Vector2(22, 66)
	_day2_scan_bar.size = Vector2(280, 6)
	_day2_scan_bar.max_value = 1.0
	_day2_scan_bar.step = 0.0
	_day2_scan_bar.show_percentage = false
	_day2_scan_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#33473d")
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#87bb9b")
	_day2_scan_bar.add_theme_stylebox_override("background", track)
	_day2_scan_bar.add_theme_stylebox_override("fill", fill)
	_day2_scan_header.add_child(_day2_scan_bar)

	_day2_history_toggle = Button.new()
	_day2_history_toggle.name = "EchoHistoryToggle"
	_day2_history_toggle.position = Vector2(size.x - 178, 38)
	_day2_history_toggle.size = Vector2(156, 34)
	_day2_history_toggle.focus_mode = Control.FOCUS_NONE
	_day2_history_toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_day2_history_toggle.add_theme_font_size_override("font_size", 16)
	VisualStyle.style_chip(_day2_history_toggle, Color("#182820"), Color("#76a48a"))
	_day2_history_toggle.pressed.connect(func():
		_day2_history_open = not _day2_history_open
		_sync_day2_radar_scan())
	_day2_scan_header.add_child(_day2_history_toggle)

	_day2_history_panel = PanelContainer.new()
	_day2_history_panel.position = Vector2(size.x - 342, 79)
	_day2_history_panel.custom_minimum_size.x = 320
	_day2_history_panel.add_theme_stylebox_override("panel", VisualStyle.box(Color("#111b16"), Color("#76a48a"), 1))
	_day2_scan_header.add_child(_day2_history_panel)
	var history_rows := VBoxContainer.new()
	history_rows.add_theme_constant_override("separation", 7)
	_day2_history_panel.add_child(history_rows)
	for i in range(4):
		var row := Label.new()
		row.add_theme_font_size_override("font_size", 16)
		history_rows.add_child(row)
		_day2_history_rows.append(row)

func _sync_day2_radar_scan() -> void:
	if _day2_scan_header == null:
		return
	_day2_scan_header.visible = _app_root.visible and GameState.current_day == 2 and GameState.day2_radar_task_added
	if not _day2_scan_header.visible:
		_day2_history_open = false
		return
	var stage := GameState.day2_anomaly_stage
	var phase := "扫描中" if stage == 0 else ("正在比对" if stage < 4 else "信号锁定 · " + GameState.get_day2_pipe_span())
	if GameState.is_day2_pipe_repair_verified():
		phase = "P-02 复测通过 · 接头回波正常"
	var progress := GameState.get_day2_radar_progress()
	_day2_scan_text.text = "%s · %d%%" % [phase, floori(progress * 100.0)]
	_day2_scan_bar.value = progress
	var count := GameState.day2_echo_history.size()
	_day2_history_toggle.text = "收起记录" if _day2_history_open else "回波记录（%d）" % count
	_day2_history_panel.visible = _day2_history_open
	if _day2_history_open:
		for i in range(_day2_history_rows.size()):
			var row := _day2_history_rows[i]
			row.visible = i < count or (i == 0 and count == 0)
			if i < count:
				var entry: Dictionary = GameState.day2_echo_history[i]
				var sector := ["西侧", "东侧", "南侧", ""][int(entry.stage) - 1] as String
				var detail := "管段已锁定" if int(entry.stage) == 4 else "%s回波 %02d · 未核实" % [sector, int(entry.stage)]
				row.text = "%s   %s" % [str(entry.at), detail]
				row.modulate = Color("#f1dfae") if i == count - 1 else Color("#a3b7ab")
			elif i == 0:
				row.text = "暂无本班回波记录"
				row.modulate = Color("#a3b7ab")

func _rebuild_radar_pipe_lines() -> void:
	_radar_pipe_lines.clear()
	for edge: Array in PipeMap.EDGES:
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
	if GameState.current_day == 2 and GameState.day2_radar_task_added and GameState.day2_anomaly_stage >= 4 and not GameState.day2_pipe_task_done:
		var locked_path := PackedVector2Array()
		for point: Vector2 in GameState.get_pipe_waypoints(GameState.ANOMALY_PIPE_A, GameState.ANOMALY_PIPE_B):
			locked_path.append(_n2p(point))
		if locked_path.size() >= 2:
			_radar_canvas.draw_polyline(locked_path, Color("#87bc9e") if GameState.is_day2_pipe_repair_verified() else Color("#d5be8a"), 4.0, true)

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
	var handoff_room := GameState.get_day2_handoff_target_room()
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
		if handoff_room >= 0 and str(rb.code) == str(Config.monitor_specs[handoff_room].cam_code):
			_radar_canvas.draw_rect(rc.grow(4.0), Color("#dcb784"), false, 2.0)
			_radar_canvas.draw_string(get_theme_default_font(), rc.position + Vector2(10, 66), "◇ 交接目标", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#dcb784"))
		var vent_stage := GameState.get_day1_vent_stage()
		if str(rb.code) == "CAM-02" and vent_stage != GameState.Day1VentStage.INACTIVE:
			var done := vent_stage == GameState.Day1VentStage.COMPLETE
			var kind := "complete" if done else "pending"
			var accent: Color = VisualStyle.state_style(kind).tint
			_radar_canvas.draw_rect(rc.grow(4.0), accent, false, 2.4)
			var vent_text := "已加固" if done else "挡板脱落"
			VisualStyle.draw_state_mark(_radar_canvas, rc.position + Vector2(16, 64), kind, accent, 5.0)
			_radar_canvas.draw_string(get_theme_default_font(), rc.position + Vector2(29, 68), vent_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, accent)

	var ctrl_rc := Rect2(p0 - Vector2(56, 34), Vector2(112, 68))
	_radar_canvas.draw_rect(ctrl_rc, Color(0.02, 0.032, 0.026, 0.95))
	_draw_jitter_rect(ctrl_rc, Color(0.68, 0.92, 0.74, 0.90), 0.7, 1.1, 2.2)
	var tri := PackedVector2Array([p0 + Vector2(0, -10), p0 + Vector2(-7, 7), p0 + Vector2(7, 7)])
	_radar_canvas.draw_colored_polygon(tri, Color(0.86, 0.96, 0.88, 0.95))
	_radar_canvas.draw_string(fnt, p0 + Vector2(-32, 24), "CTRL-00", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.68, 0.92, 0.74, 0.9))

	_radar_canvas.draw_string(fnt, Vector2(size.x - 320, 28), "■ LV2  ■ LV3  ━ PIPE  ◆ BOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.78, 0.84, 0.80, 0.78))
	_radar_canvas.draw_rect(Rect2(size.x - 322, 17, 10, 10), Color(0.24, 0.88, 0.56, 0.95))
	_radar_canvas.draw_rect(Rect2(size.x - 268, 17, 10, 10), Color(0.94, 0.22, 0.20, 0.95))

	if not GameState.entity_defeated:
		if GameState.entity_state == "IN_PIPE":
			var progress := inverse_lerp(GameState.ENTITY_PIPE_ENTRY_END, GameState.ENTITY_PIPE_EXIT_START, GameState.entity_pipe_progress)
			for segment in range(4):
				var trail_head := clampf(progress - float(segment) * 0.025, 0.0, 1.0)
				var trail_tail := clampf(progress - float(segment + 1) * 0.025, 0.0, 1.0)
				if trail_head > trail_tail:
					var from := _n2p(GameState.get_entity_pipe_radar_point(trail_tail))
					var to := _n2p(GameState.get_entity_pipe_radar_point(trail_head))
					_radar_canvas.draw_line(from, to, Color(0.96, 0.20, 0.16, 0.68 - float(segment) * 0.15), 4.0, true)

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
	if GameState.day2_anomaly_stage >= 1 and not GameState.is_day2_pipe_repair_verified() and not GameState.lian_active and not GameState.lian_has_terminal:
		var apos: Vector2 = _n2p(GameState.day2_anomaly_norm)
		var a_hot := Color(0.28, 0.94, 0.46, 0.96)
		var ap_r: float = 13.0 + sin(_clock * 8.0) * 3.5
		_radar_canvas.draw_arc(apos, ap_r, 0.0, TAU, 28, a_hot, 2.8, true)
		var adia := PackedVector2Array([apos + Vector2(0, -7), apos + Vector2(7, 0), apos + Vector2(0, 7), apos + Vector2(-7, 0)])
		_radar_canvas.draw_colored_polygon(adia, a_hot)
		var signal_tag := "LOCK" if GameState.day2_anomaly_stage >= 4 else "???"
		_radar_canvas.draw_string(fnt, apos + Vector2(14, 5), signal_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, a_hot)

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
		var lian_mark := "LIAN / 门禁" if not GameState.get_lian_crossing_caption().is_empty() else "LIAN"
		_radar_canvas.draw_string(get_theme_default_font(), lpos + Vector2(14, 5), lian_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, lg_hot)
