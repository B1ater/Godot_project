extends Node3D
class_name Finale3DStage

## v20 真实 3D 终章舞台：
## 1. Lian 第一人称 3D 暗黑红门走廊逃生（自动滑开红门、远处 CTRL-00 强光、180° 回头撞见拎着小车残片的小黑、强光背影 guy 阻敌）
## 2. 真结局纯白 3D 镜面水世界（Shader 镜面反射与脚步涟漪 + 第一人称 Camera3D WASD 行走与鼠标环顾）

const CORRIDOR_ORIGIN := Vector3(0.0, 0.0, -60.0)
const WATER_ORIGIN := Vector3(0.0, 0.0, -160.0)
const WATER_WALL_Z := -6.2
const WATER_DESK_Z := -9.15
const WATER_DESK_CLEARANCE := Vector2(1.76, 0.69)

var _world_env: WorldEnvironment
var _main_cam: Camera3D
var _saved_bg_mode: Environment.BGMode
var _saved_bg_col: Color
var _saved_fog_enabled: bool
var _saved_fog_col: Color
var _saved_fog_density: float
var _saved_amb_source: Environment.AmbientSource = Environment.AMBIENT_SOURCE_BG
var _saved_amb_col: Color = Color.BLACK
var _saved_amb_energy: float = 0.0
var _saved_sky: Sky = null
var _water_snow: GPUParticles3D
var _white_env_active: bool = false

# 走廊 3D 节点
var _corridor_root: Node3D
var _corridor_cam: Camera3D
var _door_left: MeshInstance3D
var _door_right: MeshInstance3D
var _door_led_mat: StandardMaterial3D
var _shadow_node: Node3D
var _guy_node: Node3D
var _shadow_actor: Dictionary
var _guy_actor: Dictionary
var _rescue_light: OmniLight3D
var _doorway_spot: SpotLight3D

# 纯白镜面水世界 3D 节点
var _water_root: Node3D
var _water_cam: Camera3D
var _water_mat: ShaderMaterial
var _water_yaw: float = 0.0
var _water_pitch: float = -0.05
var _water_player_pos: Vector3 = Vector3(0.0, 1.62, 0.0)
var _water_bob_phase: float = 0.0
var _water_bob_weight := 0.0
var _water_step_acc: float = 0.0
var _water_steps := PackedVector3Array([Vector3(0, 0, 10), Vector3(0, 0, 10), Vector3(0, 0, 10)])
var _water_step_side := -1.0
var _water_wall: Node3D
var _water_wall_left: MeshInstance3D
var _water_wall_right: MeshInstance3D
var _water_wall_open := 0.0
var _water_wall_revealed := false
var _last_phase: String = ""

func setup(world_env: WorldEnvironment, main_cam: Camera3D) -> void:
	_world_env = world_env
	_main_cam = main_cam
	if _world_env != null and _world_env.environment != null:
		var env: Environment = _world_env.environment
		_saved_bg_mode = env.background_mode
		_saved_bg_col = env.background_color
		_saved_fog_enabled = env.fog_enabled
		_saved_fog_col = env.fog_light_color
		_saved_fog_density = env.fog_density
		_saved_amb_source = env.ambient_light_source
		_saved_amb_col = env.ambient_light_color
		_saved_amb_energy = env.ambient_light_energy
		_saved_sky = env.sky
	_build_corridor_stage()
	_build_water_stage()

func _add_ctrl00_exit_outline() -> void:
	# A dim practical marker, not a light source: the passage and exposure stay unchanged.
	var outline := Node3D.new()
	outline.name = "CTRL00ExitOutline"
	outline.position = Vector3(0.0, 0.0, -18.82)
	_corridor_root.add_child(outline)
	var amber := StandardMaterial3D.new()
	amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amber.albedo_color = Color("#62452e")
	var lintel := BoxMesh.new()
	lintel.size = Vector3(1.88, 0.07, 0.016)
	var jamb := BoxMesh.new()
	jamb.size = Vector3(0.065, 2.26, 0.016)
	for index in range(3):
		var strip := MeshInstance3D.new()
		strip.mesh = lintel if index == 0 else jamb
		strip.material_override = amber
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.position = Vector3(0.0, 2.30, 0.0) if index == 0 else Vector3(-0.91 if index == 1 else 0.91, 1.16, 0.0)
		outline.add_child(strip)

