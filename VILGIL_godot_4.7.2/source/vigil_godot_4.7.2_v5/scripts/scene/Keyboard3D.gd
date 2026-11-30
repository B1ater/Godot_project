extends Node3D
class_name Keyboard3D

## 桌前全尺寸 104 键手绘机械键盘：2x 静态底图 + 物理按键实时荧光高亮覆盖层

const LOGIC_W := 576
const LOGIC_H := 204
const TEX_W := 576
const TEX_H := 204

var _base_mesh: MeshInstance3D
var _overlay_mesh: MeshInstance3D
var _overlay_img: Image
var _overlay_tex: ImageTexture
var _key_lookup: Dictionary = {}
var _flashes: Dictionary = {} # code -> remaining seconds

func _ready() -> void:
	position = Vector3(-0.04, 0.805, -0.94)
	rotation_order = EULER_ORDER_YXZ
	rotation_degrees = Vector3(-76.0, 0.0, 0.0)

	_build_key_rects()
	_build_meshes()
	GameState.key_flashed.connect(flash_key)

func _build_meshes() -> void:
	_base_mesh = MeshInstance3D.new()
	var q1 := QuadMesh.new()
	q1.size = Vector2(0.56, 0.20)
	_base_mesh.mesh = q1
	var m1 := StandardMaterial3D.new()
	m1.albedo_texture = load("res://assets/textures/keyboard_base.png")
	m1.normal_enabled = true
	m1.normal_texture = load("res://assets/textures/keyboard_base_normal.png")
	m1.normal_scale = 0.55
	m1.roughness_texture = load("res://assets/textures/keyboard_base_roughness.png")
	m1.roughness = 1.0
	m1.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m1.alpha_scissor_threshold = 0.08
	m1.cull_mode = BaseMaterial3D.CULL_DISABLED
	m1.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_base_mesh.material_override = m1
	add_child(_base_mesh)

	_overlay_img = Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	_overlay_img.fill(Color(0, 0, 0, 0))
	_overlay_tex = ImageTexture.create_from_image(_overlay_img)

	_overlay_mesh = MeshInstance3D.new()
	var q2 := QuadMesh.new()
	q2.size = Vector2(0.56, 0.20)
	_overlay_mesh.mesh = q2
	_overlay_mesh.position = Vector3(0.0, 0.0, 0.002)
	var m2 := StandardMaterial3D.new()
	m2.albedo_texture = _overlay_tex
	m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m2.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m2.cull_mode = BaseMaterial3D.CULL_DISABLED
	m2.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_overlay_mesh.material_override = m2
	add_child(_overlay_mesh)

