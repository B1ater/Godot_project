extends Node3D
class_name RoomBuilder

## 1:1 复刻 2.5D 纸片立体书暗室 + Godot 4.7 AreaLight3D 克制光影 + 动态机柜灯/液冷气泡/CRT 雪花

var chair_mesh: MeshInstance3D
var back_wall_glow_mesh: MeshInstance3D
var pc_led_mesh: MeshInstance3D
var _cardboard_props: Array[Dictionary] = []
var _cardboard_collapsing: bool = false
var _cardboard_t: float = 0.0
var crt_static_img: Image
var crt_static_tex: ImageTexture

var rack_leds: Array[Dictionary] = []
var coolant_bubbles: Array[Dictionary] = []

var overhead_sodium_light: AreaLight3D
var _m06_red_light: OmniLight3D
var _ctrl00_back_door_root: Node3D
var _ctrl00_door_shadow: Node3D
var screen_bounce_light: AreaLight3D

var _ambient_clock: float = 0.0
var _crt_acc: float = 0.0
var _target_fog_density: float = 0.205
var _target_glow_alpha: float = 0.34
var _target_bounce_energy: float = 0.55

var _world_env: WorldEnvironment
var _has_saved_env_bg: bool = false
var _saved_env_bg_mode: Environment.BGMode = Environment.BG_COLOR
var _saved_env_bg_col: Color = Color("#0c1114")

func setup(world_env: WorldEnvironment) -> void:
	GameState.cardboard_collapse_requested.connect(trigger_cardboard_collapse)
	GameState.return_to_menu_immediate_requested.connect(reset_cardboard_props)
	_build_ceiling_ladder()
	_build_ctrl00_finale_props()
	_world_env = world_env
	if _world_env != null and _world_env.environment != null:
		_saved_env_bg_mode = _world_env.environment.background_mode
		_saved_env_bg_col = _world_env.environment.background_color
		_has_saved_env_bg = true
	_build_room_geometry()
	_build_lights()
	_build_dust_particles()
	GameState.ambient_mode_changed.connect(_on_ambient_mode_changed)
	_on_ambient_mode_changed(GameState.ambient_mode)

