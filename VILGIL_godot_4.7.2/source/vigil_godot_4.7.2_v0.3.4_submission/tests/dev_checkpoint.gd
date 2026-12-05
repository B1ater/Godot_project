extends SceneTree

# Deliberately refused in the normal project, so a fixture cannot touch real saves.
const DEV_PREFIX := "Vigil-DevQA-"
const POINTS := ["pipe", "rescue", "danmaku", "corridor", "loop", "water"]

func _initialize() -> void:
	call_deferred("_open")

func _open() -> void:
	var project_name := str(ProjectSettings.get_setting("application/config/name", ""))
	var use_custom := bool(ProjectSettings.get_setting("application/config/use_custom_user_dir", false))
	var user_dir := str(ProjectSettings.get_setting("application/config/custom_user_dir_name", ""))
	if not OS.is_debug_build() or not use_custom or not project_name.begins_with(DEV_PREFIX) or user_dir != project_name:
		printerr("Refusing a developer jump outside an isolated Vigil-DevQA copy.")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not POINTS.has(args[0]):
		printerr("Choose one checkpoint: " + ", ".join(POINTS))
		quit(2)
		return
	var point: String = args[0]
	var g = root.get_node("GameState")
	var status := change_scene_to_file("res://scenes/Main.tscn")
	if status != OK:
		quit(int(status))
		return
	await scene_changed
	g.current_day = 2
	g.day_tasks_done[1] = true
	g.day_tasks_done[2] = true
	g.desk_power_phase = "ONLINE"
	g.day2_clockout_clicked = true
	g.day2_radar_task_added = true
	g.day2_radar_task_done = true
	g.day2_anomaly_stage = 5
	g.day2_pipe_task_added = true
	g.robot_room_id = 0
	g.robot_powered = true
	g.m01_door_repaired = true
	if point != "pipe":
		g.day2_pipe_repair_stage = g.PipeRepairStage.VERIFIED
		g.day2_pipe_task_done = true
	var focus := -1
	match point:
		"pipe":
			g.enter_room_pipe()
			focus = 0
		"rescue":
			g.robot_exhausted = true
			g.robot_powered = false
			g.robot_terminal_attached = false
			g.lian_room_id = 0
			g.lian_active = true
			g.lian_has_terminal = true
			g.lian_call_open = true
			g.shadow_banned_room_id = 0
			g.lian_chat.clear()
			g.lian_chat.append({"player": false, "message": g.LIAN_BATTERY_HINT})
			focus = 4
		"danmaku":
			g.story_room_id = 0
			g.lian_room_id = 0
			g.lian_active = true
			g.lian_has_terminal = true
			g.start_danmaku_battle()
			focus = 0
		"corridor":
			g.finale_timer = 0.0
			g.finale_phase = "CORRIDOR_3D"
		"loop":
			g.finish_finale_loop_to_day2()
			focus = 5
		"water":
			g.ending_kind = "TRUE"
			g.finale_timer = 0.0
			g.finale_phase = "TRUE_END_WATER"
	if focus >= 0:
		g.focus_monitor_requested.emit(focus)
	g.state_changed.emit()
	print("VIGIL DEV CHECKPOINT READY: " + point)
	if DisplayServer.get_name() == "headless":
		await process_frame
		await process_frame
		var mixer := root.get_node("AudioManager")
		mixer.set_process(false)
		for child: Node in mixer.get_children():
			if child is AudioStreamPlayer:
				child.stop()
				child.stream = null
		await create_timer(0.25).timeout
		quit()