func _build_key_rects() -> void:
	var u := 21.5
	var gap := 2.6
	var row_h := 21.5
	var start_x := 24.0
	var top_y := 24.0
	var nav_x := start_x + (u + gap) * 15.35
	var num_x := start_x + (u + gap) * 18.7

	var add_row := func(y: float, ox: float, defs: Array) -> void:
		var cx := ox
		for it in defs:
			var units: float = it.get("units", 1.0)
			var kw := units * u + (units - 1.0) * gap
			var rect := Rect2i(int(round(cx)), int(round(y)), int(round(kw)), int(round(row_h)))
			var code: String = str(it.get("c", it.l)).to_upper()
			_key_lookup[code] = rect
			_key_lookup[str(it.l).to_upper()] = rect
			cx += kw + gap

	add_row.call(top_y, start_x, [{ "l": "ESC", "c": "ESCAPE" }])
	add_row.call(top_y, start_x + (u + gap) * 1.5, [{ "l": "F1" }, { "l": "F2" }, { "l": "F3" }, { "l": "F4" }])
	add_row.call(top_y, start_x + (u + gap) * 6.0, [{ "l": "F5" }, { "l": "F6" }, { "l": "F7" }, { "l": "F8" }])
	add_row.call(top_y, start_x + (u + gap) * 10.5, [{ "l": "F9" }, { "l": "F10" }, { "l": "F11" }, { "l": "F12" }])

	var r1 := top_y + (row_h + gap) * 1.35
	var r2 := r1 + (row_h + gap)
	var r3 := r2 + (row_h + gap)
	var r4 := r3 + (row_h + gap)
	var r5 := r4 + (row_h + gap)

	add_row.call(r1, start_x, [
		{ "l": "`", "c": "QUOTELEFT" }, { "l": "1" }, { "l": "2" }, { "l": "3" }, { "l": "4" }, { "l": "5" },
		{ "l": "6" }, { "l": "7" }, { "l": "8" }, { "l": "9" }, { "l": "0" }, { "l": "-", "c": "MINUS" },
		{ "l": "=", "c": "EQUAL" }, { "l": "BKSP", "c": "BACKSPACE", "units": 2.0 },
	])
	add_row.call(r2, start_x, [
		{ "l": "TAB", "units": 1.5 }, { "l": "Q" }, { "l": "W" }, { "l": "E" }, { "l": "R" }, { "l": "T" },
		{ "l": "Y" }, { "l": "U" }, { "l": "I" }, { "l": "O" }, { "l": "P" },
		{ "l": "[", "c": "BRACKETLEFT" }, { "l": "]", "c": "BRACKETRIGHT" }, { "l": "\\", "c": "BACKSLASH", "units": 1.5 },
	])
	add_row.call(r3, start_x, [
		{ "l": "CAPS", "c": "CAPSLOCK", "units": 1.75 }, { "l": "A" }, { "l": "S" }, { "l": "D" }, { "l": "F" },
		{ "l": "G" }, { "l": "H" }, { "l": "J" }, { "l": "K" }, { "l": "L" },
		{ "l": ";", "c": "SEMICOLON" }, { "l": "'", "c": "APOSTROPHE" }, { "l": "ENTER", "units": 2.25 },
	])
	add_row.call(r4, start_x, [
		{ "l": "SHIFT", "units": 2.25 }, { "l": "Z" }, { "l": "X" }, { "l": "C" }, { "l": "V" }, { "l": "B" },
		{ "l": "N" }, { "l": "M" }, { "l": ",", "c": "COMMA" }, { "l": ".", "c": "PERIOD" },
		{ "l": "/", "c": "SLASH" }, { "l": "RSHIFT", "units": 2.75 },
	])
	add_row.call(r5, start_x, [
		{ "l": "CTRL", "c": "CTRL", "units": 1.25 }, { "l": "WIN", "c": "META", "units": 1.25 },
		{ "l": "ALT", "units": 1.25 }, { "l": "SPACE", "units": 6.25 },
		{ "l": "RALT", "units": 1.25 }, { "l": "FN", "units": 1.25 },
		{ "l": "MENU", "units": 1.25 }, { "l": "RCTRL", "units": 1.25 },
	])
	add_row.call(r4, nav_x + (u + gap), [{ "l": "UP" }])
	add_row.call(r5, nav_x, [{ "l": "LEFT" }, { "l": "DOWN" }, { "l": "RIGHT" }])
	add_row.call(r2, num_x, [{ "l": "KP 7" }, { "l": "KP 8" }, { "l": "KP 9" }])
	add_row.call(r3, num_x, [{ "l": "KP 4" }, { "l": "KP 5" }, { "l": "KP 6" }])
	add_row.call(r4, num_x, [{ "l": "KP 1" }, { "l": "KP 2" }, { "l": "KP 3" }])

func flash_key(key_name: String) -> void:
	var norm := key_name.to_upper()
	if norm == " ":
		norm = "SPACE"
	elif norm == "KP ENTER":
		norm = "ENTER"
	_flashes[norm] = 0.22
	_redraw_overlay()

func _process(delta: float) -> void:
	if _flashes.is_empty():
		return
	var to_erase: Array[String] = []
	for k in _flashes.keys():
		var rem: float = _flashes[k] - delta
		if rem <= 0.0:
			to_erase.append(k)
		else:
			_flashes[k] = rem
	for k in to_erase:
		_flashes.erase(k)
	_redraw_overlay()

func _redraw_overlay() -> void:
	_overlay_img.fill(Color(0, 0, 0, 0))
	for k in _flashes.keys():
		if not _key_lookup.has(k):
			continue
		var r: Rect2i = _key_lookup[k]
		var a := clampf(float(_flashes[k]) / 0.18, 0.0, 1.0) * 0.76
		var fill_col := Color(0.447, 0.788, 0.494, a)
		var x0 := clampi(r.position.x + 1, 0, TEX_W - 1)
		var y0 := clampi(r.position.y + 1, 0, TEX_H - 1)
		var x1 := clampi(r.end.x - 1, 0, TEX_W)
		var y1 := clampi(r.end.y - 1, 0, TEX_H)
		_overlay_img.fill_rect(Rect2i(x0, y0, maxi(1, x1 - x0), maxi(1, y1 - y0)), fill_col)
	_overlay_tex.update(_overlay_img)
