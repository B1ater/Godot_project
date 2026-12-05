extends MonitorScreenUI

var _cctv_feed_rect: TextureRect
var _cctv_entity_layer: Control
var _cctv_overlay: Control
var _cctv_time_label: Label
var _cctv_zoom_label: Label
var _rover_follow_btn: Button
var _cctv_power_box_btn: Button
var _wiring_ui: WiringMiniGameUI
var _cam01_unlit_tex: Texture2D
var _cam01_lit_tex: Texture2D
var _cctv_cabinet_btn: Button
var _vent_ui: VentSealUI
var _screw_ui: ScrewCalibrationUI
var _note_ui: NoteInspectUI
var _pipe_story_ui: PipeStoryUI
var _battle_ui: BattleOverlayUI
var _danmaku_ui: DanmakuBattleUI
var _battery_tex: Texture2D

func get_selected_text() -> String:
	if _note_ui != null and _note_ui.visible:
		return _note_ui.get_selected_text()
	return ""

func _build_app() -> void:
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
	_online_overlay = _cctv_overlay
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

	_rover_follow_btn = Button.new()
	_rover_follow_btn.name = "RoverFollow"
	_rover_follow_btn.position = Vector2(26.0, size.y - 94.0)
	_rover_follow_btn.custom_minimum_size = Vector2(260, 36)
	_rover_follow_btn.focus_mode = Control.FOCUS_NONE
	_rover_follow_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_rover_follow_btn.add_theme_font_size_override("font_size", 17)
	VisualStyle.style_chip(_rover_follow_btn, Color("#17271e"), Color("#a6edbe"))
	_rover_follow_btn.pressed.connect(func(): GameState.request_rover_follow(int(spec.id)))
	_rover_follow_btn.hide()
	_cctv_overlay.add_child(_rover_follow_btn)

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

	_vent_ui = VentSealUI.new()
	_vent_ui.setup(size)
	add_child(_vent_ui)

	_note_ui = NoteInspectUI.new()
	_note_ui.setup(size)
	add_child(_note_ui)

	_pipe_story_ui = PipeStoryUI.new()
	_pipe_story_ui.setup(size)
	add_child(_pipe_story_ui)

	_battle_ui = BattleOverlayUI.new()
	_battle_ui.setup(size)
	add_child(_battle_ui)

	if ResourceLoader.exists("res://assets/textures/battery_closeup.png"):
		_battery_tex = load("res://assets/textures/battery_closeup.png")

	_danmaku_ui = DanmakuBattleUI.new()
	_danmaku_ui.setup(size)
	add_child(_danmaku_ui)
	GameState.danmaku_cleave_requested.connect(func():
		if _danmaku_ui != null and _danmaku_ui.visible:
			_danmaku_ui.trigger_cleave_if_ready()
	)

func _refresh_app(_is_focused: bool) -> void:
	var mon_id := int(spec.id)
	var hide_overlay := false
	if _vent_ui != null:
		_vent_ui.sync(mon_id)
		if _vent_ui.visible:
			hide_overlay = true
	if _note_ui != null:
		var want_note: bool = (GameState.note_inspect_active and mon_id == GameState.day2_note_room_id and GameState.desk_power_phase == "ONLINE")
		_note_ui.visible = want_note
		if want_note:
			hide_overlay = true
	if _pipe_story_ui != null:
		_pipe_story_ui.sync_state(mon_id)
		if _pipe_story_ui.visible and (GameState.pipe_mode_active or GameState.story_phase == "SHADOW_CRAWL_MAD" or GameState.story_phase == "BATTERY_SWAP_ANIM" or GameState.story_phase == "DOMAIN_EXPAND_MAD"):
			hide_overlay = true
	if _battle_ui != null:
		_battle_ui.sync_state(mon_id)
		if _battle_ui.visible:
			hide_overlay = true
	if _danmaku_ui != null:
		_danmaku_ui.sync_state(mon_id)
		if _danmaku_ui.visible:
			hide_overlay = true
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
			if want_mg:
				hide_overlay = true
	elif mon_id == 3:
		if _cctv_cabinet_btn != null:
			_cctv_cabinet_btn.visible = (GameState.robot_powered and not GameState.cam04_screw_repaired and GameState.robot_near_interactable == "cam04_cabinet" and not GameState.screw_minigame_active)
		if _screw_ui != null:
			var want_sc: bool = GameState.screw_minigame_active and GameState.desk_power_phase == "ONLINE"
			if want_sc and not _screw_ui.visible:
				_screw_ui.reset_puzzle()
			_screw_ui.visible = want_sc
			if want_sc:
				hide_overlay = true
	if _cctv_overlay != null:
		_cctv_overlay.visible = _app_root.visible and not hide_overlay

