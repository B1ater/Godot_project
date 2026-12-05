class_name VentSealUI
extends Control

# 密封带有真实宽度，每个格都要沾到涂料。同一格可重复经过。
const CELLS := 38
const BAND := 4
const CELL := 8.0
const TOTAL := CELLS * CELLS - (CELLS - 2 * BAND) * (CELLS - 2 * BAND)
const BRUSH := 21.0
var _paint := PackedByteArray()
var _painted := 0
var _dragging := false
var _last := Vector2.ZERO
var _cursor := Vector2(-1000, -1000)
var _room := -1

func setup(vp_size: Vector2) -> void:
	size = vp_size
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	hide()
	var back := Button.new()
	back.text = "返回监控 [Esc]"
	back.position = Vector2(size.x - 178, 21)
	back.size = Vector2(150, 42)
	back.pressed.connect(GameState.close_vent_repair)
	add_child(back)

func sync(room: int) -> void:
	var active := GameState.vent_repair_room == room
	if active and not visible:
		_room = room
		_paint.resize(CELLS * CELLS)
		_paint.fill(0)
		_painted = 0
		_dragging = false
		_cursor = Vector2(-1000, -1000)
		queue_redraw()
	visible = active

func _origin() -> Vector2:
	return (size - Vector2.ONE * (CELL * CELLS)) * 0.5 - Vector2(0, 4)

func _on_band(x: int, y: int) -> bool:
	return x < BAND or y < BAND or x >= CELLS - BAND or y >= CELLS - BAND

func _brush_segment(start: Vector2, end: Vector2) -> void:
	var origin := _origin()
	var a := start - origin
	var b := end - origin
	var bounds := Rect2(a, Vector2.ZERO).expand(b).grow(BRUSH)
	for y in range(clampi(floori(bounds.position.y / CELL), 0, CELLS), clampi(ceili(bounds.end.y / CELL), 0, CELLS)):
		for x in range(clampi(floori(bounds.position.x / CELL), 0, CELLS), clampi(ceili(bounds.end.x / CELL), 0, CELLS)):
			var idx := y * CELLS + x
			if not _on_band(x, y) or _paint[idx] != 0:
				continue
			var center := (Vector2(x, y) + Vector2.ONE * 0.5) * CELL
			var near := a if a.is_equal_approx(b) else Geometry2D.get_closest_point_to_segment(center, a, b)
			if center.distance_squared_to(near) <= BRUSH * BRUSH:
				_paint[idx] = 1
				_painted += 1
	if _painted == TOTAL:
		_dragging = false
		GameState.finish_vent_repair()

func _band_side(x: int, y: int) -> int:
	if y < BAND:
		return 0
	if x >= CELLS - BAND:
		return 1
	if y >= CELLS - BAND:
		return 2
	if x < BAND:
		return 3
	return -1

func paint_next_side() -> void:
	if not visible or _room < 0 or GameState.vent_repair_room != _room or _paint.size() != CELLS * CELLS:
		return
	_dragging = false
	for side in range(4):
		var painted_before := _painted
		for y in range(CELLS):
			for x in range(CELLS):
				var idx := y * CELLS + x
				if _band_side(x, y) == side and _paint[idx] == 0:
					_paint[idx] = 1
					_painted += 1
		if _painted > painted_before:
			queue_redraw()
			if _painted == TOTAL:
				GameState.finish_vent_repair()
			return

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_cursor = event.position
		if event.pressed:
			_dragging = true
			_brush_segment(_cursor, _cursor)
		elif _dragging:
			_brush_segment(_last, _cursor)
			_dragging = false
		_last = _cursor
		accept_event()
	elif event is InputEventMouseMotion:
		_cursor = event.position
		if _dragging:
			_brush_segment(_last, _cursor)
		_last = _cursor
	queue_redraw()

func _draw() -> void:
	if _room < 0 or _paint.is_empty():
		return
	var font := ThemeDB.fallback_font
	var origin := _origin()
	var outer := Rect2(origin, Vector2.ONE * (CELL * CELLS))
	var inner := outer.grow(-CELL * BAND)
	var mint := Color("#8ad4a9")
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0c1311"))
	draw_rect(Rect2(20, 18, size.x - 40, 48), Color("#18221d"))
	draw_string(font, Vector2(34, 50), "CAM-%02d  //  通风挡板加固" % (_room + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("#e6bd75"))
	draw_rect(outer.grow(12), Color("#26322c"))
	draw_rect(outer.grow(5), Color("#4c5b4d"), false, 2)
	draw_rect(outer, Color("#725b36"))
	draw_rect(inner, Color("#26312c"))
	for y in range(CELLS):
		for x in range(CELLS):
			if not _on_band(x, y):
				continue
			var pos := origin + Vector2(x, y) * CELL
			if _paint[y * CELLS + x]:
				draw_rect(Rect2(pos, Vector2.ONE * CELL), mint.darkened(0.09 * ((x + y) % 2)))
			elif (x + y) % 4 == 0:
				draw_line(pos + Vector2(1,6), pos + Vector2(6,1), Color("#ac8d50"), 1)
	for i in range(9):
		var lip := Rect2(inner.position + Vector2(15, 17 + i * 25), Vector2(inner.size.x - 30, 12))
		draw_rect(lip, Color("#111b17"))
		draw_line(lip.position, Vector2(lip.end.x, lip.position.y), Color("#53625a"), 2)
	for corner in [outer.position, Vector2(outer.end.x, outer.position.y), outer.end, Vector2(outer.position.x, outer.end.y)]:
		var screw: Vector2 = corner + (outer.get_center() - Vector2(corner)).normalized() * 12
		draw_circle(screw, 3, Color("#bdb6a0"))
	if outer.grow(BRUSH).has_point(_cursor):
		draw_arc(_cursor, BRUSH, 0, TAU, 36, Color("#ecf5d9"), 1.5, true)
	var text_y := outer.end.y + 42.0
	draw_string(font, Vector2(0, text_y), "拖动涂密封带，或按回车补一边　%d%%" % floori(100.0 * _painted / TOTAL), HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color("#e4e8d8"))
	if GameState.vent_covers.completions >= 2:
		draw_string(font, Vector2(0, text_y + 30), "[空格] 快速加固", HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, mint)