func _add_paper_surface(
	tex_name: String,
	world_size: Vector2,
	pos: Vector3,
	rot_deg: Vector3 = Vector3.ZERO,
	transparent: bool = true,
	crisp: bool = false,
	has_pbr: bool = false,
	soft_alpha: bool = false,
	unshaded: bool = false
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = world_size
	mi.mesh = quad
	mi.position = pos
	mi.rotation_order = EULER_ORDER_YXZ
	mi.rotation_degrees = rot_deg

	var mat := StandardMaterial3D.new()
	var tex_path := "res://assets/textures/%s.png" % tex_name
	if ResourceLoader.exists(tex_path):
		mat.albedo_texture = load(tex_path)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if crisp else BaseMaterial3D.TEXTURE_FILTER_NEAREST

	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		mat.roughness = 0.86
		mat.metallic = 0.04
		if has_pbr:
			var n_path := "res://assets/textures/%s_normal.png" % tex_name
			var r_path := "res://assets/textures/%s_roughness.png" % tex_name
			if ResourceLoader.exists(n_path):
				mat.normal_enabled = true
				mat.normal_texture = load(n_path)
				mat.normal_scale = 0.65
			if ResourceLoader.exists(r_path):
				mat.roughness_texture = load(r_path)
				mat.roughness = 1.0

	if transparent:
		if soft_alpha:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		else:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.08

	mi.material_override = mat
	add_child(mi)
	if tex_name != "floor":
		var wv: int = 2
		var d_sign: float = -1.0
		if tex_name in ["back_wall", "back_wall_glow", "side_wall_left", "side_wall_right", "cables_overhead"]:
			wv = 3
			d_sign = -1.0
		elif tex_name in ["coffee_can", "laptop_base", "led_dot_cyan", "led_dot_green", "led_dot_amber", "led_dot_rose", "bubble_dot"]:
			wv = 1
			d_sign = -1.0
		elif tex_name == "chair":
			wv = 2
			d_sign = 1.0
		var hh: float = world_size.y * 0.5 if absf(rot_deg.x) < 30.0 else 0.12
		_cardboard_props.append({
			"node": mi,
			"base_rot": mi.rotation_degrees,
			"base_pos": mi.position,
			"base_scale": mi.scale,
			"half_h": hh,
			"wave": wv,
			"delay": -1.0,
			"dir_sign": d_sign,
			"is_flat": absf(rot_deg.x) >= 30.0,
		})
	return mi

func _build_room_geometry() -> void:
	# 1. 后墙 + 独立辉光层
	_add_paper_surface("back_wall", Vector2(6.4, 3.5), Vector3(0.0, 1.72, -2.45), Vector3.ZERO, false, false, true)
	back_wall_glow_mesh = _add_paper_surface("back_wall_glow", Vector2(5.2, 2.8), Vector3(0.0, 1.68, -2.42), Vector3.ZERO, true, true, false, true, true)
	(back_wall_glow_mesh.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, 0.34)

	# 2. 左右侧墙 & 木板线缆地板
	_add_paper_surface("side_wall_left",  Vector2(4.6, 3.4), Vector3(-3.15, 1.7, -0.4), Vector3(0,  90, 0), false, false, true)
	_add_paper_surface("side_wall_right", Vector2(4.6, 3.4), Vector3( 3.15, 1.7, -0.4), Vector3(0, -90, 0), false, false, true)
	_add_paper_surface("floor",           Vector2(6.4, 5.4), Vector3(0.0, 0.0, -0.25),  Vector3(-90, 0, 0), false, false, true)

	# 3. 书桌桌面、桌沿抽屉与咖啡罐
	_add_paper_surface("desk_top",   Vector2(3.1, 0.92), Vector3(0.0, 0.78, -1.25), Vector3(-90, 0, 0), true, false, true)
	_add_paper_surface("desk_front", Vector2(3.1, 0.78), Vector3(0.0, 0.39, -0.79), Vector3.ZERO, true, false, true)
	_add_paper_surface("coffee_can", Vector2(0.12, 0.18), Vector3(-0.78, 0.87, -0.92), Vector3(0, 18, 0), true, false, false)

	# 4. 角落书堆、纸箱旧主机（含 LED）、复古音箱与电脑椅
	_add_paper_surface("book_stack_l1", Vector2(0.56, 0.72), Vector3(-1.68, 0.36, -0.95), Vector3(0,  24, 0), true)
	_add_paper_surface("book_stack_l2", Vector2(0.48, 0.52), Vector3(-2.18, 0.26, -1.62), Vector3(0,  36, 0), true)
	_add_paper_surface("book_stack_r1", Vector2(0.54, 0.66), Vector3( 1.88, 0.33, -1.42), Vector3(0, -26, 0), true)

	_add_paper_surface("left_pc_box", Vector2(0.82, 0.78), Vector3(-2.02, 0.39, -1.28), Vector3(0, 32, 0), true)
	pc_led_mesh = _add_paper_surface("led_dot_cyan", Vector2(0.05, 0.05), Vector3(-1.85, 0.56, -1.16), Vector3(0, 32, 0), true, true, false, true, true)

	_add_paper_surface("right_speaker_box", Vector2(0.88, 0.82), Vector3(2.08, 0.41, -1.36), Vector3(0, -34, 0), true)
	chair_mesh = _add_paper_surface("chair", Vector2(0.72, 1.06), Vector3(0.02, 0.54, -0.34), Vector3(0, -18, 0), true)

	# 5. 左右服务器机柜与异步闪烁 LED 矩阵
	_add_server_rack("server_rack_l", 711, Vector2(0.88, 1.98), Vector3(-2.18, 1.00, -1.96),  26.0)
	_add_server_rack("server_rack_r", 712, Vector2(0.92, 2.04), Vector3( 2.18, 1.03, -1.88), -28.0)

	# 6. 3 处液冷散热机组与循环管路
	_add_liquid_cooler("liquid_cooler_r", 721, Vector2(0.58, 0.96), Vector3( 1.88, 0.49, -1.24), -36.0)
	_add_liquid_cooler("liquid_cooler_l", 722, Vector2(0.44, 0.70), Vector3(-1.82, 0.36, -1.52),  32.0)

	_add_paper_surface("liquid_tower_big", Vector2(1.06, 2.12), Vector3(2.62, 1.07, -1.04), Vector3(0, -56, 0), true, false, true)
	_add_paper_surface("coolant_pipes",    Vector2(0.92, 1.36), Vector3(2.38, 1.24, -1.48), Vector3(0, -42, 0), true)
	_spawn_big_tower_fx()

	# 7. 左右大屁股 CRT 堆叠、右侧动态扫描雪花层与笔记本底座
	_add_paper_surface("crt_stack_left",  Vector2(1.02, 1.32), Vector3(-1.78, 0.66, -0.92), Vector3(0,  36, 0), true)
	_add_paper_surface("crt_shelf_right", Vector2(1.04, 1.14), Vector3(1.960, 0.580, -0.760), Vector3(0, -46.0, 0), true)
	_add_paper_surface("laptop_base",     Vector2(0.44, 0.27), Vector3(1.755, 1.030, -0.800), Vector3(-90.0, -46.0, 0), true)

	# 右侧大屁股 CRT 动态扫描线雪花
	crt_static_img = Image.create(128, 92, false, Image.FORMAT_RGBA8)
	crt_static_tex = ImageTexture.create_from_image(crt_static_img)
	var crt_static_mesh := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(0.41, 0.30)
	crt_static_mesh.mesh = sq
	crt_static_mesh.position = Vector3(1.830, 0.766, -0.873)
	crt_static_mesh.rotation_order = EULER_ORDER_YXZ
	crt_static_mesh.rotation_degrees = Vector3(0, -46.0, 0)
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = crt_static_tex
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	crt_static_mesh.material_override = smat
	add_child(crt_static_mesh)
	_cardboard_props.append({
		"node": crt_static_mesh,
		"base_rot": crt_static_mesh.rotation_degrees,
		"base_pos": crt_static_mesh.position,
		"base_scale": crt_static_mesh.scale,
		"half_h": 0.45,
		"wave": 2,
		"delay": -1.0,
		"dir_sign": -1.0,
		"is_flat": false,
	})

	# 8. 顶部连续工业走线桥架、中央分线盒与自然垂散线束（零穿模、全幅贯通）
	_add_paper_surface("cables_overhead", Vector2(5.6, 1.62), Vector3(0.0, 2.38, -2.28), Vector3.ZERO, true)

func _add_server_rack(tex_name: String, seed_val: int, world_size: Vector2, pos: Vector3, yaw_deg: float) -> void:
	_add_paper_surface(tex_name, world_size, pos, Vector3(0, yaw_deg, 0), true, false, true)
	var led_names := ["led_dot_green", "led_dot_cyan", "led_dot_amber", "led_dot_rose"]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var yaw_rad := deg_to_rad(yaw_deg)
	var right_v := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var norm_v := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))

	for u in range(9):
		var count := 2 + (u % 3)
		for k in range(count):
			var lname: String = led_names[(u + k + seed_val) % led_names.size()]
			var lx := 0.08 + k * 0.065
			var ly := (0.42 - u * 0.098) * world_size.y
			var lpos := pos + right_v * lx + Vector3(0, ly, 0) + norm_v * 0.016
			var m := _add_paper_surface(lname, Vector2(0.052, 0.052), lpos, Vector3(0, yaw_deg, 0), true, true, false, true, true)
			rack_leds.append({
				"mesh": m,
				"speed": rng.randf_range(1.8, 8.0),
				"phase": rng.randf_range(0.0, TAU),
				"always_dim": rng.randf() < 0.28,
			})

