extends Control
class_name PipeStoryUI

## 管道第一人称 2D 视图（含右上角迷你雷达）、静止系 MAD 演出、Galgame 对话框、麦克风弹窗与时间重塑弹窗

var _lian_peep_tex: Texture2D
var _swap_tex_1: Texture2D
var _swap_tex_2: Texture2D
var _room_bg_texs: Dictionary = {}
var _clock: float = 0.0

var _dlg_panel: PanelContainer
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_click_btn: Button

var _mic_modal: PanelContainer
var _rewind_modal: PanelContainer

func setup(vp_size: Vector2) -> void:
	size = vp_size
	custom_minimum_size = vp_size
	visible = false
	clip_contents = true
	if ResourceLoader.exists("res://assets/textures/lian_peephole.png"):
		_lian_peep_tex = load("res://assets/textures/lian_peephole.png")
	if ResourceLoader.exists("res://assets/textures/swap_animatic_1.png"):
		_swap_tex_1 = load("res://assets/textures/swap_animatic_1.png")
	if ResourceLoader.exists("res://assets/textures/swap_animatic_2.png"):
		_swap_tex_2 = load("res://assets/textures/swap_animatic_2.png")
	var rmap: Dictionary = {
		0: "res://assets/textures/cctv_cam01_lit.png",
		1: "res://assets/textures/cctv_cam02.png",
		3: "res://assets/textures/cctv_cam04.png",
		6: "res://assets/textures/cctv_cam07.png",
		7: "res://assets/textures/cctv_cam08.png",
	}
	for rk: Variant in rmap.keys():
		var pth: String = str(rmap[rk])
		if ResourceLoader.exists(pth):
			_room_bg_texs[int(rk)] = load(pth)
	_build_ui()