func _update_app() -> void:
	if _vent_ui != null and _vent_ui.visible and _cctv_overlay != null:
		_cctv_overlay.hide()
	if _rover_follow_btn != null:
		var target := GameState.get_rover_follow_target(int(spec.id))
		_rover_follow_btn.visible = target >= 0
		if target >= 0:
			_rover_follow_btn.text = "跟随小车至 %s  [F3]" % str(Config.monitor_specs[target].cam_code)
	if not _app_root.visible:
		return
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

func _draw_cctv_robot(mon_id: int) -> void:
	var rp: Vector2 = GameState.robot_pos
	var depth: float = clampf(rp.y, 0.34, 0.86)
	var sf: float = lerpf(0.62, 1.18, (depth - 0.34) / 0.52)
	var fx: float = lerpf(size.x * 0.16, size.x * 0.84, rp.x)
	var fy: float = lerpf(size.y * 0.66, size.y * 0.93, (depth - 0.34) / 0.52)
	var passage := GameState.robot_passage
	var in_door := passage.includes(mon_id)
	var dir := GameState.robot_facing
	if in_door:
		var pose := passage.screen_pose(mon_id, Vector2(fx, fy), sf, Vector2(112, 108))
		fx = pose.x
		fy = pose.y
		sf = pose.z
		var direction := RoomPassage.side(mon_id, passage.other(mon_id)).x
		if direction != 0.0:
			dir = direction if mon_id == passage.from_room else -direction
	var on: bool = GameState.robot_powered
	var hop: float = absf(sin(_clock * 10.5)) * 18.0 * sf if GameState.celebrate_hop_active else 0.0
	var bob: float = (sin(_clock * 4.5) * 1.4 * sf if on else 0.0) + hop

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
	if not in_door:
		_draw_robot_bubble(Vector2(fx, tower_rc.position.y), sf)

