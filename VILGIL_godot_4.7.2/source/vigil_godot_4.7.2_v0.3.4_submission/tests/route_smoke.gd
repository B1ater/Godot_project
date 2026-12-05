extends SceneTree

const Store = preload("res://scripts/autoload/NotebookSaveStore.gd")
var failures := 0
var jumped_to := -1
var scratch := ""

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: " + label)
	else:
		failures += 1
		printerr("FAIL: " + label)

func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event

func _store_text(path: String, raw: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(raw)
	file.close()

func _slot(summary: String) -> Dictionary:
	return {"occupied": true, "time": "test", "summary": summary, "data": {"current_day": 1}}

func _test_save_store() -> void:
	scratch = "user://vigil_route_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(scratch)) == OK, "isolated save-test folder")
	var path := scratch + "/notebook.json"
	_store_text(path, JSON.stringify({"save_slots": [_slot("legacy")]}))
	_check(Store.read(path, 50).slots[0].summary == "legacy", "legacy save remains readable")
	_check(Store.commit(path, [_slot("first")], 50) == OK, "first replacement verified on disk")
	_check(Store.commit(path, [_slot("second")], 50) == OK, "subsequent replacement with existing backup succeeds")
	_check(Store.read(path, 50).slots[0].summary == "second", "current snapshot survived reread")
	_check(Store.read(path + ".bak", 50).slots[0].summary == "first", "previous valid snapshot retained")
	_check(Store.commit(path, ["bad slot"], 50) != OK and Store.read(path, 50).slots[0].summary == "second", "invalid replacement never affects primary")
	_store_text(path, "{incomplete")
	var recovered := Store.read(path, 50)
	_check(bool(recovered.get("recovered", false)) and recovered.slots[0].summary == "first", "corrupt primary falls back to backup")
	_check(Store.commit(path, [_slot("repaired")], 50) == OK and Store.read(path + ".bak", 50).slots[0].summary == "first", "recover and write without poisoning the backup")
	var archived := false
	for file in DirAccess.get_files_at(scratch):
		if file.ends_with(".damaged"):
			archived = FileAccess.get_file_as_string(scratch.path_join(file)) == "{incomplete"
	_check(archived, "unreadable original is retained separately")
	_store_text(path, JSON.stringify({"version": 99, "save_slots": [_slot("newer")]}))
	var future := FileAccess.get_file_as_string(path)
	_check(Store.commit(path, [_slot("not written")], 50) == ERR_FILE_UNRECOGNIZED and FileAccess.get_file_as_string(path) == future, "future-format file not overwritten")
	_check(Store.commit(scratch + "/missing/notebook.json", [_slot("x")], 50) != OK, "write failure reported")
	for file in DirAccess.get_files_at(scratch):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch.path_join(file)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))

func _click(rig, index: int, button: Button) -> void:
	var pos: Vector2 = button.get_global_rect().get_center() / Vector2(rig.viewports[index].size)
	rig.forward_mouse_click(index, pos, true)
	rig.forward_mouse_click(index, pos, false)

