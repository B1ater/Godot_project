extends Control
class_name WiringMiniGameUI

## M-01 门禁电源连线修理小任务（鼠标点击或拖拽连接 4 组对应颜色导线，支持 Esc / 右键退出）

const WIRE_COLORS: Array[Color] = [
	Color("#e04a3f"),
	Color("#e6a23c"),
	Color("#4ec9d4"),
	Color("#5cd66d"),
]
const WIRE_NAMES: Array[String] = ["PWR-A", "PWR-B", "SIG-C", "GND-D"]

var _right_order: Array[int] = [2, 0, 3, 1]
var _connected: Dictionary = {} # left_idx -> true
var _selected_wire: int = -1
var _from_right: bool = false
var _mouse_pos: Vector2 = Vector2.ZERO
var _error_flash: float = 0.0
var _complete_timer: float = -1.0
var _status_lbl: Label

func setup(vp_size: Vector2) -> void:
	size = vp_size
	custom_minimum_size = vp_size
	visible = false
	clip_contents = true
	_build_ui()

func reset_puzzle() -> void:
	_connected.clear()
	_selected_wire = -1
	_error_flash = 0.0
	_complete_timer = -1.0
	_right_order = [2, 0, 3, 1]
	if _status_lbl != null:
		_status_lbl.text = "从任意一侧点击或拖线，接到另一侧的同色端子（0 / 4）"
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
	title.text = "M-01 门禁配电箱 // 线路修复模式"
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
	exit_btn.pressed.connect(func(): GameState.close_wiring_minigame())
	hb.add_child(exit_btn)

	_status_lbl = Label.new()
	_status_lbl.position = Vector2(28, size.y - 50)
	_status_lbl.size = Vector2(size.x - 56, 32)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 18)
	_status_lbl.add_theme_color_override("font_color", Color("#d8e4d4"))
	_status_lbl.text = "从任意一侧点击或拖线，接到另一侧的同色端子（0 / 4）"
	add_child(_status_lbl)

func _left_pos(i: int) -> Vector2:
	return Vector2(168.0, 148.0 + float(i) * 96.0)

func _right_pos(slot: int) -> Vector2:
	return Vector2(size.x - 168.0, 148.0 + float(slot) * 96.0)

func _hit_left(p: Vector2) -> int:
	for i in range(4):
		if p.distance_to(_left_pos(i)) <= 34.0:
			return i
	return -1

func _hit_right(p: Vector2) -> int:
	for slot in range(4):
		if p.distance_to(_right_pos(slot)) <= 34.0:
			return slot
	return -1

func _try_connect(left_i: int, right_slot: int) -> void:
	if left_i < 0 or right_slot < 0 or _connected.has(left_i):
		return
	var target_color_idx: int = _right_order[right_slot]
	if target_color_idx == left_i:
		_connected[left_i] = true
		_selected_wire = -1
		AudioManager.play_ui_beep(740.0 + float(_connected.size()) * 45.0)
		if _connected.size() >= 4:
			_status_lbl.text = "线路修复完成！Lv.2 门禁电源已恢复供电..."
			_status_lbl.add_theme_color_override("font_color", Color("#5ee872"))
			_complete_timer = 0.72
		else:
			_status_lbl.text = "已接通 %s（%d / 4）" % [WIRE_NAMES[left_i], _connected.size()]
			_status_lbl.add_theme_color_override("font_color", Color("#9be0a4"))
	else:
		_selected_wire = -1
		_error_flash = 0.35
		AudioManager.play_ui_beep(310.0)
		_status_lbl.text = "线序不匹配，请连接同色接口！"
		_status_lbl.add_theme_color_override("font_color", Color("#eb6c64"))
	queue_redraw()

func _gui_input(ev: InputEvent) -> void:
	if not visible or _complete_timer >= 0.0:
		return
	if ev is InputEventMouseMotion:
		_mouse_pos = (ev as InputEventMouseMotion).position
		if _selected_wire >= 0:
			queue_redraw()
		return
	if not ev is InputEventMouseButton:
		return
	var mb := ev as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	_mouse_pos = mb.position
	var right_slot := _hit_right(_mouse_pos)
	var on_right := right_slot >= 0
	var wire := _right_order[right_slot] if on_right else _hit_left(_mouse_pos)
	if wire < 0 or _connected.has(wire):
		return
	if _selected_wire >= 0 and on_right != _from_right:
		var left := _selected_wire if on_right else wire
		var right := right_slot if on_right else _right_order.find(_selected_wire)
		_try_connect(left, right)
	elif mb.pressed:
		_selected_wire = wire
		_from_right = on_right
		AudioManager.play_ui_beep(540.0)
		queue_redraw()
	accept_event()

