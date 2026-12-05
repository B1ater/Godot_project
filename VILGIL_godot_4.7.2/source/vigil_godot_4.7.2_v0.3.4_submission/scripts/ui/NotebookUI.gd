extends Control
class_name NotebookUI

## 桌面左下角存档日记本 2D 页面（左页 5 个手动存档槽，右页含简笔画涂鸦与自动绕开涂鸦的自由记事本 + 右下角 10 页翻页）

const PAGE_W: int = 880
const PAGE_H: int = 620

var _page_title_lbl: Label
var _slot_rows: Array[Dictionary] = []
var _right_canvas: Control
var _page_num_lbl: Label
var _btn_prev_page: Button
var _btn_next_page: Button

var _caret_on: bool = true
var _caret_acc: float = 0.0
var _pending_delete_slot: int = -1

func _ready() -> void:
	size = Vector2(PAGE_W, PAGE_H)
	custom_minimum_size = Vector2(PAGE_W, PAGE_H)
	_build_ui()
	GameState.state_changed.connect(refresh)
	refresh()

func _make_style(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _style_ink_btn(btn: Button, bg: Color = Color("#a89d7e"), border: Color = Color("#2e291d")) -> void:
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 2))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.10), Color("#c96b20"), 2))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.10), Color("#18150f"), 2))
	btn.add_theme_stylebox_override("focus", _make_style(bg, border, 2))
	btn.add_theme_color_override("font_color", Color("#1b1812"))
	btn.add_theme_color_override("font_hover_color", Color("#110e0a"))
	btn.add_theme_font_size_override("font_size", 15)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _build_ui() -> void:
	# 纸张底板 + 书脊中缝
	var paper := Control.new()
	paper.size = Vector2(PAGE_W, PAGE_H)
	paper.draw.connect(func():
		paper.draw_rect(Rect2(0, 0, PAGE_W, PAGE_H), Color("#241e16"))
		# 左页 & 右页做旧米黄纸面
		paper.draw_rect(Rect2(14, 14, 422, PAGE_H - 28), Color("#bdb498"))
		paper.draw_rect(Rect2(444, 14, 422, PAGE_H - 28), Color("#c2b99e"))
		# 书脊阴影
		paper.draw_rect(Rect2(432, 14, 16, PAGE_H - 28), Color(0.14, 0.12, 0.09, 0.45))
		paper.draw_line(Vector2(440, 14), Vector2(440, PAGE_H - 14), Color("#1b1711"), 3.0)
		# 左右页横格线
		for gy in range(86, PAGE_H - 64, 34):
			paper.draw_line(Vector2(30, gy), Vector2(422, gy), Color(0.24, 0.21, 0.16, 0.18), 1.0)
			paper.draw_line(Vector2(458, gy), Vector2(852, gy), Color(0.24, 0.21, 0.16, 0.18), 1.0)
	)
	add_child(paper)

	# =========================================================================
	# 左页：5 个手动存档槽（绝不被右侧记事本内容遮挡）
	# =========================================================================
	var left_box := VBoxContainer.new()
	left_box.position = Vector2(28, 24)
	left_box.size = Vector2(396, PAGE_H - 48)
	left_box.add_theme_constant_override("separation", 12)
	add_child(left_box)

	_page_title_lbl = Label.new()
	_page_title_lbl.add_theme_font_size_override("font_size", 20)
	_page_title_lbl.add_theme_color_override("font_color", Color("#1b1711"))
	left_box.add_child(_page_title_lbl)

	var lsep := ColorRect.new()
	lsep.custom_minimum_size = Vector2(0, 2)
	lsep.color = Color("#3b3428")
	left_box.add_child(lsep)

	for i in range(GameState.SLOTS_PER_PAGE):
		var row_panel := PanelContainer.new()
		row_panel.custom_minimum_size = Vector2(0, 82)
		row_panel.add_theme_stylebox_override("panel", _make_style(Color(0.68, 0.64, 0.52, 0.72), Color("#3d3528"), 2))
		left_box.add_child(row_panel)

		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 5)
		row_panel.add_child(rh)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.alignment = BoxContainer.ALIGNMENT_CENTER
		rh.add_child(info_v)

		var title_l := Label.new()
		title_l.add_theme_font_size_override("font_size", 15)
		title_l.add_theme_color_override("font_color", Color("#19150f"))
		info_v.add_child(title_l)

		var sub_l := Label.new()
		sub_l.add_theme_font_size_override("font_size", 12)
		sub_l.add_theme_color_override("font_color", Color("#463f31"))
		info_v.add_child(sub_l)

		var btn_save := Button.new()
		btn_save.text = "存档"
		btn_save.custom_minimum_size = Vector2(52, 38)
		_style_ink_btn(btn_save, Color("#c79b59"))
		var local_i: int = i
		btn_save.pressed.connect(func():
			_pending_delete_slot = -1
			GameState.save_to_slot(GameState.notebook_page * GameState.SLOTS_PER_PAGE + local_i)
		)
		rh.add_child(btn_save)

		var btn_load := Button.new()
		btn_load.text = "读取"
		btn_load.custom_minimum_size = Vector2(52, 38)
		_style_ink_btn(btn_load, Color("#98a684"))
		btn_load.pressed.connect(func():
			_pending_delete_slot = -1
			GameState.load_from_slot(GameState.notebook_page * GameState.SLOTS_PER_PAGE + local_i)
		)
		rh.add_child(btn_load)

		var btn_del := Button.new()
		btn_del.text = "删除"
		btn_del.custom_minimum_size = Vector2(58, 38)
		_style_ink_btn(btn_del, Color("#b06a62"))
		btn_del.pressed.connect(func(): _on_delete_pressed(GameState.notebook_page * GameState.SLOTS_PER_PAGE + local_i))
		rh.add_child(btn_del)

		_slot_rows.append({ "title": title_l, "sub": sub_l, "load_btn": btn_load, "del_btn": btn_del })

	var quick_btn := Button.new()
	quick_btn.text = "快速存入空槽（本页满自动翻页）"
	quick_btn.custom_minimum_size = Vector2(0, 42)
	_style_ink_btn(quick_btn, Color("#cf8d46"))
	quick_btn.pressed.connect(func(): GameState.quick_save_current_page())
	left_box.add_child(quick_btn)

	# =========================================================================
	# 右页：可打字记事本 + 不可修改的简笔画涂鸦（光标与文字自动绕开涂鸦）+ 右下角翻页按钮
	# =========================================================================
	var r_head := Label.new()
	r_head.text = "随 笔 记 事  //  自由书写"
	r_head.position = Vector2(458, 24)
	r_head.add_theme_font_size_override("font_size", 20)
	r_head.add_theme_color_override("font_color", Color("#1b1711"))
	add_child(r_head)

	var rsep := ColorRect.new()
	rsep.position = Vector2(458, 56)
	rsep.size = Vector2(394, 2)
	rsep.color = Color("#3b3428")
	add_child(rsep)

	_right_canvas = Control.new()
	_right_canvas.position = Vector2(456, 66)
	_right_canvas.size = Vector2(398, 480)
	_right_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_canvas.draw.connect(_draw_right_page)
	add_child(_right_canvas)

	# 右下角翻页按钮（共 10 页）
	var page_bar := HBoxContainer.new()
	page_bar.position = Vector2(582, PAGE_H - 64)
	page_bar.size = Vector2(272, 42)
	page_bar.alignment = BoxContainer.ALIGNMENT_END
	page_bar.add_theme_constant_override("separation", 8)
	add_child(page_bar)

	_btn_prev_page = Button.new()
	_btn_prev_page.text = "< 上页"
	_btn_prev_page.custom_minimum_size = Vector2(78, 38)
	_style_ink_btn(_btn_prev_page)
	_btn_prev_page.pressed.connect(func():
		_pending_delete_slot = -1
		GameState.flip_notebook_page(-1)
	)
	page_bar.add_child(_btn_prev_page)

	_page_num_lbl = Label.new()
	_page_num_lbl.custom_minimum_size = Vector2(72, 38)
	_page_num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_num_lbl.add_theme_font_size_override("font_size", 16)
	_page_num_lbl.add_theme_color_override("font_color", Color("#1b1711"))
	page_bar.add_child(_page_num_lbl)

	_btn_next_page = Button.new()
	_btn_next_page.text = "下页 >"
	_btn_next_page.custom_minimum_size = Vector2(78, 38)
	_style_ink_btn(_btn_next_page)
	_btn_next_page.pressed.connect(func():
		_pending_delete_slot = -1
		GameState.flip_notebook_page(1)
	)
	page_bar.add_child(_btn_next_page)