func _test_terminal_input(main: Node, g, cam, kb) -> void:
	var hud = main.get_node("HudLayer")
	g.desk_power_phase = "ONLINE"
	g.player_in_room = true
	g.focused_monitor_id = 5
	cam.mode = "FOCUS_MONITOR"
	cam._trans_active = false
	hud.sync_mode("FOCUS_MONITOR", 5)
	g.execute_command("status")
	g.execute_command("help")
	g.set_input_buffer("light glo")
	kb._input(_key(KEY_UP))
	_check(g.input_buffer == "help" and hud.cmd_input.text == "help", "up arrow recalls into shell and HUD")
	kb._input(_key(KEY_UP))
	_check(g.input_buffer == "status", "history is read newest to oldest")
	kb._input(_key(KEY_DOWN))
	kb._input(_key(KEY_DOWN))
	_check(g.input_buffer == "light glo", "history restores the unfinished draft")
	hud._on_cmd_text_changed("status")
	hud._on_cmd_submitted("status")
	_check(g.input_buffer.is_empty() and hud.cmd_input.text.is_empty(), "submitting from HUD consumes the draft")
	g.execute_command("statu")
	_check(g.terminal_lines.back().contains("试：status") and not g._m06_history.entries.has("statu"), "typo gets an example and is not retained")
	g.execute_command("open 12")
	_check(g.terminal_lines.back().contains("例如：open 3"), "invalid screen number gets a valid example")
	hud.cmd_input.grab_focus()
	kb._input(_key(KEY_F4))
	_check(not hud.is_cmd_focused() and hud._keyboard_badge.text.contains("1–9") and not g.is_monitor_text_input(5), "F4 exits typing and exposes numeric screen navigation")
	kb._input(_key(KEY_F4))
	_check(g.is_monitor_text_input(5) and hud._keyboard_badge.text.contains("正在输入"), "F4 restores input mode")
	g.focused_monitor_id = 8
	g.laptop_unlocked = true
	hud.sync_mode("FOCUS_MONITOR", 8)
	g.execute_laptop_command("help")
	g.set_laptop_cmd_buffer("upg")
	kb._input(_key(KEY_UP))
	_check(g.laptop_cmd_buffer == "help" and g.input_buffer.is_empty(), "LT-09 history is separate from M-06")
	kb._input(_key(KEY_DOWN))
	_check(g.laptop_cmd_buffer == "upg", "LT-09 restores its own draft")
	g.laptop_unlocked = false
	g.set_laptop_pass_buffer("test-only")
	kb._input(_key(KEY_UP))
	_check(g.laptop_pass_buffer == "test-only" and not g._lt09_history.entries.has("test-only"), "history never replaces or captures password input")
	g.set_laptop_pass_buffer("")
	g.focused_monitor_id = 5
	g.desk_power_phase = "M06_LOGIN"
	g.set_m06_pass_buffer("test-only")
	_check(not g.recall_terminal_command(5, -1) and g.m06_pass_buffer == "test-only" and not g._m06_history.entries.has("test-only"), "M-06 login has no history access")
	g.set_m06_pass_buffer("")

func _test_visual_readability(main: Node, rig, g) -> void:
	var style = load("res://scripts/ui/MonitorVisualStyle.gd")
	var cfg = root.get_node("Config")
	var icon_signatures := {}
	var confined := true
	for i in range(rig.anchors.size()):
		var badge := rig.anchors[i].get_node("RoleBadge") as Sprite3D
		if badge.texture == null:
			confined = false
			continue
		var img := badge.texture.get_image()
		var app := str(cfg.monitor_specs[i].app)
		icon_signatures[app] = hash(img.get_data())
		var frame_size: Vector2 = cfg.monitor_specs[i].world_size
		var glass_size: Vector2 = rig.screen_sizes[i]
		var half_badge := float(img.get_height()) * badge.pixel_size * 0.5
		if badge.position.y + half_badge >= 0.004 - glass_size.y * 0.5 or badge.position.y - half_badge <= -frame_size.y * 0.5:
			confined = false
	var unique := {}
	for signature: int in icon_signatures.values():
		unique[signature] = true
	_check(rig.anchors.size() == 9 and unique.size() == 5 and confined, "all nine bevel badges stay off glass; five role silhouettes differ")
	_check(style.state_style("pending").caption == "待处理" and style.state_style("complete").caption == "已完成" and style.state_style("blocked").caption == "受阻", "state meaning is explicit without relying on colors")
	var hud = main.get_node("HudLayer")
	g.desk_power_phase = "ONLINE"
	g.focused_monitor_id = 5
	hud.sync_mode("FOCUS_MONITOR", 5)
	for pixels: Vector2i in [Vector2i(1366, 768), Vector2i(1280, 720), Vector2i(1024, 768)]:
		hud._apply_hud_density(pixels)
		var navigation_fits: bool = hud._top_bar.get_combined_minimum_size().x < 1600.0 - 44.0
		var command_fits: bool = hud._cmd_bar.get_combined_minimum_size().x <= 840.0
		_check(hud._compact_hud and navigation_fits and command_fits and hud._status_label.text.contains("主终端") and hud._keyboard_badge.get_theme_font_size("font_size") >= 19, "compact layout keeps terminal role, mode and controls at %dx%d" % [pixels.x, pixels.y])
	hud._apply_hud_density(Vector2i(1920, 1080))
	_check(not hud._compact_hud and hud._status_label.text.contains("CORE://CONSOLE") and hud._cmd_bar.offset_right == 320.0, "large layout restores full monitor label and standard input width")