func _draw_cctv_shadow(mon_id: int, vent_progress: float) -> void:
	var exiting: bool = vent_progress >= 0.0 and mon_id == GameState.entity_target_room_id
	var rpos: Vector2 = GameState.get_entity_pipe_exit_pos(mon_id) if exiting else GameState.entity_room_pos
	var depth: float = clampf(rpos.y, 0.25, 0.82)
	var scale_f: float = lerpf(0.62, 1.32, (depth - 0.25) / 0.57)
	var foot_x: float = lerpf(size.x * 0.24, size.x * 0.76, rpos.x)
	var foot_y: float = lerpf(size.y * 0.68, size.y * 0.92, (depth - 0.25) / 0.57)
	var alpha := 1.0
	var posture := Vector2.ONE
	var pivot := Vector2.ZERO
	if vent_progress >= 0.0:
		var frame: Array = VentCovers.FRAMES[mon_id]
		var sill: Vector2 = (frame[2] + frame[3]) * 0.5 - Vector2(0, 4)
		var at_vent := smoothstep(0.0, 0.94, vent_progress)
		var crouch := smoothstep(0.40, 0.92, vent_progress)
		alpha = 1.0 - smoothstep(0.64, 0.94, vent_progress)
		if exiting:
			at_vent = 1.0 - smoothstep(0.12, 1.0, vent_progress)
			crouch = 1.0 - smoothstep(0.20, 0.86, vent_progress)
			alpha = smoothstep(0.04, 0.35, vent_progress)
		foot_x = lerpf(foot_x, sill.x, at_vent)
		foot_y = lerpf(foot_y, sill.y, at_vent)
		var foot := Vector2(foot_x, foot_y)
		posture = Vector2(lerpf(1.0, 0.68, crouch), lerpf(1.0, 0.22, crouch))
		pivot = foot - foot * posture
		_cctv_entity_layer.draw_set_transform(pivot, 0.0, posture)

	var is_walking: bool = GameState.entity_behavior == "WANDER" or vent_progress >= 0.0
	var wp: float = GameState.entity_walk_phase
	var is_fleeing: bool = (GameState.entity_behavior == "FLEE")
	var hop_p: float = clampf(GameState.entity_hop_timer / 0.42, 0.0, 1.0)
	var hop_y: float = sin(hop_p * PI) * 28.0 * scale_f
	var bob: float = (absf(sin(wp)) * 6.0 * scale_f if (is_walking or is_fleeing) else sin(_clock * 1.4) * 1.5 * scale_f) + hop_y
	var leg_swing: float = sin(wp) * 16.0 * scale_f if is_walking else 0.0
	var arm_swing: float = -sin(wp) * 14.0 * scale_f if is_walking else sin(_clock * 0.9) * 2.5 * scale_f
	var head_tilt: float = sin(_clock * 0.65) * 4.5 * scale_f if not is_walking else 0.0

	var body_col := Color(0.025, 0.032, 0.030, 0.96 * alpha)
	var edge_col := Color(0.07, 0.095, 0.088, 0.55 * alpha)
	var h_total: float = 225.0 * scale_f

	_cctv_entity_layer.draw_circle(Vector2(foot_x, foot_y + 2.0), 26.0 * scale_f, Color(0.01, 0.015, 0.014, 0.45 * alpha))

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
	if vent_progress >= 0.0 and not exiting and GameState.vent_covers.held(mon_id):
		var plate := GameState.vent_covers.plate_points(mon_id)
		r_hand = ((plate[1] + plate[2]) * 0.5 - pivot) / posture
	_cctv_entity_layer.draw_line(l_sh, l_hand, body_col, 5.2 * scale_f, true)
	_cctv_entity_layer.draw_line(r_sh, r_hand, body_col, 5.2 * scale_f, true)

	_cctv_entity_layer.draw_line(shoulder, head, body_col, 5.5 * scale_f, true)
	_cctv_entity_layer.draw_circle(head, 12.5 * scale_f, body_col)
	_cctv_entity_layer.draw_circle(head + Vector2(-3.8 * scale_f, -1.0 * scale_f), 1.8 * scale_f, Color(0.86, 0.94, 0.90, 0.72 * alpha))
	_cctv_entity_layer.draw_circle(head + Vector2(3.8 * scale_f, -1.0 * scale_f), 1.8 * scale_f, Color(0.86, 0.94, 0.90, 0.72 * alpha))
	if vent_progress >= 0.0:
		_cctv_entity_layer.draw_set_transform(Vector2.ZERO)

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