func _make_std_mat(col: Color, tex: Texture2D = null, rough: float = 0.85, emit_col: Color = Color.BLACK, emit_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if tex != null:
		mat.albedo_texture = tex
	mat.roughness = rough
	if emit_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emit_col
		mat.emission_energy_multiplier = emit_energy
	return mat

func _build_corridor_stage() -> void:
	_corridor_root = Node3D.new()
	_corridor_root.position = CORRIDOR_ORIGIN
	_corridor_root.visible = false
	add_child(_corridor_root)

	# 极简纯平暗黑混凝土通道（宽 3.4m，高 3.1m，长 22m：z=+3 到 z=-19，零管道杂物）
	var flat_floor_mat := _make_std_mat(Color("#121315"), null, 0.72)
	var flat_wall_mat := _make_std_mat(Color("#0c0d0f"), null, 0.92)
	var flat_ceil_mat := _make_std_mat(Color("#08090a"), null, 0.95)

	var floor_m := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = Vector2(3.4, 22.0)
	floor_m.mesh = fp
	floor_m.position = Vector3(0.0, 0.0, -8.0)
	floor_m.material_override = flat_floor_mat
	_corridor_root.add_child(floor_m)

	var ceil_m := MeshInstance3D.new()
	var cp := PlaneMesh.new()
	cp.size = Vector2(3.4, 22.0)
	ceil_m.mesh = cp
	ceil_m.position = Vector3(0.0, 3.1, -8.0)
	ceil_m.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	ceil_m.material_override = flat_ceil_mat
	_corridor_root.add_child(ceil_m)

	var wbox := BoxMesh.new()
	wbox.size = Vector3(0.18, 3.1, 22.0)
	var wl := MeshInstance3D.new()
	wl.mesh = wbox
	wl.position = Vector3(-1.79, 1.55, -8.0)
	wl.material_override = flat_wall_mat
	_corridor_root.add_child(wl)

	var wr := MeshInstance3D.new()
	wr.mesh = wbox
	wr.position = Vector3(1.79, 1.55, -8.0)
	wr.material_override = flat_wall_mat
	_corridor_root.add_child(wr)

	# 前方尽头保持暗场，仅保留 CTRL-00 门框的低亮轮廓。
	var far_wall := MeshInstance3D.new()
	var fw_box := BoxMesh.new()
	fw_box.size = Vector3(3.6, 3.1, 0.2)
	far_wall.mesh = fw_box
	far_wall.position = Vector3(0.0, 1.55, -19.0)
	far_wall.material_override = _make_std_mat(Color("#050506"), null, 0.96)
	_corridor_root.add_child(far_wall)
	_add_ctrl00_exit_outline()

	# 身后门外唯一强白光源（纯白过曝背景面 + 唯一顺走廊射入的聚光灯）
	var outside_white := MeshInstance3D.new()
	var ow_mesh := PlaneMesh.new()
	ow_mesh.size = Vector2(4.2, 3.6)
	outside_white.mesh = ow_mesh
	outside_white.position = Vector3(0.0, 1.55, 2.75)
	outside_white.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	outside_white.material_override = _make_std_mat(Color("#ffffff"), null, 0.05, Color("#ffffff"), 7.5)
	_corridor_root.add_child(outside_white)

	_doorway_spot = SpotLight3D.new()
	_doorway_spot.position = Vector3(0.0, 2.05, 2.15)
	_doorway_spot.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	_doorway_spot.light_color = Color("#ffffff")
	_doorway_spot.light_energy = 15.0
	_doorway_spot.spot_range = 24.0
	_doorway_spot.spot_angle = 54.0
	_doorway_spot.spot_attenuation = 1.15
	_doorway_spot.shadow_enabled = true
	_corridor_root.add_child(_doorway_spot)

	_rescue_light = OmniLight3D.new()
	_rescue_light.position = Vector3(0.0, 1.85, 1.45)
	_rescue_light.light_color = Color("#f6fbff")
	_rescue_light.light_energy = 4.2
	_rescue_light.omni_range = 16.0
	_corridor_root.add_child(_rescue_light)

	# 入口自动滑开的 3D 红门（z = +0.4）
	var door_panel_mesh := BoxMesh.new()
	door_panel_mesh.size = Vector3(1.72, 2.9, 0.14)
	var red_door_mat := _make_std_mat(Color("#2a0b0d"), null, 0.72)

	_door_left = MeshInstance3D.new()
	_door_left.mesh = door_panel_mesh
	_door_left.position = Vector3(-0.86, 1.45, 0.4)
	_door_left.material_override = red_door_mat
	_corridor_root.add_child(_door_left)

	_door_right = MeshInstance3D.new()
	_door_right.mesh = door_panel_mesh
	_door_right.position = Vector3(0.86, 1.45, 0.4)
	_door_right.material_override = red_door_mat
	_corridor_root.add_child(_door_right)

	var led_bar := MeshInstance3D.new()
	var led_m := BoxMesh.new()
	led_m.size = Vector3(0.75, 0.10, 0.16)
	led_bar.mesh = led_m
	led_bar.position = Vector3(0.0, 2.98, 0.42)
	_door_led_mat = _make_std_mat(Color("#ff3a3a"), null, 0.2, Color("#ff3a3a"), 2.4)
	led_bar.material_override = _door_led_mat
	_corridor_root.add_child(led_bar)

	# Two matte silhouettes: tall and narrow with two eye points, or stockier with a jacket.
	_shadow_node = Node3D.new()
	_shadow_node.visible = false
	_corridor_root.add_child(_shadow_node)
	_shadow_actor = _make_corridor_actor(_shadow_node, true)

	_guy_node = Node3D.new()
	_guy_node.visible = false
	_corridor_root.add_child(_guy_node)
	_guy_actor = _make_corridor_actor(_guy_node, false)

	_corridor_cam = Camera3D.new()
	_corridor_cam.fov = 64.0
	_corridor_cam.near = 0.05
	_corridor_cam.far = 60.0
	_corridor_cam.position = Vector3(0.0, 1.50, 2.0)
	_corridor_root.add_child(_corridor_cam)

func _actor_shape(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	part.material_override = mat
	parent.add_child(part)
	return part

func _actor_box(parent: Node3D, dimensions: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _actor_shape(parent, mesh, pos, mat)

func _actor_capsule(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 4
	return _actor_shape(parent, mesh, pos, mat)

func _make_corridor_actor(root: Node3D, shadow: bool) -> Dictionary:
	root.name = "ShadowSilhouette" if shadow else "GuySilhouette"
	var cloth := _make_std_mat(Color("#191e23") if shadow else Color("#6b7881"), null, 0.94)
	var trim := cloth if shadow else _make_std_mat(Color("#495560"), null, 0.94)
	var hips := 1.13 if shadow else 0.92
	var shoulders := 1.92 if shadow else 1.55
	var width := 0.24 if shadow else 0.29
	var body := Node3D.new()
	body.position.y = hips
	root.add_child(body)
	var jacket := CylinderMesh.new()
	jacket.height = shoulders - hips + 0.12
	jacket.top_radius = width
	jacket.bottom_radius = width * (0.58 if shadow else 0.78)
	jacket.radial_segments = 10
	var trunk := _actor_shape(body, jacket, Vector3(0.0, jacket.height * 0.43, 0.0), cloth)
	trunk.scale.z = 0.58 if shadow else 0.65
	var head_y := shoulders - hips + (0.31 if shadow else 0.24)
	_actor_capsule(body, 0.082, 0.21, Vector3(0.0, head_y - 0.19, 0.0), trim)
	var head := _actor_capsule(body, 0.17 if shadow else 0.145, 0.43 if shadow else 0.34, Vector3(0.0, head_y, 0.0), cloth)
	head.scale.z = 0.88
	if shadow:
		var eyes := _make_std_mat(Color("#d8e6f1"), null, 0.28, Color("#a8d8f1"), 1.0)
		for x: float in [-0.068, 0.068]:
			_actor_capsule(body, 0.026, 0.056, Vector3(x, head_y + 0.026, -0.147), eyes)
	var arms: Array[MeshInstance3D] = []
	var legs: Array[MeshInstance3D] = []
	var feet: Array[MeshInstance3D] = []
	var hands: Array[MeshInstance3D] = []
	for i in range(2):
		for segment in range(2):
			arms.append(_actor_capsule(root, 0.060 if shadow else 0.075, 1.0, Vector3.ZERO, cloth))
			legs.append(_actor_capsule(root, 0.071 if shadow else 0.087, 1.0, Vector3.ZERO, trim))
		feet.append(_actor_box(root, Vector3(0.145, 0.10, 0.25), Vector3.ZERO, trim))
		hands.append(_actor_capsule(root, 0.068, 0.14, Vector3.ZERO, trim))
	return {"body": body, "hips": hips, "shoulders": shoulders, "width": width, "arms": arms, "legs": legs, "feet": feet, "hands": hands}

func _set_actor_segment(part: MeshInstance3D, start: Vector3, finish: Vector3) -> void:
	var axis := (finish - start).normalized()
	var cross := Vector3.FORWARD if absf(axis.dot(Vector3.RIGHT)) > 0.94 else Vector3.RIGHT
	var z := cross.cross(axis).normalized()
	var x := axis.cross(z).normalized()
	part.transform = Transform3D(Basis(x, axis * maxf(start.distance_to(finish) + 0.115, 0.12), z), start.lerp(finish, 0.5))

func _actor_joint(start: Vector3, finish: Vector3, limb_half: float, pole: Vector3) -> Vector3:
	var offset := finish - start
	var axis := offset.normalized()
	var bend := (pole - axis * pole.dot(axis)).normalized()
	var rise := sqrt(maxf(0.0, limb_half * limb_half - offset.length_squared() * 0.25))
	return start.lerp(finish, 0.5) + bend * rise

func _pose_corridor_actor(actor: Dictionary, root: Node3D, walk_distance: float, walk_blend: float, lean: float, stance: float, hand_target: Vector3 = Vector3.INF, yield_pose: float = 0.0) -> void:
	var body: Node3D = actor.body
	body.rotation.x = lean
	body.position.y = float(actor.hips) - stance * 0.07 + cos(walk_distance * TAU * 2.0 / 1.7) * 0.026 * walk_blend
	var arms: Array[MeshInstance3D] = actor.arms
	var legs: Array[MeshInstance3D] = actor.legs
	var feet: Array[MeshInstance3D] = actor.feet
	var hands: Array[MeshInstance3D] = actor.hands
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var phase := fposmod(walk_distance / 1.7 + float(i) * 0.5, 1.0)
		# Stance: the foot moves backwards relative to the root as the body passes above it.
		var swing := smoothstep(0.55, 1.0, phase)
		var stride_z := lerpf(-0.46, 0.46, phase / 0.55) if phase < 0.55 else lerpf(0.46, -0.46, swing)
		var lift := sin(PI * clampf((phase - 0.55) / 0.45, 0.0, 1.0)) * 0.16
		var ankle := Vector3(side * (0.13 + stance * 0.11), 0.10 + lift * walk_blend, stride_z * walk_blend + side * stance * 0.27)
		var hip := Vector3(side * 0.12, body.position.y, 0.0)
		var knee := _actor_joint(hip, ankle, float(actor.hips) * 0.51, Vector3.FORWARD)
		_set_actor_segment(legs[2 * i], hip, knee)
		_set_actor_segment(legs[2 * i + 1], knee, ankle)
		feet[i].position = ankle + Vector3(0.0, -0.049, -0.055)
		var shoulder := body.transform * Vector3(side * float(actor.width), float(actor.shoulders) - float(actor.hips) - 0.03, 0.0)
		var half_arm := 0.40 if float(actor.hips) > 1.0 else 0.34
		var wrist := shoulder + Vector3(side * 0.045, -0.67 + stride_z * 0.12 * walk_blend, -stride_z * 1.02 * walk_blend)
		if hand_target != Vector3.INF:
			wrist = root.to_local(hand_target) + Vector3(side * 0.13, -0.14 * float(i), 0.0)
		elif yield_pose > 0.0:
			wrist += Vector3(side * yield_pose * 0.12, yield_pose * 0.48, -yield_pose * 0.24)
		wrist = shoulder + (wrist - shoulder).limit_length(half_arm * 1.91)
		var elbow := _actor_joint(shoulder, wrist, half_arm, Vector3(side * 0.32, -0.25, 0.92))
		_set_actor_segment(arms[2 * i], shoulder, elbow)
		_set_actor_segment(arms[2 * i + 1], elbow, wrist)
		hands[i].position = wrist

func _build_water_stage() -> void:
	_water_root = Node3D.new()
	_water_root.position = WATER_ORIGIN
	_water_root.visible = false
	add_child(_water_root)

	# 开阔镜面水域；近处白墙后藏着一张只供观看的值班桌。
	var water_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400.0, 400.0)
	pm.subdivide_width = 48
	pm.subdivide_depth = 48
	water_mesh.mesh = pm
	water_mesh.position = Vector3(0.0, 0.0, 0.0)

	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded;

uniform vec2 player_xz = vec2(0.0, 0.0);
uniform vec3 footfalls[3];

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2(p);
		p = p * 2.05 + vec2(17.1, 31.7);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam_wp = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 view_dir = normalize(wp - cam_wp);
	// 反射射线指向上方天空，实现真实的水平镜面天空倒影
	vec3 refl_dir = normalize(vec3(view_dir.x, abs(view_dir.y) + 0.001, view_dir.z));
	vec2 local_xz = wp.xz - vec2(0.0, -160.0);
	float dist_cam = length(local_xz - player_xz);

	// 脚步同心水波涟漪扰动倒影
	float rip = 0.0;
	for (int i = 0; i < 3; i++) {
		float age = footfalls[i].z;
		float d = length(local_xz - footfalls[i].xy);
		float radius = 0.22 + age * 1.65;
		float ring = exp(-abs(d - radius) * 15.0);
		ring += 0.45 * exp(-abs(d - max(0.10, radius - 0.26)) * 18.0);
		rip = max(rip, ring * (1.0 - smoothstep(0.22, 1.50, age)));
	}
	rip = clamp(rip, 0.0, 1.0);

	vec2 cloud_uv = refl_dir.xz / (refl_dir.y + 0.24) * 1.15 + vec2(TIME * 0.018, TIME * 0.012);
	cloud_uv += vec2(rip * 0.12);
	float c1 = fbm(cloud_uv * 1.35);
	float c2 = fbm(cloud_uv * 2.9 - vec2(TIME * 0.025, 0.0));
	float cloud = smoothstep(0.32, 0.78, c1 * 0.72 + c2 * 0.28);

	vec3 zenith = vec3(0.11, 0.19, 0.28);
	vec3 mid_sky = vec3(0.24, 0.35, 0.45);
	vec3 horizon = vec3(0.45, 0.54, 0.61);
	vec3 cloud_col = vec3(0.68, 0.75, 0.81);

	float elev = clamp(refl_dir.y, 0.0, 1.0);
	vec3 sky_refl = mix(horizon, mix(mid_sky, zenith, smoothstep(0.18, 0.85, elev)), smoothstep(0.0, 0.45, elev));
	sky_refl = mix(sky_refl, cloud_col, cloud * 0.58 * smoothstep(0.02, 0.28, elev));
	// 镜面水底微暗压低一点亮度，增强天地镜面质感
	vec3 water_col = sky_refl * 0.90;

	// 世界空间水面微澜与反光纹理（让 WASD 移动时有极强的地面流动视差感）
	float w_pat = fbm(local_xz * 0.32 + vec2(TIME * 0.22, -TIME * 0.16));
	float w_fine = sin(local_xz.x * 1.4 + local_xz.y * 0.9 + TIME * 1.6) * 0.5 + 0.5;
	water_col += vec3(0.06, 0.08, 0.10) * (w_pat - 0.5) * smoothstep(55.0, 4.0, dist_cam);
	water_col += vec3(0.04, 0.06, 0.08) * w_fine * smoothstep(30.0, 2.0, dist_cam);
	// 脚步清晰白色同心涟漪
	water_col = mix(water_col, vec3(0.29, 0.51, 0.65), rip * 0.59);
	vec2 under_desk = (local_xz - vec2(0.0, -9.15)) / vec2(2.15, 0.95);
	water_col *= 1.0 - 0.20 * (1.0 - smoothstep(0.18, 1.20, length(under_desk)));
	// 远处地平线自然衔接雾蓝天空
	float fog_f = smoothstep(28.0, 155.0, dist_cam);
	ALBEDO = mix(water_col, horizon, fog_f);
}
"""
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = sh
	water_mesh.material_override = _water_mat
	_water_root.add_child(water_mesh)
	_build_water_desk_reveal()

	# 轻盈飘落的白色微雪粒子（与参考图氛围一致，随玩家位置移动）
	_water_snow = GPUParticles3D.new()
	_water_snow.amount = 420
	_water_snow.lifetime = 6.5
	_water_snow.preprocess = 4.0
	_water_snow.local_coords = false
	_water_snow.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 30, 80))
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(22.0, 10.0, 22.0)
	pmat.direction = Vector3(0.15, -1.0, 0.08)
	pmat.spread = 14.0
	pmat.gravity = Vector3(0.0, -0.35, 0.0)
	pmat.initial_velocity_min = 0.65
	pmat.initial_velocity_max = 1.45
	pmat.scale_min = 0.5
	pmat.scale_max = 1.25
	_water_snow.process_material = pmat
	var snow_q := QuadMesh.new()
	snow_q.size = Vector2(0.055, 0.055)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.92, 0.96, 1.0, 0.72)
	snow_q.material = smat
	_water_snow.draw_pass_1 = snow_q
	_water_snow.position = Vector3(0.0, 8.0, 0.0)
	_water_root.add_child(_water_snow)

	_water_cam = Camera3D.new()
	_water_cam.fov = 68.0
	_water_cam.near = 0.05
	_water_cam.far = 240.0
	_water_cam.position = _water_player_pos
	_water_root.add_child(_water_cam)

func _water_reveal_box(parent: Node3D, dimensions: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	node.mesh = box
	node.position = at
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _build_water_desk_reveal() -> void:
	_water_wall = Node3D.new()
	_water_wall.name = "PaleWall"
	_water_wall.position.z = WATER_WALL_Z
	_water_root.add_child(_water_wall)
	var wall_mat := _make_std_mat(Color("#b9c9d0"))
	wall_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_water_wall_left = _water_reveal_box(_water_wall, Vector3(2.13, 2.26, 0.16), Vector3(-1.075, 1.13, 0.0), wall_mat)
	_water_wall_right = _water_reveal_box(_water_wall, Vector3(2.13, 2.26, 0.16), Vector3(1.075, 1.13, 0.0), wall_mat)

	var desk := Node3D.new()
	desk.name = "ObservationDesk"
	desk.position.z = WATER_DESK_Z
	_water_root.add_child(desk)
	var frame := _make_std_mat(Color("#34434a"))
	frame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_water_reveal_box(desk, Vector3(3.10, 0.08, 0.92), Vector3(0.0, 0.74, 0.0), frame)
	for x in [-1.37, 1.37]:
		for z in [-0.36, 0.36]:
			_water_reveal_box(desk, Vector3(0.10, 0.70, 0.10), Vector3(x, 0.35, z), frame)
	var top := MeshInstance3D.new()
	var top_mesh := PlaneMesh.new()
	top_mesh.size = Vector2(3.10, 0.92)
	top.mesh = top_mesh
	top.position.y = 0.783
	var top_mat := _make_std_mat(Color("#d5e6e9"), preload("res://assets/textures/desk_top.png"))
	top_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	top.material_override = top_mat
	desk.add_child(top)
	var front := MeshInstance3D.new()
	var front_mesh := QuadMesh.new()
	front_mesh.size = Vector2(3.10, 0.25)
	front.mesh = front_mesh
	front.position = Vector3(0.0, 0.60, 0.463)
	var front_mat := _make_std_mat(Color("#d5e6e9"), preload("res://assets/textures/desk_front.png"))
	front_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	front.material_override = front_mat
	desk.add_child(front)

func _advance_water_movement(motion: Vector3) -> float:
	var start := _water_player_pos
	var next := start + motion
	next.x = clampf(next.x, -140.0, 140.0)
	next.z = clampf(next.z, -140.0, 140.0)
	# Keep the pale wall solid until its opening is wide enough to cross.
	if _water_wall_open < 0.37 and absf(next.x) < 2.30:
		if start.z > WATER_WALL_Z and next.z < WATER_WALL_Z + 0.24:
			next.z = WATER_WALL_Z + 0.24
	# Resolve each axis independently so it's possible to walk along and around the desk.
	if _inside_water_desk(Vector2(next.x, start.z)):
		next.x = start.x
	if _inside_water_desk(Vector2(next.x, next.z)):
		next.z = start.z
	_water_player_pos = next
	return start.distance_to(next)

func _inside_water_desk(at: Vector2) -> bool:
	return absf(at.x) < WATER_DESK_CLEARANCE.x and absf(at.y - WATER_DESK_Z) < WATER_DESK_CLEARANCE.y

func _update_water_wall(delta: float) -> void:
	if not _water_wall_revealed:
		_water_wall_revealed = Vector2(_water_player_pos.x, _water_player_pos.z - WATER_WALL_Z).length_squared() < 3.0 * 3.0
	if _water_wall_revealed:
		var open_time := 0.52 if GameState.reduced_effects else 0.92
		_water_wall_open = move_toward(_water_wall_open, 1.0, delta / open_time)
	var slide := smoothstep(0.0, 1.0, _water_wall_open) * 2.25
	_water_wall_left.position.x = -1.075 - slide
	_water_wall_right.position.x = 1.075 + slide
	_water_wall.visible = _water_wall_open < 1.0

func _set_white_environment(active: bool) -> void:
	if _white_env_active == active or _world_env == null or _world_env.environment == null:
		return
	_white_env_active = active
	var env: Environment = _world_env.environment
	if active:
		var sky := Sky.new()
		var sky_sh := Shader.new()
		sky_sh.code = """shader_type sky;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2(p);
		p = p * 2.05 + vec2(17.1, 31.7);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float elev = clamp(d.y, 0.0, 1.0);
	vec2 uv = d.xz / (abs(d.y) + 0.24) * 1.15 + vec2(TIME * 0.018, TIME * 0.012);
	float c1 = fbm(uv * 1.35);
	float c2 = fbm(uv * 2.9 - vec2(TIME * 0.025, 0.0));
	float cloud = smoothstep(0.32, 0.78, c1 * 0.72 + c2 * 0.28);

	vec3 zenith = vec3(0.11, 0.19, 0.28);
	vec3 mid_sky = vec3(0.24, 0.35, 0.45);
	vec3 horizon = vec3(0.45, 0.54, 0.61);
	vec3 cloud_col = vec3(0.68, 0.75, 0.81);

	vec3 col = mix(horizon, mix(mid_sky, zenith, smoothstep(0.18, 0.85, elev)), smoothstep(0.0, 0.45, elev));
	col = mix(col, cloud_col, cloud * 0.62 * smoothstep(0.02, 0.28, elev));
	COLOR = col;
}
"""
		var sky_mat := ShaderMaterial.new()
		sky_mat.shader = sky_sh
		sky.sky_material = sky_mat
		env.sky = sky
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("#586c7e")
		env.ambient_light_energy = 0.65
		env.fog_enabled = false
	else:
		env.sky = _saved_sky
		env.background_mode = _saved_bg_mode
		env.background_color = _saved_bg_col
		env.ambient_light_source = _saved_amb_source
		env.ambient_light_color = _saved_amb_col
		env.ambient_light_energy = _saved_amb_energy
		env.fog_enabled = _saved_fog_enabled
		env.fog_light_color = _saved_fog_col
		env.fog_density = _saved_fog_density

func _input(ev: InputEvent) -> void:
	if GameState.finale_phase != "TRUE_END_WATER" or GameState.water_exit_modal_open or GameState.finale_timer < 0.8:
		return
	if ev is InputEventMouseMotion:
		var mm: InputEventMouseMotion = ev as InputEventMouseMotion
		_water_yaw -= mm.relative.x * 0.0028
		_water_pitch = clampf(_water_pitch - mm.relative.y * 0.0022, -0.65, 0.65)

func _process(delta: float) -> void:
	var fp: String = GameState.finale_phase
	if fp != _last_phase:
		_last_phase = fp
		_on_phase_changed(fp)

	if fp == "CORRIDOR_3D":
		_update_corridor_3d()
	elif fp == "TRUE_END_WATER":
		_update_water_3d(delta)

func _on_phase_changed(fp: String) -> void:
	_corridor_root.visible = (fp == "CORRIDOR_3D")
	_water_root.visible = (fp == "TRUE_END_WATER")
	_set_white_environment(fp == "TRUE_END_WATER")
	if fp == "CORRIDOR_3D":
		_corridor_cam.current = true
	elif fp == "TRUE_END_WATER":
		_water_player_pos = Vector3(0.0, 1.62, 0.0)
		_water_yaw = 0.0
		# 衔接医院仰头甩镜：初入天空镜面世界时仰望阴云苍穹，随后平滑落回水平镜面
		_water_pitch = -0.04 if GameState.reduced_effects else 0.18
		for i in range(_water_steps.size()):
			_water_steps[i] = Vector3(0.0, 0.0, 10.0)
		_water_step_side = -1.0
		_water_wall_open = 0.0
		_water_wall_revealed = false
		_update_water_wall(0.0)
		_water_bob_phase = 0.0
		_water_bob_weight = 0.0
		_water_step_acc = 0.0
		_water_cam.current = true
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif _main_cam != null:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_main_cam.current = true

func _update_corridor_3d() -> void:
	var t: float = GameState.finale_timer
	var calm := GameState.reduced_effects
	var bob: float = 0.0 if calm else sin(t * 8.8) * 0.026

	# 入口红门在背后滑开，门外纯白强光作为唯一光源洒进通道
	var open_p: float = clampf(t / 1.1, 0.0, 1.0)
	var ease_o: float = 1.0 - pow(1.0 - open_p, 3.0)
	_door_left.position.x = lerpf(-0.86, -2.25, ease_o)
	_door_right.position.x = lerpf(0.86, 2.25, ease_o)
	var green_led: bool = t >= 0.25
	_door_led_mat.albedo_color = Color("#46e87c") if green_led else Color("#ff3a3a")
	_door_led_mat.emission = _door_led_mat.albedo_color

	if t < 3.4:
		# 第一幕：Lian 面朝漆黑通道深处往前走，此时还没回头，看不到身后强光与小黑
		var p: float = t / 3.4
		_shadow_node.visible = false
		_guy_node.visible = false
		_rescue_light.light_energy = 4.2
		_doorway_spot.light_energy = 15.0
		_corridor_cam.position = Vector3(0.0, 1.50 + bob, lerpf(1.9, -7.2, p))
		_corridor_cam.rotation = Vector3(-0.02, 0.0, 0.0)
	elif t < 6.0:
		# 第二幕：急促脚步逼近 -> 3D 相机 180° 猛然回头，才看见门外强白光与高速扑追而来的小黑！
		var p2: float = (t - 3.4) / 2.6
		var turn_p := smoothstep(3.45, 4.20, t)
		var ease_turn := (0.0 if t < 3.77 else 1.0) if calm else turn_p
		_shadow_node.visible = true
		_guy_node.visible = false
		_rescue_light.light_energy = lerpf(5.0, 8.5, p2)
		_doorway_spot.light_energy = 13.0
		var chase_distance := 6.10 * p2
		_shadow_node.position = Vector3(0.0, 0.0, 0.7 - chase_distance)
		_shadow_node.rotation = Vector3.ZERO
		_pose_corridor_actor(_shadow_actor, _shadow_node, chase_distance, 1.0, -0.18, 0.0)
		_corridor_cam.position = Vector3(0.0, 1.48, lerpf(-7.2, -9.2, p2))
		_corridor_cam.rotation = Vector3(0.02, lerpf(0.0, PI, ease_turn), 0.0)
	elif t < 9.0:
		# Guy enters from the side, plants his lead foot, and makes contact before the pair move back.
		var enter := smoothstep(6.00, 6.53, t)
		var impact := smoothstep(6.46, 6.73, t)
		var retreat := smoothstep(6.72, 8.68, t)
		var recover := smoothstep(8.45, 8.95, t)
		var settle := smoothstep(6.32, 6.56, t)
		var halt := smoothstep(6.08, 6.53, t)
		var push_dist := retreat * 2.08
		_shadow_node.visible = true
		_guy_node.visible = true
		_rescue_light.light_energy = lerpf(8.5, 9.6, smoothstep(6.14, 7.0, t))
		_doorway_spot.light_energy = lerpf(13.0, 11.5, retreat)
		_shadow_node.position = Vector3(0.20 * impact, 0.0, -5.4 - 0.53 * halt + push_dist)
		_shadow_node.rotation.y = 0.26 * impact
		_guy_node.position = Vector3(lerpf(-1.47, -0.47, enter) - 0.18 * recover, 0.0, -6.20 + push_dist + 0.20 * impact)
		var to_shadow := _shadow_node.position - _guy_node.position
		_guy_node.rotation.y = atan2(-to_shadow.x, -to_shadow.z)
		var retreat_walk := smoothstep(6.79, 7.17, t) * (1.0 - smoothstep(8.24, 8.70, t))
		_pose_corridor_actor(_shadow_actor, _shadow_node, 6.10 + 0.53 * halt - push_dist, maxf(1.0 - settle, retreat_walk), lerpf(-0.18, 0.19, impact) - 0.11 * recover, impact * (1.0 - retreat_walk * 0.65), Vector3.INF, impact * (1.0 - 0.45 * recover))
		var contact_local := Vector3(-0.19, 1.49, -0.08)
		var inward := _shadow_node.to_global(contact_local)
		var idle_hand := _guy_node.to_global(Vector3(0.0, 1.15, -0.22))
		var hold_point := idle_hand.lerp(inward, smoothstep(6.22, 6.50, t) * (1.0 - 0.34 * recover))
		_pose_corridor_actor(_guy_actor, _guy_node, enter + push_dist, maxf(1.0 - settle, retreat_walk), -0.24 * impact + 0.12 * recover, settle * (1.0 - 0.68 * retreat_walk), hold_point)
		_corridor_cam.position = Vector3(0.0, 1.48, lerpf(-9.2, -10.8, (t - 6.0) / 3.0))
		_corridor_cam.rotation = Vector3(0.0, PI, 0.0)
	else:
		# 第四幕：Lian 立刻转回身冲进前方漆黑的 CTRL-00 房间！
		var p4: float = clampf((t - 9.0) / 1.8, 0.0, 1.0)
		var ease_tb := (0.0 if t < 9.30 else 1.0) if calm else smoothstep(9.02, 9.62, t)
		_corridor_cam.position = Vector3(0.0, 1.50, lerpf(-10.8, -18.2, p4))
		_corridor_cam.rotation = Vector3(-0.02, lerpf(PI, TAU, ease_tb), 0.0)

func _update_water_3d(delta: float) -> void:
	for i in range(_water_steps.size()):
		var footfall := _water_steps[i]
		footfall.z = minf(footfall.z + delta, 10.0)
		_water_steps[i] = footfall
	# 弹窗打开时释放鼠标，关闭时重新捕获鼠标以支持 360° 自由环顾
	var want_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE if GameState.water_exit_modal_open else Input.MOUSE_MODE_CAPTURED
	if Input.get_mouse_mode() != want_mode:
		Input.set_mouse_mode(want_mode)
	var step_motion := 0.0
	if GameState.finale_timer < 0.8:
		_water_pitch = lerpf(_water_pitch, -0.06, clampf(delta * 3.0, 0.0, 1.0))
	if not GameState.water_exit_modal_open and GameState.finale_timer >= 0.8:
		if Input.is_physical_key_pressed(KEY_LEFT):
			_water_yaw += delta * 1.8
		if Input.is_physical_key_pressed(KEY_RIGHT):
			_water_yaw -= delta * 1.8
		var fwd := Vector3(-sin(_water_yaw), 0.0, -cos(_water_yaw))
		var right := Vector3(cos(_water_yaw), 0.0, -sin(_water_yaw))
		var mv := Vector3.ZERO
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			mv += fwd
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			mv -= fwd
		if Input.is_physical_key_pressed(KEY_D):
			mv += right
		if Input.is_physical_key_pressed(KEY_A):
			mv -= right
		if mv.length_squared() > 0.001:
			var travelled := _advance_water_movement(mv.normalized() * delta * 3.35)
			_water_step_acc += travelled
			_water_bob_phase += travelled * TAU / 1.28
			if _water_step_acc >= 1.28:
				_water_step_acc = fmod(_water_step_acc, 1.28)
				_water_steps[2] = _water_steps[1]
				_water_steps[1] = _water_steps[0]
				var step := _water_player_pos + right * _water_step_side * 0.16 - mv.normalized() * 0.36
				_water_steps[0] = Vector3(step.x, step.z, 0.0)
				_water_step_side *= -1.0
				AudioManager.play_water_step()
			step_motion = clampf(travelled / maxf(delta * 3.35, 0.001), 0.0, 1.0)
		_update_water_wall(delta)
	_water_bob_weight = move_toward(_water_bob_weight, step_motion, delta * 5.0)
	var step_bob := 0.0 if GameState.reduced_effects else sin(_water_bob_phase) * 0.021 * _water_bob_weight
	_water_cam.position = Vector3(_water_player_pos.x, 1.62 + step_bob, _water_player_pos.z)
	_water_cam.rotation = Vector3(_water_pitch, _water_yaw, 0.0)
	if _water_snow != null:
		_water_snow.position = Vector3(_water_player_pos.x, 8.0, _water_player_pos.z)
	if _water_mat != null:
		_water_mat.set_shader_parameter("player_xz", Vector2(_water_player_pos.x, _water_player_pos.z))
		_water_mat.set_shader_parameter("footfalls", _water_steps)
