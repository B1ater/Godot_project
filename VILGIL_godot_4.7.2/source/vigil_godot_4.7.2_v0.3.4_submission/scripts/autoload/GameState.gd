extends Node

## 值班流程、输入、存档与剧情状态的公共入口。

signal state_changed
signal desk_intro_requested
signal toast_requested(message: String)
signal toast_timed_requested(message: String, duration: float)
signal screw_calibrate_requested
signal danmaku_cleave_requested
signal cardboard_collapse_requested
signal time_rewind_snow_requested
signal focus_monitor_requested(monitor_id: int)
signal unfocus_requested
signal ambient_mode_changed(mode: String)
signal key_flashed(key_name: String)
signal jumpscare_started
signal day_cutscene_requested(from_day: int, to_day: int)
signal return_to_menu_immediate_requested
signal lian_input_focus_requested

const Dialogue = preload("res://scripts/story/StoryDialogue.gd")
const CommandRules = preload("res://scripts/terminal/TerminalCommandRules.gd")

const SAVE_FILE_PATH := "user://vigil_saves.json"
const NotebookStore = preload("res://scripts/autoload/NotebookSaveStore.gd")
var notebook_storage_notice := ""
const M06_PASS := "angelkawaii"
const LAPTOP_PASS := "2147483648"

const NOTEBOOK_PAGES: int = 10
const SLOTS_PER_PAGE: int = 5
const TOTAL_SAVE_SLOTS: int = NOTEBOOK_PAGES * SLOTS_PER_PAGE

const CCTV_ROOM_IDS: Array[int] = [0, 1, 3, 6, 7]
const STAY_DURATIONS: Array[float] = [10.0, 20.0, 60.0]
const PIPE_TRAVEL_DURATION: float = 5.0
const ENTITY_PIPE_ENTRY_END: float = 0.18
const ENTITY_PIPE_EXIT_START: float = 0.82

const PIPE_GRAPH := PipeMap.PIPE_GRAPH
const ROOM_RADAR_POS := PipeMap.ROOM_RADAR_POS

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
var desk_intro_pending: bool = false
var desk_intro_seen: bool = false
var _screensaver_idle_sec: float = 0.0
var m06_pass_buffer: String = ""
var m06_login_error: String = ""

var ss_pos: Vector2 = Vector2(540.0, 280.0)
var ss_vel: Vector2 = Vector2(275.0, 185.0)
var ss_color_idx: int = 0
var _boot_beeped: Dictionary = {}

var _pipe_map := PipeMap.new()


# M-06 主终端状态
var input_buffer: String = ""
const TerminalHistory = preload("res://scripts/autoload/TerminalCommandHistory.gd")
var _m06_history := TerminalHistory.new()
var _lt09_history := TerminalHistory.new()
var keyboard_navigation_monitor := -1
var terminal_lines: Array[String] = [
	"VIGIL-OS v2.1 [SECTOR-B KERNEL]",
	"CCTV MATRIX: 5 FEEDS ONLINE // RADAR SYNC OK",
	"INPUT 'help' FOR COMMANDS OR 'halt' TO POWER OFF.",
]

# M-05 桌面窗口状态（资料档案 + 只读实体档案 + 备忘录.txt）
var desktop_folder_open: bool = false
var desktop_dossier_open: bool = false
var desktop_memo_open: bool = false
var desktop_lian_input_active: bool = false
var desktop_memo_user_text: String = ""
var desktop_memo_denied_popup: bool = false

# 天数、工作清单与下班过场状态（第1天: 2048.11.29 / 第2天: 2048.11.30）
var current_day: int = 1
var day1_radar_echo_at := ""
var day_tasks_done: Dictionary = { 1: false, 2: false }
var checklist_pinned: bool = false
var day_cutscene_active: bool = false

# 六轮工业巡检机器人状态（初始位于 M-01 / CAM-01，需在 M-06 终端输入 wol bot 远程激活）
var robot_powered: bool = false
var robot_room_id: int = 0
var _rover_follow_source := -1
var _rover_follow_target := -1
var _rover_follow_until := 0
var robot_pos: Vector2 = Vector2(0.36, 0.68)
var robot_facing: float = 1.0
var robot_wheel_phase: float = 0.0
var robot_radar_norm: Vector2 = Vector2(0.22, 0.22)
var robot_terminal_attached: bool = true
var robot_passage := RoomPassage.new()
var day1_task_bot_boot: bool = false
var day1_task_bot_shutdown: bool = false
var m01_door_repaired: bool = false
var cam04_screw_repaired: bool = false
var robot_near_interactable: String = ""
var robot_can_knock_entity: bool = false
var robot_minigame_active: bool = false
var screw_minigame_active: bool = false
var note_inspect_active: bool = false
var vent_covers := VentCovers.new()
var vent_repair_room := -1
var entity_forced_departure := false

# 小黑被击飞与逃跑状态（击飞 3 或 5 次主动离房；6s 未再击飞恢复原逻辑）
var entity_knock_count: int = 0
var entity_flee_threshold: int = 3
var entity_flee_timer: float = 0.0
var entity_hop_timer: float = 0.0
var entity_knock_vel: Vector2 = Vector2.ZERO

# 首次被小车赶出房间时掉纸条，沿用 v15 的存档字段。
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
var day2_echo_history: Array[Dictionary] = []
var day2_anomaly_stage: int = 0 # 0=未触发, 1..3=闪烁跳转3次(各2s), 4=锁定第4处并弹窗, 5=已确认追加管道任务
var day2_anomaly_timer: float = 0.0
var day2_anomaly_norm: Vector2 = Vector2(0.36, 0.11)
var day2_radar_modal_open: bool = false
var day2_pipe_task_added: bool = false
var day2_pipe_task_done: bool = false
enum PipeRepairStage { UNCHECKED, INSPECTED, LATCHED, VERIFIED }
const DAY2_REPAIR_DEVICE := "P-02"
const DAY2_REPAIR_POSITION := 0.46
var day2_pipe_repair_stage: int = PipeRepairStage.UNCHECKED
var day2_pipe_repair_notice := ""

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
var battle_hit_done := false
var battle_guarding := false
const BATTLE_LENGTH := {"BOT_ATK": 0.72, "BOT_DEF": 0.70, "SHADOW_ATK": 0.78, "ULT_FX": 1.45, "SHADOW_RETREAT": 1.25}
const BATTLE_CONTACT := {"BOT_ATK": 0.24, "SHADOW_ATK": 0.26, "ULT_FX": 0.51}

# Lian 角色、便携终端视频通话与小黑禁入保护
var lian_following_in_pipe: bool = false
var lian_active: bool = false
var lian_room_id: int = -1
var lian_pos: Vector2 = Vector2(0.48, 0.62)
var lian_radar_norm: Vector2 = Vector2(0.22, 0.22)
var lian_target_room: int = -1
var lian_passage := RoomPassage.new()
var lian_route: Array[int] = []
var lian_walk_phase := 0.0
var lian_walking := false
var lian_chat: Array[Dictionary] = []
const LIAN_BATTERY_HINT := "我们去07房间为小车拿取可以更换的电池吧。"
var lian_has_terminal: bool = false
var lian_call_open: bool = false
var lian_call_angry: bool = false
var lian_call_angry_timer: float = 0.0
var lian_call_reopen_timer: float = 0.0
var lian_cmd_buffer: String = ""
var shadow_banned_room_id: int = -1
var time_rewind_snow_active: bool = false
var _caught_chase_timer: float = 0.0

# v18: CAM-07 电池箱、换电池手书、弹幕战与 LT-09 黑客 TUI 权限升级
const CAM07_BATTERY_POS := Vector2(0.24, 0.72)
var battery_pickup_count: int = 0
var robot_took_battery: bool = false
var lian_has_battery: bool = false
var battery_closeup_timer: float = 0.0
var battery_closeup_room_id: int = -1
var battery_mini_popup_timer: float = 0.0
var lian_auto_action: String = ""
var danmaku_won: bool = false
var entity_defeated: bool = false
var _rewind_to_danmaku: bool = false
var celebrate_hop_active: bool = false
var lt09_tui_active: bool = false
var lt09_tui_timer: float = 0.0
var lt09_upgrade_modal_open: bool = false
var lv3_red_door_unlocked: bool = false
var lv3_escape_chat_triggered: bool = false

# v19: 终章偷袭手书、第一人称 3D 逃生、CTRL-00 红色黑客 TUI、第 2 天轮回与双结局
var sneak_attack_stage: int = 0 # 0=未触发, 1=倒计时中, 2=小黑现身画面+自动发送小心后面, 3=已进入终章演出
var sneak_attack_timer: float = 0.0
var finale_phase: String = "" # "" | "SACRIFICE_ANIM" | "CORRIDOR_3D" | "CTRL00_ROOM" | "RED_TUI_PIP" | "NORMAL_END_FADE" | "TRUE_END_CARDBOARD" | "TRUE_END_HOSPITAL" | "TRUE_END_WATER" | "ENDING_CREDITS"
var finale_timer: float = 0.0
var finale_dlg_idx: int = 0
var ctrl00_acc_buffer: String = ""
var ctrl00_pass_buffer: String = ""
var ctrl00_focus_field: int = 0 # 0=account, 1=password
var ctrl00_login_error: String = ""
var _rewind_to_day2_loop: bool = false
var day2_loop_unlocked: bool = false
var m06_account_unlocked: bool = false
var m06_acc_buffer: String = ""
var m06_focus_field: int = 1 # 0=account, 1=password
var m06_red_terminal: bool = false
var ending_kind: String = "" # "NORMAL" | "TRUE"
var water_exit_modal_open: bool = false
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
const VISUAL_SETTINGS_PATH := "user://vigil_visual.cfg"
var reduced_effects := false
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
	var visual := ConfigFile.new()
	if visual.load(VISUAL_SETTINGS_PATH) == OK:
		var value: Variant = visual.get_value("visual", "reduced_effects", false)
		reduced_effects = value if value is bool else false
	state_changed.connect(_capture_day1_radar_echo)

	entity_room_id = CCTV_ROOM_IDS[_rng.randi() % CCTV_ROOM_IDS.size()]
	entity_state = "STAYING"
	entity_state_timer = STAY_DURATIONS[_rng.randi() % STAY_DURATIONS.size()]
	entity_behavior = "IDLE_STARE"
	entity_behavior_timer = _rng.randf_range(3.0, 7.0)
	entity_room_pos = Vector2(_rng.randf_range(0.36, 0.64), _rng.randf_range(0.36, 0.62))
	entity_room_target = entity_room_pos
	entity_radar_norm = PipeMap.room_radar_position(entity_room_id, entity_room_pos)
	entity_flee_threshold = 3 if _rng.randf() < 0.5 else 5
	_jumpscare_seated_target = 5.0 if _rng.randf() < 0.5 else 10.0
	robot_radar_norm = PipeMap.room_radar_position(robot_room_id, robot_pos)

func set_reduced_effects(enabled: bool) -> void:
	if reduced_effects == enabled:
		return
	reduced_effects = enabled
	var visual := ConfigFile.new()
	visual.set_value("visual", "reduced_effects", enabled)
	if visual.save(VISUAL_SETTINGS_PATH) != OK:
		push_warning("Unable to save visual comfort settings.")
	state_changed.emit()

func _init_notebook_data() -> void:
	save_slots.clear()
	for i in range(TOTAL_SAVE_SLOTS):
		save_slots.append({ "occupied": false, "time": "", "summary": "", "data": {} })
	notebook_notes.clear()
	for _p in range(NOTEBOOK_PAGES):
		notebook_notes.append("")

func persist_notebook_to_disk() -> bool:
	var result := NotebookStore.commit(SAVE_FILE_PATH, save_slots, TOTAL_SAVE_SLOTS)
	if result != OK:
		AudioManager.play_ui_beep(360.0)
		var message := "存档操作失败，原有文件未替换。请检查剩余空间或写入权限。"
		if result == ERR_FILE_UNRECOGNIZED:
			message = "存档来自较新版本，此版本不会覆盖该文件。"
		toast_timed_requested.emit(message, 5.0)
		return false
	notebook_storage_notice = ""
	return true

