extends Control
class_name ScrewCalibrationUI

## CAM-04 控电柜「润滑修复老旧螺丝」小任务（指针扫过绿色区间时按空格键完成 3 颗螺丝的润滑校准）

var _screw_idx: int = 0 # 0, 1, 2 -> 3 颗全部完成
var _cursor_pos: float = 0.0 # 0.0 .. 1.0
var _cursor_dir: float = 1.0
var _zone_start: float = 0.38
var _zone_width: float = 0.24
var _screw_angles: Array[float] = [0.0, 0.0, 0.0]
var _flash_err: float = 0.0
var _flash_ok: float = 0.0
var _complete_timer: float = -1.0
var _status_lbl: Label

func setup(vp_size: Vector2) -> void:
	size = vp_size
	custom_minimum_size = vp_size
	visible = false
	clip_contents = true
	_build_ui()

func reset_puzzle() -> void:
	_screw_idx = 0
	_cursor_pos = 0.12
	_cursor_dir = 1.0
	_zone_start = 0.38
	_zone_width = 0.24
	_screw_angles = [0.0, 0.0, 0.0]
	_flash_err = 0.0
	_flash_ok = 0.0
	_complete_timer = -1.0
	if _status_lbl != null:
		_status_lbl.text = "指针进入绿色校准区时按 [Space 空格键] 滴油拧紧螺丝（0 / 3）"
		_status_lbl.add_theme_color_override("font_color", Color("#d8e4d4"))
	queue_redraw()

func _make_sb(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _build_ui() -> void:
	var header := PanelContainer.new()
	header.position = Vector2(24, 18)
	header.size = Vector2(size.x - 48, 48)
	header.add_theme_stylebox_override("panel", _make_sb(Color(0.08, 0.11, 0.09, 0.96), Color("#e69335"), 2))
	add_child(header)

	var hb := HBoxContainer.new()
	header.add_child(hb)

	var title := Label.new()
	title.text = "CAM-04 控电柜 // 润滑修复老旧螺丝"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#f2b65a"))
	hb.add_child(title)

	var exit_btn := Button.new()
	exit_btn.text = "返回监控 [Esc]"
	exit_btn.custom_minimum_size = Vector2(150, 34)
	exit_btn.add_theme_stylebox_override("normal", _make_sb(Color("#3a1b19"), Color("#b84b42"), 2))
	exit_btn.add_theme_stylebox_override("hover", _make_sb(Color("#542420"), Color("#e86c64"), 2))
	exit_btn.add_theme_font_size_override("font_size", 16)
	exit_btn.add_theme_color_override("font_color", Color("#f0dcd8"))
	exit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	exit_btn.pressed.connect(func(): GameState.close_screw_minigame())
	hb.add_child(exit_btn)

	_status_lbl = Label.new()
	_status_lbl.position = Vector2(28, size.y - 52)
	_status_lbl.size = Vector2(size.x - 56, 32)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 18)
	_status_lbl.add_theme_color_override("font_color", Color("#d8e4d4"))
	_status_lbl.text = "指针进入绿色校准区时按 [Space 空格键] 滴油拧紧螺丝（0 / 3）"
	add_child(_status_lbl)