func _add_liquid_cooler(tex_name: String, seed_val: int, world_size: Vector2, pos: Vector3, yaw_deg: float) -> void:
	_add_paper_surface(tex_name, world_size, pos, Vector3(0, yaw_deg, 0), true)
	var yaw_rad := deg_to_rad(yaw_deg)
	var norm_v := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))
	for b in range(3):
		var bpos := Vector3(pos.x + (b - 1) * 0.08, pos.y + 0.05, pos.z) + norm_v * 0.02
		var m := _add_paper_surface("bubble_dot", Vector2(0.026, 0.026), bpos, Vector3(0, yaw_deg, 0), true, true, false, true, true)
		coolant_bubbles.append({
			"mesh": m,
			"base_y": pos.y - 0.02,
			"span_y": world_size.y * 0.34,
			"phase": b * 2.1 + float(seed_val),
		})

func _spawn_big_tower_fx() -> void:
	var yaw_rad := deg_to_rad(-56.0)
	var norm_v := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))
	var right_v := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var base_pos := Vector3(2.62, 1.32, -1.04)
	for b in range(5):
		var side_off := -0.2 if (b % 2 == 0) else 0.2
		var bpos := base_pos + right_v * side_off + norm_v * 0.03
		var m := _add_paper_surface("bubble_dot", Vector2(0.032, 0.032), bpos, Vector3(0, -56, 0), true, true, false, true, true)
		coolant_bubbles.append({
			"mesh": m,
			"base_y": 1.24,
			"span_y": 0.62,
			"phase": b * 1.37 + 0.5,
		})
	for k in range(2):
		var lname := "led_dot_green" if k == 0 else "led_dot_cyan"
		var lpos := Vector3(2.62, 0.38 - k * 0.08, -1.04) + right_v * 0.34 + norm_v * 0.03
		var m := _add_paper_surface(lname, Vector2(0.052, 0.052), lpos, Vector3(0, -56, 0), true, true, false, true, true)
		rack_leds.append({ "mesh": m, "speed": 2.4 + k * 1.8, "phase": k * 1.5, "always_dim": false })