func load_notebook_from_disk() -> void:
	var result := NotebookStore.read(SAVE_FILE_PATH, TOTAL_SAVE_SLOTS)
	match int(result.error):
		ERR_FILE_NOT_FOUND:
			return
		ERR_FILE_UNRECOGNIZED:
			notebook_storage_notice = "此存档来自较新版本，未载入，也不会被本版本覆盖。"
			return
		OK:
			var slots: Array = result.slots
			for i in range(slots.size()):
				save_slots[i] = slots[i]
			if bool(result.get("recovered", false)):
				notebook_storage_notice = "主存档无法读取，已载入上一份有效备份。"
		_:
			notebook_storage_notice = "存档和备份无法读取，原文件已保留。"

func _capture_save_snapshot() -> Dictionary:
	return {
		"desk_power_phase": desk_power_phase,
		"desk_intro_seen": desk_intro_seen,
		"ambient_mode": ambient_mode,
		"flicker_enabled": flicker_enabled,
		"laptop_unlocked": laptop_unlocked,
		"entity_room_id": entity_room_id,
		"desktop_memo_user_text": desktop_memo_user_text,
		"notebook_notes": notebook_notes.duplicate(),
		"current_day": current_day,
		"day1_radar_echo_at": day1_radar_echo_at,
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
		"day2_note_dropped": day2_note_dropped,
		"day2_note_room_id": day2_note_room_id,
		"day2_note_pos_x": day2_note_pos.x,
		"day2_note_pos_y": day2_note_pos.y,
		"day2_note_inspected": day2_note_inspected,
		"vents": vent_covers.snapshot(),
		"shadow_trip": {"x": entity_room_pos.x, "y": entity_room_pos.y, "state": entity_state,
			"to": entity_target_room_id, "progress": entity_pipe_progress, "wait": entity_state_timer,
			"forced": entity_forced_departure},
		"investigation": get_day2_investigation_snapshot(),
		"chapter": {"loop": current_day == 2 and day2_loop_unlocked and m06_account_unlocked,
			"red_session": m06_red_terminal, "lian_battery": lian_has_battery, "rover_battery": robot_took_battery,
			"danmaku_won": danmaku_won, "shadow_defeated": entity_defeated,
			"red_access": lv3_red_door_unlocked, "evacuation": sneak_attack_stage > 0 or lv3_red_door_unlocked},
		"lian": {"terminal": lian_has_terminal, "room": lian_room_id, "x": lian_pos.x, "y": lian_pos.y,
			"goal": lian_target_room, "protected_room": shadow_banned_room_id,
			"chat": lian_chat.duplicate(true), "exhausted": robot_exhausted},
	}