func trigger_calibrate() -> void:
	if not visible or _complete_timer >= 0.0 or _screw_idx >= 3:
		return
	var hit: bool = (_cursor_pos >= _zone_start and _cursor_pos <= _zone_start + _zone_width)
	if hit:
		_screw_angles[_screw_idx] += PI * 0.75
		_screw_idx += 1
		_flash_ok = 0.35
		AudioManager.play_ui_beep(760.0 + float(_screw_idx) * 55.0)
		if _screw_idx >= 3:
			_status_lbl.text = "全部老旧螺丝已润滑拧紧！控电柜恢复稳定..."
			_status_lbl.add_theme_color_override("font_color", Color("#5ee872"))
			_complete_timer = 0.75
		else:
			_zone_width = 0.21 if _screw_idx == 1 else 0.18
			_zone_start = 0.56 if _screw_idx == 1 else 0.24
			_status_lbl.text = "第 %d 颗螺丝润滑校准成功！（%d / 3）继续按 [Space]" % [_screw_idx, _screw_idx]
			_status_lbl.add_theme_color_override("font_color", Color("#9be0a4"))
	else:
		_flash_err = 0.35
		AudioManager.play_ui_beep(300.0)
		_status_lbl.text = "时机偏差！请等指针进入绿色区域再按 [Space 空格键]"
		_status_lbl.add_theme_color_override("font_color", Color("#eb6c64"))
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	if _flash_err > 0.0:
		_flash_err = maxf(0.0, _flash_err - delta)
	if _flash_ok > 0.0:
		_flash_ok = maxf(0.0, _flash_ok - delta)
	if _complete_timer >= 0.0:
		_complete_timer -= delta
		queue_redraw()
		if _complete_timer <= 0.0:
			_complete_timer = -1.0
			GameState.complete_cam04_screw_repair()
		return
	if _screw_idx < 3:
		var spd: float = 0.82 + float(_screw_idx) * 0.24
		_cursor_pos += _cursor_dir * spd * delta
		if _cursor_pos >= 1.0:
			_cursor_pos = 1.0
			_cursor_dir = -1.0
		elif _cursor_pos <= 0.0:
			_cursor_pos = 0.0
			_cursor_dir = 1.0
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0b100d"))
	var panel_rc := Rect2(56, 82, size.x - 112, size.y - 148)
	draw_rect(panel_rc, Color("#131a16"))
	var bcol: Color = Color("#e04a3f") if _flash_err > 0.0 else (Color("#5ee872") if _flash_ok > 0.0 else Color("#4a5d4e"))
	draw_rect(panel_rc, bcol, false, 3.0)

	var fnt: Font = ThemeDB.fallback_font
	# 绘制 3 颗老旧生锈螺丝
	for i in range(3):
		var cx: float = lerpf(230.0, size.x - 230.0, float(i) / 2.0)
		var cy: float = 225.0
		var is_done: bool = (i < _screw_idx)
		var is_cur: bool = (i == _screw_idx)
		if is_cur:
			draw_arc(Vector2(cx, cy), 56.0, 0.0, TAU, 36, Color("#ff9a2e"), 3.2, true)
		elif is_done:
			draw_arc(Vector2(cx, cy), 54.0, 0.0, TAU, 36, Color("#5ee872"), 2.8, true)

		var head_col: Color = Color("#6a7d6e") if is_done else Color("#5e4738")
		draw_circle(Vector2(cx, cy), 42.0, head_col)
		draw_arc(Vector2(cx, cy), 42.0, 0.0, TAU, 32, Color("#0a0e0c"), 3.0, true)
		var ang: float = _screw_angles[i]
		var dv := Vector2(cos(ang), sin(ang)) * 28.0
		var pv := Vector2(-sin(ang), cos(ang)) * 28.0
		draw_line(Vector2(cx, cy) - dv, Vector2(cx, cy) + dv, Color("#161b18"), 7.0, true)
		draw_line(Vector2(cx, cy) - pv, Vector2(cx, cy) + pv, Color("#161b18"), 7.0, true)

		var tag: String = "已润滑" if is_done else ("校准中" if is_cur else "待处理")
		var tcol: Color = Color("#5ee872") if is_done else (Color("#f2b65a") if is_cur else Color("#8a9488"))
		draw_string(fnt, Vector2(cx - 28.0, cy + 76.0), "#%d %s" % [i + 1, tag], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tcol)

	# 底部空格定时校准槽
	var bar_rc := Rect2(130.0, 380.0, size.x - 260.0, 44.0)
	draw_rect(bar_rc, Color("#080d0a"))
	draw_rect(bar_rc, Color("#495e4e"), false, 2.5)

	# 绿色目标校准区间
	var z_rc := Rect2(bar_rc.position.x + bar_rc.size.x * _zone_start, bar_rc.position.y + 4.0, bar_rc.size.x * _zone_width, bar_rc.size.y - 8.0)
	draw_rect(z_rc, Color(0.24, 0.84, 0.44, 0.42))
	draw_rect(z_rc, Color("#5ee872"), false, 2.2)

	# 来回扫动校准指针
	var px: float = bar_rc.position.x + bar_rc.size.x * _cursor_pos
	draw_line(Vector2(px, bar_rc.position.y - 8.0), Vector2(px, bar_rc.end.y + 8.0), Color("#f6e7c4"), 5.0, true)
	draw_circle(Vector2(px, bar_rc.position.y - 8.0), 6.0, Color("#ff9a2e"))