func _draw_sliding_passage(frame: Array, openness: float, edge: Color) -> void:
	if openness <= 0.0:
		return
	var top_l: Vector2 = frame[0]
	var top_r: Vector2 = frame[1]
	var bottom_r: Vector2 = frame[2]
	var bottom_l: Vector2 = frame[3]
	var corners := PackedVector2Array(frame)
	_cctv_entity_layer.draw_colored_polygon(corners, Color("#080e0d"))
	var center := (top_l + top_r + bottom_l + bottom_r) * 0.25
	var recess := PackedVector2Array()
	for corner in corners:
		recess.append(corner.lerp(center, 0.34))
	_cctv_entity_layer.draw_colored_polygon(recess, Color("#111c19"))
	_cctv_entity_layer.draw_line(bottom_l, bottom_r, edge.darkened(0.45), 2.0, true)

	# 用监控底图上的原门板取样，让两片门板向各自门框内滑。
	var clip := openness * 0.5
	var left_panel := PackedVector2Array([top_l, top_l.lerp(top_r, 0.5 - clip), bottom_l.lerp(bottom_r, 0.5 - clip), bottom_l])
	var right_panel := PackedVector2Array([top_l.lerp(top_r, 0.5 + clip), top_r, bottom_r, bottom_l.lerp(bottom_r, 0.5 + clip)])
	var left_uv := PackedVector2Array([top_l.lerp(top_r, clip) / size, top_l.lerp(top_r, 0.5) / size, bottom_l.lerp(bottom_r, 0.5) / size, bottom_l.lerp(bottom_r, clip) / size])
	var right_uv := PackedVector2Array([top_l.lerp(top_r, 0.5) / size, top_l.lerp(top_r, 1.0 - clip) / size, bottom_l.lerp(bottom_r, 1.0 - clip) / size, bottom_l.lerp(bottom_r, 0.5) / size])
	if openness < 0.99:
		var tint := PackedColorArray([_cctv_feed_rect.modulate])
		_cctv_entity_layer.draw_polygon(left_panel, tint, left_uv, _cctv_feed_rect.texture)
		_cctv_entity_layer.draw_polygon(right_panel, tint, right_uv, _cctv_feed_rect.texture)
	_cctv_entity_layer.draw_line(left_panel[1], left_panel[2], edge, 2.0, true)
	_cctv_entity_layer.draw_line(right_panel[0], right_panel[3], edge, 2.0, true)

func _draw_door_passage(mon_id: int, passage: RoomPassage) -> void:
	if passage.includes(mon_id):
		_draw_sliding_passage(RoomPassage.FRAMES[mon_id][passage.other(mon_id)], passage.openness(mon_id), Color("#527c61"))

func _draw_door_shadow(mon_id: int, passage: RoomPassage) -> void:
	if not passage.includes(mon_id):
		return
	# 门洞深处的阴影遮住最后半步，两侧摄像头在角色完全走入门内时交接。
	var shade := smoothstep(0.68, 0.99, passage.depth(mon_id))
	if shade > 0.0:
		var frame := PackedVector2Array(RoomPassage.FRAMES[mon_id][passage.other(mon_id)])
		_cctv_entity_layer.draw_colored_polygon(frame, Color(0.032, 0.056, 0.051, shade))