func save_to_slot(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= TOTAL_SAVE_SLOTS:
		return
	var dt: Dictionary = Time.get_datetime_dict_from_system()
	var t_str: String = "%02d-%02d %02d:%02d" % [int(dt.month), int(dt.day), int(dt.hour), int(dt.minute)]
	var phase_cn: String = "在线" if desk_power_phase == "ONLINE" else ("登录" if desk_power_phase == "M06_LOGIN" else "待机")
	var snap := _capture_save_snapshot()
	var previous: Dictionary = save_slots[slot_idx]
	save_slots[slot_idx] = {
		"occupied": true,
		"time": t_str,
		"summary": "%s | %s" % [phase_cn, "微光" if ambient_mode == "glow" else "极暗"],
		"data": snap,
	}
	if not persist_notebook_to_disk():
		save_slots[slot_idx] = previous
		return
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
	_apply_save_snapshot(d)
	AudioManager.play_ui_beep(660.0)
	toast_requested.emit("已读取存档 #%02d" % (slot_idx + 1))
	state_changed.emit()

func _apply_save_snapshot(d: Dictionary) -> void:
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
		entity_radar_norm = PipeMap.room_radar_position(entity_room_id, entity_room_pos)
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
	desk_intro_seen = bool(d.get("desk_intro_seen", current_day > 1 or desk_power_phase == "ONLINE"))
	desk_intro_pending = false
	if d.has("day_tasks_done") and d.day_tasks_done is Dictionary:
		var td: Dictionary = d.day_tasks_done as Dictionary
		day_tasks_done[1] = bool(td.get(1, td.get("1", false)))
		day_tasks_done[2] = bool(td.get(2, td.get("2", false)))
	robot_powered = bool(d.get("robot_powered", false))
	robot_passage.reset()
	var r_rid: int = int(d.get("robot_room_id", 0))
	robot_room_id = r_rid if CCTV_ROOM_IDS.has(r_rid) else 0
	robot_pos = Vector2(float(d.get("robot_pos_x", 0.36)), float(d.get("robot_pos_y", 0.68)))
	robot_terminal_attached = bool(d.get("robot_terminal_attached", true))
	day1_task_bot_boot = bool(d.get("day1_task_bot_boot", false))
	day1_task_bot_shutdown = bool(d.get("day1_task_bot_shutdown", false))
	m01_door_repaired = bool(d.get("m01_door_repaired", false))
	cam04_screw_repaired = bool(d.get("cam04_screw_repaired", false))
	day2_note_dropped = bool(d.get("day2_note_dropped", false))
	day2_note_room_id = int(d.get("day2_note_room_id", -1))
	day2_note_pos = Vector2(float(d.get("day2_note_pos_x", 0.5)), float(d.get("day2_note_pos_y", 0.58)))
	day2_note_inspected = bool(d.get("day2_note_inspected", false))
	_restore_patrol_state(d)
	robot_minigame_active = false
	screw_minigame_active = false
	note_inspect_active = false
	robot_radar_norm = PipeMap.room_radar_position(robot_room_id, robot_pos)

func _restore_patrol_state(data: Dictionary) -> void:
	_m06_history.reset()
	_lt09_history.reset()
	keyboard_navigation_monitor = -1
	day1_radar_echo_at = str(data.get("day1_radar_echo_at", ""))
	clear_rover_follow()
	vent_repair_room = -1
	vent_covers.restore(data.get("vents", {}), current_day)
	var shadow: Dictionary = data.get("shadow_trip", {})
	entity_room_pos = Vector2(float(shadow.get("x", 0.50)), float(shadow.get("y", 0.55)))
	entity_room_target = entity_room_pos
	entity_behavior = "IDLE_STARE"
	entity_behavior_timer = 3.0
	entity_hop_timer = 0.0
	entity_knock_vel = Vector2.ZERO
	entity_knock_count = 0
	entity_flee_timer = 0.0
	entity_forced_departure = bool(shadow.get("forced", false))
	entity_state_timer = float(shadow.get("wait", 20.0))
	entity_target_room_id = int(shadow.get("to", entity_room_id))
	entity_pipe_progress = clampf(float(shadow.get("progress", 0)), 0, 1)
	entity_state = "IN_PIPE" if shadow.get("state", "") == "IN_PIPE" and entity_target_room_id in PIPE_GRAPH[entity_room_id] else "STAYING"
	entity_radar_norm = PipeMap.room_radar_position(entity_room_id, entity_room_pos)
	if entity_state == "IN_PIPE": _update_entity_pipe_trip(0.0)

	var investigation: Dictionary = data.get("investigation", {})
	day2_clockout_clicked = bool(investigation.get("clock_out", false))
	day2_radar_task_added = bool(investigation.get("radar_added", false))
	day2_radar_task_done = bool(investigation.get("radar_done", false))
	day2_anomaly_stage = int(investigation.get("stage", 0))
	_restore_day2_echoes(investigation.get("echoes", []))
	day2_anomaly_timer = float(investigation.get("timer", 0))
	day2_radar_watch_acc = float(investigation.get("watch", 0))
	day2_anomaly_norm = Vector2(float(investigation.get("radar_x", 0.36)), float(investigation.get("radar_y", 0.11)))
	day2_pipe_task_added = bool(investigation.get("pipe_added", false))
	day2_pipe_task_done = bool(investigation.get("pipe_done", false))
	var past_repair := day2_pipe_task_done or bool((data.get("lian", {}) as Dictionary).get("terminal", false))
	day2_pipe_repair_stage = PipeRepairStage.VERIFIED if past_repair else clampi(int(investigation.get("repair_stage", 0)), PipeRepairStage.UNCHECKED, PipeRepairStage.VERIFIED)
	day2_pipe_repair_notice = ""
	day2_warning_modal_open = day2_clockout_clicked and not day2_radar_task_added
	day2_radar_modal_open = day2_anomaly_stage == 4 and not day2_pipe_task_added
	pipe_mode_active = false
	lian_following_in_pipe = false
	story_phase = ""
	story_dlg_idx = 0
	time_rewind_snow_active = false

	var saved_lian: Dictionary = data.get("lian", {})
	_stop_lian_route()
	lian_room_id = int(saved_lian.get("room", -1))
	lian_has_terminal = bool(saved_lian.get("terminal", false)) and CCTV_ROOM_IDS.has(lian_room_id)
	lian_active = lian_has_terminal
	lian_call_open = lian_has_terminal
	desktop_lian_input_active = lian_has_terminal
	lian_cmd_buffer = ""
	lian_call_angry = false
	lian_call_reopen_timer = 0
	robot_exhausted = bool(saved_lian.get("exhausted", false))
	shadow_banned_room_id = int(saved_lian.get("protected_room", -1))
	lian_pos = Vector2(float(saved_lian.get("x", 0.48)), float(saved_lian.get("y", 0.62)))
	lian_chat.clear()
	if lian_active:
		lian_radar_norm = PipeMap.room_radar_position(lian_room_id, lian_pos)
		var goal := int(saved_lian.get("goal", -1))
		lian_route = RoomPassage.shortest_route(lian_room_id, goal)
		lian_target_room = goal if not lian_route.is_empty() else -1
		for entry: Variant in saved_lian.get("chat", []):
			if entry is Dictionary and entry.has("message"):
				lian_chat.append({"player": bool(entry.get("player", false)), "message": str(entry.message)})
		if lian_chat.is_empty():
			lian_chat.append({"player": false, "message": LIAN_BATTERY_HINT})

	var chapter_raw: Variant = data.get("chapter", {})
	var chapter: Dictionary = chapter_raw if chapter_raw is Dictionary else {}
	day2_loop_unlocked = current_day == 2 and bool(chapter.get("loop", false))
	m06_account_unlocked = day2_loop_unlocked
	m06_acc_buffer = ""
	m06_pass_buffer = ""
	m06_login_error = ""
	m06_focus_field = 0 if day2_loop_unlocked else 1
	m06_red_terminal = false
	if day2_loop_unlocked and bool(chapter.get("red_session", false)):
		desk_power_phase = "SCREENSAVER"
	lian_has_battery = bool(chapter.get("lian_battery", false)) and robot_exhausted
	robot_took_battery = bool(chapter.get("rover_battery", false))
	danmaku_won = bool(chapter.get("danmaku_won", false))
	entity_defeated = bool(chapter.get("shadow_defeated", false))
	lv3_red_door_unlocked = bool(chapter.get("red_access", false))
	lv3_escape_chat_triggered = lv3_red_door_unlocked and bool(chapter.get("evacuation", false))
	sneak_attack_stage = 1 if lv3_escape_chat_triggered else 0
	sneak_attack_timer = 4.8
	lt09_tui_active = false
	lt09_upgrade_modal_open = false
	finale_phase = ""
	finale_timer = 0.0
	ending_kind = ""
	water_exit_modal_open = false
	_rewind_to_day2_loop = false
	_rewind_to_danmaku = false
	celebrate_hop_active = false
	battery_closeup_timer = 0.0
	battery_mini_popup_timer = 0.0

func delete_slot(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= TOTAL_SAVE_SLOTS:
		return
	var slot: Dictionary = save_slots[slot_idx]
	if not bool(slot.get("occupied", false)):
		return
	save_slots[slot_idx] = { "occupied": false, "time": "", "summary": "", "data": {} }
	if not persist_notebook_to_disk():
		save_slots[slot_idx] = slot
		return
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

func append_notebook_text(txt: String) -> void:
	if txt.is_empty():
		return
	var cur: String = notebook_notes[notebook_page]
	var room_left: int = maxi(0, 420 - cur.length())
	if room_left <= 0:
		return
	notebook_notes[notebook_page] = cur + txt.replace("\r\n", "\n").replace("\r", "\n").substr(0, room_left)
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

func is_lian_call_typing_active() -> bool:
	if desk_power_phase != "ONLINE" or not lian_has_terminal or not lian_call_open:
		return false
	return desktop_lian_input_active or not desktop_memo_open

func is_memo_typing_active() -> bool:
	if desk_power_phase != "ONLINE" or not desktop_memo_open:
		return false
	return not is_lian_call_typing_active()

func set_desktop_lian_input_active(active: bool) -> void:
	var want: bool = active and lian_has_terminal and lian_call_open
	if desktop_lian_input_active == want:
		return
	desktop_lian_input_active = want
	state_changed.emit()

func toggle_desktop_memo(open_state: bool) -> void:
	desktop_memo_open = open_state
	if open_state:
		desktop_lian_input_active = false
	else:
		desktop_memo_denied_popup = false
		desktop_lian_input_active = lian_has_terminal and lian_call_open
	AudioManager.play_ui_beep(640.0 if open_state else 460.0)
	state_changed.emit()

func append_memo_char(ch: String) -> void:
	if desktop_memo_denied_popup:
		return
	if desktop_memo_user_text.length() >= 1600:
		return
	desktop_memo_user_text += ch
	state_changed.emit()

func append_memo_text(txt: String) -> void:
	if desktop_memo_denied_popup or txt.is_empty():
		return
	var room_left: int = maxi(0, 1600 - desktop_memo_user_text.length())
	if room_left <= 0:
		return
	desktop_memo_user_text += txt.replace("\r\n", "\n").replace("\r", "\n").substr(0, room_left)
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

# First-shift presentation is derived from the existing saved vent and robot state.
enum Day1VentStage { INACTIVE, REPORTED, READY, COMPLETE }
const DAY1_VENT_ROOM := 1

func get_day1_vent_stage() -> Day1VentStage:
	if current_day != 1:
		return Day1VentStage.INACTIVE
	if vent_covers.day1_cam02_done:
		return Day1VentStage.COMPLETE
	if robot_powered and robot_room_id == DAY1_VENT_ROOM and robot_near_interactable == "vent_repair":
		return Day1VentStage.READY
	return Day1VentStage.REPORTED

func get_day1_vent_dispatch_monitor() -> int:
	if get_day1_vent_stage() == Day1VentStage.COMPLETE:
		return 4 # M-05 work checklist
	if not robot_powered:
		return 5 # M-06 console
	return robot_room_id if RoomPassage.FRAMES.has(robot_room_id) else DAY1_VENT_ROOM

# Passive handover record. No new task, notification, or camera event.
func _capture_day1_radar_echo() -> void:
	if current_day == 1 and day1_radar_echo_at.is_empty() and is_day1_all_tasks_done():
		day1_radar_echo_at = get_current_day_date_time_str()

func get_shift_radar_history() -> String:
	if day1_radar_echo_at.is_empty() or current_day > 2:
		return ""
	var status := "回波残留 · 监控未见对应动静"
	if current_day == 2 and day2_anomaly_stage >= 4:
		status = "疑似同源 · 本次信号已锁定"
	elif current_day == 2 and day2_anomaly_stage > 0:
		status = "疑似重现 · 正在比对"
	return "历史  E-01  |  %s  |  %s" % [day1_radar_echo_at, status]

func get_day2_investigation_snapshot() -> Dictionary:
	return {"clock_out": day2_clockout_clicked, "radar_added": day2_radar_task_added,
		"radar_done": day2_radar_task_done, "stage": day2_anomaly_stage, "timer": day2_anomaly_timer,
		"watch": day2_radar_watch_acc, "radar_x": day2_anomaly_norm.x, "radar_y": day2_anomaly_norm.y,
		"echoes": day2_echo_history.duplicate(true),
		"pipe_added": day2_pipe_task_added, "pipe_done": day2_pipe_task_done, "repair_stage": day2_pipe_repair_stage}

func is_day2_pipe_repair_verified() -> bool:
	return current_day == 2 and day2_pipe_task_added and day2_pipe_repair_stage == PipeRepairStage.VERIFIED

func get_day2_pipe_repair_status() -> String:
	match day2_pipe_repair_stage:
		PipeRepairStage.INSPECTED: return "卡扣松动 · 待重新扣合"
		PipeRepairStage.LATCHED: return "卡扣已扣合 · 待复测"
		PipeRepairStage.VERIFIED: return "复测通过 · 已销项"
	return "接头待检查"

func is_at_day2_pipe_repair() -> bool:
	return pipe_mode_active and is_day2_locked_pipe(pipe_from_room, pipe_to_room) and absf(pipe_progress - (DAY2_REPAIR_POSITION if pipe_from_room == ANOMALY_PIPE_A else 1.0 - DAY2_REPAIR_POSITION)) <= 0.10

func get_day2_pipe_repair_action() -> String:
	match day2_pipe_repair_stage:
		PipeRepairStage.INSPECTED: return "扣合卡扣"
		PipeRepairStage.LATCHED: return "启动复测"
		PipeRepairStage.VERIFIED: return ""
	return "检查接头"

func advance_day2_pipe_repair() -> void:
	if not pipe_mode_active or not is_day2_locked_pipe(pipe_from_room, pipe_to_room) or not story_phase.is_empty() or not day2_pipe_task_added or is_day2_pipe_repair_verified():
		return
	if not is_at_day2_pipe_repair():
		day2_pipe_repair_notice = "先把小车开到 P-02 接头附近。"
		return
	day2_pipe_repair_notice = ""
	day2_pipe_repair_stage += 1
	if day2_pipe_repair_stage == PipeRepairStage.LATCHED:
		AudioManager.play_day2_pipe_latch()
	elif is_day2_pipe_repair_verified():
		AudioManager.play_day2_pipe_verified()
	state_changed.emit()

func get_day2_pipe_span() -> String:
	return "%s ↔ %s" % [str(Config.monitor_specs[ANOMALY_PIPE_A].cam_code), str(Config.monitor_specs[ANOMALY_PIPE_B].cam_code)]

func is_day2_locked_pipe(from_room: int, to_room: int) -> bool:
	return current_day == 2 and day2_anomaly_stage >= 4 and ((from_room == ANOMALY_PIPE_A and to_room == ANOMALY_PIPE_B) or (from_room == ANOMALY_PIPE_B and to_room == ANOMALY_PIPE_A))

func get_day2_cctv_comparison(room: int) -> PackedStringArray:
	if current_day != 2 or not day2_radar_task_added or day2_anomaly_stage <= 0 or room not in CCTV_ROOM_IDS:
		return PackedStringArray()
	if day2_anomaly_stage < 4:
		var title := "雷达有未核实回波" if day1_radar_echo_at.is_empty() else "回波疑似重现 · E-01"
		return PackedStringArray([title, "本路监控未见与回波匹配的动静。"])
	if room != ANOMALY_PIPE_A and room != ANOMALY_PIPE_B:
		return PackedStringArray()
	var detail := "本路监控仍未找到与回波匹配的动静。"
	if is_day2_pipe_repair_verified():
		return PackedStringArray(["P-02 · 已复测", "卡扣扣合 · 接头回波恢复正常。"])
	if day2_pipe_task_added:
		detail = "让小车靠近通风格栅，再按画面上的交互键。"
		if day2_pipe_repair_stage > PipeRepairStage.UNCHECKED:
			detail = "P-02 · " + get_day2_pipe_repair_status()
	return PackedStringArray(["锁定管段 · " + get_day2_pipe_span(), detail])

func get_day2_handoff_hint() -> String:
	if current_day != 2 or day2_loop_unlocked or not day2_pipe_task_added or not finale_phase.is_empty():
		return ""
	if sneak_attack_stage > 0:
		return "撤离路线已发出 · 查看 M-05 通话"
	if lv3_red_door_unlocked:
		return "红门权限已同步 · CAM-02 → CTRL-00"
	if danmaku_won:
		if day2_note_inspected:
			return "密码已记在备忘录 · 到 LT-09 升级门禁"
		return "在小车所在监控按 E 查看纸条"
	if lian_has_terminal and robot_exhausted:
		if lian_has_battery:
			return "电池已取到 · 指引 Lian 回 %s" % str(Config.monitor_specs[robot_room_id].cam_code)
		return "在视频通话输入 07，指引 Lian 取电池"
	if lian_has_terminal:
		return "小车已恢复供电 · 留意监控中的动静"
	if lian_following_in_pipe:
		return "Lian 已接通 · 从最近的出口离开"
	if is_day2_pipe_repair_verified():
		return "接头复测正常 · 管段内仍有动静"
	return ""

func get_day2_handoff_target_room() -> int:
	if current_day != 2 or day2_loop_unlocked or not finale_phase.is_empty() or not lian_has_terminal:
		return -1
	if lv3_red_door_unlocked:
		return 1
	if robot_exhausted:
		return robot_room_id if lian_has_battery else 6
	return -1

func get_lian_crossing_caption() -> String:
	if current_day != 2 or not lian_active or lian_passage.to_room < 0 or lian_passage.from_room < 0:
		return ""
	var start := str(Config.monitor_specs[lian_passage.from_room].cam_code)
	var end := str(Config.monitor_specs[lian_passage.to_room].cam_code)
	return "%s → %s" % [start, end]

func get_day2_radar_progress() -> float:
	if day2_anomaly_stage >= 4:
		return 1.0
	var elapsed := clampf(day2_radar_watch_acc, 0.0, 3.0)
	if day2_anomaly_stage > 0:
		elapsed = 3.0 + (float(day2_anomaly_stage) - 1.0) * 2.0 + (2.0 - clampf(day2_anomaly_timer, 0.0, 2.0))
	return clampf(elapsed / 9.0, 0.0, 1.0)

func _record_day2_echo() -> void:
	var last_stage := 0 if day2_echo_history.is_empty() else int(day2_echo_history.back().stage)
	if day2_anomaly_stage > last_stage and day2_anomaly_stage <= 4:
		day2_echo_history.append({"stage": day2_anomaly_stage, "at": get_current_day_date_time_str().right(8)})

func _restore_day2_echoes(value: Variant) -> void:
	day2_echo_history.clear()
	if not value is Array:
		return
	var last_stage := 0
	for entry: Variant in value:
		if not entry is Dictionary:
			continue
		var raw_stage: Variant = entry.get("stage", 0)
		var stamp: Variant = entry.get("at", "")
		if not (raw_stage is float or raw_stage is int) or not stamp is String:
			continue
		var stage := int(raw_stage)
		if stage > last_stage and stage <= mini(day2_anomaly_stage, 4) and stamp.length() == 8:
			day2_echo_history.append({"stage": stage, "at": stamp})
			last_stage = stage

func get_day1_checklist_guide() -> PackedStringArray:
	if current_day != 1:
		return PackedStringArray()
	if not is_current_day_selfcheck_done():
		return PackedStringArray(["下一步：设备自检", "在 M-06 输入 check 并回车。"])
	if not day1_task_bot_boot or (not robot_powered and (not m01_door_repaired or not vent_covers.day1_cam02_done or not cam04_screw_repaired)):
		return PackedStringArray(["下一步：启动巡检小车", "在 M-06 输入 wol bot 并回车。"])
	if not m01_door_repaired:
		return PackedStringArray(["下一步：修复 CAM-01 门禁电源", "按 1 查看 CAM-01；靠近配电箱后按 E。"])
	if not vent_covers.day1_cam02_done:
		return PackedStringArray(["下一步：加固 CAM-02 通风挡板", "按 3 看雷达；从 CAM-01 右侧门前往。"])
	if not cam04_screw_repaired:
		return PackedStringArray(["下一步：修复 CAM-04 控电柜", "从 CAM-02 右侧门进入；靠近控电柜按 E。"])
	if not day1_task_bot_shutdown:
		return PackedStringArray(["下一步：关闭巡检小车", "在 M-06 输入 halt bot 并回车。"])
	return PackedStringArray(["交班：门禁、挡板和控电柜已处理。", "留给下一班：雷达记录 E-01，监控未核实。"])

func is_day1_all_tasks_done() -> bool:
	return is_current_day_selfcheck_done() and day1_task_bot_boot and m01_door_repaired and cam04_screw_repaired and vent_covers.day1_cam02_done and day1_task_bot_shutdown

func can_clock_out_today() -> bool:
	if current_day == 1:
		return is_day1_all_tasks_done()
	if current_day == 2:
		return is_current_day_selfcheck_done()
	return false

func is_world_frozen() -> bool:
	return story_phase == "LIAN_CAUGHT_MAD" or story_phase == "TIME_REWIND_MODAL"

func is_hard_locked_input() -> bool:
	return vent_repair_room >= 0 or day_cutscene_active or day2_warning_modal_open or day2_radar_modal_open or pipe_mode_active or (not story_phase.is_empty()) or (not finale_phase.is_empty()) or time_rewind_snow_active or lt09_tui_active or lt09_upgrade_modal_open or sneak_attack_stage == 2 or (battery_closeup_timer > 0.0 and focused_monitor_id == battery_closeup_room_id)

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
		if day2_loop_unlocked:
			trigger_normal_ending()
			return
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
	clear_rover_follow()
	robot_passage.reset()
	current_day = 2
	day_tasks_done[2] = false
	entity_state_timer = STAY_DURATIONS[_rng.randi() % STAY_DURATIONS.size()]
	# 回到主菜单并重置桌面 8 屏为屏保待机，再次点击继续游戏需重新执行登录流程
	focused_monitor_id = -1
	hovered_monitor_id = -1
	notebook_focused = false
	notebook_hovered = false
	desktop_folder_open = false
	desktop_dossier_open = false
	desktop_memo_open = false
	desktop_lian_input_active = false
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
	vent_repair_room = -1
	robot_passage.reset()
	desk_power_phase = "POWERED_OFF"
	m06_pass_buffer = ""
	m06_login_error = ""
	input_buffer = ""
	AudioManager.play_ui_beep(320.0)
	toast_requested.emit("桌面 8 台终端已关机（按任意键重新唤醒 M-06）")
	unfocus_requested.emit()
	state_changed.emit()

func set_m06_acc_buffer(val: String) -> void:
	m06_acc_buffer = val.substr(0, 24)
	m06_login_error = ""
	state_changed.emit()

func set_m06_focus_field(field_idx: int) -> void:
	if not m06_account_unlocked:
		m06_focus_field = 1
	else:
		m06_focus_field = 0 if field_idx == 0 else 1
	state_changed.emit()

func set_m06_pass_buffer(val: String) -> void:
	m06_pass_buffer = val.substr(0, 24)
	m06_login_error = ""
	state_changed.emit()

func submit_m06_password(raw_pass: String = "") -> void:
	if desk_power_phase != "M06_LOGIN":
		return
	var candidate: String = (raw_pass if raw_pass != "" else m06_pass_buffer).strip_edges()
	var acc_cand: String = m06_acc_buffer.strip_edges().to_lower()
	if m06_account_unlocked and acc_cand == "lian" and candidate.to_lower() == "lian":
		terminal_lines.clear()
		_m06_history.reset()
		input_buffer = ""
		m06_acc_buffer = ""
		m06_pass_buffer = ""
		m06_login_error = ""
		m06_red_terminal = true
		desk_power_phase = "BOOTING"
		boot_elapsed = 0.0
		_boot_beeped.clear()
		push_term("[RED_CORE // AUTH: lian] 欢迎回到现实的边缘，lian。")
		push_term("[HINT] 输入 help 查看隐藏的高级指令集。")
		AudioManager.play_red_tui_breach()
		toast_timed_requested.emit("红色终端权限已激活！输入 help 查看隐藏指令", 5.0)
		state_changed.emit()
		return
	if candidate == M06_PASS:
		m06_red_terminal = false
		terminal_lines.clear()
		_m06_history.reset()
		input_buffer = ""
		m06_acc_buffer = ""
		m06_pass_buffer = ""
		m06_login_error = ""
		desk_power_phase = "BOOTING"
		desk_intro_pending = current_day == 1 and not desk_intro_seen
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
		if desk_intro_pending:
			desk_intro_requested.emit()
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
	return _pipe_map.waypoints(from_id, to_id)

func is_entity_visible_in_room(room_id: int) -> bool:
	if entity_defeated:
		return false
	if entity_defeated:
		pass
	elif entity_state == "STAYING":
		return entity_room_id == room_id
	return get_entity_pipe_at_vent(room_id) >= 0.0

func get_entity_pipe_at_vent(room_id: int) -> float:
	if entity_defeated:
		return -1.0
	if entity_state == "IN_PIPE":
		if room_id == entity_room_id and entity_pipe_progress < ENTITY_PIPE_ENTRY_END:
			return entity_pipe_progress / ENTITY_PIPE_ENTRY_END
		if room_id == entity_target_room_id and entity_pipe_progress >= ENTITY_PIPE_EXIT_START:
			return inverse_lerp(ENTITY_PIPE_EXIT_START, 1.0, entity_pipe_progress)
	return -1.0

func get_entity_pipe_exit_pos(room_id: int) -> Vector2:
	var vent_pos := get_room_vent_pos(room_id)
	return Vector2(clampf(vent_pos.x, 0.25, 0.75), vent_pos.y + 0.13)

func get_entity_pipe_radar_point(pipe_progress: float) -> Vector2:
	return PipeMap.sample_polyline(get_pipe_waypoints(entity_room_id, entity_target_room_id), pipe_progress)

func _begin_entity_pipe_trip(target_room: int) -> void:
	entity_target_room_id = target_room
	entity_state = "IN_PIPE"
	entity_pipe_progress = 0.0
	entity_state_timer = PIPE_TRAVEL_DURATION
	entity_hop_timer = 0.0
	entity_knock_vel = Vector2.ZERO
	robot_can_knock_entity = false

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
	robot_radar_norm = PipeMap.room_radar_position(robot_room_id, robot_pos)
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
	vent_repair_room = -1
	robot_passage.reset()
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

func open_vent_repair() -> void:
	if not robot_powered or desk_power_phase != "ONLINE" or is_hard_locked_input(): return
	if not vent_covers.can_repair(current_day, robot_room_id): return
	if robot_pos.distance_to(get_room_vent_pos(robot_room_id)) > 0.24: return
	vent_repair_room = robot_room_id
	AudioManager.play_ui_beep(620.0)
	state_changed.emit()

func close_vent_repair() -> void:
	vent_repair_room = -1
	state_changed.emit()

func finish_vent_repair(quick: bool = false) -> void:
	if vent_repair_room < 0 or (quick and vent_covers.completions < 2): return
	if not vent_covers.can_repair(current_day, vent_repair_room):
		close_vent_repair()
		return
	vent_covers.reinforce(current_day, vent_repair_room)
	robot_near_interactable = ""
	AudioManager.play_ui_beep(810.0)
	if current_day == 1 and vent_repair_room == DAY1_VENT_ROOM:
		toast_requested.emit("CAM-02 挡板已加固 · 已记入 M-05 工作清单")
	else:
		toast_requested.emit("挡板已加固，接下来 10 秒内小黑无法从这里离开。")
	close_vent_repair()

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
		entity_forced_departure = true
		if vent_covers.rooms[entity_room_id].lock > 0.0:
			toast_requested.emit("小黑撞上加固挡板，暂时逃不出去。")
		else:
			_send_entity_away(true)
	else:
		toast_requested.emit("击飞小黑！它开始惊慌逃窜（%d / %d）" % [entity_knock_count, entity_flee_threshold])
	state_changed.emit()

func _send_entity_away(forced: bool) -> void:
	if vent_covers.rooms[entity_room_id].lock > 0.0: return
	var choices: Array[int] = []
	for room: int in PIPE_GRAPH[entity_room_id]:
		if room != shadow_banned_room_id: choices.append(room)
	if choices.is_empty(): return
	if forced:
		entity_forced_departure = false
		entity_knock_count = 0
		entity_flee_timer = 0.0
		if not day2_note_dropped and not day2_note_inspected:
			day2_note_dropped = true
			day2_note_room_id = entity_room_id
			day2_note_pos = entity_room_pos.clamp(Vector2(0.26, 0.42), Vector2(0.74, 0.78))
			toast_timed_requested.emit("小黑逃走时掉下一张纸条！开小车靠近，按 E 查看。", 5.5)
		else:
			toast_requested.emit("小黑钻进管道逃走了！")
	_begin_entity_pipe_trip(choices[_rng.randi() % choices.size()])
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

func report_rover_monitor_mismatch(view_room: int) -> bool:
	if current_day != 1 or desk_power_phase != "ONLINE" or not robot_powered or not (view_room in CCTV_ROOM_IDS) or view_room == robot_room_id or is_hard_locked_input():
		return false
	if _robot_hint_cd <= 0.0:
		_robot_hint_cd = 2.0
		toast_requested.emit("当前画面无法驾驶：小车在 %s（按 %d 切过去）" % [Config.monitor_specs[robot_room_id].cam_code, robot_room_id + 1])
	return true

func _try_robot_door(target_room: int) -> void:
	if robot_passage.to_room >= 0:
		return
	if target_room < 0:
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
	clear_rover_follow()
	robot_passage.begin(robot_room_id, target_room, robot_pos)
	robot_near_interactable = ""
	robot_can_knock_entity = false
	AudioManager.play_ui_beep(580.0)
	state_changed.emit()

func _passage_radar(passage: RoomPassage) -> Vector2:
	var a := PipeMap.room_radar_position(passage.from_room, passage.origin)
	var b := PipeMap.room_radar_position(passage.to_room, passage.landing)
	return a.lerp(b, passage.travel())

func get_rover_follow_target(source_room: int) -> int:
	if source_room < 0 or source_room != focused_monitor_id or source_room != _rover_follow_source:
		return -1
	if not player_in_room or not robot_powered or desk_power_phase != "ONLINE" or is_hard_locked_input():
		return -1
	if robot_room_id != _rover_follow_target or Time.get_ticks_msec() >= _rover_follow_until:
		return -1
	return _rover_follow_target

func clear_rover_follow() -> void:
	_rover_follow_until = 0

func request_rover_follow(source_room: int) -> bool:
	var target := get_rover_follow_target(source_room)
	if target < 0:
		return false
	clear_rover_follow()
	focus_monitor_requested.emit(target)
	return true

func _update_robot_door_transition(delta: float) -> void:
	robot_passage.elapsed += delta
	robot_wheel_phase += delta * 11.0 * robot_facing
	robot_radar_norm = _passage_radar(robot_passage)
	if robot_room_id != robot_passage.to_room and robot_passage.elapsed >= RoomPassage.HANDOFF:
		robot_room_id = robot_passage.to_room
		robot_pos = robot_passage.landing
		var inward := -RoomPassage.side(robot_room_id, robot_passage.from_room)
		if inward.x != 0.0: robot_facing = inward.x
		AudioManager.play_ui_beep(660.0)
		_rover_follow_source = robot_passage.from_room
		_rover_follow_target = robot_room_id
		_rover_follow_until = Time.get_ticks_msec() + 5000
		var cam_code := str(Config.monitor_specs[robot_room_id].cam_code)
		if get_rover_follow_target(focused_monitor_id) >= 0:
			toast_timed_requested.emit("小车进入 %s · 按 F3 或点监控内的「跟随」" % cam_code, 3.0)
		else:
			toast_timed_requested.emit("小车进入 %s（按 %d 查看）" % [cam_code, robot_room_id + 1], 3.0)
		state_changed.emit()
	if robot_passage.elapsed >= RoomPassage.TOTAL_TIME:
		robot_passage.reset()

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
	toast_timed_requested.emit("已追加排查任务：小车前往 CAM-01 或 CAM-02，看格栅旁的交互提示。", 5.0)
	state_changed.emit()

func get_room_vent_pos(room_id: int) -> Vector2:
	match room_id:
		0: return Vector2(0.22, 0.58) # CAM-01 左墙斜通风口
		1: return Vector2(0.37, 0.42) # CAM-02 后墙左通风口
		3: return Vector2(0.58, 0.42) # CAM-04 后墙右通风口
		6: return Vector2(0.78, 0.68) # CAM-07 右墙斜通风口（对齐右下格栅）
		7: return Vector2(0.50, 0.42) # CAM-08 后墙通风口
	return Vector2(0.50, 0.50)

func enter_room_pipe() -> void:
	if not day2_pipe_task_added or not robot_powered or pipe_mode_active or robot_passage.to_room >= 0:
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
	day2_pipe_repair_notice = ""
	vent_covers.dislodge(robot_room_id, true)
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
	day2_pipe_repair_notice = ""
	AudioManager.play_ui_beep(520.0)
	state_changed.emit()

func _exit_pipe_to_room(target_room: int) -> void:
	vent_covers.dislodge(target_room, false)
	pipe_mode_active = false
	var switched_room: bool = (target_room != robot_room_id)
	robot_room_id = target_room
	var vp: Vector2 = get_room_vent_pos(target_room)
	robot_pos = Vector2(clampf(vp.x + (0.08 if vp.x < 0.5 else -0.08), 0.22, 0.78), clampf(vp.y + 0.08, 0.42, 0.78))
	robot_radar_norm = PipeMap.room_radar_position(robot_room_id, robot_pos)
	AudioManager.play_ui_beep(660.0)
	if switched_room:
		focus_monitor_requested.emit(target_room)
	if lian_following_in_pipe:
		lian_following_in_pipe = false
		lian_active = true
		lian_room_id = target_room
		lian_pos = Vector2(clampf(robot_pos.x + (0.11 if robot_pos.x < 0.5 else -0.11), 0.22, 0.78), clampf(robot_pos.y + 0.02, 0.42, 0.78))
		lian_radar_norm = PipeMap.room_radar_position(lian_room_id, lian_pos)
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
	entity_radar_norm = PipeMap.room_radar_position(entity_room_id, entity_room_pos)

func get_current_dialogue_lines() -> Array[Dictionary]:
	return Dialogue.for_story(story_phase, day2_note_inspected)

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
			desktop_lian_input_active = true
			if keyboard_navigation_monitor == 4:
				keyboard_navigation_monitor = -1
			lian_call_angry = false
			lian_chat = [{"player": false, "message": LIAN_BATTERY_HINT}]
			push_term("[BOT] 便携终端已移交 lian，本尊电量归零……先歇逼修养一会儿啦 (×_×;)")
			toast_timed_requested.emit("Lian 已取走便携终端！请查看 M-05 桌面视频通话窗口指挥她移动", 6.0)
		"BATTERY_SWAP_ANIM":
			robot_exhausted = false
			robot_powered = true
			lian_has_battery = false
			push_term("[BOT] (≧▽≦)/ 本尊满血复活啦！能再次见到 lian 和 guy 真是太好了！！")
			push_term("[BOT] 收到情报：CTRL-00 主控室藏有通往天台的逃生楼梯，需要 Lv.3 红门权限！")
			story_phase = "DOMAIN_EXPAND_MAD"
			story_dlg_idx = 0
			AudioManager.play_ui_beep(780.0)
		"DOMAIN_EXPAND_MAD":
			start_danmaku_battle()
		"DANMAKU_VICTORY_DLG":
			story_phase = ""
			var laptop_next := "密码已记在 M-05 备忘录。到 LT-09 升级红门权限。" if day2_note_inspected else "先在小车所在监控查看纸条，再到 LT-09 升级红门权限。"
			toast_timed_requested.emit(laptop_next, 6.0)
		"UPGRADE_JOY_DLG":
			celebrate_hop_active = false
			story_phase = ""
			lv3_escape_chat_triggered = true
			sneak_attack_stage = 1
			sneak_attack_timer = 4.8
			lian_call_open = true
			desktop_lian_input_active = true
			if keyboard_navigation_monitor == 4:
				keyboard_navigation_monitor = -1
			lian_call_angry = false
			lian_chat.append({"player": false, "message": "门禁权限好像打开了！小车刚刚闪着绿灯告诉我 Lv.3 权限已经同步到便携终端了！"})
			lian_chat.append({"player": true, "message": "太好了 lian！快带着便携终端去 CAM-02，穿过红门进入 CTRL-00 房间，顺着那里的天花板逃生楼梯离开这里！"})
			focus_monitor_requested.emit(4)
			toast_timed_requested.emit("Lv.3 红门权限已解锁！已切换至 M-05 便携终端通话界面", 5.5)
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
	battle_guarding = false
	battle_hit_done = false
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
		battle_guarding = true
		_begin_battle_animation("BOT_DEF")
		battle_msg = "小车架起装甲防御！（减伤至 3 点并反弹 2 点伤害）"
		state_changed.emit()
		return
	if act == "ATTACK":
		if is_ult_turn:
			AudioManager.play_ui_beep(860.0)
			_begin_battle_animation("ULT_FX")
			battle_msg = "【必杀技】超载脉冲全功率释放！！"
			state_changed.emit()
			return
		AudioManager.play_ui_beep(700.0)
		battle_guarding = false
		_begin_battle_animation("BOT_ATK")
		battle_msg = "小车加速，向小黑冲去！"
		state_changed.emit()

func _begin_battle_animation(phase: String) -> void:
	battle_anim_phase = phase
	battle_anim_timer = BATTLE_LENGTH[phase]
	battle_hit_done = false

func battle_hit_age() -> float:
	if not BATTLE_CONTACT.has(battle_anim_phase): return -1.0
	return float(BATTLE_LENGTH[battle_anim_phase]) - battle_anim_timer - float(BATTLE_CONTACT[battle_anim_phase])

func _apply_battle_hit() -> void:
	if battle_hit_done or battle_hit_age() < 0.0: return
	battle_hit_done = true
	match battle_anim_phase:
		"BOT_ATK":
			battle_shadow_hp = maxi(1, battle_shadow_hp - 4)
			battle_msg = "撞击命中！小黑受到 4 点伤害。"
			AudioManager.play_battle_hit("shadow")
		"SHADOW_ATK":
			battle_bot_hp = maxi(1, battle_bot_hp - (3 if battle_guarding else 5))
			if battle_guarding:
				battle_shadow_hp = maxi(1, battle_shadow_hp - 2)
				battle_msg = "装甲挡住扑击！小车受到 3 点伤害，小黑受到 2 点反伤。"
			else:
				battle_msg = "小黑的扑击命中！小车受到 5 点伤害。"
			AudioManager.play_battle_hit("guard" if battle_guarding else "rover")
		"ULT_FX":
			battle_shadow_hp = 0
			AudioManager.play_battle_hit("overload")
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

func _normalize_room_code(raw_str: String) -> String:
	var out := ""
	for i: int in range(raw_str.length()):
		var cp: int = raw_str.unicode_at(i)
		if cp >= 0xFF01 and cp <= 0xFF5E:
			out += char(cp - 0xFEE0)
		elif cp == 0x3000:
			out += " "
		elif cp == 0x2010 or cp == 0x2011 or cp == 0x2013 or cp == 0x2014 or cp == 0x2212:
			out += "-"
		else:
			out += raw_str[i]
	return out.strip_edges().to_upper().replace(" ", "")

func command_lian_to_room(raw_str: String) -> void:
	if not lian_has_terminal or not story_phase.is_empty():
		return
	var code := _normalize_room_code(raw_str)
	for prefix: String in ["CAM-", "CAM", "M-", "M", "房间"]:
		if code.begins_with(prefix):
			code = code.trim_prefix(prefix)
			break
	for suffix: String in ["号房间", "房间", "号"]:
		if code.ends_with(suffix):
			code = code.trim_suffix(suffix)
			break
	var destination := -1
	for room: int in CCTV_ROOM_IDS:
		if code == str(room + 1) or code == "%02d" % (room + 1):
			destination = room
			break
	if destination < 0:
		AudioManager.play_ui_beep(340.0)
		toast_requested.emit("无效房间号，可输入 01、02、04、07 或 08。")
		state_changed.emit()
		return
	var start := lian_passage.to_room if lian_passage.to_room >= 0 else lian_room_id
	lian_target_room = destination
	lian_route = RoomPassage.shortest_route(start, destination)
	var already_here := destination == lian_room_id and lian_passage.to_room < 0
	lian_chat.append({"player": true, "message": "lian请前往%02d房间" % (destination + 1)})
	lian_chat.append({"player": false, "message": "收到，我已经在这里了。" if already_here else "收到。"})
	if already_here: lian_target_room = -1
	AudioManager.play_ui_beep(680.0)
	state_changed.emit()

func _update_lian_route(delta: float) -> void:
	lian_walking = false
	if lian_passage.to_room >= 0:
		lian_passage.elapsed += delta
		lian_walking = lian_passage.elapsed >= RoomPassage.OPEN_TIME and lian_passage.elapsed < RoomPassage.HANDOFF + RoomPassage.WALK_TIME
		lian_radar_norm = _passage_radar(lian_passage)
		if lian_passage.elapsed >= RoomPassage.HANDOFF and lian_room_id != lian_passage.to_room:
			if shadow_banned_room_id == lian_room_id: shadow_banned_room_id = -1
			lian_room_id = lian_passage.to_room
			lian_pos = lian_passage.landing
			state_changed.emit()
		if lian_passage.elapsed >= RoomPassage.TOTAL_TIME:
			lian_passage.reset()
			if lian_room_id == lian_target_room:
				lian_target_room = -1
				toast_requested.emit("Lian 已抵达 %s" % Config.monitor_specs[lian_room_id].cam_code)
				state_changed.emit()
	elif not lian_route.is_empty():
		var neighbor := lian_route[0]
		var doorstep := RoomPassage.approach(lian_room_id, neighbor)
		lian_walking = true
		lian_pos = lian_pos.move_toward(doorstep, delta * 0.24)
		lian_radar_norm = PipeMap.room_radar_position(lian_room_id, lian_pos)
		if lian_pos.is_equal_approx(doorstep):
			lian_route.pop_front()
			lian_passage.begin(lian_room_id, neighbor, lian_pos)
	else:
		lian_radar_norm = PipeMap.room_radar_position(lian_room_id, lian_pos)
	if lian_walking: lian_walk_phase += delta * 9.0

func _stop_lian_route() -> void:
	lian_route.clear()
	lian_passage.reset()
	lian_target_room = -1
	lian_walking = false

func request_close_lian_call() -> void:
	if not lian_has_terminal:
		return
	lian_call_open = false
	desktop_lian_input_active = false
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
	if _rewind_to_day2_loop:
		_rewind_to_day2_loop = false
		finish_finale_loop_to_day2()
		return
	if _rewind_to_danmaku:
		_rewind_to_danmaku = false
		start_danmaku_battle()
		toast_timed_requested.emit("时间重塑完成……再次迎接弹幕交锋！用鼠标移动小车吸收弹幕！", 4.5)
		return
	# 重置 Lian 在被抓房间内，并禁止小黑在她离开该房间前再次进入
	shadow_banned_room_id = lian_room_id
	_relocate_entity_away_from(lian_room_id)
	lian_pos = Vector2(0.46, 0.62)
	lian_radar_norm = PipeMap.room_radar_position(lian_room_id, lian_pos)
	_stop_lian_route()
	lian_chat.append({"player": false, "message": "我回来了。先看一眼 M-03 上小黑的位置，再告诉我往哪走。"})
	AudioManager.play_ui_beep(720.0)
	toast_timed_requested.emit("时间重塑完成……小黑已被暂避于房间之外，快在 M-05 指引 Lian 转移！", 5.0)
	state_changed.emit()

func _record_battery_pickup(room_id: int, actor_name: String) -> void:
	battery_pickup_count += 1
	if battery_pickup_count == 1:
		battery_closeup_timer = 2.8
		battery_closeup_room_id = room_id
		AudioManager.play_item_get()
		toast_timed_requested.emit("【道具获取】%s 取得了备用工业电池 ×1" % actor_name, 3.5)
	else:
		battery_mini_popup_timer = 3.2
		AudioManager.play_ui_beep(760.0)
		toast_timed_requested.emit("%s 从电池箱拿取了一块备用工业电池" % actor_name, 3.5)
	state_changed.emit()

func robot_pickup_battery() -> void:
	if robot_took_battery or robot_room_id != 6:
		return
	robot_took_battery = true
	push_term("[BOT] 在 CAM-07 角落电池箱拿取了 1 块备用工业电池！( •̀ ω •́ )✧")
	_record_battery_pickup(6, "小车")

func start_battery_swap_animatic() -> void:
	story_room_id = robot_room_id
	story_phase = "BATTERY_SWAP_ANIM"
	story_dlg_idx = 0
	focus_monitor_requested.emit(robot_room_id)
	AudioManager.play_ui_beep(660.0)
	state_changed.emit()

func start_danmaku_battle() -> void:
	story_phase = "DANMAKU_BATTLE"
	AudioManager.set_danmaku_bgm(true)
	focus_monitor_requested.emit(story_room_id)
	state_changed.emit()

func start_cleave_closeup() -> void:
	story_phase = "CLEAVE_CLOSEUP"
	story_mad_timer = 2.6
	AudioManager.set_danmaku_bgm(false)
	AudioManager.play_cleave_slash()
	state_changed.emit()

func trigger_danmaku_defeat_rewind() -> void:
	AudioManager.set_danmaku_bgm(false)
	_rewind_to_danmaku = true
	story_phase = "TIME_REWIND_MODAL"
	state_changed.emit()

func finish_danmaku_victory() -> void:
	danmaku_won = true
	entity_defeated = true
	story_phase = "DANMAKU_VICTORY_DLG"
	story_dlg_idx = 0
	shadow_banned_room_id = lian_room_id
	_relocate_entity_away_from(lian_room_id)
	if not day2_note_inspected:
		day2_note_dropped = true
		day2_note_room_id = story_room_id
		day2_note_pos = Vector2(clampf(robot_pos.x + 0.10, 0.30, 0.72), clampf(robot_pos.y + 0.04, 0.48, 0.76))
	AudioManager.play_ui_beep(820.0)
	state_changed.emit()

func start_lt09_hacker_tui() -> void:
	if lv3_red_door_unlocked or lt09_tui_active or lt09_upgrade_modal_open:
		return
	lt09_tui_active = true
	lt09_tui_timer = 0.0
	AudioManager.play_tui_boot()
	state_changed.emit()

func confirm_lv3_upgrade() -> void:
	if not lt09_upgrade_modal_open:
		return
	lt09_upgrade_modal_open = false
	lv3_red_door_unlocked = true
	story_room_id = lian_room_id if lian_room_id >= 0 else robot_room_id
	story_phase = "UPGRADE_JOY_DLG"
	story_dlg_idx = 0
	celebrate_hop_active = true
	AudioManager.play_ui_beep(880.0)
	focus_monitor_requested.emit(story_room_id)
	state_changed.emit()

# =============================================================================
# v19 终章演出与双结局控制器
# =============================================================================

func get_finale_dialogue_lines() -> Array[Dictionary]:
	return Dialogue.for_finale(finale_phase)

func start_finale_sacrifice() -> void:
	_stop_lian_route()
	lian_call_open = true
	sneak_attack_stage = 3
	finale_phase = "SACRIFICE_ANIM"
	finale_dlg_idx = 0
	finale_timer = 0.0
	focus_monitor_requested.emit(4)
	AudioManager.play_battle_hit("shadow")
	state_changed.emit()

func advance_finale_dialogue() -> void:
	var lines: Array[Dictionary] = get_finale_dialogue_lines()
	if lines.is_empty() or finale_dlg_idx >= lines.size():
		return
	AudioManager.play_ui_beep(580.0)
	finale_dlg_idx += 1
	if finale_dlg_idx < lines.size():
		state_changed.emit()
		return
	if finale_phase == "SACRIFICE_ANIM":
		finale_phase = "CORRIDOR_3D"
		finale_timer = 0.0
	elif finale_phase == "TRUE_END_HOSPITAL":
		# After the player finishes reading, play the existing last shot.
		finale_timer = 10.30
	state_changed.emit()

func submit_ctrl00_login() -> void:
	if finale_phase != "CTRL00_ROOM":
		return
	if ctrl00_acc_buffer.strip_edges().to_lower() == "lian" and ctrl00_pass_buffer.strip_edges().to_lower() == "lian":
		ctrl00_login_error = ""
		finale_phase = "RED_TUI_PIP"
		finale_timer = 0.0
		AudioManager.play_red_tui_breach()
	else:
		ctrl00_login_error = "ACCESS DENIED // 请输入账号 lian 与密码 lian"
		AudioManager.play_ui_beep(320.0)
	state_changed.emit()

func finish_finale_loop_to_day2() -> void:
	finale_phase = ""
	finale_timer = 0.0
	story_phase = ""
	day2_loop_unlocked = true
	m06_account_unlocked = true
	m06_focus_field = 0
	entity_defeated = false
	m06_acc_buffer = ""
	m06_pass_buffer = ""
	m06_login_error = ""
	m06_red_terminal = false
	current_day = 2
	day_tasks_done[2] = false
	day2_clockout_clicked = false
	day2_warning_modal_open = false
	day2_radar_task_added = false
	day2_radar_task_done = false
	day2_anomaly_stage = 0
	day2_anomaly_timer = 0.0
	day2_radar_watch_acc = 0.0
	day2_radar_modal_open = false
	day2_echo_history.clear()
	day2_pipe_task_added = false
	day2_pipe_task_done = false
	day2_pipe_repair_stage = PipeRepairStage.UNCHECKED
	day2_pipe_repair_notice = ""
	lian_active = false
	_stop_lian_route()
	lian_has_battery = false
	robot_took_battery = false
	lian_has_terminal = false
	lian_call_open = false
	desktop_lian_input_active = false
	lian_chat.clear()
	robot_powered = false
	robot_exhausted = false
	robot_terminal_attached = true
	lv3_red_door_unlocked = false
	lv3_escape_chat_triggered = false
	sneak_attack_stage = 0
	danmaku_won = false
	desk_power_phase = "SCREENSAVER"
	focused_monitor_id = -1
	unfocus_requested.emit()
	AudioManager.play_ui_beep(620.0)
	toast_timed_requested.emit("……刚才那是梦吗？回到 2048.11.30 值班开始。", 5.5)
	state_changed.emit()

func trigger_normal_ending() -> void:
	ending_kind = "NORMAL"
	finale_phase = "NORMAL_END_FADE"
	finale_timer = 0.0
	AudioManager.set_credits_bgm(true)
	state_changed.emit()

func trigger_true_ending_cardboard() -> void:
	ending_kind = "TRUE"
	finale_phase = "TRUE_END_CARDBOARD"
	finale_timer = 0.0
	unfocus_requested.emit()
	AudioManager.play_cardboard_fall()
	cardboard_collapse_requested.emit()
	state_changed.emit()

func open_ending_credits() -> void:
	water_exit_modal_open = false
	finale_phase = "ENDING_CREDITS"
	finale_timer = 0.0
	AudioManager.set_credits_bgm(true)
	state_changed.emit()

func exit_credits_to_menu() -> void:
	finale_phase = ""
	finale_timer = 0.0
	story_phase = ""
	day_cutscene_active = false
	focused_monitor_id = -1
	hovered_monitor_id = -1
	notebook_focused = false
	notebook_hovered = false
	desktop_folder_open = false
	desktop_dossier_open = false
	desktop_memo_open = false
	desktop_lian_input_active = false
	desktop_memo_denied_popup = false
	checklist_pinned = false
	desk_power_phase = "SCREENSAVER"
	_screensaver_idle_sec = 0.0
	m06_red_terminal = false
	m06_acc_buffer = ""
	m06_pass_buffer = ""
	m06_login_error = ""
	input_buffer = ""
	AudioManager.set_credits_bgm(false)
	return_to_menu_immediate_requested.emit()
	state_changed.emit()

func _update_day2_story(delta: float) -> void:
	_update_lian_call(delta)
	_update_radar_investigation(delta)
	if _update_pipe_exploration(delta):
		return
	_update_equipment_timers(delta)
	_update_sneak_attack(delta)
	_update_finale(delta)
	_update_story_animatic(delta)
	_update_battle_animation(delta)
	_update_lian_rescue(delta)

func _update_lian_call(delta: float) -> void:
	if lian_call_reopen_timer > 0.0:
		lian_call_reopen_timer -= delta
		if lian_call_reopen_timer <= 0.0:
			lian_call_open = true
			desktop_lian_input_active = true
			if keyboard_navigation_monitor == 4:
				keyboard_navigation_monitor = -1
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

func _update_radar_investigation(delta: float) -> void:
	if current_day != 2 or not day2_radar_task_added or day2_anomaly_stage >= 4:
		return
	if desk_power_phase != "ONLINE" or focused_monitor_id != 2:
		return
	if day2_anomaly_stage == 0:
		day2_radar_watch_acc += delta
		if day2_radar_watch_acc >= 3.0:
			day2_radar_task_done = true
			day2_anomaly_stage = 1
			day2_anomaly_timer = 2.0
			day2_anomaly_norm = Vector2(0.10, 0.48) # 第 1 次管道点位
			_record_day2_echo()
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
			_record_day2_echo()
			state_changed.emit()

## 遭遇动画开始时，该帧不再推进后续计时器。
func _update_pipe_exploration(delta: float) -> bool:
	if not pipe_mode_active or not story_phase.is_empty():
		return false
	var is_anom_pipe: bool = ((pipe_from_room == ANOMALY_PIPE_A and pipe_to_room == ANOMALY_PIPE_B) or (pipe_from_room == ANOMALY_PIPE_B and pipe_to_room == ANOMALY_PIPE_A))
	if is_anom_pipe and (current_day != 2 or is_day2_pipe_repair_verified()) and not lian_following_in_pipe and not lian_active and not lian_has_terminal:
		pipe_anomaly_stay_acc += delta
		if pipe_anomaly_stay_acc >= 3.0:
			story_phase = "PIPE_MAD"
			story_mad_timer = 1.85
			AudioManager.play_ui_beep(680.0)
			state_changed.emit()
			return true
	var fwd: float = 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_W):
		fwd += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_S):
		fwd -= 1.0
	var lat: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_A):
		lat -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_D):
		lat += 1.0
	pipe_lateral = clampf(pipe_lateral + lat * delta * 1.8, -0.35, 0.35)
	if absf(fwd) > 0.01:
		pipe_progress += fwd * delta * 0.24
		var pts: Array[Vector2] = get_pipe_waypoints(pipe_from_room, pipe_to_room)
		robot_radar_norm = PipeMap.sample_polyline(pts, clampf(pipe_progress, 0.0, 1.0))
		if pipe_progress <= 0.0:
			_exit_pipe_to_room(pipe_from_room)
		elif pipe_progress >= 1.0:
			_exit_pipe_to_room(pipe_to_room)
	return false

