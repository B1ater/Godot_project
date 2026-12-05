extends Node
class_name PointerInputController

## 独立鼠标输入流控制器：统一管理视差指针、3D 射线悬停、屏内左键拖拽/点击转发、滚轮滚动/缩放路由与右键返回

signal focus_monitor_requested(mon_id: int)
signal focus_notebook_requested
signal unfocus_requested
signal back_requested

var _cam: CameraController
var _monitor_rig: MonitorRig
var _save_notebook: SaveNotebook3D
var _hud: HudLayer

var _pointer_down_pos: Vector2 = Vector2.ZERO
var _pointer_down_active: bool = false
var _pressed_inside_monitor: int = -1
var _pressed_uv: Vector2 = Vector2.ZERO
var _pressed_inside_notebook: bool = false
var _pressed_nb_uv: Vector2 = Vector2.ZERO
var _last_focused_uv: Vector2 = Vector2(0.5, 0.5)

func setup(cam: CameraController, monitor_rig: MonitorRig, save_notebook: SaveNotebook3D, hud: HudLayer) -> void:
	_cam = cam
	_monitor_rig = monitor_rig
	_save_notebook = save_notebook
	_hud = hud

func _unhandled_input(event: InputEvent) -> void:
	if _cam == null or GameState.day_cutscene_active:
		return
	if event is InputEventMouseMotion:
		_handle_mouse_motion(event as InputEventMouseMotion)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)

func _handle_mouse_motion(mm: InputEventMouseMotion) -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var nx: float = (mm.position.x / maxf(1.0, vp_size.x)) * 2.0 - 1.0
	var ny: float = -((mm.position.y / maxf(1.0, vp_size.y)) * 2.0 - 1.0)
	_cam.set_pointer_ndc(nx, ny)
	_update_hover(mm.position)

func _handle_mouse_button(mb: InputEventMouseButton) -> void:
	# 1. 鼠标右键：硬锁弹窗/管道/剧情期间禁止右键退出
	if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		if GameState.vent_repair_room >= 0:
			GameState.close_vent_repair()
			return
		if GameState.is_hard_locked_input():
			return
		if _hud.is_settings_open():
			_hud.close_settings()
			return
		if GameState.robot_minigame_active:
			GameState.close_wiring_minigame()
			return
		if GameState.screw_minigame_active:
			GameState.close_screw_minigame()
			return
		if GameState.note_inspect_active:
			GameState.finish_inspect_dropped_note()
			return
		if _cam.mode == "FOCUS_MONITOR" and not _cam.is_transitioning():
			var fid: int = GameState.focused_monitor_id
			if fid >= 0 and fid < 8 and _monitor_rig.is_monitor_zoomed(fid):
				_monitor_rig.reset_monitor_zoom(fid)
				return
		back_requested.emit()
		return

	# 2. 鼠标滚轮：若 M-05 打开了文本窗口则优先滚动文档，否则执行桌面 8 屏平滑缩放
	if _cam.mode == "FOCUS_MONITOR" and not _cam.is_transitioning() and not GameState.robot_minigame_active and not GameState.screw_minigame_active and not GameState.note_inspect_active and not GameState.is_hard_locked_input() and GameState.focused_monitor_id >= 0 and GameState.focused_monitor_id < 8:
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var fid_w: int = GameState.focused_monitor_id
			var hit_z: Dictionary = _raycast_screen(mb.position)
			var target_uv: Vector2 = (hit_z.uv as Vector2) if (not hit_z.is_empty() and int(hit_z.id) == fid_w) else _last_focused_uv
			var dir_step: float = -1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
			if _monitor_rig.handle_monitor_wheel(fid_w, target_uv, dir_step):
				return
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_monitor_rig.zoom_in_monitor(fid_w, target_uv)
			else:
				_monitor_rig.reset_monitor_zoom(fid_w)
			return

	# 3. 鼠标左键：按下转发、拖拽实时同步、抬起精准释放与视角切换
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return

	if mb.pressed:
		_pointer_down_pos = mb.position
		_pointer_down_active = true
		if _cam.mode == "FOCUS_MONITOR" and not _cam.is_transitioning():
			var hit: Dictionary = _raycast_screen(mb.position)
			if not hit.is_empty() and int(hit.id) == GameState.focused_monitor_id:
				_pressed_inside_monitor = int(hit.id)
				_pressed_uv = hit.uv as Vector2
				_last_focused_uv = _pressed_uv
				_monitor_rig.forward_mouse_click(_pressed_inside_monitor, _pressed_uv, true)
		elif _cam.mode == "FOCUS_NOTEBOOK" and not _cam.is_transitioning():
			var nb_hit: Dictionary = _raycast_notebook(mb.position)
			if not nb_hit.is_empty():
				_pressed_inside_notebook = true
				_pressed_nb_uv = nb_hit.uv as Vector2
				_save_notebook.forward_mouse_click(_pressed_nb_uv, true)
	else:
		var was_dragging_screen: bool = false
		if _pressed_inside_monitor >= 0:
			var rel_hit: Dictionary = _raycast_screen(mb.position)
			var rel_uv: Vector2 = (rel_hit.uv as Vector2) if (not rel_hit.is_empty() and int(rel_hit.id) == _pressed_inside_monitor) else _pressed_uv
			was_dragging_screen = _monitor_rig.is_monitor_dragging(_pressed_inside_monitor)
			_monitor_rig.forward_mouse_click(_pressed_inside_monitor, rel_uv, false)
			_pressed_inside_monitor = -1
		if _pressed_inside_notebook:
			var rel_nb: Dictionary = _raycast_notebook(mb.position)
			var rel_nb_uv: Vector2 = (rel_nb.uv as Vector2) if not rel_nb.is_empty() else _pressed_nb_uv
			_save_notebook.forward_mouse_click(rel_nb_uv, false)
			_pressed_inside_notebook = false
		if _pointer_down_active and not _cam.is_transitioning():
			var moved: float = mb.position.distance_to(_pointer_down_pos)
			_pointer_down_active = false
			if moved <= 10.0 and not was_dragging_screen:
				_handle_click_navigation(mb.position)
		else:
			_pointer_down_active = false

