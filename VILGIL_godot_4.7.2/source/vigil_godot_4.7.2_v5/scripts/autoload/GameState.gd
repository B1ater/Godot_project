extends Node

## 全局响应式状态：八屏跨屏屏保/关机(halt)/M-06登录/分批自检、黑色瘦高怪物 AI、M-05 桌面(备忘录.txt+只读实体档案)、桌面存档日记本(10页×5槽+持久化)

signal state_changed
signal toast_requested(message: String)
signal focus_monitor_requested(monitor_id: int)
signal focus_notebook_requested
signal unfocus_requested
signal ambient_mode_changed(mode: String)
signal key_flashed(key_name: String)
signal jumpscare_started
signal day_cutscene_requested(from_day: int, to_day: int)
signal return_to_menu_immediate_requested

const SAVE_FILE_PATH := "user://vigil_saves.json"
const M06_PASS := "angelkawaii"
const LAPTOP_USER := "whoami"
const LAPTOP_PASS := "2147483648"

const NOTEBOOK_PAGES: int = 10
const SLOTS_PER_PAGE: int = 5
const TOTAL_SAVE_SLOTS: int = 50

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
	5: 0.0,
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
var day_cutscene_from: int = 1
var day_cutscene_to: int = 2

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
var sanity_value: int = 84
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
var jumpscare_room_id: int = -1
var _jumpscare_check_acc: float = 0.0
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
	var notes_copy: Array[String] = []
	for note_p: String in notebook_notes:
		notes_copy.append(note_p)
	var snap := {
		"desk_power_phase": desk_power_phase,
		"ambient_mode": ambient_mode,
		"flicker_enabled": flicker_enabled,
		"laptop_unlocked": laptop_unlocked,
		"entity_room_id": entity_room_id,
		"desktop_memo_user_text": desktop_memo_user_text,
		"notebook_notes": notes_copy,
		"current_day": current_day,
		"day_tasks_done": day_tasks_done.duplicate(),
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

func can_clock_out_today() -> bool:
	# 暂时仅第 1 天允许打卡下班；第 2 天即使完成工作清单也不弹出打卡下班按钮
	return current_day == 1 and is_current_day_selfcheck_done()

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
	day_cutscene_active = true
	day_cutscene_from = current_day
	day_cutscene_to = current_day + 1
	AudioManager.play_ui_beep(580.0)
	day_cutscene_requested.emit(day_cutscene_from, day_cutscene_to)
	state_changed.emit()

func finish_day_cutscene() -> void:
	day_cutscene_active = false
	if day_cutscene_to == 2:
		current_day = 2
		day_tasks_done[2] = false
	else:
		# 第 2 天打卡下班滑向 "..." 后重置第 2 天任务并返回主菜单
		current_day = 2
		day_tasks_done[2] = false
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

func _process(delta: float) -> void:
	if desk_power_phase == "SCREENSAVER":
		if player_in_room:
			_screensaver_idle_sec += delta
			if _screensaver_idle_sec >= 12.0:
				_screensaver_idle_sec = 0.0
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
		if jumpscare_timer <= 0.0:
			jumpscare_room_id = -1

	if entity_state == "STAYING":
		entity_state_timer -= delta
		entity_behavior_timer -= delta
		if entity_behavior_timer <= 0.0:
			if entity_behavior == "IDLE_STARE":
				entity_behavior = "WANDER"
				entity_behavior_timer = _rng.randf_range(3.2, 6.8)
				entity_room_target = Vector2(_rng.randf_range(0.28, 0.72), _rng.randf_range(0.28, 0.74))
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

		if desk_power_phase == "ONLINE" and player_in_room and not jumpscare_used_this_run and jumpscare_timer <= 0.0:
			_jumpscare_check_acc += delta
			if _jumpscare_check_acc >= 1.0:
				_jumpscare_check_acc = 0.0
				var prob: float = 0.032 if focused_monitor_id == entity_room_id else 0.006
				if _rng.randf() < prob:
					_trigger_jumpscare()

		if entity_state_timer <= 0.0:
			var neighbors: Array = PIPE_GRAPH[entity_room_id] as Array
			entity_target_room_id = int(neighbors[_rng.randi() % neighbors.size()])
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
			entity_behavior = "IDLE_STARE" if _rng.randf() < 0.55 else "WANDER"
			entity_behavior_timer = _rng.randf_range(3.0, 6.5)
			entity_room_pos = Vector2(_rng.randf_range(0.34, 0.66), _rng.randf_range(0.34, 0.64))
			entity_room_target = Vector2(_rng.randf_range(0.28, 0.72), _rng.randf_range(0.30, 0.74))
			entity_radar_norm = _compute_room_radar_pos(entity_room_id, entity_room_pos)

func _trigger_jumpscare() -> void:
	jumpscare_used_this_run = true
	jumpscare_timer = 1.15
	jumpscare_room_id = entity_room_id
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
			push_term("CMDS: help | check | status | open 1-9 | light dim/glow | flicker | halt | clear | exit")
			toast_requested.emit("已列出全部可用指令")
		"check", "selfcheck", "diag":
			push_term("SELF-CHECK [DAY %d // %s]: 8 DISPLAYS + RADAR + CCTV OK" % [current_day, get_ingame_date_str(".")])
			complete_current_day_selfcheck()
			toast_requested.emit("第 %d 天设备自检完成，请查看 M-05 工作清单" % current_day)
		"halt", "poweroff", "shutdown":
			push_term("HALTING DESK ARRAY [8 UNITS]...")
			shutdown_desk_monitors()
			return
		"status":
			var ent_txt: String = "PIPE" if entity_state == "IN_PIPE" else str(Config.monitor_specs[entity_room_id].cam_code)
			push_term("CCTV: 5 OK | ENTITY: %s | LT-09: %s" % [ent_txt, "UNLOCKED" if laptop_unlocked else "LOCKED"])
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