func _update_equipment_timers(delta: float) -> void:
	if battery_closeup_timer > 0.0:
		battery_closeup_timer = maxf(0.0, battery_closeup_timer - delta)
		if battery_closeup_timer <= 0.0:
			battery_closeup_room_id = -1
			state_changed.emit()
	if battery_mini_popup_timer > 0.0:
		battery_mini_popup_timer = maxf(0.0, battery_mini_popup_timer - delta)
		if battery_mini_popup_timer <= 0.0:
			state_changed.emit()
	if lt09_tui_active:
		lt09_tui_timer += delta
		if lt09_tui_timer >= 3.6:
			lt09_tui_active = false
			lt09_upgrade_modal_open = true
			AudioManager.play_ui_beep(840.0)
			state_changed.emit()
	if story_phase == "CLEAVE_CLOSEUP":
		story_mad_timer -= delta
		if story_mad_timer <= 0.0:
			finish_danmaku_victory()

func _update_sneak_attack(delta: float) -> void:
	if sneak_attack_stage == 1 and focused_monitor_id == 4 and lian_call_open:
		sneak_attack_timer -= delta
		if sneak_attack_timer <= 0.0:
			_stop_lian_route()
			sneak_attack_stage = 2
			sneak_attack_timer = 1.65
			lian_chat.append({"player": true, "message": "小心后面！！"})
			focus_monitor_requested.emit(4)
			AudioManager.play_ui_beep(340.0)
			state_changed.emit()
	elif sneak_attack_stage == 2:
		sneak_attack_timer -= delta
		if sneak_attack_timer <= 0.0:
			start_finale_sacrifice()

