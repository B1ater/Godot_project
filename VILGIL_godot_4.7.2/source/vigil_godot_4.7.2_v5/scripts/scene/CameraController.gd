extends Camera3D
class_name CameraController

## 镜头状态机：MENU_OVERVIEW / WALK_IN / SEATED / FOCUS_MONITOR / FOCUS_NOTEBOOK / STAND_UP

signal mode_changed(mode: String, monitor_id: int)
signal glitch_triggered(intensity: float)

const MENU_FOV := 53.0
const PLAY_FOV := 45.0
const MENU_ROLL_DEG := 6.0

var mode: String = "MENU_OVERVIEW"
var _target_mode: String = "MENU_OVERVIEW"
var _trans_active: bool = false
var _trans_t: float = 0.0
var _trans_dur: float = 1.0
var _clock: float = 0.0

var _cur_pos: Vector3
var _cur_target: Vector3
var _cur_fov: float = MENU_FOV
var _cur_roll_deg: float = MENU_ROLL_DEG

var _from_pos: Vector3
var _from_target: Vector3
var _from_fov: float = MENU_FOV
var _from_roll_deg: float = MENU_ROLL_DEG

var _to_pos: Vector3
var _to_target: Vector3
var _to_fov: float = MENU_FOV
var _to_roll_deg: float = MENU_ROLL_DEG

var _raw_px: float = 0.0
var _raw_py: float = 0.0
var _smooth_px: float = 0.0
var _smooth_py: float = 0.0

func _ready() -> void:
	fov = MENU_FOV
	near = 0.05
	far = 30.0
	_cur_pos = Config.CAMERA_PRESETS.menu_pos
	_cur_target = Config.CAMERA_PRESETS.menu_target
	_from_pos = _cur_pos
	_from_target = _cur_target
	_to_pos = _cur_pos
	_to_target = _cur_target
	_apply_transform()

func is_transitioning() -> bool:
	return _trans_active

func set_pointer_ndc(x: float, y: float) -> void:
	_raw_px = clampf(x, -1.0, 1.0)
	_raw_py = clampf(y, -1.0, 1.0)

func snap_to_menu_instant() -> void:
	_trans_active = false
	mode = "MENU_OVERVIEW"
	_target_mode = "MENU_OVERVIEW"
	_cur_pos = Config.CAMERA_PRESETS.menu_pos
	_cur_target = Config.CAMERA_PRESETS.menu_target
	_cur_fov = MENU_FOV
	_cur_roll_deg = MENU_ROLL_DEG
	_apply_transform()
	mode_changed.emit(mode, -1)
	GameState.state_changed.emit()

func walk_in_and_sit() -> void:
	if mode == "SEATED" or mode == "WALK_IN":
		return
	AudioManager.play_ui_beep(520.0)
	AudioManager.play_walk_whoosh(true)
	GameState.focused_monitor_id = -1
	GameState.notebook_focused = false
	mode = "WALK_IN"
	_target_mode = "SEATED"
	_from_pos = _cur_pos
	_from_target = _cur_target
	_from_fov = _cur_fov
	_from_roll_deg = _cur_roll_deg
	_to_pos = Config.CAMERA_PRESETS.seated_pos
	_to_target = Config.CAMERA_PRESETS.seated_target
	_to_fov = PLAY_FOV
	_to_roll_deg = 0.0
	_trans_t = 0.0
	_trans_dur = 2.15
	_trans_active = true
	mode_changed.emit(mode, -1)
	GameState.state_changed.emit()

func stand_up_to_menu() -> void:
	if mode == "MENU_OVERVIEW" or mode == "STAND_UP":
		return
	AudioManager.play_ui_beep(420.0)
	AudioManager.play_walk_whoosh(false)
	GameState.focused_monitor_id = -1
	GameState.notebook_focused = false
	mode = "STAND_UP"
	_target_mode = "MENU_OVERVIEW"
	_from_pos = _cur_pos
	_from_target = _cur_target
	_from_fov = _cur_fov
	_from_roll_deg = _cur_roll_deg
	_to_pos = Config.CAMERA_PRESETS.menu_pos
	_to_target = Config.CAMERA_PRESETS.menu_target
	_to_fov = MENU_FOV
	_to_roll_deg = MENU_ROLL_DEG
	_trans_t = 0.0
	_trans_dur = 1.35
	_trans_active = true
	mode_changed.emit(mode, -1)
	GameState.state_changed.emit()

