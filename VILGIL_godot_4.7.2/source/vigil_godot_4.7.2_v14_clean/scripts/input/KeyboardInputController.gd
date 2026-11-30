extends Node
class_name KeyboardInputController

## 独立键盘输入流控制器：管理 3D 机械键盘声光反馈、全局快捷键、屏保唤醒与各界面文本输入分发

signal start_game_requested
signal focus_monitor_requested(mon_id: int)
signal focus_seated_requested
signal cycle_monitor_requested(step: int)
signal back_requested

var _cam: CameraController
var _hud: HudLayer

func setup(cam: CameraController, hud: HudLayer) -> void:
	_cam = cam
	_hud = hud

func _unhandled_input(event: InputEvent) -> void:
	if _cam == null or GameState.day_cutscene_active or GameState.time_rewind_snow_active or not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return

	var kname: String = OS.get_keycode_string(ke.keycode)
	GameState.key_flashed.emit(kname)
	AudioManager.play_key_click()

	if _handle_global_overlay_keys(ke):
		return

	if _cam.mode == "MENU_OVERVIEW":
		if ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			start_game_requested.emit()
		return

	if _cam.mode == "FOCUS_NOTEBOOK":
		_handle_notebook_typing(ke)
		return

	# 桌前坐姿或屏幕特写下，屏保/关机态按任意键唤醒 M-06 登录
	if (_cam.mode == "SEATED" or _cam.mode == "FOCUS_MONITOR") and (GameState.desk_power_phase == "SCREENSAVER" or GameState.desk_power_phase == "POWERED_OFF"):
		GameState.wake_m06_login()
		return

	if _cam.mode == "SEATED":
		if ke.keycode >= KEY_1 and ke.keycode <= KEY_9:
			focus_monitor_requested.emit(ke.keycode - KEY_1)
		return

	if _cam.mode == "FOCUS_MONITOR":
		_handle_monitor_keys(ke)

func _handle_global_overlay_keys(ke: InputEventKey) -> bool:
	if _hud.is_settings_open():
		if ke.keycode == KEY_ESCAPE:
			_hud.close_settings()
		return true

	if _hud.is_cmd_focused():
		if ke.keycode == KEY_ESCAPE:
			_hud.cmd_input.release_focus()
			back_requested.emit()
		return true

	# M-05 权限不足弹窗开启时，优先用 Esc / Enter / Space 关闭弹窗，不直接退回坐姿
	if _cam.mode == "FOCUS_MONITOR" and GameState.focused_monitor_id == 4 and GameState.desktop_memo_denied_popup:
		if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_SPACE:
			GameState.close_memo_denied_popup()
		return true

	if GameState.robot_minigame_active:
		if ke.keycode == KEY_ESCAPE:
			GameState.close_wiring_minigame()
		return true

	if GameState.screw_minigame_active:
		if ke.keycode == KEY_ESCAPE:
			GameState.close_screw_minigame()
		elif ke.keycode == KEY_SPACE:
			GameState.screw_calibrate_requested.emit()
		return true

	if GameState.note_inspect_active:
		if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_E or ke.keycode == KEY_ENTER or ke.keycode == KEY_SPACE:
			GameState.finish_inspect_dropped_note()
		return true

	# 硬锁弹窗 / 剧情对话 / 管道模式：禁止 Esc、Tab、数字键离开当前屏幕
	if GameState.day2_warning_modal_open or GameState.day2_radar_modal_open or GameState.story_phase == "MIC_MODAL" or GameState.story_phase == "TIME_REWIND_MODAL" or GameState.story_phase == "BATTLE":
		return true

	if not GameState.get_current_dialogue_lines().is_empty():
		if ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			GameState.advance_story_dialogue()
		return true

	if GameState.pipe_mode_active:
		if ke.keycode == KEY_A:
			GameState.switch_pipe_branch(-1)
		elif ke.keycode == KEY_D:
			GameState.switch_pipe_branch(1)
		return true

	if ke.keycode == KEY_ESCAPE:
		back_requested.emit()
		return true

	return false

func _is_printable_key(ke: InputEventKey) -> bool:
	return ke.unicode >= 32 and not ke.ctrl_pressed and not ke.meta_pressed and not ke.alt_pressed

func _handle_notebook_typing(ke: InputEventKey) -> void:
	if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
		GameState.append_notebook_char("\n")
	elif ke.keycode == KEY_BACKSPACE:
		GameState.backspace_notebook()
	elif _is_printable_key(ke):
		GameState.append_notebook_char(char(ke.unicode))