func _make_sb(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _style_btn(btn: Button, bg: Color, border: Color, fsize: int = 18) -> void:
	btn.add_theme_stylebox_override("normal", _make_sb(bg, border, 2))
	btn.add_theme_stylebox_override("hover", _make_sb(bg.lightened(0.14), border.lightened(0.18), 2))
	btn.add_theme_stylebox_override("pressed", _make_sb(bg.darkened(0.12), border, 2))
	btn.add_theme_stylebox_override("focus", _make_sb(bg, border, 2))
	btn.add_theme_color_override("font_color", Color("#eef2ea"))
	btn.add_theme_font_size_override("font_size", fsize)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _build_ui() -> void:
	# 底部 Galgame 对话框
	_dlg_panel = PanelContainer.new()
	_dlg_panel.position = Vector2(26, size.y - 166)
	_dlg_panel.size = Vector2(size.x - 52, 146)
	_dlg_panel.visible = false
	_dlg_panel.add_theme_stylebox_override("panel", _make_sb(Color(0.04, 0.065, 0.055, 0.93), Color("#72c97e"), 2))
	add_child(_dlg_panel)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	_dlg_panel.add_child(dv)

	_dlg_speaker = Label.new()
	_dlg_speaker.add_theme_font_size_override("font_size", 20)
	_dlg_speaker.add_theme_color_override("font_color", Color("#f2b65a"))
	dv.add_child(_dlg_speaker)

	_dlg_text = Label.new()
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dlg_text.add_theme_font_size_override("font_size", 18)
	_dlg_text.add_theme_color_override("font_color", Color("#e6eee2"))
	dv.add_child(_dlg_text)

	var next_h := Label.new()
	next_h.text = "▼ 点击对话框或按 Space / Enter 继续"
	next_h.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	next_h.add_theme_font_size_override("font_size", 13)
	next_h.add_theme_color_override("font_color", Color("#8bb892"))
	dv.add_child(next_h)

	_dlg_click_btn = Button.new()
	_dlg_click_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dlg_click_btn.flat = true
	var esb := StyleBoxEmpty.new()
	_dlg_click_btn.add_theme_stylebox_override("normal", esb)
	_dlg_click_btn.add_theme_stylebox_override("hover", esb)
	_dlg_click_btn.add_theme_stylebox_override("pressed", esb)
	_dlg_click_btn.add_theme_stylebox_override("focus", esb)
	_dlg_click_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_dlg_click_btn.pressed.connect(func(): GameState.advance_story_dialogue())
	_dlg_panel.add_child(_dlg_click_btn)

	# 麦克风硬锁弹窗（仅提供「是」按钮）
	_mic_modal = PanelContainer.new()
	_mic_modal.size = Vector2(420, 168)
	_mic_modal.position = (size - _mic_modal.size) * 0.5
	_mic_modal.visible = false
	_mic_modal.add_theme_stylebox_override("panel", _make_sb(Color(0.06, 0.09, 0.08, 0.98), Color("#e6a23c"), 3))
	add_child(_mic_modal)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 18)
	_mic_modal.add_child(mv)

	var ml := Label.new()
	ml.text = "是否开启小车麦克风？"
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ml.add_theme_font_size_override("font_size", 22)
	ml.add_theme_color_override("font_color", Color("#f2e4c4"))
	mv.add_child(ml)

	var m_yes := Button.new()
	m_yes.text = "是"
	m_yes.custom_minimum_size = Vector2(150, 44)
	m_yes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_btn(m_yes, Color("#1a3322"), Color("#72c97e"), 20)
	m_yes.pressed.connect(func(): GameState.confirm_mic_modal())
	mv.add_child(m_yes)

	# 时间重塑硬锁弹窗（Lian 被小黑抓到后强制弹出）
	_rewind_modal = PanelContainer.new()
	_rewind_modal.size = Vector2(580, 232)
	_rewind_modal.position = (size - _rewind_modal.size) * 0.5
	_rewind_modal.visible = false
	_rewind_modal.add_theme_stylebox_override("panel", _make_sb(Color(0.05, 0.02, 0.025, 0.98), Color("#b8323a"), 3))
	add_child(_rewind_modal)

	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 16)
	_rewind_modal.add_child(rv)

	var rl := Label.new()
	rl.text = "又是这样吗……\n这种事情绝对不要……一定还有别的办法……\n只能再次使用那一招了吗？"
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rl.add_theme_font_size_override("font_size", 20)
	rl.add_theme_color_override("font_color", Color("#f2d2d4"))
	rv.add_child(rl)

	var r_btn := Button.new()
	r_btn.text = "时间重塑"
	r_btn.custom_minimum_size = Vector2(190, 46)
	r_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_btn(r_btn, Color("#3d1216"), Color("#e04a52"), 20)
	r_btn.pressed.connect(func(): GameState.trigger_time_rewind())
	rv.add_child(r_btn)

func sync_state(mon_id: int) -> void:
	var sp: String = GameState.story_phase
	var show_pipe: bool = (GameState.pipe_mode_active and mon_id == GameState.robot_room_id)
	var show_room_story: bool = (not GameState.pipe_mode_active and mon_id == GameState.story_room_id and (sp == "ROOM_DLG_1" or sp == "SHADOW_CRAWL_MAD" or sp == "POST_BATTLE_DLG" or sp == "BATTERY_SWAP_ANIM" or sp == "DOMAIN_EXPAND_MAD" or sp == "DANMAKU_VICTORY_DLG" or sp == "UPGRADE_JOY_DLG"))
	var show_rewind: bool = ((sp == "LIAN_CAUGHT_MAD" or sp == "TIME_REWIND_MODAL") and (mon_id == GameState.lian_room_id or mon_id == GameState.story_room_id))
	visible = (show_pipe or show_room_story or show_rewind) and GameState.desk_power_phase == "ONLINE"
	if not visible:
		return

	var lines: Array[Dictionary] = GameState.get_current_dialogue_lines()
	var in_dlg: bool = (not lines.is_empty() and GameState.story_dlg_idx < lines.size())
	_dlg_panel.visible = in_dlg
	if in_dlg:
		var cur: Dictionary = lines[GameState.story_dlg_idx]
		_dlg_speaker.text = str(cur.speaker)
		_dlg_text.text = str(cur.text)

	_mic_modal.visible = (sp == "MIC_MODAL")
	_rewind_modal.visible = (sp == "TIME_REWIND_MODAL")
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	queue_redraw()

