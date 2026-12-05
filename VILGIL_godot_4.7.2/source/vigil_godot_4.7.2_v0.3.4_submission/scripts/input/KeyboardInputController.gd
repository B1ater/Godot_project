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
var _monitor_rig: MonitorRig

func setup(cam: CameraController, hud: HudLayer, monitor_rig: MonitorRig = null) -> void:
	_cam = cam
	_hud = hud
	_monitor_rig = monitor_rig

# Handle dedicated keys before LineEdit, also when using the diegetic screen directly.
func _input(event: InputEvent) -> void:
	if _cam == null or _hud == null or _cam.mode != "FOCUS_MONITOR" or _cam.is_transitioning() or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo or key.ctrl_pressed or key.alt_pressed or key.meta_pressed or _hud.is_settings_open() or GameState.is_hard_locked_input() or GameState.desktop_memo_denied_popup:
		return
	var id := GameState.focused_monitor_id
	if key.keycode == KEY_F4 and GameState.is_monitor_text_surface(id):
		if GameState.is_monitor_text_input(id):
			if _hud.is_cmd_focused():
				_hud.cmd_input.release_focus()
			GameState.set_keyboard_navigation(id)
		else:
			GameState.set_keyboard_navigation(-1)
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_TAB and id == 5 and _hud.is_cmd_focused() and GameState.desk_power_phase == "M06_LOGIN" and GameState.m06_account_unlocked and GameState.is_monitor_text_input(5):
		GameState.set_m06_focus_field(1 - GameState.m06_focus_field)
		get_viewport().set_input_as_handled()
	elif key.keycode in [KEY_UP, KEY_DOWN] and GameState.recall_terminal_command(id, -1 if key.keycode == KEY_UP else 1):
		get_viewport().set_input_as_handled()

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

	if _handle_clipboard_shortcut(ke):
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

	if ke.keycode == KEY_F3 and _cam.mode == "FOCUS_MONITOR" and not _cam.is_transitioning() and GameState.request_rover_follow(GameState.focused_monitor_id):
		get_viewport().set_input_as_handled()
		return

	if ke.keycode == KEY_F2 and (_cam.mode == "SEATED" or _cam.mode == "FOCUS_MONITOR") and GameState.desk_power_phase == "ONLINE" and not GameState.is_hard_locked_input() and not _cam.is_transitioning() and _monitor_rig != null:
		var on_desktop := GameState.focused_monitor_id == 4
		if not on_desktop:
			focus_monitor_requested.emit(4)
		_monitor_rig.screen_uis[4].use_checklist_shortcut(on_desktop)
		get_viewport().set_input_as_handled()
		return

	if _cam.mode == "SEATED":
		if ke.keycode >= KEY_1 and ke.keycode <= KEY_9:
			focus_monitor_requested.emit(ke.keycode - KEY_1)
		return

	if _cam.mode == "FOCUS_MONITOR":
		_handle_monitor_keys(ke)