func _build_lights() -> void:
	# 1. 顶置病态工业钠灯（Godot 4.7 AreaLight3D，严格压低曝光保留暗室压抑感）
	overhead_sodium_light = AreaLight3D.new()
	overhead_sodium_light.position = Vector3(0.0, 2.55, -1.05)
	overhead_sodium_light.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overhead_sodium_light.area_size = Vector2(0.95, 0.50)
	overhead_sodium_light.light_color = Color("#d8a04b")
	overhead_sodium_light.light_energy = 0.72
	overhead_sodium_light.area_range = 4.6
	overhead_sodium_light.shadow_enabled = false
	add_child(overhead_sodium_light)

	# 2. 八屏矩形漫反射辉光（Godot 4.7 AreaLight3D，向桌面木纹与 104 键键盘投射柔和冷绿光）
	screen_bounce_light = AreaLight3D.new()
	screen_bounce_light.position = Vector3(0.0, 1.24, -1.28)
	screen_bounce_light.rotation_degrees = Vector3(-24.0, 180.0, 0.0)
	screen_bounce_light.area_size = Vector2(2.15, 0.78)
	screen_bounce_light.light_color = Color("#72c97e")
	screen_bounce_light.light_energy = 0.55
	screen_bounce_light.area_range = 2.6
	screen_bounce_light.shadow_enabled = false
	add_child(screen_bounce_light)

	# 3. 机柜与右侧液冷塔的极克制余光（绝不过曝抢戏）
	var rack_light_left := OmniLight3D.new()
	rack_light_left.position = Vector3(-1.82, 1.15, -1.55)
	rack_light_left.light_color = Color("#58b878")
	rack_light_left.light_energy = 0.16
	rack_light_left.omni_range = 1.9
	add_child(rack_light_left)

	var rack_light_right := OmniLight3D.new()
	rack_light_right.position = Vector3(1.85, 1.15, -1.48)
	rack_light_right.light_color = Color("#65b884")
	rack_light_right.light_energy = 0.16
	rack_light_right.omni_range = 1.9
	add_child(rack_light_right)

	var cooling_light := OmniLight3D.new()
	cooling_light.position = Vector3(2.25, 1.45, -0.88)
	cooling_light.light_color = Color("#4cb2c4")
	cooling_light.light_energy = 0.22
	cooling_light.omni_range = 1.85
	add_child(cooling_light)

func _build_dust_particles() -> void:
	var dust_particles := GPUParticles3D.new()
	dust_particles.position = Vector3(0.0, 1.45, -0.65)
	dust_particles.amount = 90
	dust_particles.lifetime = 9.0
	dust_particles.preprocess = 4.0

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(2.3, 1.05, 1.7)
	pmat.gravity = Vector3(0.0, 0.008, 0.0)
	pmat.initial_velocity_min = 0.01
	pmat.initial_velocity_max = 0.035
	pmat.scale_min = 0.5
	pmat.scale_max = 1.15
	pmat.color = Color(0.72, 0.65, 0.47, 0.26)
	dust_particles.process_material = pmat

	var quad := QuadMesh.new()
	quad.size = Vector2(0.009, 0.009)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_texture = load("res://assets/textures/dust_mote.png")
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(0.76, 0.70, 0.52, 0.24)
	quad.material = dmat
	dust_particles.draw_pass_1 = quad
	add_child(dust_particles)

