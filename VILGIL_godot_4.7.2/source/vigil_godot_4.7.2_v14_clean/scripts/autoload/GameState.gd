extends Node

## 全局响应式状态：八屏跨屏屏保/关机(halt)/M-06登录/分批自检、黑色瘦高怪物 AI、M-05 桌面(备忘录.txt+只读实体档案)、桌面存档日记本(10页×5槽+持久化)

signal state_changed
signal toast_requested(message: String)
signal toast_timed_requested(message: String, duration: float)
signal screw_calibrate_requested
signal time_rewind_snow_requested
signal focus_monitor_requested(monitor_id: int)
signal unfocus_requested
signal ambient_mode_changed(mode: String)
signal key_flashed(key_name: String)
signal jumpscare_started
signal day_cutscene_requested(from_day: int, to_day: int)
signal return_to_menu_immediate_requested

const SAVE_FILE_PATH := "user://vigil_saves.json"
const M06_PASS := "angelkawaii"
const LAPTOP_PASS := "2147483648"

const NOTEBOOK_PAGES: int = 10
const SLOTS_PER_PAGE: int = 5
const TOTAL_SAVE_SLOTS: int = NOTEBOOK_PAGES * SLOTS_PER_PAGE

const CCTV_ROOM_IDS: Array[int] = [0, 1, 3, 6, 7]
const STAY_DURATIONS: Array[float] = [10.0, 20.0, 60.0]
const PIPE_TRAVEL_DURATION: float = 5.0

const PIPE_GRAPH := {
	0: [1, 7],
	1: [0, 3],
	3: [1, 6],
	6: [3, 7],
	7: [0, 6],
}

const ROOM_RADAR_POS := {
	0: Vector2(0.22, 0.22),
	1: Vector2(0.50, 0.22),
	3: Vector2(0.78, 0.22),
	6: Vector2(0.78, 0.78),
	7: Vector2(0.22, 0.78),
}

const POST_DURATION: float = 1.45
const BOOT_DELAYS := {
	4: 0.35,
	6: 0.45,
	1: 1.25,
	2: 1.40,
	0: 2.25,
	3: 2.40,
	7: 2.55,
}

const WALL_W: float = 3520.0
const WALL_H: float = 1152.0
const SS_ICON_SIZE := Vector2(236.0, 108.0)
const SS_PALETTE: Array[Color] = [
	Color("#72c97e"),
	Color("#d99d43"),
	Color("#68c4c9"),
	Color("#c95a52"),
	Color("#b8d47a"),
]

var hovered_monitor_id: int = -1
var focused_monitor_id: int = -1
var player_in_room: bool = false

# 桌面存档日记本交互状态
var notebook_hovered: bool = false
var notebook_focused: bool = false
var notebook_page: int = 0 # 0..9（共 10 页）
var save_slots: Array[Dictionary] = []
var notebook_notes: Array[String] = []

# 桌面 8 屏电源状态："SCREENSAVER" | "POWERED_OFF" | "M06_LOGIN" | "BOOTING" | "ONLINE"
var desk_power_phase: String = "SCREENSAVER"
var boot_elapsed: float = 0.0
var _screensaver_idle_sec: float = 0.0
var m06_pass_buffer: String = ""
var m06_login_error: String = ""

var ss_pos: Vector2 = Vector2(540.0, 280.0)
var ss_vel: Vector2 = Vector2(275.0, 185.0)
var ss_color_idx: int = 0
var _boot_beeped: Dictionary = {}
var _pipe_paths: Dictionary = {}

# M-06 主终端状态
var input_buffer: String = ""
var terminal_lines: Array[String] = [
	"VIGIL-OS v2.1 [SECTOR-B KERNEL]",
	"CCTV MATRIX: 5 FEEDS ONLINE // RADAR SYNC OK",
	"INPUT 'help' FOR COMMANDS OR 'halt' TO POWER OFF.",
]

# M-05 桌面窗口状态（资料档案 + 只读实体档案 + 备忘录.txt）
var desktop_folder_open: bool = false
var desktop_dossier_open: bool = false
var desktop_memo_open: bool = false
var desktop_memo_user_text: String = ""
var desktop_memo_denied_popup: bool = false

# 天数、工作清单与下班过场状态（第1天: 2048.11.29 / 第2天: 2048.11.30）
var current_day: int = 1
var day_tasks_done: Dictionary = { 1: false, 2: false }
var checklist_pinned: bool = false
var day_cutscene_active: bool = false

# 六轮工业巡检机器人状态（初始位于 M-01 / CAM-01，需在 M-06 终端输入 wol bot 远程激活）
var robot_powered: bool = false
var robot_room_id: int = 0
var robot_pos: Vector2 = Vector2(0.36, 0.68)
var robot_facing: float = 1.0
var robot_wheel_phase: float = 0.0
var robot_radar_norm: Vector2 = Vector2(0.22, 0.22)
var robot_terminal_attached: bool = true
var day1_task_bot_boot: bool = false
var day1_task_bot_shutdown: bool = false
var m01_door_repaired: bool = false
var cam04_screw_repaired: bool = false
var robot_near_interactable: String = ""
var robot_can_knock_entity: bool = false
var robot_minigame_active: bool = false
var screw_minigame_active: bool = false
var note_inspect_active: bool = false

# 小黑被击飞与逃跑状态（击飞 3 或 5 次主动离房；6s 未再击飞恢复原逻辑）
var entity_knock_count: int = 0
var entity_flee_threshold: int = 3
var entity_flee_timer: float = 0.0
var entity_hop_timer: float = 0.0
var entity_knock_vel: Vector2 = Vector2.ZERO

# 第 2 天小黑掉落纸条状态（第 2 或 第 3 次主动赶离房间时掉落）
var day2_entity_driven_count: int = 0
var day2_drop_target: int = 2
var day2_note_dropped: bool = false
var day2_note_room_id: int = -1
var day2_note_pos: Vector2 = Vector2(0.5, 0.58)
var day2_note_inspected: bool = false

# =============================================================================
# 第 2 天主线剧情：异常雷达 -> 管道第一人称探索 -> 静止系 MAD 相遇 Lian -> 宝可梦守护战 -> 视频通话与时间重塑
# =============================================================================
var day2_clockout_clicked: bool = false
var day2_warning_modal_open: bool = false
var day2_radar_task_added: bool = false
var day2_radar_task_done: bool = false
var day2_radar_watch_acc: float = 0.0
var day2_anomaly_stage: int = 0 # 0=未触发, 1..3=闪烁跳转3次(各2s), 4=锁定第4处并弹窗, 5=已确认追加管道任务
var day2_anomaly_timer: float = 0.0
var day2_anomaly_norm: Vector2 = Vector2(0.36, 0.11)
var day2_radar_modal_open: bool = false
var day2_pipe_task_added: bool = false
var day2_pipe_task_done: bool = false

# 管道第一人称探索状态
const ANOMALY_PIPE_A: int = 0 # CAM-01 <-> CAM-02 管道为异常绿标所在管道
const ANOMALY_PIPE_B: int = 1
var pipe_mode_active: bool = false
var pipe_from_room: int = 0
var pipe_to_room: int = 1
var pipe_progress: float = 0.0
var pipe_lateral: float = 0.0
var pipe_anomaly_stay_acc: float = 0.0

# 剧情阶段: "" | "PIPE_MAD" | "PIPE_DLG_1" | "MIC_MODAL" | "PIPE_DLG_2" | "SHAKE_MAD" | "PIPE_DLG_3" | "ROOM_DLG_1" | "SHADOW_CRAWL_MAD" | "BATTLE" | "POST_BATTLE_DLG" | "LIAN_CAUGHT_CHASE" | "TIME_REWIND_MODAL"
var story_phase: String = ""
var story_mad_timer: float = 0.0
var story_dlg_idx: int = 0
var story_room_id: int = 0
var robot_exhausted: bool = false

# 宝可梦式回合制守护战状态
var battle_round: int = 1
var battle_bot_hp: int = 20
var battle_bot_max_hp: int = 20
var battle_shadow_hp: int = 40
var battle_shadow_max_hp: int = 40
var battle_msg: String = ""
var battle_popup_msg: String = ""
var battle_anim_phase: String = "" # "" | "BOT_ATK" | "BOT_DEF" | "SHADOW_ATK" | "ULT_FX" | "SHADOW_RETREAT"
var battle_anim_timer: float = 0.0

# Lian 角色、便携终端视频通话与小黑禁入保护
var lian_following_in_pipe: bool = false
var lian_active: bool = false
var lian_room_id: int = -1
var lian_pos: Vector2 = Vector2(0.48, 0.62)
var lian_radar_norm: Vector2 = Vector2(0.22, 0.22)
var lian_target_room: int = -1
var lian_move_timer: float = 0.0
var lian_has_terminal: bool = false
var lian_call_open: bool = false
var lian_call_angry: bool = false
var lian_call_angry_timer: float = 0.0
var lian_call_reopen_timer: float = 0.0
var lian_cmd_buffer: String = ""
var shadow_banned_room_id: int = -1
var time_rewind_snow_active: bool = false
var _caught_chase_timer: float = 0.0
var _robot_door_cd: float = 0.0
var _robot_hint_cd: float = 0.0
var robot_idle_sec: float = 0.0
var robot_auto_walking: bool = false
var robot_auto_target: Vector2 = Vector2(0.50, 0.62)
var robot_auto_pause: float = 0.0
var robot_bubble_type: String = "" # "MESSY" | "HAPPY" | "PUSHED"
var robot_bubble_timer: float = 0.0
var _messy_shown_this_idle: bool = false
var _robot_is_moving_this_frame: bool = false

# LT-09 笔记本状态（保持不变）
var laptop_unlocked: bool = false
var laptop_pass_buffer: String = ""
var laptop_login_error: String = ""
var laptop_cmd_buffer: String = ""
var laptop_term_lines: Array[String] = [
	"AUTH OK // WELCOME BACK, whoami",
	"LT-09 ISOLATED SHELL READY.",
]

# 3D 环境/硬件状态
var ambient_mode: String = "dim"
var flicker_enabled: bool = true
var rack_overdrive: bool = false
var cooling_pump_fast: bool = false
var crt_static_on: bool = true

# 黑色瘦高怪物 AI 状态
var entity_state: String = "STAYING"
var entity_room_id: int = 0
var entity_target_room_id: int = 1
var entity_state_timer: float = 20.0
var entity_pipe_progress: float = 0.0
var entity_radar_norm: Vector2 = Vector2(0.22, 0.22)
var entity_behavior: String = "IDLE_STARE"
var entity_behavior_timer: float = 4.0
var entity_room_pos: Vector2 = Vector2(0.50, 0.48)
var entity_room_target: Vector2 = Vector2(0.50, 0.48)
var entity_walk_phase: float = 0.0

var jumpscare_used_this_run: bool = false
var jumpscare_timer: float = 0.0
var _jumpscare_seated_acc: float = 0.0
var _jumpscare_seated_target: float = 5.0
var _last_boot_quote_idx: int = -1
var _last_shut_quote_idx: int = -1
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_init_notebook_data()
	load_notebook_from_disk()

	entity_room_id = CCTV_ROOM_IDS[_rng.randi() % CCTV_ROOM_IDS.size()]
	entity_state = "STAYING"
	entity_state_timer = STAY_DURATIONS[_rng.randi() % STAY_DURATIONS.size()]
	entity_behavior = "IDLE_STARE"
	entity_behavior_timer = _rng.randf_range(3.0, 7.0)
	entity_room_pos = Vector2(_rng.randf_range(0.36, 0.64), _rng.randf_range(0.36, 0.62))
	entity_room_target = entity_room_pos
	entity_radar_norm = _compute_room_radar_pos(entity_room_id, entity_room_pos)
	entity_flee_threshold = 3 if _rng.randf() < 0.5 else 5
	day2_drop_target = 2 if _rng.randf() < 0.5 else 3
	_jumpscare_seated_target = 5.0 if _rng.randf() < 0.5 else 10.0
	robot_radar_norm = _compute_room_radar_pos(robot_room_id, robot_pos)

