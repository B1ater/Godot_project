extends Node3D
class_name MonitorRig

## 管理 9 块曲面/笔记本显示器：手绘厚边框 + 独立 2x 高清 SubViewport + 解析射线 UV 交互与桌面 8 屏缩放控制

const SCREEN_APPS := {
	"cctv": preload("res://scripts/ui/monitors/CctvScreen.gd"),
	"radar_map": preload("res://scripts/ui/monitors/RadarScreen.gd"),
	"desktop": preload("res://scripts/ui/monitors/DesktopScreen.gd"),
	"terminal": preload("res://scripts/ui/monitors/TerminalScreen.gd"),
	"laptop_login": preload("res://scripts/ui/monitors/LaptopScreen.gd"),
}

var anchors: Array[Node3D] = []
var viewports: Array[SubViewport] = []
var screen_uis: Array[MonitorScreenUI] = []
var screen_mats: Array[ShaderMaterial] = []
var screen_sizes: Array[Vector2] = []

var _last_vp_pos: Dictionary = {}
const VisualStyle = preload("res://scripts/ui/MonitorVisualStyle.gd")
var _badge_textures: Dictionary = {}

func setup() -> void:
	anchors.clear()
	viewports.clear()
	screen_uis.clear()
	screen_mats.clear()
	screen_sizes.clear()

	var bezel_material := _make_bezel_material(false)
	var laptop_bezel_material := _make_bezel_material(true)
	var screen_shader: Shader = load("res://shaders/screen_surface.gdshader")

	for spec: Dictionary in Config.monitor_specs:
		var anchor := Node3D.new()
		anchor.name = str(spec.code)
		anchor.position = spec.pos as Vector3
		anchor.rotation_order = EULER_ORDER_YXZ
		anchor.rotation_degrees = spec.rot_deg as Vector3
		add_child(anchor)
		anchors.append(anchor)

		var bezel := MeshInstance3D.new()
		var bq := QuadMesh.new()
		bq.size = spec.world_size as Vector2
		bezel.mesh = bq
		bezel.material_override = laptop_bezel_material if spec.is_laptop else bezel_material
		anchor.add_child(bezel)
		_attach_role_badge(anchor, spec)

		var vp := SubViewport.new()
		vp.name = "VP_%s" % str(spec.code)
		vp.size = spec.px_size as Vector2i
		vp.disable_3d = true
		vp.transparent_bg = false
		vp.handle_input_locally = true
		vp.gui_embed_subwindows = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		viewports.append(vp)

		var screen_script: Script = SCREEN_APPS.get(spec.app, MonitorScreenUI)
		var ui: MonitorScreenUI = screen_script.new()
		vp.add_child(ui)
		ui.setup(spec)
		screen_uis.append(ui)

		var wsz: Vector2 = spec.world_size as Vector2
		var inner_size := Vector2(wsz.x * 0.927, wsz.y * 0.875)
		screen_sizes.append(inner_size)

		var inner := MeshInstance3D.new()
		var iq := QuadMesh.new()
		iq.size = inner_size
		inner.mesh = iq
		inner.position = Vector3(0.0, 0.004, -0.003)

		var smat := ShaderMaterial.new()
		smat.shader = screen_shader
		smat.set_shader_parameter("screen_tex", vp.get_texture())
		smat.set_shader_parameter("accent_color", spec.accent as Color)
		smat.set_shader_parameter("flicker_speed", 2.4 + float(spec.id) * 0.37)
		smat.set_shader_parameter("flicker_phase", float(spec.id))
		inner.material_override = smat
		anchor.add_child(inner)
		screen_mats.append(smat)

	GameState.state_changed.connect(_sync_shader_states)
	_sync_shader_states()

func _attach_role_badge(anchor: Node3D, spec: Dictionary) -> void:
	var app := str(spec.app)
	if not _badge_textures.has(app):
		_badge_textures[app] = VisualStyle.create_badge_texture(app)
	var badge := Sprite3D.new()
	badge.name = "RoleBadge"
	badge.texture = _badge_textures[app] as ImageTexture
	var screen_size: Vector2 = spec.world_size
	var outer_bottom := -screen_size.y * 0.5
	var glass_bottom := 0.004 - screen_size.y * 0.875 * 0.5
	if badge.texture != null:
		badge.pixel_size = (glass_bottom - outer_bottom) * 0.82 / float(badge.texture.get_height())
	badge.position = Vector3(-screen_size.x * 0.37, (outer_bottom + glass_bottom) * 0.5, 0.003)
	badge.shaded = false
	badge.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	badge.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	anchor.add_child(badge)