func _on_ambient_mode_changed(mode: String) -> void:
	if mode == "glow":
		_target_fog_density = 0.155
		_target_glow_alpha = 0.56
		_target_bounce_energy = 0.92
	else:
		_target_fog_density = 0.205
		_target_glow_alpha = 0.34
		_target_bounce_energy = 0.55

func set_chair_visible(v: bool) -> void:
	if chair_mesh != null:
		chair_mesh.visible = v

func register_external_cardboard_node(node: Node3D, wave: int, half_h: float, delay: float, dir_sign: float = -1.0) -> void:
	if node == null:
		return
	_cardboard_props.append({
		"node": node,
		"base_rot": node.rotation_degrees,
		"base_pos": node.position,
		"base_scale": node.scale,
		"half_h": half_h,
		"wave": wave,
		"delay": delay,
		"dir_sign": dir_sign,
		"is_flat": false,
	})

func trigger_cardboard_collapse() -> void:
	_cardboard_collapsing = true
	_cardboard_t = 0.0
	# 为未指定延迟的物体按三波多米诺顺序分配精排错峰延迟
	var w1_idx: int = 0
	var w2_idx: int = 0
	var w3_idx: int = 0
	for item: Dictionary in _cardboard_props:
		var d_val: float = float(item.get("delay", -1.0))
		if d_val >= 0.0:
			item["run_delay"] = d_val
			continue
		var wv: int = int(item.get("wave", 2))
		if wv == 1:
			item["run_delay"] = 0.28 + fmod(float(w1_idx) * 0.045, 0.65)
			w1_idx += 1
		elif wv == 2:
			item["run_delay"] = 1.02 + fmod(float(w2_idx) * 0.065, 0.72)
			w2_idx += 1
		else:
			item["run_delay"] = 1.78 + float(w3_idx) * 0.14
			w3_idx += 1

func reset_cardboard_props() -> void:
	_cardboard_collapsing = false
	_cardboard_t = 0.0
	for item: Dictionary in _cardboard_props:
		var n3d: Node3D = item.node as Node3D
		if n3d != null:
			n3d.rotation_degrees = item.base_rot as Vector3
			n3d.position = item.base_pos as Vector3
			n3d.scale = item.get("base_scale", Vector3.ONE) as Vector3
	if _has_saved_env_bg and _world_env != null and _world_env.environment != null:
		_world_env.environment.background_mode = _saved_env_bg_mode
		_world_env.environment.background_color = _saved_env_bg_col

func _danganronpa_fall_angle(u: float) -> float:
	# 弹丸论破标志性立体书纸板倒塌曲线：起手微蓄力 -> 快速拍倒至 94° -> 清脆回弹 85° -> 落定 90°
	if u <= 0.0:
		return 0.0
	if u >= 1.0:
		return 90.0
	if u < 0.12:
		return lerpf(0.0, -4.5, u / 0.12)
	if u < 0.68:
		var p: float = (u - 0.12) / 0.56
		return lerpf(-4.5, 94.0, p * p)
	if u < 0.85:
		var p2: float = (u - 0.68) / 0.17
		return lerpf(94.0, 85.0, sin(p2 * PI * 0.5))
	var p3: float = (u - 0.85) / 0.15
	return lerpf(85.0, 90.0, p3)