func _update_finale(delta: float) -> void:
	if finale_phase.is_empty():
		return
	finale_timer += delta
	if finale_phase == "TRUE_END_HOSPITAL":
		if finale_dlg_idx < get_finale_dialogue_lines().size():
			finale_timer = minf(finale_timer, 8.95)
		elif finale_timer >= 13.45:
			finale_phase = "TRUE_END_WATER"
			finale_timer = 0.0
			water_exit_modal_open = false
			AudioManager.stop_hospital_mad_bgm()
			AudioManager.play_water_step()
			state_changed.emit()
	elif finale_phase == "CORRIDOR_3D":
		if finale_timer >= 3.4 and finale_timer - delta < 3.4:
			AudioManager.play_battle_hit("shadow")
		elif finale_timer >= 6.0 and finale_timer - delta < 6.0:
			AudioManager.play_cardboard_fall()
		elif finale_timer >= 10.8:
			finale_phase = "CTRL00_ROOM"
			finale_timer = 0.0
			ctrl00_acc_buffer = ""
			ctrl00_pass_buffer = ""
			ctrl00_focus_field = 0
			ctrl00_login_error = ""
			state_changed.emit()
	elif finale_phase == "CTRL00_ROOM":
		# 全自动动画输入 lian / lian 并自动提交，不需要玩家手动操作
		var prev_t: float = finale_timer - delta
		var acc_times: Array[float] = [3.30, 3.48, 3.66, 3.84]
		var pwd_times: Array[float] = [4.25, 4.43, 4.61, 4.79]
		for i in range(4):
			if finale_timer >= acc_times[i] and prev_t < acc_times[i]:
				ctrl00_focus_field = 0
				ctrl00_acc_buffer = "lian".substr(0, i + 1)
				AudioManager.play_key_click()
				state_changed.emit()
		for i in range(4):
			if finale_timer >= pwd_times[i] and prev_t < pwd_times[i]:
				ctrl00_focus_field = 1
				ctrl00_pass_buffer = "lian".substr(0, i + 1)
				AudioManager.play_key_click()
				state_changed.emit()
		if finale_timer >= 5.20 and prev_t < 5.20:
			ctrl00_acc_buffer = "lian"
			ctrl00_pass_buffer = "lian"
			AudioManager.play_key_click()
			submit_ctrl00_login()
	elif finale_phase == "RED_TUI_PIP":
		if finale_timer >= 2.30 and finale_timer - delta < 2.30:
			AudioManager.play_ui_beep(960.0)
		elif finale_timer >= 4.03 and finale_timer - delta < 4.03:
			AudioManager.play_jumpscare()
		elif finale_timer >= 5.55:
			finale_phase = ""
			_rewind_to_day2_loop = true
			time_rewind_snow_active = true
			AudioManager.play_white_noise_rewind()
			time_rewind_snow_requested.emit()
			state_changed.emit()
	elif finale_phase == "NORMAL_END_FADE":
		if finale_timer >= 4.8:
			open_ending_credits()
	elif finale_phase == "TRUE_END_CARDBOARD":
		var prev_cb: float = finale_timer - delta
		if (finale_timer >= 0.35 and prev_cb < 0.35) or (finale_timer >= 1.12 and prev_cb < 1.12) or (finale_timer >= 1.85 and prev_cb < 1.85):
			AudioManager.play_cardboard_fall()
		if finale_timer >= 3.85:
			finale_phase = "TRUE_END_HOSPITAL"
			finale_dlg_idx = 0
			finale_timer = 0.0
			AudioManager.play_hospital_mad_bgm()
			state_changed.emit()