func _init_notebook_data() -> void:
	save_slots.clear()
	for i in range(TOTAL_SAVE_SLOTS):
		save_slots.append({ "occupied": false, "time": "", "summary": "", "data": {} })
	notebook_notes.clear()
	for _p in range(NOTEBOOK_PAGES):
		notebook_notes.append("")

func persist_notebook_to_disk() -> void:
	# 仅持久化各存档槽；备忘录与随笔日记仅随对应存档世界线保存，不跨世界线共享
	var payload := {
		"save_slots": save_slots,
	}
	var f := FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()

func load_notebook_from_disk() -> void:
	if not FileAccess.file_exists(SAVE_FILE_PATH):
		return
	var f := FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
	if f == null:
		return
	var raw: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		if d.has("save_slots") and d.save_slots is Array:
			var arr: Array = d.save_slots as Array
			for i in range(mini(arr.size(), TOTAL_SAVE_SLOTS)):
				if arr[i] is Dictionary:
					save_slots[i] = arr[i] as Dictionary

func save_to_slot(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= TOTAL_SAVE_SLOTS:
		return
	var dt: Dictionary = Time.get_datetime_dict_from_system()
	var t_str: String = "%02d-%02d %02d:%02d" % [int(dt.month), int(dt.day), int(dt.hour), int(dt.minute)]
	var phase_cn: String = "在线" if desk_power_phase == "ONLINE" else ("登录" if desk_power_phase == "M06_LOGIN" else "待机")
	var snap := {
		"desk_power_phase": desk_power_phase,
		"ambient_mode": ambient_mode,
		"flicker_enabled": flicker_enabled,
		"laptop_unlocked": laptop_unlocked,
		"entity_room_id": entity_room_id,
		"desktop_memo_user_text": desktop_memo_user_text,
		"notebook_notes": notebook_notes.duplicate(),
		"current_day": current_day,
		"day_tasks_done": day_tasks_done.duplicate(),
		"robot_powered": robot_powered,
		"robot_room_id": robot_room_id,
		"robot_pos_x": robot_pos.x,
		"robot_pos_y": robot_pos.y,
		"robot_terminal_attached": robot_terminal_attached,
		"day1_task_bot_boot": day1_task_bot_boot,
		"day1_task_bot_shutdown": day1_task_bot_shutdown,
		"m01_door_repaired": m01_door_repaired,
		"cam04_screw_repaired": cam04_screw_repaired,
		"day2_entity_driven_count": day2_entity_driven_count,
		"day2_note_dropped": day2_note_dropped,
		"day2_note_room_id": day2_note_room_id,
		"day2_note_pos_x": day2_note_pos.x,
		"day2_note_pos_y": day2_note_pos.y,
		"day2_note_inspected": day2_note_inspected,
	}
	save_slots[slot_idx] = {
		"occupied": true,
		"time": t_str,
		"summary": "%s | %s" % [phase_cn, "微光" if ambient_mode == "glow" else "极暗"],
		"data": snap,
	}
	persist_notebook_to_disk()
	AudioManager.play_ui_beep(740.0)
	toast_requested.emit("已存档至 #%02d（第 %d 页）" % [slot_idx + 1, int(slot_idx / SLOTS_PER_PAGE) + 1])
	state_changed.emit()

func quick_save_current_page() -> void:
	# 当前页 5 个槽若全满，自动向后翻页寻找空槽；全 10 页满则提示手动覆盖
	var start_idx: int = notebook_page * SLOTS_PER_PAGE
	for offset in range(TOTAL_SAVE_SLOTS):
		var idx: int = (start_idx + offset) % TOTAL_SAVE_SLOTS
		if not bool(save_slots[idx].get("occupied", false)):
			notebook_page = int(idx / SLOTS_PER_PAGE)
			save_to_slot(idx)
			return
	toast_requested.emit("10 页 50 个存档槽已满，请点击任意槽位手动覆盖")

func load_from_slot(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= TOTAL_SAVE_SLOTS:
		return
	var slot: Dictionary = save_slots[slot_idx]
	if not bool(slot.get("occupied", false)):
		return
	var d: Dictionary = slot.get("data", {}) as Dictionary
	if d.has("desk_power_phase"):
		desk_power_phase = str(d.desk_power_phase)
	if d.has("ambient_mode"):
		set_ambient_mode(str(d.ambient_mode))
	if d.has("flicker_enabled"):
		flicker_enabled = bool(d.flicker_enabled)
	if d.has("laptop_unlocked"):
		laptop_unlocked = bool(d.laptop_unlocked)
	if d.has("entity_room_id") and CCTV_ROOM_IDS.has(int(d.entity_room_id)):
		entity_room_id = int(d.entity_room_id)
		entity_state = "STAYING"
		entity_radar_norm = _compute_room_radar_pos(entity_room_id, entity_room_pos)
	# 切换至该存档对应的世界线：恢复该存档专属的备忘录与随笔日记
	desktop_memo_user_text = str(d.get("desktop_memo_user_text", ""))
	for p_idx in range(NOTEBOOK_PAGES):
		notebook_notes[p_idx] = ""
	if d.has("notebook_notes") and d.notebook_notes is Array:
		var narr: Array = d.notebook_notes as Array
		for p_idx in range(mini(narr.size(), NOTEBOOK_PAGES)):
			notebook_notes[p_idx] = str(narr[p_idx])
	if d.has("current_day"):
		current_day = clampi(int(d.current_day), 1, 2)
	if d.has("day_tasks_done") and d.day_tasks_done is Dictionary:
		var td: Dictionary = d.day_tasks_done as Dictionary
		day_tasks_done[1] = bool(td.get(1, td.get("1", false)))
		day_tasks_done[2] = bool(td.get(2, td.get("2", false)))
	robot_powered = bool(d.get("robot_powered", false))
	var r_rid: int = int(d.get("robot_room_id", 0))
	robot_room_id = r_rid if CCTV_ROOM_IDS.has(r_rid) else 0
	robot_pos = Vector2(float(d.get("robot_pos_x", 0.36)), float(d.get("robot_pos_y", 0.68)))
	robot_terminal_attached = bool(d.get("robot_terminal_attached", true))
	day1_task_bot_boot = bool(d.get("day1_task_bot_boot", false))
	day1_task_bot_shutdown = bool(d.get("day1_task_bot_shutdown", false))
	m01_door_repaired = bool(d.get("m01_door_repaired", false))
	cam04_screw_repaired = bool(d.get("cam04_screw_repaired", false))
	day2_entity_driven_count = int(d.get("day2_entity_driven_count", 0))
	day2_note_dropped = bool(d.get("day2_note_dropped", false))
	day2_note_room_id = int(d.get("day2_note_room_id", -1))
	day2_note_pos = Vector2(float(d.get("day2_note_pos_x", 0.5)), float(d.get("day2_note_pos_y", 0.58)))
	day2_note_inspected = bool(d.get("day2_note_inspected", false))
	robot_minigame_active = false
	screw_minigame_active = false
	note_inspect_active = false
	robot_radar_norm = _compute_room_radar_pos(robot_room_id, robot_pos)
	AudioManager.play_ui_beep(660.0)
	toast_requested.emit("已读取存档 #%02d" % (slot_idx + 1))
	state_changed.emit()

func delete_slot(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= TOTAL_SAVE_SLOTS:
		return
	var slot: Dictionary = save_slots[slot_idx]
	if not bool(slot.get("occupied", false)):
		return
	save_slots[slot_idx] = { "occupied": false, "time": "", "summary": "", "data": {} }
	persist_notebook_to_disk()
	AudioManager.play_ui_beep(420.0)
	toast_requested.emit("已删除存档 #%02d" % (slot_idx + 1))
	state_changed.emit()

func flip_notebook_page(delta: int) -> void:
	var next_p: int = clampi(notebook_page + delta, 0, NOTEBOOK_PAGES - 1)
	if next_p != notebook_page:
		notebook_page = next_p
		AudioManager.play_ui_beep(540.0 if delta > 0 else 460.0)
		state_changed.emit()

func append_notebook_char(ch: String) -> void:
	var cur: String = notebook_notes[notebook_page]
	if cur.length() >= 420:
		return
	notebook_notes[notebook_page] = cur + ch
	state_changed.emit()

func backspace_notebook() -> void:
	var cur: String = notebook_notes[notebook_page]
	if cur.is_empty():
		return
	notebook_notes[notebook_page] = cur.substr(0, cur.length() - 1)
	state_changed.emit()

# M-05 桌面窗口操作
func toggle_desktop_folder(open_state: bool) -> void:
	desktop_folder_open = open_state
	AudioManager.play_ui_beep(660.0 if open_state else 480.0)
	state_changed.emit()

func toggle_desktop_dossier(open_state: bool) -> void:
	desktop_dossier_open = open_state
	AudioManager.play_ui_beep(680.0 if open_state else 480.0)
	state_changed.emit()

func toggle_desktop_memo(open_state: bool) -> void:
	desktop_memo_open = open_state
	if not open_state:
		desktop_memo_denied_popup = false
	AudioManager.play_ui_beep(640.0 if open_state else 460.0)
	state_changed.emit()

func append_memo_char(ch: String) -> void:
	if desktop_memo_denied_popup:
		return
	if desktop_memo_user_text.length() >= 1600:
		return
	desktop_memo_user_text += ch
	state_changed.emit()

func backspace_memo() -> void:
	if desktop_memo_denied_popup:
		return
	if desktop_memo_user_text.is_empty():
		# 试图删除原有的受保护指令记录 -> 屏内弹窗提示“权限不足 无法修改”
		trigger_memo_denied_popup()
		return
	desktop_memo_user_text = desktop_memo_user_text.substr(0, desktop_memo_user_text.length() - 1)
	state_changed.emit()

func trigger_memo_denied_popup() -> void:
	desktop_memo_denied_popup = true
	AudioManager.play_ui_beep(340.0)
	state_changed.emit()

func close_memo_denied_popup() -> void:
	desktop_memo_denied_popup = false
	AudioManager.play_ui_beep(500.0)
	state_changed.emit()

func get_ingame_date_str(sep: String = ".") -> String:
	var day_num: int = 29 if current_day <= 1 else 30
	return "2048%s11%s%02d" % [sep, sep, day_num]

func get_current_day_date_time_str() -> String:
	var t: Dictionary = Time.get_time_dict_from_system()
	return "%s %02d:%02d:%02d" % [get_ingame_date_str("."), int(t.hour), int(t.minute), int(t.second)]

func is_current_day_selfcheck_done() -> bool:
	return bool(day_tasks_done.get(current_day, false))

func is_day1_all_tasks_done() -> bool:
	return is_current_day_selfcheck_done() and day1_task_bot_boot and m01_door_repaired and cam04_screw_repaired and day1_task_bot_shutdown

func can_clock_out_today() -> bool:
	if current_day == 1:
		return is_day1_all_tasks_done()
	if current_day == 2:
		return is_current_day_selfcheck_done()
	return false

func is_world_frozen() -> bool:
	return story_phase == "LIAN_CAUGHT_MAD" or story_phase == "TIME_REWIND_MODAL"

func is_hard_locked_input() -> bool:
	return day_cutscene_active or day2_warning_modal_open or day2_radar_modal_open or pipe_mode_active or (not story_phase.is_empty()) or time_rewind_snow_active

func complete_current_day_selfcheck() -> void:
	day_tasks_done[current_day] = true
	state_changed.emit()

func toggle_checklist_pin() -> void:
	checklist_pinned = not checklist_pinned
	AudioManager.play_ui_beep(620.0 if checklist_pinned else 480.0)
	state_changed.emit()

func trigger_clock_out() -> void:
	if day_cutscene_active or not can_clock_out_today():
		return
	if current_day == 2:
		if day2_clockout_clicked:
			return
		day2_clockout_clicked = true
		day2_warning_modal_open = true
		AudioManager.play_ui_beep(320.0)
		state_changed.emit()
		return
	day_cutscene_active = true
	AudioManager.play_ui_beep(580.0)
	day_cutscene_requested.emit(current_day, current_day + 1)
	state_changed.emit()

func finish_day_cutscene() -> void:
	day_cutscene_active = false
	current_day = 2
	day_tasks_done[2] = false
	day2_entity_driven_count = 0
	day2_drop_target = 2 if _rng.randf() < 0.5 else 3
	# 回到主菜单并重置桌面 8 屏为屏保待机，再次点击继续游戏需重新执行登录流程
	focused_monitor_id = -1
	hovered_monitor_id = -1
	notebook_focused = false
	notebook_hovered = false
	desktop_folder_open = false
	desktop_dossier_open = false
	desktop_memo_open = false
	desktop_memo_denied_popup = false
	checklist_pinned = false
	desk_power_phase = "SCREENSAVER"
	_screensaver_idle_sec = 0.0
	m06_pass_buffer = ""
	m06_login_error = ""
	input_buffer = ""
	return_to_menu_immediate_requested.emit()
	toast_requested.emit("第 %d 天值守就绪（日期 %s）" % [current_day, get_ingame_date_str(".")])
	state_changed.emit()

func wake_m06_login() -> void:
	if desk_power_phase != "SCREENSAVER" and desk_power_phase != "POWERED_OFF":
		return
	desk_power_phase = "M06_LOGIN"
	_screensaver_idle_sec = 0.0
	m06_pass_buffer = ""
	m06_login_error = ""
	AudioManager.play_ui_beep(620.0)
	toast_requested.emit("M-06 已唤醒，点击 M-06 输入密码登录")
	state_changed.emit()

func shutdown_desk_monitors() -> void:
	desk_power_phase = "POWERED_OFF"
	m06_pass_buffer = ""
	m06_login_error = ""
	input_buffer = ""
	AudioManager.play_ui_beep(320.0)
	toast_requested.emit("桌面 8 台终端已关机（按任意键重新唤醒 M-06）")
	unfocus_requested.emit()
	state_changed.emit()

func set_m06_pass_buffer(val: String) -> void:
	m06_pass_buffer = val.substr(0, 24)
	m06_login_error = ""
	state_changed.emit()

func submit_m06_password(raw_pass: String = "") -> void:
	if desk_power_phase != "M06_LOGIN":
		return
	var candidate: String = (raw_pass if raw_pass != "" else m06_pass_buffer).strip_edges()
	if candidate == M06_PASS:
		m06_pass_buffer = ""
		m06_login_error = ""
		desk_power_phase = "BOOTING"
		boot_elapsed = 0.0
		_boot_beeped.clear()
		var hr: int = int(Time.get_time_dict_from_system().hour)
		var greet: String = ""
		if hr >= 5 and hr < 11:
			greet = "早上好，值班员！新的一天开始了，打起精神开启今天的工作吧。"
		elif hr >= 11 and hr < 14:
			greet = "中午好，值班员！午间值守别犯困，稳稳推进今天的工作吧。"
		elif hr >= 14 and hr < 18:
			greet = "下午好，值班员！保持专注，今天的工作一定能顺利搞定。"
		else:
			greet = "晚上好，值班员！夜班辛苦了，泡杯咖啡开始今天的值守工作吧。"
		push_term(greet)
		AudioManager.play_ui_beep(760.0)
		toast_requested.emit("登录成功，其余显示器正在依次自检点亮...")
	else:
		m06_pass_buffer = ""
		m06_login_error = "ACCESS DENIED // 密码错误"
		AudioManager.play_ui_beep(340.0)
		toast_requested.emit("密码错误（提示：查看 M-06 右上角便签）")
	state_changed.emit()

func get_desk_monitor_stage(mon_id: int) -> Dictionary:
	if mon_id >= 8:
		return { "stage": "ONLINE", "post_progress": 1.0 }
	if desk_power_phase == "SCREENSAVER":
		return { "stage": "SCREENSAVER", "post_progress": 0.0 }
	if desk_power_phase == "POWERED_OFF":
		return { "stage": "OFF", "post_progress": 0.0 }
	if desk_power_phase == "M06_LOGIN":
		if mon_id == 5:
			return { "stage": "LOGIN", "post_progress": 0.0 }
		return { "stage": "OFF", "post_progress": 0.0 }
	if desk_power_phase == "BOOTING":
		if mon_id == 5:
			return { "stage": "ONLINE", "post_progress": 1.0 }
		var delay_s: float = float(BOOT_DELAYS.get(mon_id, 0.5))
		if boot_elapsed < delay_s:
			return { "stage": "OFF", "post_progress": 0.0 }
		var p: float = (boot_elapsed - delay_s) / POST_DURATION
		if p < 1.0:
			return { "stage": "POST", "post_progress": clampf(p, 0.0, 1.0) }
		return { "stage": "ONLINE", "post_progress": 1.0 }
	return { "stage": "ONLINE", "post_progress": 1.0 }

func get_screensaver_color() -> Color:
	return SS_PALETTE[ss_color_idx % SS_PALETTE.size()]

func get_pipe_waypoints(from_id: int, to_id: int) -> Array[Vector2]:
	var edge := Vector2i(from_id, to_id)
	if _pipe_paths.has(edge):
		return _pipe_paths[edge]
	var p_from: Vector2 = ROOM_RADAR_POS[from_id] as Vector2
	var p_to: Vector2 = ROOM_RADAR_POS[to_id] as Vector2
	var pair_min: int = mini(from_id, to_id)
	var pair_max: int = maxi(from_id, to_id)
	var mid_pts: Array[Vector2] = []
	if pair_min == 0 and pair_max == 1:
		mid_pts = [Vector2(0.22, 0.11), Vector2(0.50, 0.11)]
	elif pair_min == 1 and pair_max == 3:
		mid_pts = [Vector2(0.50, 0.11), Vector2(0.78, 0.11)]
	elif pair_min == 3 and pair_max == 6:
		mid_pts = [Vector2(0.90, 0.22), Vector2(0.90, 0.78)]
	elif pair_min == 6 and pair_max == 7:
		mid_pts = [Vector2(0.78, 0.90), Vector2(0.22, 0.90)]
	elif pair_min == 0 and pair_max == 7:
		mid_pts = [Vector2(0.10, 0.22), Vector2(0.10, 0.78)]

	if from_id > to_id:
		mid_pts.reverse()

	var path: Array[Vector2] = [p_from]
	for pt: Vector2 in mid_pts:
		path.append(pt)
	path.append(p_to)
	path.make_read_only()
	_pipe_paths[edge] = path
	return path

func _sample_polyline(pts: Array[Vector2], t: float) -> Vector2:
	if pts.size() < 2:
		return pts[0] if pts.size() == 1 else Vector2(0.5, 0.5)
	var total_len: float = 0.0
	var seg_lens: Array[float] = []
	for i in range(pts.size() - 1):
		var d: float = pts[i].distance_to(pts[i + 1])
		seg_lens.append(d)
		total_len += d
	var target_d: float = clampf(t, 0.0, 1.0) * total_len
	var acc: float = 0.0
	for i in range(seg_lens.size()):
		var sl: float = seg_lens[i]
		if acc + sl >= target_d or i == seg_lens.size() - 1:
			var local_t: float = (target_d - acc) / maxf(0.0001, sl)
			return pts[i].lerp(pts[i + 1], clampf(local_t, 0.0, 1.0))
		acc += sl
	return pts[pts.size() - 1]

func _compute_room_radar_pos(room_id: int, local_pos: Vector2) -> Vector2:
	var base: Vector2 = ROOM_RADAR_POS[room_id] as Vector2
	var off := Vector2((local_pos.x - 0.5) * 0.09, (local_pos.y - 0.5) * 0.06)
	return base + off

func is_entity_visible_in_room(room_id: int) -> bool:
	return entity_state == "STAYING" and entity_room_id == room_id

func _next_quote_index(last_idx: int, total: int) -> int:
	if last_idx < 0:
		return 0
	return (last_idx + 1 + (_rng.randi() % maxi(1, total - 1))) % total

func boot_robot() -> void:
	if robot_exhausted:
		AudioManager.play_ui_beep(340.0)
		push_term("[BOT] 本尊放完必杀技直接歇逼了...让本尊修养一会儿吧，别叫啦 (×_×;)")
		toast_requested.emit("ROVER-01 损耗过大，暂时无法启动")
		state_changed.emit()
		return
	if robot_powered:
		push_term("[BOT] 本尊早就醒着了，别老是催催催的，真是拿你没办法 (￣_￣|||)")
		return
	robot_powered = true
	day1_task_bot_boot = true
	robot_idle_sec = 0.0
	robot_auto_walking = false
	_messy_shown_this_idle = false
	robot_bubble_type = "HAPPY"
	robot_bubble_timer = 2.4
	robot_radar_norm = _compute_room_radar_pos(robot_room_id, robot_pos)
	AudioManager.play_ui_beep(760.0)
	push_term("WOL MAGIC PACKET -> ROVER-01 [%s]..." % str(Config.monitor_specs[robot_room_id].cam_code))
	_last_boot_quote_idx = _next_quote_index(_last_boot_quote_idx, 3)
	match _last_boot_quote_idx:
		0:
			push_term("[BOT] 谁在喊本尊啊 真是的 难道又需要我帮忙了吗 真是没办法 (￣^￣)")
			push_term("[BOT] 哼，六轮驱动自检全绿 · 这种小事本尊闭着眼都能搞定 (¬_¬ )")
		1:
			push_term("[BOT] 啧，刚闭眼养神就被叫醒，真是拿你一点办法都没有 (￣へ￣)")
			push_term("[BOT] 电机与传感器全绿！看在本尊心情不错，就陪你巡逻一趟吧 (•̀ᴗ•́)و")
		_:
			push_term("[BOT] 呼唤本尊的名号可是要付报酬的哦？先记账一罐机油吧 (￣▽￣)✧")
			push_term("[BOT] 六轮避震嘎吱就位 · 全系统自检通过，说吧又要帮啥忙 (¬‿¬)")
	if robot_terminal_attached:
		push_term("[BOT] 外置橙屏终端完好 · Lv.2 绿门权限待命，快用 WASD 带路吧")
	else:
		push_term("[BOT] 啧，外置终端都不在身上，本尊暂时可懒得给你开门哦 (￣へ￣)")
	toast_requested.emit("ROVER-01 已远程激活，M-03 雷达已标出绿点")
	state_changed.emit()

func shutdown_robot() -> void:
	if not robot_powered:
		push_term("[BOT] 本尊早就睡下了，非要吵醒我听呼噜声吗 (-_-)zzz")
		return
	robot_powered = false
	if current_day == 1:
		day1_task_bot_shutdown = true
	robot_minigame_active = false
	note_inspect_active = false
	robot_can_knock_entity = false
	screw_minigame_active = false
	robot_near_interactable = ""
	robot_idle_sec = 0.0
	robot_auto_walking = false
	_messy_shown_this_idle = false
	robot_bubble_type = ""
	robot_bubble_timer = 0.0
	AudioManager.play_ui_beep(360.0)
	push_term("ACPI SLEEP -> ROVER-01 [%s]..." % str(Config.monitor_specs[robot_room_id].cam_code))
	_last_shut_quote_idx = _next_quote_index(_last_shut_quote_idx, 3)
	match _last_shut_quote_idx:
		0:
			push_term("[BOT] 终于肯放本尊去休息了吗？哼，勉强原谅你啦 (￣o￣) . z Z")
			push_term("[BOT] 雷达绿标已关 · 没有本尊罩着你可别被黑影吓哭哦 zzZ...")
		1:
			push_term("[BOT] 呼——收工收工！本尊这就把六个轮子揣兜里冬眠去啦 (つ﹏⊂)")
			push_term("[BOT] 雷达信标已切断 · 有事明天再喊，别打扰本尊做梦 zzZ...")
		_:
			push_term("[BOT] 算你还有点良心，知道让本尊歇会儿 (￣︶￣)y-~")
			push_term("[BOT] 电源离线 · 暗室里自己小心点，本尊先睡为敬 (-_-)zzz")
	toast_requested.emit("ROVER-01 已远程关机，雷达信号已关闭")
	state_changed.emit()

func eject_robot_terminal() -> void:
	if not robot_terminal_attached:
		push_term("[BOT] 卡槽早就空啦，终端都拆下来了还点什么点 (¬_¬ )")
		return
	robot_terminal_attached = false
	AudioManager.play_ui_beep(520.0)
	push_term("[BOT] 咔哒！外置终端给你拿下来了，弄丢了本尊可不负责 (￣へ￣)（暂失 Lv.2 门禁）")
	toast_requested.emit("机器人外置终端已拆卸（预留功能）")
	state_changed.emit()

func dock_robot_terminal() -> void:
	if robot_terminal_attached:
		push_term("[BOT] 外置终端明明好好卡在本尊身上呢，看清楚点呀 (￣▽￣;)")
		return
	robot_terminal_attached = true
	AudioManager.play_ui_beep(680.0)
	push_term("[BOT] 哼，总算想起把终端装回来了？Lv.2 门禁归位，真是没办法 (￣︶￣)")
	toast_requested.emit("机器人外置终端已重新装回")
	state_changed.emit()

func open_wiring_minigame() -> void:
	if not robot_powered or m01_door_repaired or robot_room_id != 0:
		return
	robot_minigame_active = true
	AudioManager.play_ui_beep(640.0)
	toast_requested.emit("已切入 M-01 门禁配电箱连线视角")
	state_changed.emit()

func close_wiring_minigame() -> void:
	if not robot_minigame_active:
		return
	robot_minigame_active = false
	AudioManager.play_ui_beep(460.0)
	state_changed.emit()

func complete_m01_door_repair() -> void:
	m01_door_repaired = true
	robot_minigame_active = false
	robot_near_interactable = ""
	AudioManager.play_ui_beep(820.0)
	push_term("[BOT] 区区门禁配电箱，在本尊手里三两下就修好啦！走吧，去逛逛别的房间 ヾ(￣▽￣)")
	toast_requested.emit("M-01 门禁电源已修好！机器人现可穿梭五个监控房间")
	state_changed.emit()

func open_screw_minigame() -> void:
	if not robot_powered or cam04_screw_repaired or robot_room_id != 3:
		return
	screw_minigame_active = true
	AudioManager.play_ui_beep(640.0)
	toast_requested.emit("已切入 CAM-04 控电柜：指针进入绿区时按空格键润滑修复老旧螺丝")
	state_changed.emit()

func close_screw_minigame() -> void:
	if not screw_minigame_active:
		return
	screw_minigame_active = false
	AudioManager.play_ui_beep(460.0)
	state_changed.emit()

func complete_cam04_screw_repair() -> void:
	cam04_screw_repaired = true
	screw_minigame_active = false
	robot_near_interactable = ""
	AudioManager.play_ui_beep(840.0)
	push_term("[BOT] 咔嚓！老旧螺丝全部润滑拧紧！这种精细活果然还得靠本尊才行 (•̀⌄•́)✧")
	toast_requested.emit("CAM-04 控电柜老旧螺丝已全部润滑修复！")
	state_changed.emit()

func knock_entity_by_robot() -> void:
	if not robot_powered or entity_state != "STAYING" or entity_room_id != robot_room_id:
		return
	var diff: Vector2 = entity_room_pos - robot_pos
	var dist: float = diff.length()
	if dist > 0.21:
		return
	var push_dir: Vector2 = (diff / dist) if dist > 0.001 else Vector2(robot_facing, 0.0)
	entity_hop_timer = 0.42
	entity_knock_vel = push_dir * 0.48
	entity_knock_count += 1
	entity_flee_timer = 6.0
	entity_behavior = "FLEE"
	# 逃向房间内远离小车的一侧
	var flee_x: float = clampf(entity_room_pos.x + push_dir.x * 0.36 + _rng.randf_range(-0.08, 0.08), 0.22, 0.78)
	var flee_y: float = clampf(entity_room_pos.y + push_dir.y * 0.28 + _rng.randf_range(-0.06, 0.06), 0.36, 0.80)
	entity_room_target = Vector2(flee_x, flee_y)
	AudioManager.play_ui_beep(560.0)

	if entity_knock_count >= entity_flee_threshold:
		var old_room: int = entity_room_id
		var old_pos: Vector2 = entity_room_pos
		# 主动钻入管道前往别的房间
		var neighbors: Array = PIPE_GRAPH[entity_room_id] as Array
		entity_target_room_id = int(neighbors[_rng.randi() % neighbors.size()])
		entity_state = "IN_PIPE"
		entity_pipe_progress = 0.0
		entity_state_timer = PIPE_TRAVEL_DURATION
		entity_knock_count = 0
		entity_flee_timer = 0.0
		entity_hop_timer = 0.0
		entity_knock_vel = Vector2.ZERO
		robot_can_knock_entity = false
		AudioManager.play_ui_beep(700.0)
		toast_requested.emit("小黑被小车顶跑，仓皇钻进管道逃往别的房间了！")

		# 第 2 天：第 2 或 第 3 次主动把小黑击飞赶离房间时，掉落写着密码的纸条
		if current_day == 2 and not day2_note_dropped and not day2_note_inspected:
			day2_entity_driven_count += 1
			if day2_entity_driven_count >= day2_drop_target:
				day2_note_dropped = true
				day2_note_room_id = old_room
				day2_note_pos = Vector2(clampf(old_pos.x, 0.26, 0.74), clampf(old_pos.y, 0.42, 0.76))
				toast_timed_requested.emit("小黑慌忙逃走时似乎在地上掉落了一张纸条！（开小车靠近按 E 查看）", 5.5)
	else:
		toast_requested.emit("击飞小黑！它开始惊慌逃窜（%d / %d）" % [entity_knock_count, entity_flee_threshold])
	state_changed.emit()

func open_dropped_note_inspect() -> void:
	if not robot_powered or not day2_note_dropped or day2_note_inspected or robot_room_id != day2_note_room_id:
		return
	note_inspect_active = true
	AudioManager.play_ui_beep(660.0)
	state_changed.emit()

func finish_inspect_dropped_note() -> void:
	if not note_inspect_active:
		return
	note_inspect_active = false
	if not day2_note_inspected:
		day2_note_inspected = true
		day2_note_dropped = false
		robot_near_interactable = ""
		AudioManager.play_ui_beep(780.0)
		push_term("[BOT] 哼，本尊顺手扫了一眼小黑掉的纸条，上面写着——密码：2147483648")
		push_term("[BOT] 已经帮你锁进 M-05 备忘录里啦，不用太感谢本尊哦 (￣︶￣)✧")
		toast_timed_requested.emit("已记录「密码：2147483648」至 M-05 备忘录（不可修改）与终端日志", 4.5)
	state_changed.emit()

func _try_robot_door(target_room: int, spawn_pos: Vector2, is_lv3: bool) -> void:
	if _robot_door_cd > 0.0:
		return
	if is_lv3:
		if _robot_hint_cd <= 0.0:
			_robot_hint_cd = 2.0
			AudioManager.play_ui_beep(320.0)
			toast_requested.emit("红色 Lv.3 通道：机器人终端仅有 Lv.2 权限，无法进入")
		return
	if robot_room_id == 0 and not m01_door_repaired:
		if _robot_hint_cd <= 0.0:
			_robot_hint_cd = 2.0
			AudioManager.play_ui_beep(340.0)
			toast_requested.emit("M-01 门禁断电：请先开到后门旁配电箱按 E 或点击连线修理")
		return
	if not robot_terminal_attached:
		if _robot_hint_cd <= 0.0:
			_robot_hint_cd = 2.0
			AudioManager.play_ui_beep(340.0)
			toast_requested.emit("外置终端未装回，无法验证 Lv.2 绿门权限（终端输入 bot dock）")
		return
	robot_room_id = target_room
	robot_pos = spawn_pos
	robot_radar_norm = _compute_room_radar_pos(robot_room_id, robot_pos)
	robot_near_interactable = ""
	_robot_door_cd = 0.65
	AudioManager.play_ui_beep(660.0)
	var cam_name: String = str(Config.monitor_specs[target_room].cam_code)
	var key_num: int = target_room + 1
	toast_timed_requested.emit("ROVER-01 已穿过绿门进入 %s（按数字键 %d 切换至此屏）\n提示：按 1~9 一键切换对应屏幕（9 为笔记本），按 0 返回桌面视角" % [cam_name, key_num], 7.0)
	state_changed.emit()

# =============================================================================
# 第 2 天主线核心逻辑：警告弹窗 / 雷达异常 / 管道探索 / 剧情演出 / 宝可梦战斗 / Lian 与时间重塑
# =============================================================================
func close_day2_warning_modal() -> void:
	if not day2_warning_modal_open:
		return
	day2_warning_modal_open = false
	day2_radar_task_added = true
	AudioManager.play_ui_beep(520.0)
	toast_timed_requested.emit("工作清单已更新：请前往 M-03 观察雷达异常目标", 4.5)
	state_changed.emit()

func close_day2_radar_modal() -> void:
	if not day2_radar_modal_open:
		return
	day2_radar_modal_open = false
	day2_anomaly_stage = 5
	day2_pipe_task_added = true
	AudioManager.play_ui_beep(620.0)
	toast_timed_requested.emit("已追加任务：操控小车靠近任意房间通风管道按 E 进入排查", 5.0)
	state_changed.emit()

func get_room_vent_pos(room_id: int) -> Vector2:
	match room_id:
		0: return Vector2(0.22, 0.58) # CAM-01 左墙斜通风口
		1: return Vector2(0.37, 0.42) # CAM-02 后墙左通风口
		3: return Vector2(0.58, 0.42) # CAM-04 后墙右通风口
		6: return Vector2(0.76, 0.58) # CAM-07 右墙斜通风口
		7: return Vector2(0.50, 0.42) # CAM-08 后墙通风口
	return Vector2(0.50, 0.50)

func enter_room_pipe() -> void:
	if not day2_pipe_task_added or not robot_powered or pipe_mode_active:
		return
	var neighbors: Array = PIPE_GRAPH[robot_room_id] as Array
	pipe_from_room = robot_room_id
	# 若在 CAM-01 或 CAM-02 且未遇见 Lian，默认优先指向异常管道 (0 <-> 1)
	if (robot_room_id == ANOMALY_PIPE_A or robot_room_id == ANOMALY_PIPE_B) and not lian_active and not lian_has_terminal:
		pipe_to_room = ANOMALY_PIPE_B if robot_room_id == ANOMALY_PIPE_A else ANOMALY_PIPE_A
	else:
		pipe_to_room = int(neighbors[0])
	pipe_progress = 0.08
	pipe_lateral = 0.0
	pipe_anomaly_stay_acc = 0.0
	pipe_mode_active = true
	robot_near_interactable = ""
	AudioManager.play_ui_beep(620.0)
	state_changed.emit()

func switch_pipe_branch(dir_sign: int) -> void:
	if not pipe_mode_active or pipe_progress > 0.22 or not story_phase.is_empty():
		return
	var neighbors: Array = PIPE_GRAPH[pipe_from_room] as Array
	if neighbors.size() < 2:
		return
	var cur_i: int = neighbors.find(pipe_to_room)
	var next_i: int = posmod(cur_i + dir_sign, neighbors.size())
	pipe_to_room = int(neighbors[next_i])
	AudioManager.play_ui_beep(520.0)
	state_changed.emit()

func _exit_pipe_to_room(target_room: int) -> void:
	pipe_mode_active = false
	var switched_room: bool = (target_room != robot_room_id)
	robot_room_id = target_room
	var vp: Vector2 = get_room_vent_pos(target_room)
	robot_pos = Vector2(clampf(vp.x + (0.08 if vp.x < 0.5 else -0.08), 0.22, 0.78), clampf(vp.y + 0.08, 0.42, 0.78))
	robot_radar_norm = _compute_room_radar_pos(robot_room_id, robot_pos)
	AudioManager.play_ui_beep(660.0)
	if switched_room:
		focus_monitor_requested.emit(target_room)
	if lian_following_in_pipe:
		lian_following_in_pipe = false
		lian_active = true
		lian_room_id = target_room
		lian_pos = Vector2(clampf(robot_pos.x + (0.11 if robot_pos.x < 0.5 else -0.11), 0.22, 0.78), clampf(robot_pos.y + 0.02, 0.42, 0.78))
		lian_radar_norm = _compute_room_radar_pos(lian_room_id, lian_pos)
		story_room_id = target_room
		shadow_banned_room_id = target_room
		# 踢走房内原本的小黑，等剧情触发从管道爬出特写
		if entity_room_id == target_room:
			_relocate_entity_away_from(target_room)
		story_phase = "ROOM_DLG_1"
		story_dlg_idx = 0
	state_changed.emit()

func _relocate_entity_away_from(avoid_room: int) -> void:
	var cands: Array[int] = []
	for rid: int in CCTV_ROOM_IDS:
		if rid != avoid_room:
			cands.append(rid)
	entity_room_id = cands[_rng.randi() % cands.size()]
	entity_state = "STAYING"
	entity_state_timer = STAY_DURATIONS[_rng.randi() % STAY_DURATIONS.size()]
	entity_behavior = "IDLE_STARE"
	entity_room_pos = Vector2(0.5, 0.55)
	entity_radar_norm = _compute_room_radar_pos(entity_room_id, entity_room_pos)

func get_current_dialogue_lines() -> Array[Dictionary]:
	match story_phase:
		"PIPE_DLG_1":
			return [
				{ "speaker": "???", "text": "你又是个什么东西？你在这做啥……这里到底是哪里啊？" },
				{ "speaker": "小车", "text": "&*@……&@）——（滋滋……扬声器未开启）" },
				{ "speaker": "???", "text": "怎么没反应……难道被我吓到了！？" },
			]
		"PIPE_DLG_2":
			return [
				{ "speaker": "小车", "text": "能听见我说话吗？喂——能听见吗？" },
				{ "speaker": "小车", "text": "（电流音……滋啦……）" },
				{ "speaker": "???", "text": "哇！开始说话了！！" },
			]
		"PIPE_DLG_3":
			return [
				{ "speaker": "小车", "text": "好晕好晕***** 别晃了别晃了！本尊的螺丝都要被你摇松啦！" },
				{ "speaker": "???", "text": "真的在讲话！！" },
				{ "speaker": "???", "text": "这个铁东西居然能说话，而且还出现在管道里……真神奇！" },
				{ "speaker": "小车", "text": "咳，小车本身可不会说话，现在是通过麦克风远程传话的我。" },
				{ "speaker": "小车", "text": "话说回来，你不觉得自己为什么会躲在地下设施的管道里，才是最该先解释的事吗？" },
				{ "speaker": "???", "text": "这倒是提醒我了……是啊，我怎么会在这里？我也不清楚，昏倒后一觉醒来就在陌生房间里了。" },
				{ "speaker": "???", "text": "然后还遇到一个全身漆黑、瘦高又会动的不明生物！房间里空荡荡的没处躲，我只能钻进通风管道……" },
				{ "speaker": "小车", "text": "等等，你说睡一觉就莫名其妙来到这里？这种离谱的事一般只会发生在……" },
				{ "speaker": "小车", "text": "先不说这个，管道里太窄了。对了，方便沟通起见，我叫 guy，正在主控室看着监控。" },
				{ "speaker": "Lian", "text": "guy 吗……谢谢你愿意帮我！我叫 lian。你能带我先出去吗？" },
				{ "speaker": "小车", "text": "没问题，lian，紧紧跟在我的履带后面，我带你从出口出去！" },
			]
		"ROOM_DLG_1":
			return [
				{ "speaker": "Lian", "text": "终于出来了！太好了，还是外面宽敞舒服多了……" },
				{ "speaker": "小车", "text": "先别放松，guy 正在用雷达盯着周围。你先站在我旁边——" },
				{ "speaker": "Lian", "text": "等等……通风口那里有声音！是黑东西！他又来了！！" },
			]
		"POST_BATTLE_DLG":
			return [
				{ "speaker": "Lian", "text": "呼……那个黑东西逃走了！guy，刚才那一下太帅了！" },
				{ "speaker": "小车", "text": "呜……刚才强行超载释放必杀技，本尊的电池和电机损耗太大了……得休眠养一养才行……" },
				{ "speaker": "小车", "text": "guy，快让 lian 把我机身侧面那块白色橙屏的便携终端拆下来拿在手里！" },
				{ "speaker": "小车", "text": "所有绿色 Lv.2 门的门禁权限都存在那块便携终端里，拿着它你就能自己穿行各个房间，还能和 guy 视频连线！" },
				{ "speaker": "Lian", "text": "好、好的！我拿下来了……小车辛苦你了，好好休息吧！guy，我用终端连上你电脑了！" },
			]
	return []

func advance_story_dialogue() -> void:
	var lines: Array[Dictionary] = get_current_dialogue_lines()
	if lines.is_empty():
		return
	AudioManager.play_ui_beep(580.0)
	story_dlg_idx += 1
	if story_dlg_idx < lines.size():
		state_changed.emit()
		return

	# 当前阶段对话结束 -> 衔接下一段演出/弹窗
	match story_phase:
		"PIPE_DLG_1":
			story_phase = "MIC_MODAL"
		"PIPE_DLG_2":
			story_phase = "SHAKE_MAD"
			story_mad_timer = 1.65
		"PIPE_DLG_3":
			story_phase = ""
			lian_following_in_pipe = true
			toast_timed_requested.emit("Lian 已跟在小车后方，请按 W/S 驶出管道回到房间！", 4.5)
		"ROOM_DLG_1":
			story_phase = "SHADOW_CRAWL_MAD"
			story_mad_timer = 2.15
		"POST_BATTLE_DLG":
			story_phase = ""
			# Lian 拿走便携终端，小车耗尽关机，M-05 弹出 Lian 视频通话窗口
			robot_terminal_attached = false
			robot_powered = false
			robot_exhausted = true
			day2_pipe_task_done = true
			lian_has_terminal = true
			lian_call_open = true
			lian_call_angry = false
			push_term("[BOT] 便携终端已移交 lian，本尊电量归零……先歇逼修养一会儿啦 (×_×;)")
			toast_timed_requested.emit("Lian 已取走便携终端！请查看 M-05 桌面视频通话窗口指挥她移动", 6.0)
	state_changed.emit()

func confirm_mic_modal() -> void:
	if story_phase != "MIC_MODAL":
		return
	AudioManager.play_ui_beep(720.0)
	story_phase = "PIPE_DLG_2"
	story_dlg_idx = 0
	state_changed.emit()

func _start_pokemon_battle() -> void:
	story_phase = "BATTLE"
	battle_round = 1
	battle_bot_hp = 20
	battle_shadow_hp = 40
	battle_anim_phase = ""
	battle_anim_timer = 0.0
	battle_popup_msg = ""
	battle_msg = "小车一步挡在 Lian 身前！第 1 回合，请选择行动："
	state_changed.emit()

func battle_choose_action(act: String) -> void:
	if story_phase != "BATTLE" or not battle_anim_phase.is_empty():
		return
	if not battle_popup_msg.is_empty():
		return
	var is_ult_turn: bool = (battle_round >= 4)
	if act == "FLEE":
		AudioManager.play_ui_beep(340.0)
		battle_popup_msg = "身后就是 Lian，为了守护住她，绝对不能逃避！"
		state_changed.emit()
		return
	if act == "DEFEND":
		if is_ult_turn:
			AudioManager.play_ui_beep(380.0)
			battle_popup_msg = "就是现在！是时候了，释放必杀技击退它吧！"
			state_changed.emit()
			return
		AudioManager.play_ui_beep(620.0)
		battle_anim_phase = "BOT_DEF"
		battle_anim_timer = 0.70
		battle_msg = "小车架起装甲防御！（减伤至 3 点并反弹 2 点伤害）"
		state_changed.emit()
		return
	if act == "ATTACK":
		if is_ult_turn:
			AudioManager.play_ui_beep(860.0)
			battle_anim_phase = "ULT_FX"
			battle_anim_timer = 1.45
			battle_msg = "【必杀技】超载脉冲全功率释放！！"
			state_changed.emit()
			return
		AudioManager.play_ui_beep(700.0)
		battle_shadow_hp = maxi(1, battle_shadow_hp - 4)
		battle_anim_phase = "BOT_ATK"
		battle_anim_timer = 0.72
		battle_msg = "小车撞击了小黑！造成 4 点伤害！"
		state_changed.emit()

func close_battle_popup() -> void:
	battle_popup_msg = ""
	AudioManager.play_ui_beep(520.0)
	state_changed.emit()

func set_lian_cmd_buffer(val: String) -> void:
	lian_cmd_buffer = val.substr(0, 16)
	state_changed.emit()

func submit_lian_cmd() -> void:
	var raw: String = lian_cmd_buffer
	lian_cmd_buffer = ""
	command_lian_to_room(raw)

func command_lian_to_room(raw_str: String) -> void:
	if not lian_has_terminal or not story_phase.is_empty():
		return
	var s: String = raw_str.strip_edges().to_upper().replace("CAM-", "").replace("CAM", "").replace("M-", "").replace("M", "")
	var target_id: int = -1
	match s:
		"01", "1": target_id = 0
		"02", "2": target_id = 1
		"04", "4": target_id = 3
		"07", "7": target_id = 6
		"08", "8": target_id = 7
	if target_id < 0:
		AudioManager.play_ui_beep(340.0)
		toast_requested.emit("无效房间号，请输入 CAM-01 / 02 / 04 / 07 / 08")
		return
	if target_id == lian_room_id:
		toast_requested.emit("Lian 已经在 %s 房间里了" % str(Config.monitor_specs[target_id].cam_code))
		return
	lian_call_angry = false
	lian_target_room = target_id
	lian_move_timer = 1.8
	AudioManager.play_ui_beep(680.0)
	toast_requested.emit("已指示 Lian 携带终端绿门权限前往 %s..." % str(Config.monitor_specs[target_id].cam_code))
	state_changed.emit()

func request_close_lian_call() -> void:
	if not lian_has_terminal:
		return
	lian_call_open = false
	lian_call_reopen_timer = 0.35
	AudioManager.play_ui_beep(420.0)
	state_changed.emit()

func trigger_time_rewind() -> void:
	if story_phase != "TIME_REWIND_MODAL":
		return
	story_phase = ""
	time_rewind_snow_active = true
	AudioManager.play_white_noise_rewind()
	time_rewind_snow_requested.emit()
	state_changed.emit()

func finish_time_rewind() -> void:
	time_rewind_snow_active = false
	# 重置 Lian 在被抓房间内，并禁止小黑在她离开该房间前再次进入
	shadow_banned_room_id = lian_room_id
	_relocate_entity_away_from(lian_room_id)
	lian_pos = Vector2(0.46, 0.62)
	lian_radar_norm = _compute_room_radar_pos(lian_room_id, lian_pos)
	lian_target_room = -1
	AudioManager.play_ui_beep(720.0)
	toast_timed_requested.emit("时间重塑完成……小黑已被暂避于房间之外，快在 M-05 指引 Lian 转移！", 5.0)
	state_changed.emit()

func _update_day2_story(delta: float) -> void:
	# 1. M-05 Lian 视频通话被挂断后自动弹回并显示可爱生气表情
	if lian_call_reopen_timer > 0.0:
		lian_call_reopen_timer -= delta
		if lian_call_reopen_timer <= 0.0:
			lian_call_open = true
			lian_call_angry = true
			lian_call_angry_timer = 8.0
			AudioManager.play_ui_beep(560.0)
			state_changed.emit()
	if lian_call_angry and lian_call_angry_timer > 0.0:
		lian_call_angry_timer -= delta
		if lian_call_angry_timer <= 0.0:
			lian_call_angry = false
			lian_call_angry_timer = 0.0
			state_changed.emit()

	# 2. M-03 雷达异常追踪（在 M-03 停留 3s -> 绿色异常点在管道闪现 3 次每次 2s -> 第 4 次锁定并弹窗）
	if current_day == 2 and day2_radar_task_added and day2_anomaly_stage < 4 and desk_power_phase == "ONLINE":
		if focused_monitor_id == 2:
			if day2_anomaly_stage == 0:
				day2_radar_watch_acc += delta
				if day2_radar_watch_acc >= 3.0:
					day2_radar_task_done = true
					day2_anomaly_stage = 1
					day2_anomaly_timer = 2.0
					day2_anomaly_norm = Vector2(0.10, 0.48) # 第 1 次管道点位
					AudioManager.play_ui_beep(720.0)
					state_changed.emit()
			else:
				day2_anomaly_timer -= delta
				if day2_anomaly_timer <= 0.0:
					day2_anomaly_stage += 1
					AudioManager.play_ui_beep(720.0 + float(day2_anomaly_stage) * 35.0)
					if day2_anomaly_stage == 2:
						day2_anomaly_norm = Vector2(0.90, 0.50) # 第 2 次管道点位
						day2_anomaly_timer = 2.0
					elif day2_anomaly_stage == 3:
						day2_anomaly_norm = Vector2(0.50, 0.90) # 第 3 次管道点位
						day2_anomaly_timer = 2.0
					elif day2_anomaly_stage == 4:
						day2_anomaly_norm = Vector2(0.36, 0.11) # 第 4 次永久锁定在 CAM-01 <-> CAM-02 管道
						day2_radar_modal_open = true
					state_changed.emit()

	# 3. 管道第一人称 WASD 驾驶与 3s 异常相遇 MAD 触发
	if pipe_mode_active and story_phase.is_empty():
		var is_anom_pipe: bool = ((pipe_from_room == ANOMALY_PIPE_A and pipe_to_room == ANOMALY_PIPE_B) or (pipe_from_room == ANOMALY_PIPE_B and pipe_to_room == ANOMALY_PIPE_A))
		if is_anom_pipe and not lian_following_in_pipe and not lian_active and not lian_has_terminal:
			pipe_anomaly_stay_acc += delta
			if pipe_anomaly_stay_acc >= 3.0:
				story_phase = "PIPE_MAD"
				story_mad_timer = 1.85
				AudioManager.play_ui_beep(680.0)
				state_changed.emit()
				return
		var fwd: float = 0.0
		if Input.is_key_pressed(KEY_W):
			fwd += 1.0
		if Input.is_key_pressed(KEY_S):
			fwd -= 1.0
		var lat: float = 0.0
		if Input.is_key_pressed(KEY_A):
			lat -= 1.0
		if Input.is_key_pressed(KEY_D):
			lat += 1.0
		pipe_lateral = clampf(pipe_lateral + lat * delta * 1.8, -0.35, 0.35)
		if absf(fwd) > 0.01:
			pipe_progress += fwd * delta * 0.24
			var pts: Array[Vector2] = get_pipe_waypoints(pipe_from_room, pipe_to_room)
			robot_radar_norm = _sample_polyline(pts, clampf(pipe_progress, 0.0, 1.0))
			if pipe_progress <= 0.0:
				_exit_pipe_to_room(pipe_from_room)
			elif pipe_progress >= 1.0:
				_exit_pipe_to_room(pipe_to_room)

	# 4. 静止系 MAD 定时器推进
	if story_phase == "PIPE_MAD" or story_phase == "SHAKE_MAD" or story_phase == "SHADOW_CRAWL_MAD" or story_phase == "LIAN_CAUGHT_MAD":
		story_mad_timer -= delta
		if story_mad_timer <= 0.0:
			if story_phase == "PIPE_MAD":
				story_phase = "PIPE_DLG_1"
				story_dlg_idx = 0
			elif story_phase == "SHAKE_MAD":
				story_phase = "PIPE_DLG_3"
				story_dlg_idx = 0
			elif story_phase == "SHADOW_CRAWL_MAD":
				_start_pokemon_battle()
			elif story_phase == "LIAN_CAUGHT_MAD":
				story_phase = "TIME_REWIND_MODAL"
			state_changed.emit()

	# 5. 宝可梦回合制战斗动画推进
	if story_phase == "BATTLE" and not battle_anim_phase.is_empty():
		battle_anim_timer -= delta
		if battle_anim_timer <= 0.0:
			if battle_anim_phase == "BOT_ATK":
				battle_anim_phase = "SHADOW_ATK"
				battle_anim_timer = 0.78
				battle_bot_hp = maxi(1, battle_bot_hp - 5)
				AudioManager.play_ui_beep(320.0)
				battle_msg = "小黑猛扑反击！小车受到 5 点伤害！"
			elif battle_anim_phase == "BOT_DEF":
				battle_anim_phase = "SHADOW_ATK"
				battle_anim_timer = 0.78
				battle_bot_hp = maxi(1, battle_bot_hp - 3)
				battle_shadow_hp = maxi(1, battle_shadow_hp - 2)
				AudioManager.play_ui_beep(460.0)
				battle_msg = "小黑攻击被削减至 3 点伤害，并遭到 2 点反伤！"
			elif battle_anim_phase == "SHADOW_ATK":
				battle_anim_phase = ""
				battle_round += 1
				if battle_round >= 4:
					battle_msg = "第 %d 回合 —— 【必杀技已充能！】快给它致命一击！" % battle_round
				else:
					battle_msg = "第 %d 回合，请选择小车的行动：" % battle_round
			elif battle_anim_phase == "ULT_FX":
				battle_shadow_hp = 0
				battle_anim_phase = "SHADOW_RETREAT"
				battle_anim_timer = 1.25
				AudioManager.play_ui_beep(760.0)
				battle_msg = "必杀技命中！小黑受创仓皇撤离了战场！"
			elif battle_anim_phase == "SHADOW_RETREAT":
				battle_anim_phase = ""
				story_phase = "POST_BATTLE_DLG"
				story_dlg_idx = 0
				shadow_banned_room_id = lian_room_id
				_relocate_entity_away_from(lian_room_id)
			state_changed.emit()

	# 6. Lian 在房间间移动（通过 M-05 视频通话指令）与被小黑撞见抓捕
	if lian_active and lian_has_terminal and story_phase.is_empty() and not time_rewind_snow_active:
		if lian_target_room >= 0 and lian_target_room != lian_room_id:
			lian_move_timer -= delta
			lian_pos = lian_pos.lerp(Vector2(0.76, 0.56), minf(1.0, delta * 1.6))
			lian_radar_norm = _compute_room_radar_pos(lian_room_id, lian_pos)
			if lian_move_timer <= 0.0:
				# Lian 离开旧房间时解除该房间的禁入保护
				if shadow_banned_room_id == lian_room_id:
					shadow_banned_room_id = -1
				lian_room_id = lian_target_room
				lian_target_room = -1
				lian_pos = Vector2(0.46, 0.62)
				lian_radar_norm = _compute_room_radar_pos(lian_room_id, lian_pos)
				AudioManager.play_ui_beep(680.0)
				toast_requested.emit("Lian 已安全抵达 %s" % str(Config.monitor_specs[lian_room_id].cam_code))
				state_changed.emit()
		else:
			lian_radar_norm = _compute_room_radar_pos(lian_room_id, lian_pos)
		# 若小黑进入 Lian 所在房间 -> 切至该房监控并触发小黑奔向 Lian（无吓人音效）
		if entity_state == "STAYING" and entity_room_id == lian_room_id and shadow_banned_room_id != lian_room_id:
			story_phase = "LIAN_CAUGHT_CHASE"
			_caught_chase_timer = 0.0
			focus_monitor_requested.emit(lian_room_id)
			state_changed.emit()

	if story_phase == "LIAN_CAUGHT_CHASE":
		_caught_chase_timer += delta
		var cdiff: Vector2 = lian_pos - entity_room_pos
		var cdist: float = cdiff.length()
		if cdist > 0.055 and _caught_chase_timer < 1.8:
			entity_room_pos += cdiff.normalized() * minf(cdist, delta * 0.42)
			entity_walk_phase += delta * 12.0
			entity_radar_norm = _compute_room_radar_pos(entity_room_id, entity_room_pos)
		else:
			# 碰到 Lian 瞬间切入无声静止系 MAD 演出，随后定格冻结并弹出时间重塑
			story_phase = "LIAN_CAUGHT_MAD"
			story_mad_timer = 1.45
			state_changed.emit()

func _update_robot_movement(delta: float) -> void:
	if _robot_door_cd > 0.0:
		_robot_door_cd = maxf(0.0, _robot_door_cd - delta)
	if _robot_hint_cd > 0.0:
		_robot_hint_cd = maxf(0.0, _robot_hint_cd - delta)
	if robot_bubble_timer > 0.0:
		robot_bubble_timer = maxf(0.0, robot_bubble_timer - delta)
		if robot_bubble_timer <= 0.0:
			robot_bubble_type = ""

	_robot_is_moving_this_frame = false
	if not robot_powered or desk_power_phase != "ONLINE" or robot_minigame_active or screw_minigame_active or note_inspect_active or is_hard_locked_input():
		return

	var can_player_drive: bool = (player_in_room and focused_monitor_id == robot_room_id)
	var move := Vector2.ZERO
	if can_player_drive:
		if Input.is_key_pressed(KEY_W):
			move.y -= 1.0
		if Input.is_key_pressed(KEY_S):
			move.y += 1.0
		if Input.is_key_pressed(KEY_A):
			move.x -= 1.0
		if Input.is_key_pressed(KEY_D):
			move.x += 1.0

	if move.length_squared() > 0.001:
		# 玩家再次操作 WASD：若此前处于 10s 乱糟糟或 20s 自动行走状态，停止自动行走并冒开心气泡
		if robot_auto_walking or robot_idle_sec >= 10.0:
			robot_bubble_type = "HAPPY"
			robot_bubble_timer = 2.8
		robot_idle_sec = 0.0
		robot_auto_walking = false
		_messy_shown_this_idle = false
		_robot_is_moving_this_frame = true

		move = move.normalized()
		var speed: float = 0.36
		robot_pos.x = clampf(robot_pos.x + move.x * speed * delta, 0.17, 0.83)
		robot_pos.y = clampf(robot_pos.y + move.y * speed * delta, 0.35, 0.85)
		if absf(move.x) > 0.1:
			robot_facing = 1.0 if move.x > 0.0 else -1.0
		robot_wheel_phase += delta * 11.0 * (1.0 if move.x >= 0.0 else -1.0)
		robot_radar_norm = _compute_room_radar_pos(robot_room_id, robot_pos)
	else:
		# 未被玩家操控计时：10s 冒乱糟糟气泡，再过 10s（20s）进入当前房间内自动行走（不离开房间）
		robot_idle_sec += delta
		if robot_idle_sec >= 10.0 and not _messy_shown_this_idle:
			_messy_shown_this_idle = true
			robot_bubble_type = "MESSY"
			robot_bubble_timer = 3.8
		if robot_idle_sec >= 20.0:
			if not robot_auto_walking:
				robot_auto_walking = true
				robot_auto_pause = 0.0
				robot_auto_target = Vector2(_rng.randf_range(0.28, 0.72), _rng.randf_range(0.46, 0.78))
			if robot_auto_pause > 0.0:
				robot_auto_pause = maxf(0.0, robot_auto_pause - delta)
			else:
				var adiff: Vector2 = robot_auto_target - robot_pos
				var adist: float = adiff.length()
				if adist > 0.02:
					_robot_is_moving_this_frame = true
					var adir: Vector2 = adiff.normalized()
					var astep: float = minf(adist, delta * 0.14)
					robot_pos += adir * astep
					robot_pos.x = clampf(robot_pos.x, 0.27, 0.73)
					robot_pos.y = clampf(robot_pos.y, 0.45, 0.79)
					if absf(adir.x) > 0.08:
						robot_facing = 1.0 if adir.x > 0.0 else -1.0
					robot_wheel_phase += delta * 5.2 * (1.0 if adir.x >= 0.0 else -1.0)
					robot_radar_norm = _compute_room_radar_pos(robot_room_id, robot_pos)
				else:
					robot_auto_pause = _rng.randf_range(1.6, 3.6)
					robot_auto_target = Vector2(_rng.randf_range(0.28, 0.72), _rng.randf_range(0.46, 0.78))

	# 检查 M-01 后门旁门禁电源箱交互距离（靠近即泛橙光）
	var next_inter: String = ""
	if robot_room_id == 0 and not m01_door_repaired:
		if robot_pos.distance_to(Vector2(0.57, 0.40)) <= 0.16:
			next_inter = "m01_power_box"
	elif robot_room_id == 3 and not cam04_screw_repaired:
		if robot_pos.distance_to(Vector2(0.70, 0.56)) <= 0.17:
			next_inter = "cam04_cabinet"
	if day2_note_dropped and not day2_note_inspected and robot_room_id == day2_note_room_id:
		if robot_pos.distance_to(day2_note_pos) <= 0.17:
			next_inter = "dropped_note"
	if next_inter.is_empty() and day2_pipe_task_added and not lian_has_terminal:
		if robot_pos.distance_to(get_room_vent_pos(robot_room_id)) <= 0.18:
			next_inter = "room_pipe"
	var next_knock: bool = (entity_state == "STAYING" and entity_room_id == robot_room_id and robot_pos.distance_to(entity_room_pos) <= 0.19)
	if next_inter != robot_near_interactable or next_knock != robot_can_knock_entity:
		robot_near_interactable = next_inter
		robot_can_knock_entity = next_knock
		state_changed.emit()

	# 仅玩家主动操控时允许穿门切换房间（自动行走绝不离开当前房间）
	if not can_player_drive or move.length_squared() <= 0.001:
		return

	match robot_room_id:
		0: # CAM-01: 右绿门->CAM-02(1), 后绿门->CAM-08(7)
			if robot_pos.x >= 0.79 and robot_pos.y >= 0.44 and robot_pos.y <= 0.74:
				_try_robot_door(1, Vector2(0.25, 0.60), false)
			elif robot_pos.y <= 0.38 and robot_pos.x >= 0.40 and robot_pos.x <= 0.60:
				_try_robot_door(7, Vector2(0.25, 0.60), false)
		1: # CAM-02: 左绿门->CAM-01(0), 右绿门->CAM-04(3), 后红门->CTRL-00(禁止)
			if robot_pos.x <= 0.21 and robot_pos.y >= 0.44 and robot_pos.y <= 0.74:
				_try_robot_door(0, Vector2(0.73, 0.60), false)
			elif robot_pos.x >= 0.79 and robot_pos.y >= 0.44 and robot_pos.y <= 0.74:
				_try_robot_door(3, Vector2(0.25, 0.60), false)
			elif robot_pos.y <= 0.38 and robot_pos.x >= 0.40 and robot_pos.x <= 0.60:
				_try_robot_door(-1, Vector2.ZERO, true)
		3: # CAM-04: 左绿门->CAM-02(1), 后绿门->CAM-07(6)
			if robot_pos.x <= 0.21 and robot_pos.y >= 0.44 and robot_pos.y <= 0.74:
				_try_robot_door(1, Vector2(0.73, 0.60), false)
			elif robot_pos.y <= 0.38 and robot_pos.x >= 0.40 and robot_pos.x <= 0.60:
				_try_robot_door(6, Vector2(0.50, 0.45), false)
		6: # CAM-07: 后绿门->CAM-04(3), 左绿门->CAM-08(7)
			if robot_pos.y <= 0.38 and robot_pos.x >= 0.40 and robot_pos.x <= 0.60:
				_try_robot_door(3, Vector2(0.50, 0.45), false)
			elif robot_pos.x <= 0.21 and robot_pos.y >= 0.44 and robot_pos.y <= 0.74:
				_try_robot_door(7, Vector2(0.73, 0.60), false)
		7: # CAM-08: 左绿门->CAM-01(0), 右绿门->CAM-07(6)
			if robot_pos.x <= 0.21 and robot_pos.y >= 0.44 and robot_pos.y <= 0.74:
				_try_robot_door(0, Vector2(0.50, 0.45), false)
			elif robot_pos.x >= 0.79 and robot_pos.y >= 0.44 and robot_pos.y <= 0.74:
				_try_robot_door(6, Vector2(0.25, 0.60), false)

func _resolve_robot_entity_collision() -> void:
	if entity_state != "STAYING" or entity_room_id != robot_room_id:
		return
	var diff: Vector2 = entity_room_pos - robot_pos
	var dist: float = diff.length()
	var min_dist: float = 0.115
	if dist >= min_dist:
		return
	var n: Vector2 = (diff / dist) if dist > 0.0005 else Vector2(1.0, 0.0)
	var pen: float = min_dist - dist
	if _robot_is_moving_this_frame:
		# 小车在移动时顶走小黑
		entity_room_pos.x = clampf(entity_room_pos.x + n.x * pen * 0.96, 0.18, 0.82)
		entity_room_pos.y = clampf(entity_room_pos.y + n.y * pen * 0.96, 0.35, 0.84)
		robot_pos.x = clampf(robot_pos.x - n.x * pen * 0.04, 0.17, 0.83)
		robot_pos.y = clampf(robot_pos.y - n.y * pen * 0.04, 0.35, 0.85)
		entity_radar_norm = _compute_room_radar_pos(entity_room_id, entity_room_pos)
		robot_radar_norm = _compute_room_radar_pos(robot_room_id, robot_pos)
	else:
		# 小车不动时，小黑顶走小车，且小车头顶冒出被顶的气泡表情
		robot_pos.x = clampf(robot_pos.x - n.x * pen * 0.96, 0.17, 0.83)
		robot_pos.y = clampf(robot_pos.y - n.y * pen * 0.96, 0.35, 0.85)
		entity_room_pos.x = clampf(entity_room_pos.x + n.x * pen * 0.04, 0.18, 0.82)
		entity_room_pos.y = clampf(entity_room_pos.y + n.y * pen * 0.04, 0.35, 0.84)
		robot_radar_norm = _compute_room_radar_pos(robot_room_id, robot_pos)
		entity_radar_norm = _compute_room_radar_pos(entity_room_id, entity_room_pos)
		if robot_powered and (robot_bubble_type != "PUSHED" or robot_bubble_timer < 0.8):
			robot_bubble_type = "PUSHED"
			robot_bubble_timer = 2.6

func _process(delta: float) -> void:
	_update_day2_story(delta)
	if is_world_frozen():
		return
	_update_robot_movement(delta)
	if desk_power_phase == "SCREENSAVER":
		if player_in_room:
			_screensaver_idle_sec += delta
			if _screensaver_idle_sec >= 12.0:
				wake_m06_login()
		else:
			_screensaver_idle_sec = 0.0
		ss_pos += ss_vel * delta
		var bounced: bool = false
		if ss_pos.x <= 0.0:
			ss_pos.x = 0.0
			ss_vel.x = absf(ss_vel.x)
			bounced = true
		elif ss_pos.x + SS_ICON_SIZE.x >= WALL_W:
			ss_pos.x = WALL_W - SS_ICON_SIZE.x
			ss_vel.x = -absf(ss_vel.x)
			bounced = true
		if ss_pos.y <= 0.0:
			ss_pos.y = 0.0
			ss_vel.y = absf(ss_vel.y)
			bounced = true
		elif ss_pos.y + SS_ICON_SIZE.y >= WALL_H:
			ss_pos.y = WALL_H - SS_ICON_SIZE.y
			ss_vel.y = -absf(ss_vel.y)
			bounced = true
		if bounced:
			ss_color_idx = (ss_color_idx + 1) % SS_PALETTE.size()
	elif desk_power_phase == "BOOTING":
		boot_elapsed += delta
		var all_done: bool = true
		for mid in range(8):
			if mid == 5:
				continue
			var dly: float = float(BOOT_DELAYS.get(mid, 0.5))
			if boot_elapsed >= dly and not _boot_beeped.has(mid):
				_boot_beeped[mid] = true
				AudioManager.play_ui_beep(460.0 + float(mid) * 32.0)
			if boot_elapsed < dly + POST_DURATION:
				all_done = false
		if all_done:
			desk_power_phase = "ONLINE"
			state_changed.emit()

	if jumpscare_timer > 0.0:
		jumpscare_timer = maxf(0.0, jumpscare_timer - delta)

	# 小黑突脸逻辑：仅限第 1 天（2048.11.29）、整局仅一次、且玩家视角在桌面视角（SEATED）连续停留 5s 或 10s 时触发
	if current_day == 1 and not jumpscare_used_this_run and desk_power_phase == "ONLINE" and player_in_room and focused_monitor_id == -1 and not notebook_focused and not day_cutscene_active:
		_jumpscare_seated_acc += delta
		if _jumpscare_seated_acc >= _jumpscare_seated_target:
			_jumpscare_seated_acc = 0.0
			_trigger_jumpscare()
	else:
		_jumpscare_seated_acc = 0.0

	if entity_state == "STAYING":
		if entity_hop_timer > 0.0:
			entity_hop_timer = maxf(0.0, entity_hop_timer - delta)
		if entity_knock_vel.length_squared() > 0.0001:
			entity_room_pos.x = clampf(entity_room_pos.x + entity_knock_vel.x * delta, 0.19, 0.81)
			entity_room_pos.y = clampf(entity_room_pos.y + entity_knock_vel.y * delta, 0.35, 0.83)
			entity_knock_vel = entity_knock_vel.lerp(Vector2.ZERO, minf(1.0, delta * 7.5))

		if entity_flee_timer > 0.0:
			entity_flee_timer -= delta
			if entity_flee_timer <= 0.0:
				# 6s 内未再击飞，恢复小黑原本的运动逻辑
				entity_flee_timer = 0.0
				entity_knock_count = 0
				entity_behavior = "IDLE_STARE"
				entity_behavior_timer = _rng.randf_range(2.5, 5.5)

		entity_state_timer -= delta
		if entity_behavior == "FLEE":
			var fdiff: Vector2 = entity_room_target - entity_room_pos
			var fdist: float = fdiff.length()
			if fdist > 0.025:
				var fstep: float = minf(fdist, delta * 0.27)
				entity_room_pos += fdiff.normalized() * fstep
				entity_walk_phase += delta * 10.5
			else:
				# 继续在房间里主动躲避小车
				var away: Vector2 = (entity_room_pos - robot_pos).normalized() if entity_room_pos.distance_to(robot_pos) > 0.01 else Vector2(1.0, 0.0)
				entity_room_target = Vector2(
					clampf(0.5 + away.x * 0.28 + _rng.randf_range(-0.18, 0.18), 0.21, 0.79),
					clampf(0.58 + away.y * 0.22 + _rng.randf_range(-0.14, 0.14), 0.36, 0.80)
				)
		else:
			entity_behavior_timer -= delta
			if entity_behavior_timer <= 0.0:
				if entity_behavior == "IDLE_STARE":
					entity_behavior = "WANDER"
					entity_behavior_timer = _rng.randf_range(3.2, 6.8)
					entity_room_target = Vector2(_rng.randf_range(0.28, 0.72), _rng.randf_range(0.36, 0.76))
				else:
					entity_behavior = "IDLE_STARE"
					entity_behavior_timer = _rng.randf_range(3.5, 8.0)

			if entity_behavior == "WANDER":
				var diff: Vector2 = entity_room_target - entity_room_pos
				var dist: float = diff.length()
				if dist > 0.015:
					var step: float = minf(dist, delta * 0.11)
					entity_room_pos += diff.normalized() * step
					entity_walk_phase += delta * 5.2
				else:
					entity_behavior = "IDLE_STARE"
					entity_behavior_timer = _rng.randf_range(2.5, 6.0)
		entity_radar_norm = _compute_room_radar_pos(entity_room_id, entity_room_pos)



		if entity_state_timer <= 0.0:
			var neighbors: Array = PIPE_GRAPH[entity_room_id] as Array
			var allowed: Array[int] = []
			for nb_v: Variant in neighbors:
				var nb_i: int = int(nb_v)
				if nb_i != shadow_banned_room_id:
					allowed.append(nb_i)
			entity_target_room_id = allowed[_rng.randi() % allowed.size()] if not allowed.is_empty() else int(neighbors[0])
			entity_state = "IN_PIPE"
			entity_pipe_progress = 0.0
			entity_state_timer = PIPE_TRAVEL_DURATION
	elif entity_state == "IN_PIPE":
		entity_pipe_progress = minf(1.0, entity_pipe_progress + delta / PIPE_TRAVEL_DURATION)
		var pts: Array[Vector2] = get_pipe_waypoints(entity_room_id, entity_target_room_id)
		entity_radar_norm = _sample_polyline(pts, entity_pipe_progress)
		if entity_pipe_progress >= 1.0:
			entity_room_id = entity_target_room_id
			entity_state = "STAYING"
			entity_state_timer = STAY_DURATIONS[_rng.randi() % STAY_DURATIONS.size()]
			entity_flee_threshold = 3 if _rng.randf() < 0.5 else 5
			entity_knock_count = 0
			entity_flee_timer = 0.0
			entity_behavior = "IDLE_STARE" if _rng.randf() < 0.55 else "WANDER"
			entity_behavior_timer = _rng.randf_range(3.0, 6.5)
			entity_room_pos = Vector2(_rng.randf_range(0.34, 0.66), _rng.randf_range(0.34, 0.64))
			entity_room_target = Vector2(_rng.randf_range(0.28, 0.72), _rng.randf_range(0.30, 0.74))
			entity_radar_norm = _compute_room_radar_pos(entity_room_id, entity_room_pos)
	_resolve_robot_entity_collision()

func _trigger_jumpscare() -> void:
	jumpscare_used_this_run = true
	jumpscare_timer = 1.15
	AudioManager.play_jumpscare()
	jumpscare_started.emit()

func push_term(line: String) -> void:
	terminal_lines.append(line)
	while terminal_lines.size() > 7:
		terminal_lines.pop_front()

func push_laptop_term(line: String) -> void:
	laptop_term_lines.append(line)
	while laptop_term_lines.size() > 7:
		laptop_term_lines.pop_front()

func set_input_buffer(val: String) -> void:
	input_buffer = val.substr(0, 48)
	state_changed.emit()

func set_laptop_pass_buffer(val: String) -> void:
	laptop_pass_buffer = val.substr(0, 24)
	laptop_login_error = ""
	state_changed.emit()

func set_laptop_cmd_buffer(val: String) -> void:
	laptop_cmd_buffer = val.substr(0, 48)
	state_changed.emit()

func submit_laptop_password(raw_pass: String = "") -> void:
	var candidate: String = (raw_pass if raw_pass != "" else laptop_pass_buffer).strip_edges()
	if candidate == LAPTOP_PASS:
		laptop_unlocked = true
		laptop_pass_buffer = ""
		laptop_login_error = ""
		AudioManager.play_ui_beep(760.0)
		toast_requested.emit("whoami 验证通过，已进入 LT-09 终端")
	else:
		laptop_pass_buffer = ""
		laptop_login_error = "ACCESS DENIED // 密码错误"
		AudioManager.play_ui_beep(340.0)
		toast_requested.emit("密码错误，请重试")
	state_changed.emit()

func execute_laptop_command(raw_cmd: String = "") -> void:
	var cmd_str: String = (raw_cmd if raw_cmd != "" else laptop_cmd_buffer).strip_edges()
	laptop_cmd_buffer = ""
	if cmd_str.is_empty():
		state_changed.emit()
		return
	AudioManager.play_ui_beep(620.0)
	push_laptop_term("whoami@lt-09:~$ " + cmd_str)
	push_laptop_term("loading...")
	state_changed.emit()

func set_ambient_mode(mode: String) -> void:
	var next_mode: String = "glow" if mode == "glow" else "dim"
	ambient_mode = next_mode
	ambient_mode_changed.emit(ambient_mode)
	state_changed.emit()

func execute_command(raw_cmd: String = "") -> void:
	var cmd_str: String = (raw_cmd if raw_cmd != "" else input_buffer).strip_edges()
	if raw_cmd == "":
		input_buffer = ""
	if cmd_str.is_empty():
		state_changed.emit()
		return

	AudioManager.play_ui_beep(720.0)
	push_term("> " + cmd_str)
	var parts: PackedStringArray = cmd_str.split(" ", false)
	var cmd: String = parts[0].to_lower()
	var arg: String = parts[1].to_lower() if parts.size() > 1 else ""

	match cmd:
		"help":
			push_term("CMDS: help | check | wol bot | halt bot | bot eject/dock | status | open 1-9 | halt")
			toast_requested.emit("已列出全部可用指令")
		"check", "selfcheck", "diag":
			push_term("SELF-CHECK [DAY %d // %s]: 8 DISPLAYS + RADAR + CCTV OK" % [current_day, get_ingame_date_str(".")])
			complete_current_day_selfcheck()
			toast_requested.emit("第 %d 天设备自检完成，请查看 M-05 工作清单" % current_day)
		"wol":
			if arg == "bot" or arg == "rover" or arg == "":
				boot_robot()
			else:
				push_term("USAGE: wol bot")
		"bot", "rover":
			if arg == "on" or arg == "up" or arg == "boot":
				boot_robot()
			elif arg == "off" or arg == "down" or arg == "halt":
				shutdown_robot()
			elif arg == "eject":
				eject_robot_terminal()
			elif arg == "dock":
				dock_robot_terminal()
			else:
				push_term("USAGE: wol bot | halt bot | bot eject | bot dock")
		"halt", "poweroff", "shutdown":
			if arg == "bot" or arg == "rover":
				shutdown_robot()
			else:
				push_term("HALTING DESK ARRAY [8 UNITS]...")
				shutdown_desk_monitors()
				return
		"status":
			var ent_txt: String = "PIPE" if entity_state == "IN_PIPE" else str(Config.monitor_specs[entity_room_id].cam_code)
			push_term("ENTITY: %s | BOT: %s@%s | LT-09: %s" % [ent_txt, "ON" if robot_powered else "OFF", str(Config.monitor_specs[robot_room_id].cam_code), "OPEN" if laptop_unlocked else "LOCK"])
			toast_requested.emit("系统诊断完成")
		"clear":
			terminal_lines.clear()
			push_term("TERMINAL BUFFER CLEARED.")
			toast_requested.emit("已清空终端输出")
		"open", "focus":
			if arg.is_valid_int():
				var idx: int = arg.to_int() - 1
				if idx >= 0 and idx < Config.monitor_specs.size():
					var spec: Dictionary = Config.monitor_specs[idx]
					push_term("SWITCHING CAMERA -> %s" % str(spec.code))
					focus_monitor_requested.emit(idx)
					toast_requested.emit("已切换至 %s" % str(spec.code))
				else:
					push_term("ERR: USE 'open 1' TO 'open 9'")
					toast_requested.emit("屏幕编号需为 1 ~ 9")
			else:
				push_term("ERR: USE 'open 1' TO 'open 9'")
				toast_requested.emit("屏幕编号需为 1 ~ 9")
		"light":
			if arg == "dim" or arg == "glow":
				set_ambient_mode(arg)
				push_term("ROOM AMBIENCE -> %s" % arg.to_upper())
				toast_requested.emit("已切换为极暗模式" if arg == "dim" else "已切换为微光模式")
			else:
				push_term("USAGE: light dim | glow")
		"flicker":
			flicker_enabled = not flicker_enabled
			push_term("CRT FLICKER -> %s" % ("ON" if flicker_enabled else "OFF"))
			toast_requested.emit("已开启 CRT 微闪" if flicker_enabled else "已关闭 CRT 微闪")
		"rack":
			rack_overdrive = not rack_overdrive
			push_term("RACK LED -> %s" % ("OVERDRIVE" if rack_overdrive else "NOMINAL"))
		"pump":
			cooling_pump_fast = not cooling_pump_fast
			push_term("LIQUID PUMP -> %s" % ("TURBO" if cooling_pump_fast else "SILENT"))
		"exit", "back":
			push_term("RETURNING TO DESK VIEW...")
			unfocus_requested.emit()
			toast_requested.emit("已退回桌前视野")
		_:
			push_term("EXEC '%s' -> OK [SIGNAL ACK]" % cmd_str)
			toast_requested.emit("已执行指令：%s" % cmd_str)

	state_changed.emit()