func focus_monitor(spec: Dictionary, target_node: Node3D) -> void:
	AudioManager.play_ui_beep(660.0)
	var center: Vector3 = target_node.global_position
	var normal: Vector3 = target_node.global_transform.basis.z.normalized()
	var dist: float = float(spec.focus_dist)
	var dest_pos: Vector3 = center + normal * dist

	GameState.focused_monitor_id = int(spec.id)
	GameState.hovered_monitor_id = -1
	GameState.notebook_focused = false
	GameState.notebook_hovered = false
	mode = "FOCUS_MONITOR"
	_target_mode = "FOCUS_MONITOR"
	_from_pos = _cur_pos
	_from_target = _cur_target
	_from_fov = _cur_fov
	_from_roll_deg = _cur_roll_deg
	_to_pos = dest_pos
	_to_target = center
	_to_fov = PLAY_FOV
	_to_roll_deg = 0.0
	_trans_t = 0.0
	_trans_dur = 0.58
	_trans_active = true
	glitch_triggered.emit(0.62)
	mode_changed.emit(mode, int(spec.id))
	GameState.state_changed.emit()

func focus_notebook(notebook_node: Node3D) -> void:
	AudioManager.play_ui_beep(580.0)
	var center: Vector3 = notebook_node.global_position
	var dest_pos: Vector3 = center + Vector3(0.02, 0.44, 0.11)

	GameState.focused_monitor_id = -1
	GameState.hovered_monitor_id = -1
	GameState.notebook_focused = true
	GameState.notebook_hovered = false
	mode = "FOCUS_NOTEBOOK"
	_target_mode = "FOCUS_NOTEBOOK"
	_from_pos = _cur_pos
	_from_target = _cur_target
	_from_fov = _cur_fov
	_from_roll_deg = _cur_roll_deg
	_to_pos = dest_pos
	_to_target = center
	_to_fov = PLAY_FOV
	_to_roll_deg = 0.0
	_trans_t = 0.0
	_trans_dur = 0.55
	_trans_active = true
	mode_changed.emit(mode, -1)
	GameState.state_changed.emit()

func unfocus_to_seated() -> void:
	if mode == "SEATED" and not _trans_active:
		return
	AudioManager.play_ui_beep(480.0)
	var was_mon: bool = (mode == "FOCUS_MONITOR")
	GameState.focused_monitor_id = -1
	GameState.notebook_focused = false
	mode = "SEATED"
	_target_mode = "SEATED"
	_from_pos = _cur_pos
	_from_target = _cur_target
	_from_fov = _cur_fov
	_from_roll_deg = _cur_roll_deg
	_to_pos = Config.CAMERA_PRESETS.seated_pos
	_to_target = Config.CAMERA_PRESETS.seated_target
	_to_fov = PLAY_FOV
	_to_roll_deg = 0.0
	_trans_t = 0.0
	_trans_dur = 0.54
	_trans_active = true
	if was_mon:
		glitch_triggered.emit(0.45)
	mode_changed.emit(mode, -1)
	GameState.state_changed.emit()

func _cubic_bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var u: float = 1.0 - t
	var tt: float = t * t
	var uu: float = u * u
	return (uu * u) * p0 + (3.0 * uu * t) * p1 + (3.0 * u * tt) * p2 + (tt * t) * p3

func _ease_in_out_cubic(t: float) -> float:
	return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) * 0.5

func _ease_out_quad(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)