func _handle_clipboard_shortcut(ke: InputEventKey) -> bool:
	if not (ke.ctrl_pressed or ke.meta_pressed):
		return false
	if ke.keycode == KEY_C:
		var sel: String = ""
		if _cam.mode == "FOCUS_MONITOR" and _monitor_rig != null and GameState.focused_monitor_id >= 0:
			sel = _monitor_rig.get_selected_text(GameState.focused_monitor_id)
			if sel.is_empty():
				var fid: int = GameState.focused_monitor_id
				if fid == 5 and GameState.desk_power_phase != "M06_LOGIN":
					sel = GameState.input_buffer
				elif fid == 8 and GameState.laptop_unlocked:
					sel = GameState.laptop_cmd_buffer
				elif fid == 4 and GameState.is_lian_call_typing_active():
					sel = GameState.lian_cmd_buffer
		elif _cam.mode == "FOCUS_NOTEBOOK":
			sel = GameState.notebook_notes[GameState.notebook_page]
		if not sel.is_empty():
			DisplayServer.clipboard_set(sel)
			AudioManager.play_ui_beep(700.0)
			var preview: String = sel.replace("\n", " ").strip_edges()
			if preview.length() > 26:
				preview = preview.substr(0, 26) + "..."
			GameState.toast_requested.emit("已复制：%s" % preview)
		return true
	if ke.keycode == KEY_V:
		var clip: String = DisplayServer.clipboard_get()
		if clip.is_empty():
			return true
		var single_line: String = clip.replace("\r\n", " ").replace("\n", " ").replace("\r", " ").strip_edges()
		if _cam.mode == "FOCUS_NOTEBOOK":
			GameState.append_notebook_text(clip)
			return true
		if _cam.mode == "FOCUS_MONITOR" and GameState.is_monitor_text_input(GameState.focused_monitor_id):
			var fid2: int = GameState.focused_monitor_id
			if fid2 == 4 and GameState.is_lian_call_typing_active():
				GameState.set_lian_cmd_buffer(GameState.lian_cmd_buffer + single_line)
			elif fid2 == 4 and GameState.is_memo_typing_active():
				GameState.append_memo_text(clip)
			elif fid2 == 5:
				if GameState.desk_power_phase == "M06_LOGIN":
					if GameState.m06_account_unlocked and GameState.m06_focus_field == 0:
						GameState.set_m06_acc_buffer(GameState.m06_acc_buffer + single_line)
					else:
						GameState.set_m06_pass_buffer(GameState.m06_pass_buffer + single_line)
				elif GameState.desk_power_phase == "BOOTING" or GameState.desk_power_phase == "ONLINE":
					GameState.set_input_buffer(GameState.input_buffer + single_line)
			elif fid2 == 8:
				if not GameState.laptop_unlocked:
					GameState.set_laptop_pass_buffer(GameState.laptop_pass_buffer + single_line)
				else:
					GameState.set_laptop_cmd_buffer(GameState.laptop_cmd_buffer + single_line)
		return true
	return false

func _handle_global_overlay_keys(ke: InputEventKey) -> bool:
	if _hud.is_settings_open():
		if ke.keycode == KEY_ESCAPE:
			_hud.close_settings()
		return true

	if _hud.is_cmd_focused():
		if GameState.is_hard_locked_input():
			_hud.cmd_input.release_focus()
		else:
			if ke.keycode == KEY_ESCAPE:
				_hud.cmd_input.release_focus()
				back_requested.emit()
			return true

	# M-05 权限不足弹窗开启时，优先用 Esc / Enter / Space 关闭弹窗，不直接退回坐姿
	if _cam.mode == "FOCUS_MONITOR" and GameState.focused_monitor_id == 4 and GameState.desktop_memo_denied_popup:
		if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_SPACE:
			GameState.close_memo_denied_popup()
		return true

	if GameState.vent_repair_room >= 0:
		if ke.keycode == KEY_ESCAPE: GameState.close_vent_repair()
		elif ke.keycode == KEY_SPACE: GameState.finish_vent_repair(true)
		elif ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			var room := GameState.vent_repair_room
			if _monitor_rig != null and room < _monitor_rig.screen_uis.size():
				_monitor_rig.screen_uis[room].seal_next_vent_side()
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
		if (ke.ctrl_pressed or ke.meta_pressed) and ke.keycode == KEY_C:
			return _handle_clipboard_shortcut(ke)
		if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_E or ke.keycode == KEY_ENTER or ke.keycode == KEY_SPACE:
			GameState.finish_inspect_dropped_note()
		return true

	# v19 终章与双结局按键路由
	if not GameState.finale_phase.is_empty():
		var fp: String = GameState.finale_phase
		if fp == "SACRIFICE_ANIM" or fp == "TRUE_END_HOSPITAL":
			if ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
				GameState.advance_finale_dialogue()
			return true
		elif fp == "CTRL00_ROOM":
			return true
		elif fp == "TRUE_END_WATER":
			if ke.keycode == KEY_ESCAPE:
				GameState.water_exit_modal_open = not GameState.water_exit_modal_open
				AudioManager.play_ui_beep(560.0)
				GameState.state_changed.emit()
			elif GameState.water_exit_modal_open and (ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_SPACE):
				GameState.open_ending_credits()
			return true
		elif fp == "ENDING_CREDITS":
			if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_ENTER or ke.keycode == KEY_SPACE:
				GameState.exit_credits_to_menu()
			return true
		return true

	# 硬锁弹窗 / 剧情对话 / 弹幕战 / LT-09 黑客 TUI：禁止 Esc、Tab、数字键离开当前屏幕
	if GameState.story_phase == "DANMAKU_BATTLE":
		if ke.keycode == KEY_SPACE:
			GameState.danmaku_cleave_requested.emit()
		return true
	if GameState.lt09_upgrade_modal_open:
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_SPACE:
			GameState.confirm_lv3_upgrade()
		return true
	if GameState.story_phase == "MIC_MODAL":
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_SPACE:
			GameState.confirm_mic_modal()
		return true
	if GameState.story_phase == "TIME_REWIND_MODAL":
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_SPACE:
			GameState.trigger_time_rewind()
		return true
	if GameState.day2_warning_modal_open or GameState.day2_radar_modal_open or GameState.story_phase == "BATTLE" or GameState.story_phase == "CLEAVE_CLOSEUP" or GameState.lt09_tui_active or GameState.sneak_attack_stage == 2 or (GameState.battery_closeup_timer > 0.0 and GameState.focused_monitor_id == GameState.battery_closeup_room_id):
		return true

	if not GameState.get_current_dialogue_lines().is_empty():
		if ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			GameState.advance_story_dialogue()
		return true

	if GameState.pipe_mode_active:
		if ke.keycode == KEY_E:
			GameState.advance_day2_pipe_repair()
		elif ke.keycode == KEY_A:
			GameState.switch_pipe_branch(-1)
		elif ke.keycode == KEY_D:
			GameState.switch_pipe_branch(1)
		return true

	if ke.keycode == KEY_ESCAPE:
		back_requested.emit()
		return true

	return false