func _handle_monitor_keys(ke: InputEventKey) -> void:
	if ke.keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
		cycle_monitor_requested.emit(1)
		return

	var fid: int = GameState.focused_monitor_id
	var is_lian_call_typing: bool = (fid == 4 and GameState.lian_has_terminal and GameState.lian_call_open and not GameState.desktop_memo_open and GameState.desk_power_phase == "ONLINE")
	var is_typing_screen: bool = (fid == 5 or fid == 8 or (fid == 4 and GameState.desktop_memo_open) or is_lian_call_typing)
	if not is_typing_screen:
		if ke.keycode >= KEY_1 and ke.keycode <= KEY_9:
			focus_monitor_requested.emit(ke.keycode - KEY_1)
			return
		elif ke.keycode == KEY_0:
			focus_seated_requested.emit()
			return
	if fid == GameState.robot_room_id and GameState.robot_powered and GameState.desk_power_phase == "ONLINE":
		if ke.keycode == KEY_E:
			if GameState.robot_near_interactable == "dropped_note" and GameState.day2_note_dropped and not GameState.day2_note_inspected:
				GameState.open_dropped_note_inspect()
				return
			elif GameState.robot_can_knock_entity:
				GameState.knock_entity_by_robot()
				return
			elif GameState.robot_near_interactable == "m01_power_box" and not GameState.m01_door_repaired:
				GameState.open_wiring_minigame()
				return
			elif GameState.robot_near_interactable == "cam04_cabinet" and not GameState.cam04_screw_repaired:
				GameState.open_screw_minigame()
				return
			elif GameState.robot_near_interactable == "room_pipe" and GameState.day2_pipe_task_added and not GameState.lian_has_terminal:
				GameState.enter_room_pipe()
				return
	if fid == 4 and GameState.desktop_memo_open and GameState.desk_power_phase == "ONLINE":
		_handle_memo_typing(ke)
	elif is_lian_call_typing:
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			GameState.submit_lian_cmd()
		elif ke.keycode == KEY_BACKSPACE:
			GameState.set_lian_cmd_buffer(GameState.lian_cmd_buffer.substr(0, maxi(0, GameState.lian_cmd_buffer.length() - 1)))
		elif _is_printable_key(ke):
			GameState.set_lian_cmd_buffer(GameState.lian_cmd_buffer + char(ke.unicode))
	elif fid == 8:
		_handle_laptop_typing(ke)
	elif fid == 5:
		_handle_m06_typing(ke)

func _handle_memo_typing(ke: InputEventKey) -> void:
	if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
		GameState.append_memo_char("\n")
	elif ke.keycode == KEY_BACKSPACE:
		GameState.backspace_memo()
	elif _is_printable_key(ke):
		GameState.append_memo_char(char(ke.unicode))

func _handle_laptop_typing(ke: InputEventKey) -> void:
	if not GameState.laptop_unlocked:
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			GameState.submit_laptop_password()
		elif ke.keycode == KEY_BACKSPACE:
			GameState.set_laptop_pass_buffer(GameState.laptop_pass_buffer.substr(0, maxi(0, GameState.laptop_pass_buffer.length() - 1)))
		elif _is_printable_key(ke):
			GameState.set_laptop_pass_buffer(GameState.laptop_pass_buffer + char(ke.unicode))
	else:
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			GameState.execute_laptop_command()
		elif ke.keycode == KEY_BACKSPACE:
			GameState.set_laptop_cmd_buffer(GameState.laptop_cmd_buffer.substr(0, maxi(0, GameState.laptop_cmd_buffer.length() - 1)))
		elif _is_printable_key(ke):
			GameState.set_laptop_cmd_buffer(GameState.laptop_cmd_buffer + char(ke.unicode))

func _handle_m06_typing(ke: InputEventKey) -> void:
	if GameState.desk_power_phase == "M06_LOGIN":
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			GameState.submit_m06_password()
		elif ke.keycode == KEY_BACKSPACE:
			GameState.set_m06_pass_buffer(GameState.m06_pass_buffer.substr(0, maxi(0, GameState.m06_pass_buffer.length() - 1)))
		elif _is_printable_key(ke):
			GameState.set_m06_pass_buffer(GameState.m06_pass_buffer + char(ke.unicode))
	elif GameState.desk_power_phase == "BOOTING" or GameState.desk_power_phase == "ONLINE":
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			GameState.execute_command()
		elif ke.keycode == KEY_BACKSPACE:
			GameState.set_input_buffer(GameState.input_buffer.substr(0, maxi(0, GameState.input_buffer.length() - 1)))
		elif _is_printable_key(ke):
			GameState.set_input_buffer(GameState.input_buffer + char(ke.unicode))