func _draw_room_pipe_glow(mon_id: int) -> void:
	if mon_id != GameState.robot_room_id: return
	var interact := GameState.robot_near_interactable
	if interact != "vent_repair" and interact != "room_pipe": return
	var frame: Array = VentCovers.FRAMES[mon_id]
	var rc := Rect2(frame[0], Vector2.ZERO)
	for corner: Vector2 in frame:
		rc = rc.expand(corner)
	var vx := rc.get_center().x
	var pulse: float = 0.65 + 0.35 * sin(_clock * 7.0)
	_cctv_entity_layer.draw_rect(rc.grow(5.0), Color(1.0, 0.56, 0.14, 0.32 * pulse), false, 5.5)
	_cctv_entity_layer.draw_rect(rc, Color(1.0, 0.68, 0.22, 0.96 * pulse), false, 2.8)
	var fnt: Font = ThemeDB.fallback_font
	var hint := "[E] 加固挡板" if interact == "vent_repair" else "[E] 进入管道"
	if interact == "vent_repair" and GameState.day2_pipe_task_added and not GameState.lian_has_terminal:
		hint += "　[Shift+E] 进入"
	var w := fnt.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20.0
	var tag := Rect2(clampf(vx - w * 0.5, 4, size.x - w - 4), rc.position.y - 29, w, 24)
	_cctv_entity_layer.draw_rect(tag, Color("#241c11"))
	_cctv_entity_layer.draw_rect(tag, Color("#ff9a2e"), false, 1.5)
	_cctv_entity_layer.draw_string(fnt, tag.position + Vector2(10, 17), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffbe6b"))

func _draw_cctv_lian() -> void:
	var lp: Vector2 = GameState.lian_pos
	var depth: float = clampf(lp.y, 0.30, 0.84)
	var sf: float = lerpf(0.60, 1.24, (depth - 0.30) / 0.54)
	var fx: float = lerpf(size.x * 0.20, size.x * 0.80, lp.x)
	var fy: float = lerpf(size.y * 0.66, size.y * 0.92, (depth - 0.30) / 0.54)
	var passage := GameState.lian_passage
	var mon_id: int = int(spec.id)
	if passage.includes(mon_id):
		var pose := passage.screen_pose(mon_id, Vector2(fx, fy), sf, Vector2(64, 180))
		fx = pose.x
		fy = pose.y
		sf = pose.z
	var stride := sin(GameState.lian_walk_phase) * 9.0 * sf if GameState.lian_walking else 0.0
	var lhop: float = absf(sin(_clock * 11.2 + 0.8)) * 20.0 * sf if GameState.celebrate_hop_active else 0.0
	var bob: float = (absf(stride) * 0.38 if GameState.lian_walking else sin(_clock * 2.2) * 1.6 * sf) + lhop
	var h_tot: float = 178.0 * sf

	_cctv_entity_layer.draw_circle(Vector2(fx, fy + 2.0), 22.0 * sf, Color(0.01, 0.015, 0.014, 0.45))
	# 双腿
	_cctv_entity_layer.draw_line(Vector2(fx - 6.0 * sf, fy - h_tot * 0.38 - bob), Vector2(fx - 7.0 * sf - stride, fy), Color("#1e2226"), 6.0 * sf, true)
	_cctv_entity_layer.draw_line(Vector2(fx + 6.0 * sf, fy - h_tot * 0.38 - bob), Vector2(fx + 7.0 * sf + stride, fy), Color("#1e2226"), 6.0 * sf, true)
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

func _draw_cam07_battery_box() -> void:
	var bp: Vector2 = GameState.CAM07_BATTERY_POS
	var bx: float = lerpf(size.x * 0.16, size.x * 0.84, bp.x)
	var by: float = lerpf(size.y * 0.66, size.y * 0.93, (bp.y - 0.34) / 0.52)
	var rc := Rect2(bx - 28.0, by - 36.0, 56.0, 38.0)
	var near: bool = (GameState.robot_powered and not GameState.robot_took_battery and GameState.robot_near_interactable == "cam07_battery")
	if near:
		var pulse: float = 0.55 + 0.45 * sin(_clock * 7.0)
		_cctv_entity_layer.draw_rect(rc.grow(5.0), Color(0.96, 0.62, 0.18, 0.26 * pulse))
		_cctv_entity_layer.draw_rect(rc.grow(3.0), Color(0.98, 0.68, 0.24, 0.92), false, 2.5)
	_cctv_entity_layer.draw_rect(rc, Color("#3a4432"))
	_cctv_entity_layer.draw_rect(Rect2(rc.position.x, rc.position.y, rc.size.x, 10.0), Color("#4e5a42"))
	_cctv_entity_layer.draw_rect(rc, Color("#0d120e"), false, 2.0)
	# Yellow hazard stripes + battery icon
	_cctv_entity_layer.draw_rect(Rect2(rc.position.x + 8.0, rc.position.y + 15.0, 14.0, 16.0), Color("#d49e35"))
	_cctv_entity_layer.draw_rect(Rect2(rc.position.x + 26.0, rc.position.y + 15.0, 14.0, 16.0), Color("#d49e35"))
	_cctv_entity_layer.draw_rect(Rect2(rc.position.x + 12.0, rc.position.y + 12.0, 6.0, 3.0), Color("#f2e4b0"))
	_cctv_entity_layer.draw_rect(Rect2(rc.position.x + 30.0, rc.position.y + 12.0, 6.0, 3.0), Color("#f2e4b0"))
	if near:
		var fnt: Font = ThemeDB.fallback_font
		_cctv_entity_layer.draw_string(fnt, Vector2(bx - 52.0, by - 46.0), "[E] 拿取备用电池", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ffbe6b"))

func _draw_cctv_entity() -> void:
	var mon_id: int = int(spec.id)
	var vent_progress: float = GameState.get_entity_pipe_at_vent(mon_id)
	_draw_door_passage(mon_id, GameState.robot_passage)
	_draw_door_passage(mon_id, GameState.lian_passage)
	GameState.vent_covers.draw_room(_cctv_entity_layer, mon_id)
	if mon_id == 0:
		_draw_m01_power_box()
	elif mon_id == 3:
		_draw_cam04_cabinet()
	elif mon_id == 6:
		_draw_cam07_battery_box()
	if mon_id == GameState.DAY1_VENT_ROOM and GameState.get_day1_vent_stage() == GameState.Day1VentStage.REPORTED:
		var frame := PackedVector2Array(VentCovers.FRAMES[mon_id])
		frame.append(frame[0])
		_cctv_entity_layer.draw_polyline(frame, Color("#f1bd72"), 2.8, true)
	_draw_room_pipe_glow(mon_id)
	_draw_pipe_endpoint_landmark(mon_id)
	if GameState.day2_note_dropped and not GameState.day2_note_inspected and mon_id == GameState.day2_note_room_id:
		_draw_dropped_note()

	var actors: Array[Dictionary] = []
	if mon_id == GameState.robot_room_id and not GameState.pipe_mode_active:
		actors.append({ "kind": "bot", "y": GameState.robot_pos.y })
	if GameState.lian_active and mon_id == GameState.lian_room_id:
		actors.append({ "kind": "lian", "y": GameState.lian_pos.y })
	if GameState.is_entity_visible_in_room(mon_id):
		var shadow_y: float = GameState.get_entity_pipe_exit_pos(mon_id).y if vent_progress >= 0.0 and mon_id == GameState.entity_target_room_id else GameState.entity_room_pos.y
		actors.append({ "kind": "shadow", "y": shadow_y })
	actors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.y) < float(b.y))
	for act: Dictionary in actors:
		var k: String = str(act.kind)
		if k == "bot":
			_draw_cctv_robot(mon_id)
			_draw_door_shadow(mon_id, GameState.robot_passage)
		elif k == "lian":
			_draw_cctv_lian()
			_draw_door_shadow(mon_id, GameState.lian_passage)
		elif k == "shadow":
			_draw_cctv_shadow(mon_id, vent_progress)

