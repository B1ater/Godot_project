extends Node3D
class_name SaveNotebook3D

## 桌面左下角可交互存档日记本：悬停/聚焦显示橙色边缘提示框，内嵌高清 SubViewport 支持左页存档与右页记事

const WORLD_SIZE := Vector2(0.42, 0.30)
const GREEN_ACCENT := Color("#72c97e")

var _vp: SubViewport
var _ui: NotebookUI
var _mat: ShaderMaterial
var _last_vp_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	position = Vector3(-1.04, 0.788, -0.98)
	rotation_order = EULER_ORDER_YXZ
	rotation_degrees = Vector3(-90.0, 10.0, 0.0)

	_vp = SubViewport.new()
	_vp.name = "VP_Notebook"
	_vp.size = Vector2i(NotebookUI.PAGE_W, NotebookUI.PAGE_H)
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.handle_input_locally = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)

	_ui = NotebookUI.new()
	_vp.add_child(_ui)

	var mesh_inst := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = WORLD_SIZE
	mesh_inst.mesh = quad

	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/screen_surface.gdshader") as Shader
	_mat.set_shader_parameter("screen_tex", _vp.get_texture())
	_mat.set_shader_parameter("accent_color", GREEN_ACCENT) # 绿色可交互边框提示
	_mat.set_shader_parameter("emission_strength", 0.34)     # 纸面自然微亮不刺眼
	_mat.set_shader_parameter("flicker_enabled", 0.0)
	_mat.set_shader_parameter("glass_sheen", 0.0)
	_mat.set_shader_parameter("hover_glow", 0.0)
	_mat.set_shader_parameter("focus_glow", 0.0)
	mesh_inst.material_override = _mat
	add_child(mesh_inst)

	GameState.state_changed.connect(_sync_glow)
	_sync_glow()

func _sync_glow() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("hover_glow", 1.0 if GameState.notebook_hovered else 0.0)
	_mat.set_shader_parameter("focus_glow", 1.0 if GameState.notebook_focused else 0.0)

func raycast_hit(ray_origin: Vector3, ray_dir: Vector3) -> Dictionary:
	var norm: Vector3 = global_transform.basis.z.normalized()
	var denom: float = ray_dir.dot(norm)
	if absf(denom) < 1e-5:
		return {}
	var t: float = (global_position - ray_origin).dot(norm) / denom
	if t <= 0.05:
		return {}
	var hit_world: Vector3 = ray_origin + ray_dir * t
	var local_p: Vector3 = to_local(hit_world)
	if absf(local_p.x) <= WORLD_SIZE.x * 0.5 and absf(local_p.y) <= WORLD_SIZE.y * 0.5:
		var u: float = clampf(local_p.x / WORLD_SIZE.x + 0.5, 0.0, 1.0)
		var v: float = clampf(0.5 - local_p.y / WORLD_SIZE.y, 0.0, 1.0)
		return { "uv": Vector2(u, v), "dist": t }
	return {}

func forward_mouse_motion(uv: Vector2) -> void:
	var pos := Vector2(uv.x * float(_vp.size.x), uv.y * float(_vp.size.y))
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.relative = pos - _last_vp_pos
	_last_vp_pos = pos
	_vp.push_input(ev)

func forward_mouse_click(uv: Vector2, pressed: bool) -> void:
	var pos := Vector2(uv.x * float(_vp.size.x), uv.y * float(_vp.size.y))
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	_vp.push_input(ev)