func _update_story_animatic(delta: float) -> void:
	if story_phase == "PIPE_MAD" or story_phase == "SHAKE_MAD" or story_phase == "SHADOW_CRAWL_MAD" or story_phase == "LIAN_CAUGHT_MAD":
		story_mad_timer -= delta
		if story_phase == "SHADOW_CRAWL_MAD" and story_mad_timer < 1.78:
			vent_covers.dislodge(story_room_id, false)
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

func _update_battle_animation(delta: float) -> void:
	if story_phase == "BATTLE" and not battle_anim_phase.is_empty():
		battle_anim_timer -= delta
		_apply_battle_hit()
		if battle_anim_timer <= 0.0:
			if battle_anim_phase == "BOT_ATK":
				_begin_battle_animation("SHADOW_ATK")
				AudioManager.play_ui_beep(320.0)
				battle_msg = "小黑俯身向小车扑来！"
			elif battle_anim_phase == "BOT_DEF":
				_begin_battle_animation("SHADOW_ATK")
				AudioManager.play_ui_beep(460.0)
				battle_msg = "小黑扑向小车的装甲！"
			elif battle_anim_phase == "SHADOW_ATK":
				battle_anim_phase = ""
				battle_round += 1
				if battle_round >= 4:
					battle_msg = "第 %d 回合 —— 【必杀技已充能！】快给它致命一击！" % battle_round
				else:
					battle_msg = "第 %d 回合，请选择小车的行动：" % battle_round
			elif battle_anim_phase == "ULT_FX":
				_begin_battle_animation("SHADOW_RETREAT")
				AudioManager.play_ui_beep(760.0)
				battle_msg = "必杀技命中！小黑受创仓皇撤离了战场！"
			elif battle_anim_phase == "SHADOW_RETREAT":
				battle_anim_phase = ""
				story_phase = "POST_BATTLE_DLG"
				story_dlg_idx = 0
				shadow_banned_room_id = lian_room_id
				_relocate_entity_away_from(lian_room_id)
			state_changed.emit()