func _draw_cctv_fx() -> void:
	if GameState.jumpscare_timer > 0.0:
		var intensity: float = clampf(GameState.jumpscare_timer / 1.15, 0.0, 1.0)
		var jitter_x: float = 0.0 if GameState.reduced_effects else sin(_clock * 95.0) * 18.0 * intensity
		var jitter_y: float = 0.0 if GameState.reduced_effects else cos(_clock * 112.0) * 14.0 * intensity
		var fc := Vector2(size.x * 0.5 + jitter_x, size.y * 0.52 + jitter_y)

		_cctv_overlay.draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.01, 0.01, 0.62 * intensity))
		_cctv_overlay.draw_circle(fc + Vector2(0, 220), 260.0, Color(0.01, 0.01, 0.01, 0.96))
		_cctv_overlay.draw_circle(fc + Vector2(0, -18), 162.0, Color(0.01, 0.01, 0.01, 0.98))
		_cctv_overlay.draw_circle(fc + Vector2(-56, -42), 18.0, Color(0.95, 0.96, 0.94, 0.95 * intensity))
		_cctv_overlay.draw_circle(fc + Vector2(56, -42), 18.0, Color(0.95, 0.96, 0.94, 0.95 * intensity))
		_cctv_overlay.draw_circle(fc + Vector2(-56, -42), 5.0, Color(0.02, 0.02, 0.02, 1.0))
		_cctv_overlay.draw_circle(fc + Vector2(56, -42), 5.0, Color(0.02, 0.02, 0.02, 1.0))
		_cctv_overlay.draw_rect(Rect2(fc.x - 42, fc.y + 24, 84, 96), Color(0.0, 0.0, 0.0, 0.98))
		for s in range(0 if GameState.reduced_effects else 9):
			var sy: float = fmod(_clock * 420.0 + float(s) * 67.0, size.y)
			_cctv_overlay.draw_rect(Rect2(0, sy, size.x, 7.0), Color(0.92, 0.14, 0.14, 0.35 * intensity))
		return

	var rec_on: bool = GameState.reduced_effects or fmod(_clock, 1.2) < 0.75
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

	_draw_day1_vent_header(int(spec.id))
	_draw_day2_camera_status(int(spec.id))

	if GameState.battery_closeup_timer > 0.0 and int(spec.id) == GameState.battery_closeup_room_id:
		var elapsed: float = 2.8 - GameState.battery_closeup_timer
		var alpha: float = clampf(minf(GameState.battery_closeup_timer / 0.45, elapsed / 0.22), 0.0, 1.0)
		var pop_sc: float = lerpf(0.84, 1.04, clampf(elapsed / 0.35, 0.0, 1.0))
		var float_y: float = sin(elapsed * 4.2) * 5.0 - clampf(elapsed * 8.0, 0.0, 14.0)
		# 透明背景直接叠加在实时 CAM-07 监控场景之上，保留房间底图完整可见
		_cctv_overlay.draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.015, 0.24 * alpha))
		var img_sz := Vector2(360.0, 270.0) * pop_sc
		var img_p := (size - img_sz) * 0.5 + Vector2(0.0, float_y - 12.0)
		if _battery_tex != null:
			_cctv_overlay.draw_texture_rect(_battery_tex, Rect2(img_p, img_sz), false, Color(1.0, 1.0, 1.0, alpha))
		_cctv_overlay.draw_string(ThemeDB.fallback_font, Vector2(0.0, img_p.y + img_sz.y + 18.0), "已取得：备用工业电池 ×1", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 20, Color(0.96, 0.90, 0.66, alpha))
	elif GameState.battery_mini_popup_timer > 0.0 and int(spec.id) == 6:
		var mrc := Rect2(size.x - 310.0, 60.0, 290.0, 48.0)
		_cctv_overlay.draw_rect(mrc, Color(0.05, 0.09, 0.07, 0.92))
		_cctv_overlay.draw_rect(mrc, Color("#f2b65a"), false, 2.0)
		_cctv_overlay.draw_string(ThemeDB.fallback_font, mrc.position + Vector2(14.0, 30.0), "已获得：备用工业电池 ×1", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f5e2b2"))

func _draw_pipe_endpoint_landmark(mon_id: int) -> void:
	if GameState.current_day != 2 or not GameState.day2_pipe_task_added or mon_id not in [GameState.ANOMALY_PIPE_A, GameState.ANOMALY_PIPE_B]:
		return
	var at := GameState.get_room_vent_pos(mon_id) * size + Vector2(43, -34)
	var north := mon_id == GameState.ANOMALY_PIPE_A
	var plate := Rect2(at, Vector2(125, 27))
	var ink := Color("#c1aa7e") if north else Color("#87b4af")
	_cctv_entity_layer.draw_rect(plate, Color(0.05, 0.08, 0.08, 0.90))
	_cctv_entity_layer.draw_rect(plate, ink, false, 1.0)
	if north:
		for i in range(3):
			_cctv_entity_layer.draw_line(at + Vector2(6 + i * 6, 20), at + Vector2(12 + i * 6, 7), ink, 2.0, true)
	else:
		_cctv_entity_layer.draw_circle(at + Vector2(15, 13), 6.0, ink, false, 2.0, true)
		_cctv_entity_layer.draw_line(at + Vector2(9, 13), at + Vector2(21, 13), ink, 2.0)
	_cctv_entity_layer.draw_string(get_theme_default_font(), at + Vector2(32, 18), "01 / NORTH" if north else "02 / AIRLOCK", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)

func _draw_day2_camera_status(mon_id: int) -> void:
	var lines := GameState.get_day2_cctv_comparison(mon_id)
	if GameState.lian_passage.includes(mon_id):
		var crossing := GameState.get_lian_crossing_caption()
		if not crossing.is_empty():
			lines = PackedStringArray(["LIAN · 通过门禁", crossing])
	if lines.is_empty():
		return
	var kind := "info" if lines[0].begins_with("LIAN") else ("complete" if lines[0] == "P-02 · 已复测" else "pending")
	_draw_camera_state_card(lines[0], lines[1], kind, 540.0)

func seal_next_vent_side() -> void:
	if _vent_ui != null:
		_vent_ui.paint_next_side()

func _draw_day1_vent_header(mon_id: int) -> void:
	var stage := GameState.get_day1_vent_stage()
	if stage == GameState.Day1VentStage.INACTIVE:
		return
	var title: String
	var hint: String
	var done := stage == GameState.Day1VentStage.COMPLETE
	if mon_id == GameState.DAY1_VENT_ROOM:
		title = "挡板已加固" if done else "异常 · 通风挡板脱落"
		if done:
			hint = "[5] 查看 M-05 右上角清单"
		elif stage == GameState.Day1VentStage.READY:
			hint = "[E] 加固 · 鼠标涂密封带，或回车逐边补齐"
		elif GameState.robot_powered and GameState.robot_room_id == mon_id:
			hint = "[WASD] 开到橙色挡板旁"
		else:
			hint = "[3] 雷达定位并调度小车"
	elif mon_id == 0 and not done and GameState.robot_powered and GameState.robot_room_id == mon_id:
		title = "巡检目标 · CAM-02"
		hint = "先修门禁电源" if not GameState.m01_door_repaired else "[WASD] 从右门前往 CAM-02"
	else:
		return
	var kind := "complete" if done else ("blocked" if mon_id == 0 and not GameState.m01_door_repaired else "pending")
	_draw_camera_state_card(title, hint, kind, 490.0)

func _draw_camera_state_card(title: String, hint: String, kind: String, width: float) -> void:
	var theme_state := VisualStyle.state_style(kind)
	var accent: Color = theme_state.tint
	var box := Rect2(26, 56, width, 67)
	var font := get_theme_default_font()
	_cctv_overlay.draw_rect(box, theme_state.bg)
	_cctv_overlay.draw_rect(Rect2(box.position, Vector2(4, box.size.y)), accent)
	VisualStyle.draw_state_mark(_cctv_overlay, box.position + Vector2(20, 24), kind, accent)
	_cctv_overlay.draw_string(font, box.position + Vector2(38, 30), "%s · %s" % [theme_state.caption, title], HORIZONTAL_ALIGNMENT_LEFT, width - 48.0, 20, accent)
	_cctv_overlay.draw_string(font, box.position + Vector2(38, 53), hint, HORIZONTAL_ALIGNMENT_LEFT, width - 48.0, 17, Color("#f1efe4"))