func _draw_right_page() -> void:
	var ink := Color("#231e17")
	var ink_soft := Color(0.18, 0.15, 0.11, 0.65)
	var cw: float = _right_canvas.size.x

	# 1. 在右页留白处绘制 3 处不可修改的简笔画涂鸦（固定避让区，绝不遮挡文字）
	# 涂鸦 A（右上角 y: 4..128, x: 268..392）：黑色瘦高怪物简笔画 + "?"
	var d1 := Vector2(330.0, 26.0)
	_right_canvas.draw_circle(d1, 11.0, ink)
	_right_canvas.draw_circle(d1 + Vector2(-3.5, -1.0), 1.8, Color("#e2ddc8"))
	_right_canvas.draw_circle(d1 + Vector2(3.5, -1.0), 1.8, Color("#e2ddc8"))
	_right_canvas.draw_line(d1 + Vector2(0, 11), d1 + Vector2(0, 56), ink, 4.0, true)
	_right_canvas.draw_line(d1 + Vector2(-2, 18), d1 + Vector2(-18, 66), ink, 2.5, true)
	_right_canvas.draw_line(d1 + Vector2(2, 18), d1 + Vector2(18, 66), ink, 2.5, true)
	_right_canvas.draw_line(d1 + Vector2(-2, 56), d1 + Vector2(-10, 96), ink, 2.8, true)
	_right_canvas.draw_line(d1 + Vector2(2, 56), d1 + Vector2(10, 96), ink, 2.8, true)
	_right_canvas.draw_string(ThemeDB.fallback_font, Vector2(354, 34), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink_soft)
	# 小黑涂鸦左侧的手绘对话气泡：214748****
	var b_rc := Rect2(182.0, 12.0, 126.0, 34.0)
	_right_canvas.draw_rect(b_rc, Color("#cfc7ad"))
	_right_canvas.draw_rect(b_rc, ink, false, 1.8)
	var b_tail := PackedVector2Array([Vector2(308.0, 22.0), Vector2(317.0, 27.0), Vector2(308.0, 34.0)])
	_right_canvas.draw_colored_polygon(b_tail, Color("#cfc7ad"))
	_right_canvas.draw_line(b_tail[0], b_tail[1], ink, 1.6, true)
	_right_canvas.draw_line(b_tail[2], b_tail[1], ink, 1.6, true)
	_right_canvas.draw_string(ThemeDB.fallback_font, Vector2(190.0, 34.0), "214748****", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)

	# 涂鸦 B（中左侧 y: 170..260, x: 4..108）：带吸管咖啡罐简笔画
	var d2 := Vector2(28.0, 198.0)
	_right_canvas.draw_rect(Rect2(d2.x, d2.y, 44, 52), ink, false, 2.2)
	_right_canvas.draw_line(d2 + Vector2(30, 0), d2 + Vector2(38, -18), ink, 2.2, true)
	_right_canvas.draw_line(d2 + Vector2(38, -18), d2 + Vector2(52, -22), ink, 2.2, true)
	_right_canvas.draw_line(d2 + Vector2(4, 18), d2 + Vector2(40, 18), ink_soft, 1.5)
	_right_canvas.draw_line(d2 + Vector2(4, 34), d2 + Vector2(40, 34), ink_soft, 1.5)

	# 涂鸦 C（中右下 y: 315..420, x: 266..392）：简易雷达圆环 + 通风口草图
	var d3 := Vector2(330.0, 368.0)
	_right_canvas.draw_arc(d3, 36.0, 0.0, TAU, 28, ink_soft, 1.8, true)
	_right_canvas.draw_arc(d3, 18.0, 0.0, TAU, 24, ink_soft, 1.4, true)
	_right_canvas.draw_line(d3 + Vector2(-42, 0), d3 + Vector2(42, 0), ink_soft, 1.2)
	_right_canvas.draw_line(d3 + Vector2(0, -42), d3 + Vector2(0, 42), ink_soft, 1.2)
	_right_canvas.draw_circle(d3 + Vector2(14, -12), 4.0, Color("#9e221e"))

	# 2. 自动绕开涂鸦的逐行排版书写渲染（每行按 Y 坐标自动计算可用 X 区间，光标永不落入涂鸦区）
	var fnt: Font = ThemeDB.fallback_font
	var fsize: int = 17
	var line_h: float = 34.0
	var note_txt: String = GameState.notebook_notes[GameState.notebook_page]
	var show_caret: bool = GameState.notebook_focused and _caret_on

	var line_idx: int = 0
	var max_lines: int = 13
	var cur_line: String = ""

	# 计算某一行的安全书写区间 [x_start, x_end]（严格避开涂鸦 A/B/C）
	var get_safe_span := func(li: int) -> Vector2:
		var y_base: float = 24.0 + float(li) * line_h
		if y_base <= 60.0:
			return Vector2(8.0, 174.0)      # 绕开右上涂鸦 A 与左侧 214748**** 气泡
		elif y_base <= 132.0:
			return Vector2(8.0, 254.0)      # 绕开右上涂鸦 A 躯干
		elif y_base >= 166.0 and y_base <= 268.0:
			return Vector2(114.0, cw - 8.0) # 绕开中左涂鸦 B
		elif y_base >= 306.0 and y_base <= 430.0:
			return Vector2(8.0, 254.0)      # 绕开中右下涂鸦 C
		return Vector2(8.0, cw - 8.0)

	var draw_one_line := func(li: int, txt: String) -> void:
		var span: Vector2 = get_safe_span.call(li)
		var y_base: float = 24.0 + float(li) * line_h
		_right_canvas.draw_string(fnt, Vector2(span.x, y_base), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, ink)

	if note_txt.is_empty() and not GameState.notebook_focused:
		_right_canvas.draw_string(fnt, Vector2(8.0, 24.0), "（聚焦本子后直接打字记录...）", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink_soft)
		return

	for i in range(note_txt.length()):
		if line_idx >= max_lines:
			break
		var ch: String = note_txt.substr(i, 1)
		if ch == "\n":
			draw_one_line.call(line_idx, cur_line)
			line_idx += 1
			cur_line = ""
			continue
		var span: Vector2 = get_safe_span.call(line_idx)
		var avail_w: float = span.y - span.x
		var test_str: String = cur_line + ch
		if fnt.get_string_size(test_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > avail_w and not cur_line.is_empty():
			draw_one_line.call(line_idx, cur_line)
			line_idx += 1
			cur_line = ch
		else:
			cur_line = test_str

	if line_idx < max_lines:
		var tail: String = cur_line + ("_" if show_caret else "")
		draw_one_line.call(line_idx, tail)
	elif show_caret:
		draw_one_line.call(max_lines - 1, cur_line)

func _on_delete_pressed(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= GameState.TOTAL_SAVE_SLOTS:
		return
	var slot: Dictionary = GameState.save_slots[slot_idx]
	if not bool(slot.get("occupied", false)):
		_pending_delete_slot = -1
		return
	if _pending_delete_slot == slot_idx:
		_pending_delete_slot = -1
		GameState.delete_slot(slot_idx)
	else:
		_pending_delete_slot = slot_idx
		AudioManager.play_ui_beep(480.0)
		refresh()

func refresh() -> void:
	if not GameState.notebook_focused:
		_pending_delete_slot = -1
	var p: int = GameState.notebook_page
	_page_title_lbl.text = "存 档 日 记  //  第 %02d / %02d 页" % [p + 1, GameState.NOTEBOOK_PAGES]
	_page_num_lbl.text = "%d / %d" % [p + 1, GameState.NOTEBOOK_PAGES]
	_btn_prev_page.disabled = (p <= 0)
	_btn_next_page.disabled = (p >= GameState.NOTEBOOK_PAGES - 1)

	for i in range(_slot_rows.size()):
		var slot_idx: int = p * GameState.SLOTS_PER_PAGE + i
		var slot: Dictionary = GameState.save_slots[slot_idx]
		var row: Dictionary = _slot_rows[i]
		var tl: Label = row.title as Label
		var sl: Label = row.sub as Label
		var lb: Button = row.load_btn as Button
		var db: Button = row.del_btn as Button
		var occupied: bool = bool(slot.get("occupied", false))
		if occupied:
			tl.text = "#%02d  [%s]" % [slot_idx + 1, str(slot.time)]
			sl.text = str(slot.summary)
		else:
			tl.text = "#%02d  — 空存档槽 —" % (slot_idx + 1)
			sl.text = "点击「存档」手动保存当前进度"
		lb.disabled = not occupied
		var confirming: bool = occupied and _pending_delete_slot == slot_idx
		var delete_text: String = "确认?" if confirming else "删除"
		if db.disabled != (not occupied) or db.text != delete_text:
			db.disabled = not occupied
			db.text = delete_text
			if confirming:
				_style_ink_btn(db, Color("#c94a3f"), Color("#3b120e"))
			else:
				_style_ink_btn(db, Color("#b06a62") if occupied else Color("#a39884"))

	if _right_canvas != null:
		_right_canvas.queue_redraw()

func _process(delta: float) -> void:
	_caret_acc += delta
	if _caret_acc >= 0.5:
		_caret_acc = 0.0
		_caret_on = not _caret_on
		if _right_canvas != null and GameState.notebook_focused:
			_right_canvas.queue_redraw()