func _process(delta: float) -> void:
	if _cardboard_collapsing:
		_cardboard_t += delta
		# 墙体展开时同步把外界虚空背景提亮，暴露出舞台外的纯白/灰蓝虚空
		if _world_env != null and _world_env.environment != null and _cardboard_t > 1.70:
			var void_p: float = clampf((_cardboard_t - 1.70) / 1.10, 0.0, 1.0)
			_world_env.environment.background_mode = Environment.BG_COLOR
			_world_env.environment.background_color = Color("#0c1114").lerp(Color("#e8f0f6"), void_p)
		for item: Dictionary in _cardboard_props:
			var n3d: Node3D = item.node as Node3D
			if n3d == null:
				continue
			var dly: float = float(item.get("run_delay", 0.4))
			var u: float = clampf((_cardboard_t - dly) / 0.48, 0.0, 1.0)
			var br: Vector3 = item.base_rot as Vector3
			var bp: Vector3 = item.base_pos as Vector3
			var bs: Vector3 = item.get("base_scale", Vector3.ONE) as Vector3
			var hh: float = float(item.get("half_h", 0.5))
			var dir_sign: float = float(item.get("dir_sign", -1.0))
			var is_flat: bool = bool(item.get("is_flat", false))
			# 触发瞬间全场所有 3D 元素压薄为 2.5D 纸板切片
			var flat_p: float = clampf(_cardboard_t / 0.18, 0.0, 1.0)
			if is_flat:
				# 水平桌面等板面直接垂直拍落到地板并微弹
				var drop_u: float = clampf((_cardboard_t - dly) / 0.42, 0.0, 1.0)
				var drop_e: float = drop_u * drop_u
				n3d.position = Vector3(bp.x, lerpf(bp.y, 0.03, drop_e), bp.z)
				n3d.scale = Vector3(bs.x, bs.y, lerpf(bs.z, bs.z * 0.08, flat_p))
			else:
				n3d.scale = Vector3(bs.x, bs.y, lerpf(bs.z, maxf(0.05, bs.z * 0.08), flat_p))
				if u > 0.0:
					var ang_deg: float = _danganronpa_fall_angle(u)
					var ang_rad: float = deg_to_rad(clampf(ang_deg, -10.0, 96.0))
					var yaw_rad: float = deg_to_rad(br.y)
					# 沿物体自身局部朝向向外/后翻倒（左墙向左外翻、右墙向右外翻、后墙向后外翻！）
					var fwd_xz := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))
					n3d.rotation_degrees = br + Vector3(ang_deg * dir_sign, 0.0, 0.0)
					var dy: float = -hh * (1.0 - cos(ang_rad))
					var horz: float = hh * sin(ang_rad) * dir_sign
					n3d.position = bp + Vector3(fwd_xz.x * horz, dy, fwd_xz.z * horz)
	_ambient_clock += delta
	_crt_acc += delta

	# 平滑过渡暗室/微光模式
	if _world_env != null and _world_env.environment != null:
		_world_env.environment.fog_density = lerpf(_world_env.environment.fog_density, _target_fog_density, minf(1.0, delta * 3.5))
	if back_wall_glow_mesh != null:
		var gm := back_wall_glow_mesh.material_override as StandardMaterial3D
		gm.albedo_color.a = lerpf(gm.albedo_color.a, _target_glow_alpha, minf(1.0, delta * 3.5))
	if screen_bounce_light != null:
		screen_bounce_light.light_energy = lerpf(screen_bounce_light.light_energy, _target_bounce_energy, minf(1.0, delta * 3.5))

	# 主机与服务器机柜 LED 异步闪烁
	if pc_led_mesh != null:
		var pm := pc_led_mesh.material_override as StandardMaterial3D
		pm.albedo_color.a = 0.95 if sin(_ambient_clock * 3.8) > -0.2 else 0.20

	var speed_mul := 2.6 if GameState.rack_overdrive else 1.0
	for ld in rack_leds:
		var mat := (ld.mesh as MeshInstance3D).material_override as StandardMaterial3D
		if ld.always_dim:
			mat.albedo_color.a = 0.22 + 0.14 * sin(_ambient_clock * 1.4 + ld.phase)
		else:
			var pulse: float = sin(_ambient_clock * float(ld.speed) * speed_mul + float(ld.phase))
			mat.albedo_color.a = 0.92 if pulse > 0.15 else 0.14

	# 液冷柱气泡缓慢上升
	var pump_speed := 0.24 if GameState.cooling_pump_fast else 0.085
	for b in coolant_bubbles:
		var frac: float = fposmod(_ambient_clock * pump_speed + float(b.phase), 1.0)
		var m := b.mesh as MeshInstance3D
		m.position.y = b.base_y + frac * b.span_y
		(m.material_override as StandardMaterial3D).albedo_color.a = sin(frac * PI) * 0.65

	# 右侧主 CRT 微弱扫描雪花刷新（15Hz 节流）
	if _crt_acc >= 0.066:
		_crt_acc = 0.0
		_redraw_crt_static()