func _draw_mini_radar() -> void:
	var rw: float = 198.0
	var rh: float = 134.0
	var rx: float = size.x - rw - 16.0
	var ry: float = 16.0
	var rc := Rect2(rx, ry, rw, rh)
	draw_rect(rc, Color(0.015, 0.022, 0.018, 0.92))
	draw_rect(rc, Color("#5b7862"), false, 2.0)

	var n2m := func(n: Vector2) -> Vector2:
		return Vector2(rx + n.x * rw, ry + n.y * rh)

	# 管道灰线
	for pe: Array in PipeMap.EDGES:
		var pts: Array[Vector2] = GameState.get_pipe_waypoints(int(pe[0]), int(pe[1]))
		var px_pts := PackedVector2Array()
		for pt: Vector2 in pts:
			px_pts.append(n2m.call(pt) as Vector2)
		draw_polyline(px_pts, Color(0.50, 0.56, 0.54, 0.85), 2.0, true)

	# 5 房间小框
	for rid: int in GameState.CCTV_ROOM_IDS:
		var rp: Vector2 = n2m.call(GameState.ROOM_RADAR_POS[rid] as Vector2) as Vector2
		draw_rect(Rect2(rp - Vector2(12, 8), Vector2(24, 16)), Color(0.10, 0.14, 0.12, 0.95))
		draw_rect(Rect2(rp - Vector2(12, 8), Vector2(24, 16)), Color(0.75, 0.82, 0.78, 0.8), false, 1.2)

	# 异常绿标（若未遇见 Lian）
	if GameState.day2_anomaly_stage >= 4 and not GameState.is_day2_pipe_repair_verified() and not GameState.lian_following_in_pipe and not GameState.lian_active:
		var ap: Vector2 = n2m.call(GameState.day2_anomaly_norm) as Vector2
		draw_arc(ap, 6.0 + sin(_clock * 7.0) * 1.5, 0.0, TAU, 16, Color("#42f578"), 1.8, true)
		draw_circle(ap, 3.0, Color("#42f578"))

	# 小车实时绿点
	var bp: Vector2 = n2m.call(GameState.robot_radar_norm) as Vector2
	draw_circle(bp, 4.5, Color("#5ee872"))
	draw_arc(bp, 7.5, 0.0, TAU, 16, Color("#98f5a6"), 1.5, true)
	draw_string(ThemeDB.fallback_font, Vector2(rx + 6, ry + rh - 6), "MINI RADAR // BOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#72c97e"))