func _extract_typed_char(ke: InputEventKey) -> String:
	if ke.ctrl_pressed or ke.meta_pressed or ke.alt_pressed:
		return ""
	if ke.unicode >= 32:
		return char(ke.unicode)
	var kc: Key = ke.keycode
	if kc == KEY_NONE:
		kc = ke.physical_keycode
	if kc >= KEY_0 and kc <= KEY_9 and not ke.shift_pressed:
		return char(48 + int(kc - KEY_0))
	if kc >= KEY_KP_0 and kc <= KEY_KP_9:
		return char(48 + int(kc - KEY_KP_0))
	if kc >= KEY_A and kc <= KEY_Z:
		return char((65 if ke.shift_pressed else 97) + int(kc - KEY_A))
	if kc == KEY_MINUS:
		return "_" if ke.shift_pressed else "-"
	if kc == KEY_KP_SUBTRACT:
		return "-"
	if kc == KEY_SPACE:
		return " "
	if (kc == KEY_PERIOD or kc == KEY_KP_PERIOD) and not ke.shift_pressed:
		return "."
	if (kc == KEY_SLASH or kc == KEY_KP_DIVIDE) and not ke.shift_pressed:
		return "/"
	return ""

func _handle_notebook_typing(ke: InputEventKey) -> void:
	if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
		GameState.append_notebook_char("\n")
	elif ke.keycode == KEY_BACKSPACE:
		GameState.backspace_notebook()
	else:
		var ch := _extract_typed_char(ke)
		if not ch.is_empty():
			GameState.append_notebook_char(ch)

func _handle_monitor_keys(ke: InputEventKey) -> void:
	if ke.keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
		if GameState.focused_monitor_id == 5 and GameState.is_monitor_text_input(5) and GameState.desk_power_phase == "M06_LOGIN" and GameState.m06_account_unlocked:
			GameState.set_m06_focus_field(1 - GameState.m06_focus_field)
			return
		cycle_monitor_requested.emit(1)
		return

	var fid: int = GameState.focused_monitor_id
	if ke.keycode in [KEY_W, KEY_A, KEY_S, KEY_D] and GameState.report_rover_monitor_mismatch(fid):
		get_viewport().set_input_as_handled()
		return
	var is_lian_call_typing: bool = (fid == 4 and GameState.is_lian_call_typing_active())
	var is_typing_screen := GameState.is_monitor_text_input(fid)
	if not is_typing_screen:
		if ke.keycode >= KEY_1 and ke.keycode <= KEY_9:
			focus_monitor_requested.emit(ke.keycode - KEY_1)
			return
		elif ke.keycode == KEY_0:
			focus_seated_requested.emit()
			return
		if GameState.is_monitor_text_surface(fid):
			return
	if fid == GameState.robot_room_id and GameState.robot_powered and GameState.desk_power_phase == "ONLINE":
		if ke.keycode == KEY_E:
			if GameState.robot_near_interactable == "vent_repair":
				if ke.shift_pressed and GameState.day2_pipe_task_added and not GameState.lian_has_terminal:
					GameState.enter_room_pipe()
				else:
					GameState.open_vent_repair()
				return
			if GameState.robot_near_interactable == "dropped_note" and GameState.day2_note_dropped and not GameState.day2_note_inspected:
				GameState.open_dropped_note_inspect()
				return
			elif GameState.robot_near_interactable == "cam07_battery" and not GameState.robot_took_battery:
				GameState.robot_pickup_battery()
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
	if is_lian_call_typing:
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			GameState.submit_lian_cmd()
		elif ke.keycode == KEY_BACKSPACE:
			GameState.set_lian_cmd_buffer(GameState.lian_cmd_buffer.substr(0, maxi(0, GameState.lian_cmd_buffer.length() - 1)))
		else:
			var ch_l := _extract_typed_char(ke)
			if not ch_l.is_empty():
				GameState.set_lian_cmd_buffer(GameState.lian_cmd_buffer + ch_l)
	elif fid == 4 and GameState.is_memo_typing_active():
		_handle_memo_typing(ke)
	elif fid == 8:
		_handle_laptop_typing(ke)
	elif fid == 5:
		_handle_m06_typing(ke)