func _redraw_crt_static() -> void:
	if crt_static_img == null:
		return
	if GameState.crt_static_on:
		crt_static_img.fill(Color(0.07, 0.11, 0.14, 0.72))
		var scan_y := int(fposmod(_ambient_clock * 34.0, 92.0))
		for dy in range(10):
			var y := (scan_y + dy) % 92
			crt_static_img.fill_rect(Rect2i(0, y, 128, 1), Color(0.51, 0.85, 0.92, 0.18))
		for _k in range(26):
			var rx := randi() % 125
			var ry := randi() % 90
			crt_static_img.set_pixel(rx, ry, Color(0.70, 0.88, 0.93, 0.26))
			crt_static_img.set_pixel(rx + 1, ry, Color(0.70, 0.88, 0.93, 0.22))
	else:
		crt_static_img.fill(Color(0, 0, 0, 0))
	crt_static_tex.update(crt_static_img)

func _build_ceiling_ladder() -> void:
	# CTRL-00 主控室右侧后墙通往天花板出口的真实 3D 金属逃生梯
	var ladder_root := Node3D.new()
	ladder_root.name = "CeilingEscapeLadder"
	ladder_root.position = Vector3(1.82, 0.0, -1.68)
	add_child(ladder_root)
	_cardboard_props.append({
		"node": ladder_root,
		"base_rot": ladder_root.rotation_degrees,
		"base_pos": ladder_root.position,
		"base_scale": ladder_root.scale,
		"half_h": 1.45,
		"wave": 2,
		"delay": 1.62,
		"dir_sign": -1.0,
		"is_flat": false,
	})

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color("#5a6c64")
	metal_mat.metallic = 0.65
	metal_mat.roughness = 0.42

	var rail_mesh := CylinderMesh.new()
	rail_mesh.top_radius = 0.024
	rail_mesh.bottom_radius = 0.024
	rail_mesh.height = 3.2
	for rx: float in [-0.24, 0.24]:
		var rail := MeshInstance3D.new()
		rail.mesh = rail_mesh
		rail.position = Vector3(rx, 1.6, 0.0)
		rail.material_override = metal_mat
		ladder_root.add_child(rail)

	var rung_mesh := CylinderMesh.new()
	rung_mesh.top_radius = 0.016
	rung_mesh.bottom_radius = 0.016
	rung_mesh.height = 0.48
	for k in range(9):
		var rung := MeshInstance3D.new()
		rung.mesh = rung_mesh
		rung.position = Vector3(0.0, 0.34 + float(k) * 0.32, 0.0)
		rung.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		rung.material_override = metal_mat
		ladder_root.add_child(rung)

	# 天花板逃生舱盖
	var hatch := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.76, 0.06, 0.76)
	hatch.mesh = hm
	hatch.position = Vector3(0.0, 3.16, 0.12)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color("#2e3c36")
	hmat.emission_enabled = true
	hmat.emission = Color("#48b878")
	hmat.emission_energy_multiplier = 0.35
	hatch.material_override = hmat
	ladder_root.add_child(hatch)