func _raycast_screen(screen_pos: Vector2) -> Dictionary:
	var origin: Vector3 = _cam.project_ray_origin(screen_pos)
	var dir: Vector3 = _cam.project_ray_normal(screen_pos)
	return _monitor_rig.raycast_monitors(origin, dir)

func _raycast_notebook(screen_pos: Vector2) -> Dictionary:
	var origin: Vector3 = _cam.project_ray_origin(screen_pos)
	var dir: Vector3 = _cam.project_ray_normal(screen_pos)
	return _save_notebook.raycast_hit(origin, dir)

func _update_hover(screen_pos: Vector2) -> void:
	if _cam.is_transitioning():
		return
	if _cam.mode == "SEATED":
		var hit: Dictionary = _raycast_screen(screen_pos)
		var next_hover: int = int(hit.id) if not hit.is_empty() else -1
		var next_nb_hover: bool = next_hover < 0 and not _raycast_notebook(screen_pos).is_empty()
		if next_hover != GameState.hovered_monitor_id or next_nb_hover != GameState.notebook_hovered:
			GameState.hovered_monitor_id = next_hover
			GameState.notebook_hovered = next_nb_hover
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_POINTING_HAND if (next_hover >= 0 or next_nb_hover) else DisplayServer.CURSOR_ARROW)
			GameState.state_changed.emit()
	elif _cam.mode == "FOCUS_MONITOR":
		var hit: Dictionary = _raycast_screen(screen_pos)
		var fid: int = GameState.focused_monitor_id
		if not hit.is_empty() and int(hit.id) == fid:
			var uv: Vector2 = hit.uv as Vector2
			_last_focused_uv = uv
			var dragging_left: bool = (_pressed_inside_monitor == fid)
			if dragging_left:
				_pressed_uv = uv
			_monitor_rig.forward_mouse_motion(fid, uv, dragging_left)
			if fid < 8 and not dragging_left:
				_monitor_rig.update_monitor_zoom_uv(fid, uv)
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_POINTING_HAND)
		else:
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)
	elif _cam.mode == "FOCUS_NOTEBOOK":
		var nb_hit: Dictionary = _raycast_notebook(screen_pos)
		if not nb_hit.is_empty():
			var nuv: Vector2 = nb_hit.uv as Vector2
			if _pressed_inside_notebook:
				_pressed_nb_uv = nuv
			_save_notebook.forward_mouse_motion(nuv)
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_POINTING_HAND)
		else:
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)
	else:
		DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)

func _handle_click_navigation(screen_pos: Vector2) -> void:
	if GameState.is_hard_locked_input():
		return
	if _cam.mode == "SEATED":
		var hit: Dictionary = _raycast_screen(screen_pos)
		if not hit.is_empty():
			focus_monitor_requested.emit(int(hit.id))
			return
		var nb_hit: Dictionary = _raycast_notebook(screen_pos)
		if not nb_hit.is_empty():
			focus_notebook_requested.emit()
	elif _cam.mode == "FOCUS_MONITOR":
		var hit: Dictionary = _raycast_screen(screen_pos)
		if not hit.is_empty():
			if int(hit.id) != GameState.focused_monitor_id:
				focus_monitor_requested.emit(int(hit.id))
		else:
			unfocus_requested.emit()
	elif _cam.mode == "FOCUS_NOTEBOOK":
		var nb_hit: Dictionary = _raycast_notebook(screen_pos)
		if nb_hit.is_empty():
			unfocus_requested.emit()