func _make_bezel_material(is_laptop: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	if is_laptop:
		mat.albedo_texture = load("res://assets/textures/laptop_bezel.png")
	else:
		mat.albedo_texture = load("res://assets/textures/monitor_bezel.png")
		mat.normal_enabled = true
		mat.normal_texture = load("res://assets/textures/monitor_bezel_normal.png")
		mat.normal_scale = 0.55
		mat.roughness_texture = load("res://assets/textures/monitor_bezel_roughness.png")
		mat.roughness = 1.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

func _sync_shader_states() -> void:
	for i in range(screen_mats.size()):
		var smat: ShaderMaterial = screen_mats[i]
		smat.set_shader_parameter("flicker_enabled", 1.0 if GameState.flicker_enabled and not GameState.reduced_effects else 0.0)
		smat.set_shader_parameter("hover_glow", 1.0 if GameState.hovered_monitor_id == i else 0.0)
		smat.set_shader_parameter("focus_glow", 1.0 if GameState.focused_monitor_id == i else 0.0)
		if i == 5:
			var lian_orange: bool = GameState.m06_red_terminal or (GameState.m06_account_unlocked and GameState.m06_acc_buffer.strip_edges().to_lower() == "lian")
			smat.set_shader_parameter("accent_color", Color("#ff9438") if lian_orange else (Config.monitor_specs[5].accent as Color))
		else:
			smat.set_shader_parameter("accent_color", Color("#050505") if GameState.m06_red_terminal else (Config.monitor_specs[i].accent as Color))

func zoom_in_monitor(mon_id: int, uv: Vector2) -> void:
	if mon_id >= 0 and mon_id < screen_uis.size():
		screen_uis[mon_id].zoom_in_at(uv)

func update_monitor_zoom_uv(mon_id: int, uv: Vector2) -> void:
	if mon_id >= 0 and mon_id < screen_uis.size():
		screen_uis[mon_id].update_zoom_focus_uv(uv)

func is_monitor_zoomed(mon_id: int) -> bool:
	if mon_id >= 0 and mon_id < screen_uis.size():
		return screen_uis[mon_id].is_zoomed()
	return false

func reset_monitor_zoom(mon_id: int) -> void:
	if mon_id >= 0 and mon_id < screen_uis.size():
		screen_uis[mon_id].reset_zoom()

func reset_all_zooms() -> void:
	for ui: MonitorScreenUI in screen_uis:
		ui.reset_zoom()

func raycast_monitors(ray_origin: Vector3, ray_dir: Vector3) -> Dictionary:
	var best_id: int = -1
	var best_t: float = 1e6
	var best_uv := Vector2.ZERO

	for i in range(anchors.size()):
		var anchor: Node3D = anchors[i]
		var norm: Vector3 = anchor.global_transform.basis.z.normalized()
		var denom: float = ray_dir.dot(norm)
		if absf(denom) < 1e-5:
			continue
		var center: Vector3 = anchor.global_position
		var t: float = (center - ray_origin).dot(norm) / denom
		if t <= 0.05 or t >= best_t:
			continue
		var hit_world: Vector3 = ray_origin + ray_dir * t
		var local_p: Vector3 = anchor.to_local(hit_world)
		var spec_sz: Vector2 = Config.monitor_specs[i].world_size as Vector2
		if absf(local_p.x) <= spec_sz.x * 0.5 and absf(local_p.y) <= spec_sz.y * 0.5:
			var isz: Vector2 = screen_sizes[i]
			var u: float = clampf(local_p.x / isz.x + 0.5, 0.0, 1.0)
			var v: float = clampf(0.5 - (local_p.y - 0.004) / isz.y, 0.0, 1.0)
			best_t = t
			best_id = i
			best_uv = Vector2(u, v)

	if best_id == -1:
		return {}
	return { "id": best_id, "uv": best_uv, "dist": best_t }

func handle_monitor_wheel(mon_id: int, uv: Vector2, dir_step: float) -> bool:
	if mon_id >= 0 and mon_id < screen_uis.size():
		return screen_uis[mon_id].handle_scroll_wheel(uv, dir_step)
	return false

func get_selected_text(mon_id: int) -> String:
	if mon_id >= 0 and mon_id < screen_uis.size():
		return screen_uis[mon_id].get_selected_text()
	return ""

func is_monitor_dragging(mon_id: int) -> bool:
	if mon_id >= 0 and mon_id < screen_uis.size():
		return screen_uis[mon_id].is_dragging_desktop_window()
	return false

func forward_mouse_motion(mon_id: int, uv: Vector2, left_pressed: bool = false) -> void:
	if mon_id < 0 or mon_id >= viewports.size():
		return
	var vp: SubViewport = viewports[mon_id]
	var pos := Vector2(uv.x * float(vp.size.x), uv.y * float(vp.size.y))
	var prev: Vector2 = _last_vp_pos.get(mon_id, pos)
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.relative = pos - prev
	if left_pressed:
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	_last_vp_pos[mon_id] = pos
	vp.push_input(ev)

func forward_mouse_click(mon_id: int, uv: Vector2, pressed: bool) -> void:
	if mon_id < 0 or mon_id >= viewports.size():
		return
	var vp: SubViewport = viewports[mon_id]
	var pos := Vector2(uv.x * float(vp.size.x), uv.y * float(vp.size.y))
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	vp.push_input(ev)