func _build_ctrl00_finale_props() -> void:
	# 仅照亮 M-06 桌面局部的暗红微光（进漆黑 00 室按键盘唤醒 M-06 时点亮）
	_m06_red_light = OmniLight3D.new()
	_m06_red_light.position = Vector3(0.72, 1.38, -0.62)
	_m06_red_light.light_color = Color("#ff2226")
	_m06_red_light.light_energy = 0.0
	_m06_red_light.omni_range = 2.8
	add_child(_m06_red_light)

	# 真实 00 室身后的门框强白光 + 贴脸堵门的 3D 小黑（仅在转身救人一瞬显现）
	_ctrl00_back_door_root = Node3D.new()
	_ctrl00_back_door_root.visible = false
	add_child(_ctrl00_back_door_root)

	var door_glow := MeshInstance3D.new()
	var dg_m := PlaneMesh.new()
	dg_m.size = Vector2(1.9, 2.55)
	door_glow.mesh = dg_m
	door_glow.position = Vector3(0.0, 1.35, 2.55)
	door_glow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var dg_mat := StandardMaterial3D.new()
	dg_mat.albedo_color = Color("#ffffff")
	dg_mat.emission_enabled = true
	dg_mat.emission = Color("#ffffff")
	dg_mat.emission_energy_multiplier = 7.0
	door_glow.material_override = dg_mat
	_ctrl00_back_door_root.add_child(door_glow)

	var rim_spot := SpotLight3D.new()
	rim_spot.position = Vector3(0.0, 1.95, 2.35)
	rim_spot.rotation_degrees = Vector3(-10.0, 0.0, 0.0)
	rim_spot.light_color = Color("#ffffff")
	rim_spot.light_energy = 12.0
	rim_spot.spot_range = 6.0
	rim_spot.spot_angle = 52.0
	_ctrl00_back_door_root.add_child(rim_spot)

	_ctrl00_door_shadow = Node3D.new()
	_ctrl00_door_shadow.position = Vector3(0.0, 0.0, 1.48)
	_ctrl00_back_door_root.add_child(_ctrl00_door_shadow)

	var blk := StandardMaterial3D.new()
	blk.albedo_color = Color("#020203")
	blk.roughness = 0.96
	var eye_m := StandardMaterial3D.new()
	eye_m.albedo_color = Color("#ffffff")
	eye_m.emission_enabled = true
	eye_m.emission = Color("#ffffff")
	eye_m.emission_energy_multiplier = 4.6

	var st := MeshInstance3D.new()
	var st_c := CapsuleMesh.new()
	st_c.radius = 0.27
	st_c.height = 1.45
	st.mesh = st_c
	st.position = Vector3(0.0, 0.95, 0.0)
	st.material_override = blk
	_ctrl00_door_shadow.add_child(st)

	var sh := MeshInstance3D.new()
	var sh_s := SphereMesh.new()
	sh_s.radius = 0.23
	sh_s.height = 0.46
	sh.mesh = sh_s
	sh.position = Vector3(0.0, 1.72, 0.0)
	sh.material_override = blk
	_ctrl00_door_shadow.add_child(sh)

	for ex: float in [-0.075, 0.075]:
		var se := MeshInstance3D.new()
		var se_s := SphereMesh.new()
		se_s.radius = 0.034
		se_s.height = 0.068
		se.mesh = se_s
		se.position = Vector3(ex, 1.73, -0.21)
		se.material_override = eye_m
		_ctrl00_door_shadow.add_child(se)

func set_ctrl00_finale_lighting(mode_name: String) -> void:
	if _ctrl00_back_door_root != null:
		_ctrl00_back_door_root.visible = (mode_name == "DOOR_SHADOW_BLOCK")
	if mode_name == "DARK_ENTRY":
		if overhead_sodium_light != null:
			overhead_sodium_light.light_color = Color("#c8d4dc")
			overhead_sodium_light.light_energy = 0.21
		if screen_bounce_light != null:
			screen_bounce_light.light_color = Color("#181c20")
			screen_bounce_light.light_energy = 0.02
		if _m06_red_light != null:
			_m06_red_light.light_energy = 0.0
	elif mode_name == "M06_RED":
		if overhead_sodium_light != null:
			overhead_sodium_light.light_color = Color("#ff2424")
			overhead_sodium_light.light_energy = 0.08
		if screen_bounce_light != null:
			screen_bounce_light.light_color = Color("#ff2626")
			screen_bounce_light.light_energy = 0.55
		if _m06_red_light != null:
			_m06_red_light.light_color = Color("#ff2226")
			_m06_red_light.light_energy = 2.0
	elif mode_name == "DOOR_SHADOW_BLOCK":
		if overhead_sodium_light != null:
			overhead_sodium_light.light_energy = 0.02
		if screen_bounce_light != null:
			screen_bounce_light.light_energy = 0.06
		if _m06_red_light != null:
			_m06_red_light.light_energy = 0.35
	else:
		if _m06_red_light != null:
			_m06_red_light.light_energy = 0.0
		_on_ambient_mode_changed(GameState.ambient_mode)

func update_ctrl00_approach_light(t: float) -> void:
	# Lift only the terminal casing during the approach. No screen flash or room-wide pulse.
	if _m06_red_light != null:
		var guide := smoothstep(0.65, 1.70, t)
		var wake := smoothstep(Config.CTRL00_M06_WAKE, Config.CTRL00_M06_WAKE + 0.30, t)
		_m06_red_light.light_color = Color("#9cbbc4").lerp(Color("#ff2226"), wake)
		_m06_red_light.light_energy = lerpf(0.22 * guide, 2.0, wake)