func _handle_memo_typing(ke: InputEventKey) -> void:
	if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
		GameState.append_memo_char("\n")
	elif ke.keycode == KEY_BACKSPACE:
		GameState.backspace_memo()
	else:
		var ch := _extract_typed_char(ke)
		if not ch.is_empty():
			GameState.append_memo_char(ch)

func _handle_laptop_typing(ke: InputEventKey) -> void:
	if not GameState.laptop_unlocked:
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			GameState.submit_laptop_password()
		elif ke.keycode == KEY_BACKSPACE:
			GameState.set_laptop_pass_buffer(GameState.laptop_pass_buffer.substr(0, maxi(0, GameState.laptop_pass_buffer.length() - 1)))
		else:
			var ch_lp := _extract_typed_char(ke)
			if not ch_lp.is_empty():
				GameState.set_laptop_pass_buffer(GameState.laptop_pass_buffer + ch_lp)
	else:
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			GameState.execute_laptop_command()
		elif ke.keycode == KEY_BACKSPACE:
			GameState.set_laptop_cmd_buffer(GameState.laptop_cmd_buffer.substr(0, maxi(0, GameState.laptop_cmd_buffer.length() - 1)))
		else:
			var ch_lc := _extract_typed_char(ke)
			if not ch_lc.is_empty():
				GameState.set_laptop_cmd_buffer(GameState.laptop_cmd_buffer + ch_lc)

func _handle_m06_typing(ke: InputEventKey) -> void:
	if GameState.desk_power_phase == "M06_LOGIN":
		var edit_acc: bool = GameState.m06_account_unlocked and GameState.m06_focus_field == 0
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			if edit_acc and GameState.m06_pass_buffer.is_empty():
				GameState.set_m06_focus_field(1)
			else:
				GameState.submit_m06_password()
		elif ke.keycode == KEY_BACKSPACE:
			if edit_acc:
				GameState.set_m06_acc_buffer(GameState.m06_acc_buffer.substr(0, maxi(0, GameState.m06_acc_buffer.length() - 1)))
			else:
				GameState.set_m06_pass_buffer(GameState.m06_pass_buffer.substr(0, maxi(0, GameState.m06_pass_buffer.length() - 1)))
		else:
			var ch_m := _extract_typed_char(ke)
			if not ch_m.is_empty():
				if edit_acc:
					GameState.set_m06_acc_buffer(GameState.m06_acc_buffer + ch_m)
				else:
					GameState.set_m06_pass_buffer(GameState.m06_pass_buffer + ch_m)
	elif GameState.desk_power_phase == "BOOTING" or GameState.desk_power_phase == "ONLINE":
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			GameState.execute_command()
		elif ke.keycode == KEY_BACKSPACE:
			GameState.set_input_buffer(GameState.input_buffer.substr(0, maxi(0, GameState.input_buffer.length() - 1)))
		else:
			var ch_t := _extract_typed_char(ke)
			if not ch_t.is_empty():
				GameState.set_input_buffer(GameState.input_buffer + ch_t)