func _draw_first_person_pipe() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#080c0a"))
	var cx: float = size.x * 0.5 - GameState.pipe_lateral * 140.0
	var cy: float = size.y * 0.48
	var end_w: float = 156.0
	var end_h: float = 114.0
	var ex0: float = cx - end_w * 0.5
	var ey0: float = cy - end_h * 0.5
	var ex1: float = cx + end_w * 0.5
	var ey1: float = cy + end_h * 0.5

	# 四面金属管道壁
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(ex1, ey0), Vector2(ex0, ey0)]), Color("#1c2421"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, size.y), Vector2(ex0, ey1), Vector2(ex1, ey1), Vector2(size.x, size.y)]), Color("#141b19"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(ex0, ey0), Vector2(ex0, ey1), Vector2(0, size.y)]), Color("#222c28"))
	draw_colored_polygon(PackedVector2Array([Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(ex1, ey1), Vector2(ex1, ey0)]), Color("#222c28"))

	# 随推进滚动的管道金属接缝环
	var scroll_off: float = fposmod(GameState.pipe_progress * 6.0, 1.0)
	for i in range(6):
		var t: float = clampf((float(i) + scroll_off) / 6.0, 0.05, 0.98)
		var p_t: float = t * t
		var x0: float = lerpf(ex0, 0.0, p_t)
		var x1: float = lerpf(ex1, size.x, p_t)
		var y0: float = lerpf(ey0, 0.0, p_t)
		var y1: float = lerpf(ey1, size.y, p_t)
		draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color(0.05, 0.08, 0.07, 0.85), false, 3.0)

	# 管道远端金属栅格出口
	draw_rect(Rect2(ex0, ey0, end_w, end_h), Color("#0d1512"))
	draw_rect(Rect2(ex0, ey0, end_w, end_h), Color("#4f6b58"), false, 3.0)
	for gx in range(1, 5):
		var lx: float = lerpf(ex0, ex1, float(gx) / 5.0)
		draw_line(Vector2(lx, ey0), Vector2(lx, ey1), Color("#26342c"), 2.5)

	var fnt: Font = ThemeDB.fallback_font
	var dst_code: String = str(Config.monitor_specs[GameState.pipe_to_room].cam_code)
	var src_code: String = str(Config.monitor_specs[GameState.pipe_from_room].cam_code)
	draw_string(fnt, Vector2(ex0 + 28, ey0 - 12), "出口 -> %s" % dst_code, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#72c97e"))
	var title := "锁定管段" if GameState.is_day2_locked_pipe(GameState.pipe_from_room, GameState.pipe_to_room) else "PIPE CAM"
	draw_string(get_theme_default_font(), Vector2(22, 34), "%s // %s → %s  (%d%%)" % [title, src_code, dst_code, int(GameState.pipe_progress * 100.0)], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#cfe0d2"))
	draw_string(fnt, Vector2(22, size.y - 24), "W 前进 · S 退回 · A/D 调整方向（驶出两端出口自动返回监控）", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#9bb0a0"))
	if GameState.is_day2_locked_pipe(GameState.pipe_from_room, GameState.pipe_to_room):
		_draw_repair_fixture(Vector2(cx, cy))
	_draw_mini_radar()

func _draw_repair_fixture(vanishing_point: Vector2) -> void:
	var p := GameState.DAY2_REPAIR_POSITION if GameState.pipe_from_room == GameState.ANOMALY_PIPE_A else 1.0 - GameState.DAY2_REPAIR_POSITION
	var distance := p - GameState.pipe_progress
	var font := get_theme_default_font()
	var center := Vector2(25.0, size.y - 83.0)
	var box := Rect2(center - Vector2(6, 24), Vector2(460, 55))
	var closed := GameState.day2_pipe_repair_stage >= GameState.PipeRepairStage.LATCHED
	var verified := GameState.is_day2_pipe_repair_verified()
	var ink := Color("#a6e6b8") if verified else Color("#e3bf83")
	if distance >= -0.11 and distance <= 0.52:
		var scale_factor := lerpf(1.0, 0.29, clampf(distance / 0.52, 0.0, 1.0))
		var at := vanishing_point + Vector2(188.0, 50.0) * scale_factor
		var plate := Rect2(at - Vector2(63, 36) * scale_factor, Vector2(126, 72) * scale_factor)
		draw_rect(plate, Color("#172320"))
		draw_rect(plate, Color("#577267"), false, 2.0)
		var hinge := at + Vector2(-37.0, 5.0) * scale_factor
		var catch_point := at + Vector2(37.0, 5.0) * scale_factor
		var tip := catch_point if closed else catch_point - Vector2(12.0, 25.0) * scale_factor
		draw_line(hinge, tip, ink, 7.0 * scale_factor, true)
		draw_circle(hinge, 5.0 * scale_factor, Color("#bac6b7"))
		draw_rect(Rect2(catch_point - Vector2(4, 8) * scale_factor, Vector2(10, 16) * scale_factor), Color("#b6c2ae"), false, 2.0)
		draw_string(font, plate.position + Vector2(8, 16) * scale_factor, "P-02", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(10, int(16 * scale_factor)), ink)
	draw_rect(box, Color(0.04, 0.07, 0.06, 0.94))
	draw_rect(box, ink, false, 1.5)
	draw_string(font, center, "P-02  /  " + GameState.get_day2_pipe_repair_status(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)
	var next := GameState.day2_pipe_repair_notice
	if verified:
		next = "接头回波正常 · 管段内仍有动静"
	elif GameState.is_at_day2_pipe_repair():
		next = "[E] " + GameState.get_day2_pipe_repair_action()
	elif next.is_empty():
		next = ("[W] 前往" if distance > 0.0 else "[S] 返回") + " P-02 接头"
	draw_string(font, center + Vector2(0, 22), next, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#c3d4c9"))

func _draw() -> void:
	var sp: String = GameState.story_phase
	if sp == "PIPE_MAD" or sp == "PIPE_DLG_1" or sp == "MIC_MODAL" or sp == "PIPE_DLG_2" or sp == "SHAKE_MAD" or sp == "PIPE_DLG_3":
		# 静止系 MAD：鱼眼镜头特写（PIPE_MAD 急推进 + 闪白，随后定格最后一帧；SHAKE_MAD 剧烈拍打摇晃）
		draw_rect(Rect2(Vector2.ZERO, size), Color("#050706"))
		if _lian_peep_tex != null:
			var sc: float = 1.0
			var off := Vector2.ZERO
			if sp == "PIPE_MAD":
				var p: float = clampf(1.0 - GameState.story_mad_timer / 1.85, 0.0, 1.0)
				# 静止系 MAD 节拍式缩放定格
				sc = lerpf(1.42, 1.0, p * p)
				off = Vector2(sin(_clock * 42.0), cos(_clock * 38.0)) * (14.0 * (1.0 - p))
			elif sp == "SHAKE_MAD":
				sc = 1.12 + absf(sin(_clock * 28.0)) * 0.08
				off = Vector2(sin(_clock * 55.0) * 24.0, cos(_clock * 62.0) * 18.0)
			if GameState.reduced_effects:
				sc = 1.04
				off = Vector2.ZERO
			var dst_sz: Vector2 = size * sc
			var dst_pos: Vector2 = (size - dst_sz) * 0.5 + off
			draw_texture_rect(_lian_peep_tex, Rect2(dst_pos, dst_sz), false)
			if sp == "PIPE_MAD" and GameState.story_mad_timer > 1.55 and not GameState.reduced_effects:
				draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.98, 0.96, (GameState.story_mad_timer - 1.55) / 0.30))
			if sp == "SHAKE_MAD" and not GameState.reduced_effects:
				# 静止系 MAD 漫画冲击速度线
				for k in range(16):
					var a: float = float(k) / 16.0 * TAU + _clock * 2.0
					var c := size * 0.5
					draw_line(c + Vector2(cos(a), sin(a)) * 220.0, c + Vector2(cos(a), sin(a)) * 490.0, Color(0.95, 0.92, 0.80, 0.48), 3.0, true)
		_draw_mini_radar()
	elif sp == "SHADOW_CRAWL_MAD":
		# 静止系 MAD：使用当前真实房间监控场景，镜头节拍式推向该房通风管道，小黑无声探出（无吓人音效）
		draw_rect(Rect2(Vector2.ZERO, size), Color("#050807"))
		var p2: float = clampf(1.0 - GameState.story_mad_timer / 2.15, 0.0, 1.0)
		# 静止系 MAD 三段定格推进（0.0 -> 0.4 -> 0.75 -> 1.0）
		var step_p: float = 0.0 if p2 < 0.28 else (0.45 if p2 < 0.62 else 1.0)
		var sc2: float = lerpf(1.08, 1.16, p2) if GameState.reduced_effects else lerpf(1.08, 1.52, step_p)
		var vp_n: Vector2 = GameState.get_room_vent_pos(GameState.story_room_id)
		var frame: Array = VentCovers.FRAMES[GameState.story_room_id]
		var focus_px: Vector2 = (frame[0] + frame[2]) * 0.5
		var dsz: Vector2 = size * sc2
		var raw_pos: Vector2 = size * 0.5 - focus_px * sc2
		var bg_pos := Vector2(clampf(raw_pos.x, size.x - dsz.x, 0.0), clampf(raw_pos.y, size.y - dsz.y, 0.0))
		if _room_bg_texs.has(GameState.story_room_id):
			draw_texture_rect(_room_bg_texs[GameState.story_room_id] as Texture2D, Rect2(bg_pos, dsz), false)
		draw_set_transform(bg_pos, 0.0, Vector2.ONE * sc2)
		GameState.vent_covers.draw_room(self, GameState.story_room_id)
		draw_set_transform(Vector2.ZERO)
		# 在真实房间通风口位置绘制小黑分镜式探身爬出
		var vent_scr: Vector2 = bg_pos + focus_px * sc2
		var emerge: float = lerpf(0.25, 1.0, step_p)
		var dir_x: float = 1.0 if vp_n.x < 0.5 else -1.0
		var sh_col := Color(0.02, 0.026, 0.024, 0.98)
		var head_p: Vector2 = vent_scr + Vector2(dir_x * 58.0 * emerge, -18.0 * emerge)
		var sh_p: Vector2 = vent_scr + Vector2(dir_x * 26.0 * emerge, 14.0 * emerge)
		var arm_p: Vector2 = vent_scr + Vector2(dir_x * 112.0 * emerge, 78.0 * emerge)
		draw_line(vent_scr, sh_p, sh_col, 24.0, true)
		draw_line(sh_p, head_p, sh_col, 14.0, true)
		draw_line(sh_p, arm_p, sh_col, 10.0, true)
		draw_circle(head_p, 20.0, sh_col)
		draw_circle(head_p + Vector2(-5.5, -2.0), 3.0, Color(0.92, 0.96, 0.94, 0.92))
		draw_circle(head_p + Vector2(5.5, -2.0), 3.0, Color(0.92, 0.96, 0.94, 0.92))
		# 静止系 MAD 简约黑边电影画幅
		draw_rect(Rect2(0, 0, size.x, 42), Color(0.02, 0.02, 0.02, 0.92))
		draw_rect(Rect2(0, size.y - 42, size.x, 42), Color(0.02, 0.02, 0.02, 0.92))
	elif sp == "LIAN_CAUGHT_MAD" or sp == "TIME_REWIND_MODAL":
		# 无声静止系 MAD：小黑触碰到 Lian 瞬间的三段冲击定格分镜，随后定格最后一帧弹出时间重塑
		draw_rect(Rect2(Vector2.ZERO, size), Color("#050304"))
		var p3: float = 1.0 if sp == "TIME_REWIND_MODAL" else clampf(1.0 - GameState.story_mad_timer / 1.45, 0.0, 1.0)
		var step3: float = 0.0 if p3 < 0.30 else (0.55 if p3 < 0.65 else 1.0)
		var sc3: float = lerpf(1.12, 1.56, step3)
		var lp_n: Vector2 = GameState.lian_pos
		var fpx := Vector2(lerpf(size.x * 0.20, size.x * 0.80, lp_n.x), lerpf(size.y * 0.56, size.y * 0.78, (lp_n.y - 0.30) / 0.54))
		var dsz3: Vector2 = size * sc3
		var rp3: Vector2 = size * 0.5 - fpx * sc3
		var bp3 := Vector2(clampf(rp3.x, size.x - dsz3.x, 0.0), clampf(rp3.y, size.y - dsz3.y, 0.0))
		if _room_bg_texs.has(GameState.lian_room_id):
			draw_texture_rect(_room_bg_texs[GameState.lian_room_id] as Texture2D, Rect2(bp3, dsz3), false)
		# 高对比度静止系 MAD 暗红遮罩 + 冲击黑边 + 迫近黑影剪影
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.18, 0.02, 0.03, lerpf(0.22, 0.54, step3)))
		var c_pt: Vector2 = bp3 + fpx * sc3
		var reach: float = lerpf(72.0, 10.0, step3)
		draw_circle(c_pt + Vector2(reach, -42.0), 34.0, Color(0.02, 0.02, 0.02, 0.96))
		draw_line(c_pt + Vector2(reach + 14.0, -10.0), c_pt + Vector2(-12.0, -6.0), Color(0.02, 0.02, 0.02, 0.96), 16.0, true)
		draw_circle(c_pt + Vector2(reach - 8.0, -46.0), 4.0, Color(0.95, 0.96, 0.94, 0.95))
		draw_circle(c_pt + Vector2(reach + 8.0, -46.0), 4.0, Color(0.95, 0.96, 0.94, 0.95))
		if sp == "LIAN_CAUGHT_MAD" and (absf(p3 - 0.30) < 0.05 or absf(p3 - 0.65) < 0.05):
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.94, 0.92, 0.92, 0.45))
		draw_rect(Rect2(0, 0, size.x, 48), Color(0.02, 0.01, 0.01, 0.94))
		draw_rect(Rect2(0, size.y - 48, size.x, 48), Color(0.02, 0.01, 0.01, 0.94))
	elif sp == "BATTERY_SWAP_ANIM":
		# 手书形式更换电池演出：底层实时同步当前真实房间监控场景，上层叠加抠图透明手书前景
		draw_rect(Rect2(Vector2.ZERO, size), Color("#050807"))
		if _room_bg_texs.has(GameState.story_room_id):
			draw_texture_rect(_room_bg_texs[GameState.story_room_id] as Texture2D, Rect2(Vector2.ZERO, size), false, Color(0.86, 0.90, 0.88, 1.0))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.05, 0.24))
		var active_tex: Texture2D = _swap_tex_1 if GameState.story_dlg_idx <= 1 else _swap_tex_2
		if active_tex != null:
			var sc_sw: float = 0.88 + sin(_clock * 1.5) * 0.014
			var dsz_sw: Vector2 = size * sc_sw
			var dpos_sw: Vector2 = Vector2((size.x - dsz_sw.x) * 0.5 + sin(_clock * 0.9) * 5.0, (size.y - dsz_sw.y) * 0.34 + cos(_clock * 1.1) * 3.0)
			draw_texture_rect(active_tex, Rect2(dpos_sw, dsz_sw), false)
		draw_rect(Rect2(0, 0, size.x, 40), Color(0.03, 0.04, 0.035, 0.86))
		var fnt_sw: Font = ThemeDB.fallback_font
		draw_string(fnt_sw, Vector2(22, 26), "HAND-DRAWN ANIMATIC // 更换电池与重逢", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f2c88c"))
	elif sp == "DOMAIN_EXPAND_MAD":
		# 领域展开前置气场分镜
		draw_rect(Rect2(Vector2.ZERO, size), Color("#050406"))
		if _room_bg_texs.has(GameState.story_room_id):
			draw_texture_rect(_room_bg_texs[GameState.story_room_id] as Texture2D, Rect2(Vector2.ZERO, size), false, Color(0.45, 0.35, 0.40, 1.0))
		var c_dm := size * 0.5
		for r_i in range(1, 7):
			var rad: float = fmod(_clock * 220.0 + float(r_i) * 85.0, 520.0)
			draw_arc(c_dm, rad, 0.0, TAU, 36, Color(0.95, 0.28, 0.30, 0.42 * (1.0 - rad / 520.0)), 2.5, true)
		for k_i in range(20):
			var ang: float = float(k_i) / 20.0 * TAU + _clock * 0.8
			draw_line(c_dm + Vector2(cos(ang), sin(ang)) * 120.0, c_dm + Vector2(cos(ang), sin(ang)) * 520.0, Color(0.45, 0.95, 0.65, 0.30), 2.0, true)
		draw_rect(Rect2(0, 0, size.x, 44), Color(0.02, 0.01, 0.02, 0.94))
		var fnt_dm: Font = ThemeDB.fallback_font
		draw_string(fnt_dm, Vector2(0, 30), "WARNING // 领域展开启动中", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 18, Color("#ff6868"))
	elif GameState.pipe_mode_active:
		_draw_first_person_pipe()