func _update_lian_rescue(delta: float) -> void:
	if lian_active and lian_has_terminal and story_phase.is_empty() and not time_rewind_snow_active:
		_update_lian_route(delta)
		if lian_passage.to_room < 0 and lian_route.is_empty() and battery_closeup_timer <= 0.0:
			if lian_room_id == 6 and not lian_has_battery and robot_exhausted:
				lian_auto_action = "TO_BATTERY"
				lian_walking = true
				lian_pos = lian_pos.move_toward(CAM07_BATTERY_POS + Vector2(0.05, 0.0), delta * 0.22)
				lian_walk_phase += delta * 9.0
				lian_radar_norm = PipeMap.room_radar_position(lian_room_id, lian_pos)
				if lian_pos.distance_to(CAM07_BATTERY_POS + Vector2(0.05, 0.0)) <= 0.03:
					lian_auto_action = ""
					lian_walking = false
					lian_has_battery = true
					lian_chat.append({"player": false, "message": "拿到备用工业电池啦！快指引我回到小车所在的房间吧！"})
					_record_battery_pickup(6, "Lian")
			elif lian_has_battery and robot_exhausted and lian_room_id == robot_room_id:
				var target_p := Vector2(clampf(robot_pos.x + 0.07, 0.28, 0.74), clampf(robot_pos.y + 0.01, 0.44, 0.78))
				lian_auto_action = "TO_ROBOT"
				lian_walking = true
				lian_pos = lian_pos.move_toward(target_p, delta * 0.22)
				lian_walk_phase += delta * 9.0
				lian_radar_norm = PipeMap.room_radar_position(lian_room_id, lian_pos)
				if lian_pos.distance_to(target_p) <= 0.035:
					lian_auto_action = ""
					lian_walking = false
					start_battery_swap_animatic()
			else:
				lian_auto_action = ""

		# 若小黑进入 Lian 所在房间 -> 切至该房监控并触发小黑奔向 Lian（无吓人音效）
		if not entity_defeated and lian_passage.to_room < 0 and entity_state == "STAYING" and entity_room_id == lian_room_id and shadow_banned_room_id != lian_room_id:
			_stop_lian_route()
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
			entity_radar_norm = PipeMap.room_radar_position(entity_room_id, entity_room_pos)
		else:
			# 碰到 Lian 瞬间切入无声静止系 MAD 演出，随后定格冻结并弹出时间重塑
			story_phase = "LIAN_CAUGHT_MAD"
			story_mad_timer = 1.45
			state_changed.emit()

func _update_robot_movement(delta: float) -> void:
	if _robot_hint_cd > 0.0:
		_robot_hint_cd = maxf(0.0, _robot_hint_cd - delta)
	if robot_bubble_timer > 0.0:
		robot_bubble_timer = maxf(0.0, robot_bubble_timer - delta)
		if robot_bubble_timer <= 0.0:
			robot_bubble_type = ""

	_robot_is_moving_this_frame = false
	if not robot_powered or desk_power_phase != "ONLINE" or robot_minigame_active or screw_minigame_active or note_inspect_active or is_hard_locked_input():
		return
	if robot_passage.to_room >= 0:
		_update_robot_door_transition(delta)
		return

	var before_drive := robot_pos
	var can_player_drive: bool = (player_in_room and focused_monitor_id == robot_room_id)
	var move := Vector2.ZERO
	if can_player_drive:
		if Input.is_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_W):
			move.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_S):
			move.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_A):
			move.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_D):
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
		robot_radar_norm = PipeMap.room_radar_position(robot_room_id, robot_pos)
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
					robot_radar_norm = PipeMap.room_radar_position(robot_room_id, robot_pos)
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
	if next_inter.is_empty() and robot_room_id == 6 and not robot_took_battery:
		if robot_pos.distance_to(CAM07_BATTERY_POS) <= 0.17:
			next_inter = "cam07_battery"
	if next_inter.is_empty() and vent_covers.can_repair(current_day, robot_room_id):
		if robot_pos.distance_to(get_room_vent_pos(robot_room_id)) <= 0.24:
			next_inter = "vent_repair"
	if next_inter.is_empty() and day2_pipe_task_added and not lian_has_terminal:
		if robot_pos.distance_to(get_room_vent_pos(robot_room_id)) <= 0.24:
			next_inter = "room_pipe"
	var next_knock: bool = (not entity_defeated and entity_state == "STAYING" and entity_room_id == robot_room_id and robot_pos.distance_to(entity_room_pos) <= 0.19)
	if next_inter != robot_near_interactable or next_knock != robot_can_knock_entity:
		robot_near_interactable = next_inter
		robot_can_knock_entity = next_knock
		state_changed.emit()

	# 仅玩家主动操控时允许穿门切换房间（自动行走绝不离开当前房间）
	if not can_player_drive or move.length_squared() <= 0.001:
		return

	for neighbor: int in RoomPassage.FRAMES[robot_room_id]:
		if RoomPassage.exit_requested(robot_room_id, neighbor, robot_pos, move):
			_try_robot_door(neighbor)
			return
	if robot_room_id == 1 and move.y < 0.0 and robot_pos.y <= 0.38 and absf(robot_pos.x - 0.5) <= 0.1:
		_try_robot_door(-1)
		return
	if current_day == 1 and delta > 0.0 and robot_pos.is_equal_approx(before_drive) and _robot_hint_cd <= 0.0:
		_robot_hint_cd = 2.0
		toast_requested.emit("小车抵到墙边了。沿墙找可通行的门。")

func _resolve_robot_entity_collision() -> void:
	if entity_defeated or entity_state != "STAYING" or entity_room_id != robot_room_id or robot_passage.to_room >= 0:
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
		entity_radar_norm = PipeMap.room_radar_position(entity_room_id, entity_room_pos)
		robot_radar_norm = PipeMap.room_radar_position(robot_room_id, robot_pos)
	else:
		# 小车不动时，小黑顶走小车，且小车头顶冒出被顶的气泡表情
		robot_pos.x = clampf(robot_pos.x - n.x * pen * 0.96, 0.17, 0.83)
		robot_pos.y = clampf(robot_pos.y - n.y * pen * 0.96, 0.35, 0.85)
		entity_room_pos.x = clampf(entity_room_pos.x + n.x * pen * 0.04, 0.18, 0.82)
		entity_room_pos.y = clampf(entity_room_pos.y + n.y * pen * 0.04, 0.35, 0.84)
		robot_radar_norm = PipeMap.room_radar_position(robot_room_id, robot_pos)
		entity_radar_norm = PipeMap.room_radar_position(entity_room_id, entity_room_pos)
		if robot_powered and (robot_bubble_type != "PUSHED" or robot_bubble_timer < 0.8):
			robot_bubble_type = "PUSHED"
			robot_bubble_timer = 2.6