func _process(delta: float) -> void:
	if not visible:
		return
	if _error_flash > 0.0:
		_error_flash = maxf(0.0, _error_flash - delta)
		queue_redraw()
	if _complete_timer >= 0.0:
		_complete_timer -= delta
		if _complete_timer <= 0.0:
			_complete_timer = -1.0
			GameState.complete_m01_door_repair()

func _draw() -> void:
	# 配电箱金属底板
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0b100d"))
	var panel_rc := Rect2(56, 82, size.x - 112, size.y - 146)
	draw_rect(panel_rc, Color("#121915"))
	var bcol: Color = Color("#e04a3f") if _error_flash > 0.0 else Color("#4a5d4e")
	draw_rect(panel_rc, bcol, false, 3.0)

	# 内部电路参考暗格
	for gx in range(96, int(size.x - 80), 48):
		draw_line(Vector2(gx, panel_rc.position.y), Vector2(gx, panel_rc.end.y), Color(0.24, 0.34, 0.28, 0.16), 1.0)
	for gy in range(110, int(panel_rc.end.y), 48):
		draw_line(Vector2(panel_rc.position.x, gy), Vector2(panel_rc.end.x, gy), Color(0.24, 0.34, 0.28, 0.16), 1.0)

	var fnt: Font = ThemeDB.fallback_font

	# 绘制已接通导线
	for i in range(4):
		if _connected.has(i):
			var r_slot: int = _right_order.find(i)
			if r_slot >= 0:
				var p0: Vector2 = _left_pos(i)
				var p1: Vector2 = _right_pos(r_slot)
				draw_line(p0, p1, Color(0.0, 0.0, 0.0, 0.55), 11.0, true)
				draw_line(p0, p1, WIRE_COLORS[i], 6.5, true)

	# 绘制当前跟随鼠标的预览线
	if _selected_wire >= 0:
		var sp0 := _right_pos(_right_order.find(_selected_wire)) if _from_right else _left_pos(_selected_wire)
		draw_line(sp0, _mouse_pos, WIRE_COLORS[_selected_wire], 5.0, true)

	# 左侧 4 个输入端子
	for i in range(4):
		var lp: Vector2 = _left_pos(i)
		var col: Color = WIRE_COLORS[i]
		draw_rect(Rect2(lp.x - 82, lp.y - 18, 62, 36), Color("#0a0f0c"))
		draw_rect(Rect2(lp.x - 82, lp.y - 18, 62, 36), col, false, 2.0)
		draw_string(fnt, Vector2(lp.x - 74, lp.y + 6), WIRE_NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
		draw_circle(lp, 20.0, Color("#1f2822"))
		draw_circle(lp, 14.0, col)
		if _selected_wire == i and not _from_right:
			draw_arc(lp, 25.0, 0.0, TAU, 28, Color("#f2e6c8"), 3.0, true)

	# 右侧 4 个输出端子
	for slot in range(4):
		var rp: Vector2 = _right_pos(slot)
		var cidx: int = _right_order[slot]
		var col: Color = WIRE_COLORS[cidx]
		draw_rect(Rect2(rp.x + 20, rp.y - 18, 62, 36), Color("#0a0f0c"))
		draw_rect(Rect2(rp.x + 20, rp.y - 18, 62, 36), col, false, 2.0)
		draw_string(fnt, Vector2(rp.x + 28, rp.y + 6), WIRE_NAMES[cidx], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
		draw_circle(rp, 20.0, Color("#1f2822"))
		draw_circle(rp, 14.0, col)
		if _selected_wire == cidx and _from_right:
			draw_arc(rp, 25.0, 0.0, TAU, 28, Color("#f2e6c8"), 3.0, true)
		if _connected.has(cidx):
			draw_arc(rp, 24.0, 0.0, TAU, 28, Color("#5ee872"), 2.5, true)