func _run() -> void:
	_test_save_store()
	var g = root.get_node("GameState")
	g.set_process(false)
	var packed = load("res://scenes/Main.tscn")
	var main = packed.instantiate()
	root.add_child(main)
	var cam = main.get_node("Camera3D")
	var rig = main.get_node("MonitorRig")
	var kb = main.get_node("KeyboardInputController")
	var screen = rig.screen_uis[4]
	var desk = screen._desktop_ui
	var check_button: Button = desk.get_node("ChecklistToggle")
	g.desk_power_phase = "ONLINE"
	g.current_day = 1
	g.player_in_room = true
	g.focused_monitor_id = 4
	cam.mode = "FOCUS_MONITOR"
	g.state_changed.emit()
	await process_frame
	_check(not desk._checklist_panel.visible and check_button.visible, "checklist has an always-visible click target on M-05")
	_click(rig, 4, check_button)
	desk._process(0.3)
	_check(desk._checklist_panel.visible and desk._checklist_panel.modulate.a > 0.99, "click opens the checklist")
	kb._unhandled_input(_key(KEY_F2))
	desk._process(0.3)
	_check(not desk._checklist_panel.visible, "F2 closes the checklist from M-05")
	g.focused_monitor_id = 1
	kb._unhandled_input(_key(KEY_F2))
	desk._process(0.3)
	_check(g.focused_monitor_id == 4 and desk._checklist_panel.visible, "F2 can open M-05 and its checklist from another monitor")
	g.focus_monitor_requested.connect(func(id: int): jumped_to = id)
	g.robot_powered = true
	g.m01_door_repaired = true
	g.robot_room_id = 0
	g.focused_monitor_id = 0
	g._try_robot_door(1)
	g._update_robot_door_transition(3.0)
	_check(g.focused_monitor_id == 0 and jumped_to == -1, "rover pass never steals the player's camera")
	var cctv = rig.screen_uis[0]
	cctv._process(0.016)
	var follow_button: Button = cctv._cctv_overlay.get_node("RoverFollow")
	_check(follow_button.visible and follow_button.text.contains("CAM-02"), "departure camera gives a clickable destination")
	_click(rig, 0, follow_button)
	_check(jumped_to == 1 and g.get_rover_follow_target(0) == -1, "follow button voluntarily switches and consumes the prompt")
	g.focused_monitor_id = 0
	g.robot_room_id = 0
	g._try_robot_door(1)
	g._update_robot_door_transition(3.0)
	# Set expiry explicitly instead of sleeping in the smoke test.
	g._rover_follow_until = Time.get_ticks_msec() - 1
	_check(not g.request_rover_follow(0), "expired follow is refused")
	g.focused_monitor_id = 1
	g.robot_pos = g.get_room_vent_pos(1)
	g._update_robot_movement(0.0)
	_check(g.get_day1_vent_stage() == 2, "day-one vent remains actionable")
	var radar = rig.screen_uis[2]
	_check(g.get_shift_radar_history().is_empty() and not radar._radar_echo_history.visible, "no E-01 until day-one duty is complete")
	g.focused_monitor_id = 4
	desk._update_checklist_guide(0.0)
	_check(not desk._checklist_guide.text.contains("\n"), "first view shows only the next action")
	desk._update_checklist_guide(13.0)
	_check(desk._checklist_guide.text.contains("check"), "details appear after sustained inspection")
	g.day_tasks_done[1] = true
	g.day1_task_bot_boot = true
	g.m01_door_repaired = true
	g.vent_covers.day1_cam02_done = true
	g.cam04_screw_repaired = true
	g.day1_task_bot_shutdown = true
	desk._update_checklist_guide(0.0)
	_check(desk._checklist_guide.text.contains("交班") and desk._checklist_guide.text.contains("雷达"), "completed shift shows handover summary immediately")
	var new_toasts: Array[String] = []
	g.toast_requested.connect(func(msg: String): new_toasts.append(msg))
	g.toast_timed_requested.connect(func(msg: String, _duration: float): new_toasts.append(msg))
	g.state_changed.emit()
	var first_echo: String = g.day1_radar_echo_at
	_check(not first_echo.is_empty() and radar._radar_echo_history.visible and radar._radar_echo_label.text.contains("监控未见对应动静"), "completed first shift records a single unverified echo")
	_check(g.can_clock_out_today() and new_toasts.is_empty() and not g.day2_radar_modal_open, "echo creates no toast, modal or clock-out gate")
	g.state_changed.emit()
	_check(g.day1_radar_echo_at == first_echo, "subsequent refresh keeps the original record")
	g.trigger_clock_out()
	_check(g.day_cutscene_active, "clock-out still starts without visiting radar history")
	g.finish_day_cutscene()
	_check(g.current_day == 2 and g.day1_radar_echo_at == first_echo, "record survives the day transition")
	g.current_day = 2
	g.desk_power_phase = "ONLINE"
	g.focused_monitor_id = 2
	g.day2_warning_modal_open = true
	g.close_day2_warning_modal()
	g._update_day2_story(1.1)
	radar._sync_day2_radar_scan()
	var before_switch: float = g.get_day2_radar_progress()
	_check(before_switch > 0.0 and before_switch < 0.3 and radar._day2_scan_text.text.contains("扫描中"), "M-03 shows scan progress before the first echo")
	g.focused_monitor_id = 1
	g._update_day2_story(10.0)
	_check(is_equal_approx(before_switch, float(g.get_day2_radar_progress())) and g.day2_echo_history.is_empty(), "leaving M-03 pauses the scan without logging phantom echoes")
	g.focused_monitor_id = 2
	g._update_day2_story(2.0)
	_check(g.day2_anomaly_stage == 1 and g.get_shift_radar_history().contains("正在比对") and not g.day2_radar_modal_open, "day-two comparison begins without a new modal")
	var first_compare: PackedStringArray = g.get_day2_cctv_comparison(0)
	_check(first_compare.size() == 2 and first_compare[0].contains("E-01") and not first_compare[0].contains("CAM-02"), "early comparison references E-01 but reveals no final location")
	_click(rig, 2, radar._day2_history_toggle)
	_check(radar._day2_history_panel.visible and radar._day2_history_rows[0].text.contains("西侧回波"), "echo history opens with the timestamped sector")
	g._update_day2_story(0.6)
	var half_progress: float = g.get_day2_radar_progress()
	var saved_progress: Dictionary = JSON.parse_string(JSON.stringify(g.get_day2_investigation_snapshot()))
	g._restore_patrol_state({"day1_radar_echo_at": first_echo, "investigation": saved_progress})
	_check(is_equal_approx(half_progress, float(g.get_day2_radar_progress())) and g.day2_echo_history.size() == 1, "serialized day-two save preserves partial progress and history")
	_check(not g.pipe_mode_active and g.story_phase.is_empty(), "restoring radar progress does not start the pipe sequence")
	g.focused_monitor_id = 2
	for i in range(3):
		g._update_day2_story(2.1)
	_check(g.day2_echo_history.size() == 4 and g.get_day2_radar_progress() == 1.0, "three flashes and the lock are retained in order")
	_check(g.is_day2_locked_pipe(0, 1) and g.is_day2_locked_pipe(1, 0) and not g.is_day2_locked_pipe(1, 3), "only the real pipe is marked, entry works from either end")
	_check(g.day2_radar_modal_open and radar._radar_investigate_label.text.contains("E-01") and g.get_shift_radar_history().contains("已锁定"), "existing lock screen refers back to E-01")
	g.close_day2_radar_modal()
	_check(g.day2_pipe_task_added and g.day2_anomaly_stage == 5, "existing pipe investigation remains the next task")
	var entry_hint: PackedStringArray = g.get_day2_cctv_comparison(1)
	_check(entry_hint.size() == 2 and entry_hint[1].contains("通风格栅") and g.get_day2_cctv_comparison(3).is_empty(), "entrance guidance appears only on the two relevant cameras")
	g.lian_active = true
	g.lian_passage.begin(0, 1, Vector2(0.75, 0.6))
	_check(g.get_lian_crossing_caption() == "CAM-01 → CAM-02", "Lian crossing caption uses the actual doorway endpoints")
	g.lian_passage.reset()
	_check(g.get_lian_crossing_caption().is_empty(), "Lian passage label clears on arrival")
	g.lian_active = false
	g._restore_patrol_state({"investigation": {"radar_added": true, "stage": 0}})
	g.focused_monitor_id = 2
	g._update_day2_story(3.1)
	var no_echo: PackedStringArray = g.get_day2_cctv_comparison(0)
	_check(g.day2_anomaly_stage == 1 and no_echo.size() == 2 and not no_echo[0].contains("E-01"), "old save without E-01 follows the generic investigation")
	for i in range(3):
		g._update_day2_story(2.1)
	_check(g.day2_radar_modal_open and not radar._radar_investigate_label.text.contains("E-01"), "new lock remains usable with no invented first-day clue")
	g.close_day2_radar_modal()
	g.robot_room_id = 0
	g.robot_powered = true
	g.enter_room_pipe()
	g._update_day2_story(3.2)
	_check(g.pipe_mode_active and g.story_phase.is_empty(), "P-02 has time for maintenance before Lian starts")
	g.advance_day2_pipe_repair()
	_check(g.day2_pipe_repair_stage == g.PipeRepairStage.UNCHECKED and g.day2_pipe_repair_notice.contains("P-02"), "pressing E away from P-02 identifies the missing step")
	g.pipe_progress = g.DAY2_REPAIR_POSITION
	_check(kb._handle_global_overlay_keys(_key(KEY_E)), "pipe E interaction is handled")
	_check(g.day2_pipe_repair_stage == g.PipeRepairStage.INSPECTED, "first E inspects the joint")
	g.advance_day2_pipe_repair()
	desk.refresh(true, false)
	_check(g.day2_pipe_repair_stage == g.PipeRepairStage.LATCHED and desk._checklist_rows[2].chk.text.is_empty(), "latched joint still awaits retest and is not checked off")
	var latched: Dictionary = JSON.parse_string(JSON.stringify(g.get_day2_investigation_snapshot()))
	g._restore_patrol_state({"investigation": latched})
	g.robot_room_id = 1
	g.enter_room_pipe()
	g.pipe_progress = 1.0 - g.DAY2_REPAIR_POSITION
	_check(g.is_at_day2_pipe_repair() and g.get_day2_pipe_repair_action() == "启动复测", "serialized repair resumes from the reverse entrance without repeating work")
	g.advance_day2_pipe_repair()
	desk.refresh(true, false)
	radar._sync_day2_radar_scan()
	_check(g.is_day2_pipe_repair_verified() and desk._checklist_rows[2].chk.text == "✓" and radar._day2_scan_text.text.contains("复测通过"), "retest closes the repair on both radar and M-05")
	_check(g.get_day2_cctv_comparison(1)[0].contains("已复测"), "CCTV independently confirms verification")
	g.advance_day2_pipe_repair()
	_check(g.day2_pipe_repair_stage == g.PipeRepairStage.VERIFIED, "repeat E cannot re-trigger completed repair")
	g._update_day2_story(3.1)
	_check(g.story_phase == "PIPE_MAD", "original Lian scene still begins after the completed service")
	latched.erase("repair_stage")
	latched["pipe_done"] = true
	g._restore_patrol_state({"investigation": latched})
	_check(g.is_day2_pipe_repair_verified(), "old saves past the pipe event do not have to repair again")
	var manager := root.get_node("AudioManager")
	var latch_sound: AudioStreamWAV = manager._make_pipe_repair_cue(false)
	var verify_sound: AudioStreamWAV = manager._make_pipe_repair_cue(true)
	_check(latch_sound.loop_mode == AudioStreamWAV.LOOP_DISABLED and verify_sound.loop_mode == AudioStreamWAV.LOOP_DISABLED and latch_sound.data.size() < verify_sound.data.size(), "repair cues are distinct short nonlooping clips")
	g._restore_patrol_state({})
	_check(g.get_shift_radar_history().is_empty(), "older save data without E-01 still loads")
	g._restore_patrol_state({"day1_radar_echo_at": first_echo})
	_check(g.day1_radar_echo_at == first_echo, "saved timestamp restores exactly")
	desk._update_checklist_guide(13.0)
	_check(not desk._checklist_guide.visible, "day-one guidance does not leak into day two")
	var passage = load("res://scripts/scene/RoomPassage.gd")
	for room: int in passage.FRAMES:
		for neighbor: int in passage.FRAMES[room]:
			var side: Vector2 = passage.side(room, neighbor)
			var at: Vector2 = passage.approach(room, neighbor)
			var destination: Vector2 = passage.approach(neighbor, room) - passage.side(neighbor, room) * 0.10
			_check(passage.FRAMES[neighbor].has(room) and passage.exit_requested(room, neighbor, at, side) and not passage.exit_requested(neighbor, room, destination, side), "reciprocal door %d -> %d lands inside next room" % [room + 1, neighbor + 1])
	_test_terminal_input(main, g, cam, kb)
	_test_visual_readability(main, rig, g)
	main.queue_free()
	await process_frame
	var test_audio := root.get_node("AudioManager")
	test_audio.set_process(false)
	for child: Node in test_audio.get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
	await create_timer(0.25).timeout
	quit(0 if failures == 0 else 1)