func _process(delta: float) -> void:
	_update_day2_story(delta)
	if is_world_frozen():
		return
	vent_covers.tick(delta)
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
	if current_day == 1 and not jumpscare_used_this_run and desk_power_phase == "ONLINE" and player_in_room and focused_monitor_id == -1 and not notebook_focused and not day_cutscene_active and not desk_intro_pending:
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

		if current_day >= 2: entity_state_timer -= delta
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
		entity_radar_norm = PipeMap.room_radar_position(entity_room_id, entity_room_pos)



		if entity_forced_departure or (current_day >= 2 and entity_state_timer <= 0.0):
			_send_entity_away(entity_forced_departure)
	elif entity_state == "IN_PIPE":
		_update_entity_pipe_trip(delta)
	_resolve_robot_entity_collision()

func _update_entity_pipe_trip(delta: float) -> void:
	var previous := entity_pipe_progress
	entity_pipe_progress = minf(1.0, entity_pipe_progress + delta / PIPE_TRAVEL_DURATION)
	entity_walk_phase += delta * 12.0
	if previous < ENTITY_PIPE_ENTRY_END * 0.40 and entity_pipe_progress >= ENTITY_PIPE_ENTRY_END * 0.40:
		vent_covers.dislodge(entity_room_id, true)
	if previous < ENTITY_PIPE_EXIT_START and entity_pipe_progress >= ENTITY_PIPE_EXIT_START:
		vent_covers.dislodge(entity_target_room_id, false)
	if entity_pipe_progress < ENTITY_PIPE_ENTRY_END:
		var origin := PipeMap.room_radar_position(entity_room_id, entity_room_pos)
		entity_radar_norm = origin.lerp(get_entity_pipe_radar_point(0.0), entity_pipe_progress / ENTITY_PIPE_ENTRY_END)
		return
	if entity_pipe_progress < ENTITY_PIPE_EXIT_START:
		var t := inverse_lerp(ENTITY_PIPE_ENTRY_END, ENTITY_PIPE_EXIT_START, entity_pipe_progress)
		entity_radar_norm = get_entity_pipe_radar_point(t)
		return
	var exit_pos := get_entity_pipe_exit_pos(entity_target_room_id)
	var exit_radar := PipeMap.room_radar_position(entity_target_room_id, exit_pos)
	var exit_progress := inverse_lerp(ENTITY_PIPE_EXIT_START, 1.0, entity_pipe_progress)
	entity_radar_norm = get_entity_pipe_radar_point(1.0).lerp(exit_radar, exit_progress)
	if entity_pipe_progress >= 1.0:
		entity_room_id = entity_target_room_id
		entity_state = "STAYING"
		entity_state_timer = STAY_DURATIONS[_rng.randi() % STAY_DURATIONS.size()]
		entity_flee_threshold = 3 if _rng.randf() < 0.5 else 5
		entity_knock_count = 0
		entity_flee_timer = 0.0
		entity_behavior = "IDLE_STARE" if _rng.randf() < 0.55 else "WANDER"
		entity_behavior_timer = _rng.randf_range(3.0, 6.5)
		entity_room_pos = exit_pos
		entity_room_target = Vector2(_rng.randf_range(0.28, 0.72), _rng.randf_range(0.30, 0.74))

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

func is_monitor_text_surface(mon_id: int) -> bool:
	return mon_id == 5 or mon_id == 8 or (mon_id == 4 and desk_power_phase == "ONLINE" and (desktop_memo_open or (lian_has_terminal and lian_call_open)))

func is_monitor_text_input(mon_id: int) -> bool:
	return is_monitor_text_surface(mon_id) and keyboard_navigation_monitor != mon_id

func set_keyboard_navigation(mon_id: int) -> void:
	if keyboard_navigation_monitor == mon_id:
		return
	keyboard_navigation_monitor = mon_id
	state_changed.emit()

func terminal_accepts_history(mon_id: int) -> bool:
	if not is_monitor_text_input(mon_id) or is_hard_locked_input():
		return false
	return (mon_id == 5 and desk_power_phase in ["BOOTING", "ONLINE"]) or (mon_id == 8 and laptop_unlocked)

func recall_terminal_command(mon_id: int, step: int) -> bool:
	if not terminal_accepts_history(mon_id):
		return false
	if mon_id == 5:
		set_input_buffer(_m06_history.recall(step, input_buffer))
	else:
		set_laptop_cmd_buffer(_lt09_history.recall(step, laptop_cmd_buffer))
	return true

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
		_lt09_history.reset()
		laptop_pass_buffer = ""
		laptop_login_error = ""
		AudioManager.play_ui_beep(760.0)
		if danmaku_won and not lv3_red_door_unlocked:
			toast_requested.emit("whoami 验证通过，正在初始化黑客权限终端...")
			start_lt09_hacker_tui()
		else:
			toast_requested.emit("whoami 验证通过。")
			if not danmaku_won and not lv3_red_door_unlocked:
				push_laptop_term("[INFO] 暂未检测到可同步的便携终端升级请求（需先完成地下室救援）。")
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
	_lt09_history.finish_edit()
	match cmd_str.to_lower():
		"help":
			_lt09_history.remember(cmd_str)
			push_laptop_term("可用指令：upgrade · 查看现有升级项")
		"upgrade":
			_lt09_history.remember(cmd_str)
			if lv3_red_door_unlocked:
				push_laptop_term("终端已升级。")
			elif not danmaku_won:
				push_laptop_term("ERR  当前无法升级：需先完成地下室救援并恢复小车联机。")
			else:
				start_lt09_hacker_tui()
		_:
			push_laptop_term("ERR  未知指令。输入 help 查看；例如：upgrade。")
	state_changed.emit()

func set_ambient_mode(mode: String) -> void:
	var next_mode: String = "glow" if mode == "glow" else "dim"
	ambient_mode = next_mode
	ambient_mode_changed.emit(ambient_mode)
	state_changed.emit()

func execute_command(raw_cmd: String = "") -> void:
	var cmd_str: String = (raw_cmd if raw_cmd != "" else input_buffer).strip_edges()
	if raw_cmd.is_empty():
		input_buffer = ""
	if cmd_str.is_empty():
		state_changed.emit()
		return
	push_term("> " + cmd_str)
	var parts := cmd_str.to_lower().replace("\t", " ").split(" ", false)
	var cmd := parts[0]
	var args := parts.slice(1)
	# 隐藏指令：day red（直接跳转至可用 lian 账户登录 M-06 的第 2 天轮回进度）
	if (parts.size() == 2 and cmd == "day" and args[0] == "red") or (parts.size() == 1 and cmd == "dayred"):
		finale_phase = ""
		finale_timer = 0.0
		story_phase = ""
		day_cutscene_active = false
		day_tasks_done[1] = true
		current_day = 2
		day_tasks_done[2] = false
		day2_loop_unlocked = true
		m06_account_unlocked = true
		m06_red_terminal = false
		m06_acc_buffer = ""
		m06_pass_buffer = ""
		m06_login_error = ""
		m06_focus_field = 0
		day2_warning_modal_open = false
		day2_clockout_clicked = false
		day2_radar_task_added = false
		day2_radar_modal_open = false
		pipe_mode_active = false
		lian_active = false
		_stop_lian_route()
		lian_has_terminal = false
		lian_call_open = false
		lian_call_reopen_timer = 0.0
		lian_call_angry = false
		lian_cmd_buffer = ""
		desktop_lian_input_active = false
		sneak_attack_stage = 0
		sneak_attack_timer = 0.0
		lt09_tui_active = false
		lt09_upgrade_modal_open = false
		battery_closeup_timer = 0.0
		battery_closeup_room_id = -1
		robot_passage.reset()
		desk_power_phase = "M06_LOGIN"
		AudioManager.play_ui_beep(880.0)
		push_term("[OVERRIDE] JUMPED TO DAY 2 LOOP -> M-06 LIAN LOGIN READY")
		toast_requested.emit("已跳转至可用 lian 账户登录的进度（M-06 已唤醒）")
		focus_monitor_requested.emit(5)
		state_changed.emit()
		return
	# 隐藏指令：day 2（直接跳过第一天进入第二天）
	if (parts.size() == 2 and cmd == "day" and args[0] == "2") or (parts.size() == 1 and cmd == "day2"):
		day_cutscene_active = false
		day_tasks_done[1] = true
		current_day = 2
		day_tasks_done[2] = false
		day2_warning_modal_open = false
		day2_clockout_clicked = false
		day2_radar_task_added = false
		day2_radar_modal_open = false
		robot_passage.reset()
		entity_state_timer = STAY_DURATIONS[_rng.randi() % STAY_DURATIONS.size()]
		desk_power_phase = "ONLINE"
		AudioManager.play_ui_beep(880.0)
		push_term("[OVERRIDE] SKIPPED DAY 1 -> DAY 2 (%s) ONLINE" % get_ingame_date_str("."))
		toast_requested.emit("已跳过第 1 天，直接进入第 2 天（%s）" % get_ingame_date_str("."))
		state_changed.emit()
		return
	var usage := CommandRules.usage_for(cmd)
	_m06_history.finish_edit()
	if usage.is_empty() or not CommandRules.accepts_arguments(cmd, args):
		var error := CommandRules.correction(cmd, usage)
		push_term("ERR  " + error)
		AudioManager.play_ui_beep(320.0)
		toast_requested.emit(error)
		state_changed.emit()
		return
	var arg := args[0] if not args.is_empty() else ""
	# Never retain login input, hidden overrides, or privileged story commands.
	if cmd != "elypsycongroo":
		_m06_history.remember(cmd_str)
	AudioManager.play_ui_beep(720.0)
	match cmd:
		"help":
			push_term("help | check/selfcheck/diag | status | clear")
			push_term("wol bot | bot/rover on/off/eject/dock")
			push_term("halt/poweroff/shutdown [bot] | open/focus 1-9")
			push_term("light dim/glow | flicker | rack | pump | exit/back")
			if m06_red_terminal:
				push_term("[OVERRIDE] elypsycongroo")
		"elypsycongroo":
			if m06_red_terminal:
				push_term("EXECUTING ELYPSYCONGROO... COLLAPSING STAGE...")
				trigger_true_ending_cardboard()
				return
			push_term("ERR  权限不足（需以 lian 身份登录红色终端）")
		"check", "selfcheck", "diag":
			push_term("SELF-CHECK [DAY %d // %s]: 8 DISPLAYS + RADAR + CCTV OK" % [current_day, get_ingame_date_str(".")])
			complete_current_day_selfcheck()
			toast_requested.emit("第 %d 天设备自检完成，请查看 M-05 工作清单" % current_day)
		"wol":
			boot_robot()
		"bot", "rover":
			match arg:
				"on", "up", "boot": boot_robot()
				"off", "down", "halt": shutdown_robot()
				"eject": eject_robot_terminal()
				"dock": dock_robot_terminal()
		"halt", "poweroff", "shutdown":
			if args.is_empty():
				shutdown_desk_monitors()
				return
			shutdown_robot()
		"status":
			var ent_txt: String = "PIPE" if entity_state == "IN_PIPE" else str(Config.monitor_specs[entity_room_id].cam_code)
			push_term("ENTITY: %s | BOT: %s@%s | LT-09: %s" % [ent_txt, "ON" if robot_powered else "OFF", str(Config.monitor_specs[robot_room_id].cam_code), "OPEN" if laptop_unlocked else "LOCK"])
			toast_requested.emit("系统诊断完成")
		"clear":
			terminal_lines.clear()
			push_term("TERMINAL BUFFER CLEARED.")
			toast_requested.emit("已清空终端输出")
		"open", "focus":
			var idx := arg.to_int() - 1
			push_term("SWITCHING CAMERA -> %s" % str(Config.monitor_specs[idx].code))
			focus_monitor_requested.emit(idx)
		"light":
			set_ambient_mode(arg)
			push_term("ROOM AMBIENCE -> %s" % arg.to_upper())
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

	state_changed.emit()