func _process(delta: float) -> void:
	_clock += delta
	var k: float = minf(1.0, delta * 6.5)
	_smooth_px += (_raw_px - _smooth_px) * k
	_smooth_py += (_raw_py - _smooth_py) * k

	if _trans_active:
		_trans_t += delta
		var r: float = minf(1.0, _trans_t / _trans_dur)
		var c: float = _ease_in_out_cubic(r)
		_cur_fov = lerpf(_from_fov, _to_fov, c)
		_cur_roll_deg = lerpf(_from_roll_deg, _to_roll_deg, c)

		if mode == "WALK_IN":
			_cur_pos = _cubic_bezier(_from_pos, Config.CAMERA_PRESETS.walk_mid_pos, Config.CAMERA_PRESETS.pre_sit_pos, _to_pos, c)
			_cur_target = _cubic_bezier(_from_target, Config.CAMERA_PRESETS.walk_mid_target, Config.CAMERA_PRESETS.pre_sit_target, _to_target, _ease_out_quad(r))
			var walk_w: float = sin((r / 0.72) * PI) if r < 0.72 else 0.0
			_cur_pos.y += absf(sin(r * PI * 3.0)) * 0.048 * walk_w
			_cur_pos.x += sin(r * PI * 3.0) * 0.024 * walk_w
		elif mode == "STAND_UP":
			_cur_pos = _cubic_bezier(_from_pos, Config.CAMERA_PRESETS.pre_sit_pos, Config.CAMERA_PRESETS.walk_mid_pos, _to_pos, c)
			_cur_target = _from_target.lerp(_to_target, c)
		else:
			_cur_pos = _from_pos.lerp(_to_pos, c)
			_cur_target = _from_target.lerp(_to_target, c)

		if r >= 1.0:
			_trans_active = false
			mode = _target_mode
			_cur_pos = _to_pos
			_cur_target = _to_target
			_cur_fov = _to_fov
			_cur_roll_deg = _to_roll_deg
			mode_changed.emit(mode, GameState.focused_monitor_id)
	elif mode == "MENU_OVERVIEW":
		var mp: Vector3 = Config.CAMERA_PRESETS.menu_pos
		var mt: Vector3 = Config.CAMERA_PRESETS.menu_target
		_cur_fov = MENU_FOV
		_cur_roll_deg = MENU_ROLL_DEG + sin(_clock * 0.38) * 0.35
		_cur_pos = Vector3(
			mp.x + sin(_clock * 0.42) * 0.06 + _smooth_px * 0.11,
			mp.y + sin(_clock * 0.65) * 0.025 + _smooth_py * 0.05,
			mp.z
		)
		_cur_target = Vector3(mt.x + _smooth_px * 0.10, mt.y + _smooth_py * 0.07, mt.z)
	elif mode == "SEATED":
		var sp: Vector3 = Config.CAMERA_PRESETS.seated_pos
		var st: Vector3 = Config.CAMERA_PRESETS.seated_target
		_cur_fov = PLAY_FOV
		_cur_roll_deg = 0.0
		var edge_sign: float = signf(_smooth_px)
		var edge_mag: float = absf(_smooth_px)
		var edge_boost: float = edge_sign * pow(edge_mag, 1.18)
		_cur_pos = Vector3(
			sp.x + edge_boost * 0.56,
			sp.y + sin(_clock * 1.1) * 0.008 + _smooth_py * 0.09,
			sp.z + edge_mag * 0.14
		)
		_cur_target = Vector3(st.x + edge_boost * 0.82, st.y + _smooth_py * 0.18, st.z)
	elif mode == "FOCUS_MONITOR" or mode == "FOCUS_NOTEBOOK":
		_cur_fov = PLAY_FOV
		_cur_roll_deg = 0.0
		_cur_pos = Vector3(_to_pos.x + _smooth_px * 0.010, _to_pos.y + _smooth_py * 0.007, _to_pos.z)
		_cur_target = Vector3(_to_target.x + _smooth_px * 0.005, _to_target.y + _smooth_py * 0.004, _to_target.z)

	_apply_transform()

func _apply_transform() -> void:
	fov = _cur_fov
	position = _cur_pos
	look_at(_cur_target, Vector3.UP)
	if absf(_cur_roll_deg) > 0.001:
		rotate_object_local(Vector3.FORWARD, deg_to_rad(_cur_roll_deg))
