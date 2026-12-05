extends Node3D

## 主场景总控：协调 2.5D 纸片房间、9 块高清屏、桌面存档日记本，并将鼠标与键盘输入流拆分为独立控制器

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var room_builder: RoomBuilder = $RoomBuilder
@onready var save_notebook: SaveNotebook3D = $SaveNotebook3D
@onready var monitor_rig: MonitorRig = $MonitorRig
@onready var cam: CameraController = $Camera3D
@onready var post_rect: ColorRect = $PostProcessLayer/PostProcessRect
@onready var hud: HudLayer = $HudLayer

var _glitch_pulse: float = 0.0
var _monitor_readability: float = 0.0
var finale_stage: Finale3DStage
var _last_finale_phase: String = ""
var _ctrl00_whip_done: bool = false
var _ctrl00_m06_woke: bool = false

const INTRO_NOTEBOOK := -1
const DESK_INTRO_SCREENS: Array[int] = [4, 2, INTRO_NOTEBOOK]
const DESK_INTRO_TITLES: Array[String] = ["01 / 03   M-05 · 工作台", "02 / 03   M-03 · 建筑雷达", "03 / 03   桌边 · 值班日记"]
const DESK_INTRO_COPY: Array[String] = [
	"点击右上角「工作清单」，或按 F2 展开。桌面的《备忘录.txt》可以查指令，例如 check 用于设备自检。",
	"雷达上的轮廓是房间和通道。启动巡检小车后，绿色标记会显示它的位置。",
	"这本日记可以存档。坐在桌前时点击它，选左页的槽位保存或读取进度。右页可以写下线索。"
]
var _intro_step: int = -1
var _intro_returning: bool = false
var _intro_preparing: bool = false
var _intro_root: Control
var _intro_panel: PanelContainer
var _intro_title: Label
var _intro_copy: Label
var _intro_next: Button

func _ready() -> void:
	room_builder.setup(world_env)
	monitor_rig.setup()
	finale_stage = Finale3DStage.new()
	finale_stage.name = "Finale3DStage"
	add_child(finale_stage)
	finale_stage.setup(world_env, cam)

	_setup_input_controllers()

	cam.mode_changed.connect(_on_camera_mode_changed)
	cam.glitch_triggered.connect(_on_glitch_triggered)

	hud.start_pressed.connect(cam.walk_in_and_sit)
	hud.back_pressed.connect(cam.unfocus_to_seated)
	hud.menu_pressed.connect(cam.stand_up_to_menu)
	hud.monitor_chip_pressed.connect(_on_focus_requested)
	hud.prev_monitor_pressed.connect(_cycle_monitor.bind(-1))
	hud.next_monitor_pressed.connect(_cycle_monitor.bind(1))

	GameState.focus_monitor_requested.connect(_on_focus_requested)
	GameState.unfocus_requested.connect(cam.unfocus_to_seated)
	GameState.jumpscare_started.connect(_on_glitch_triggered.bind(1.0))
	GameState.return_to_menu_immediate_requested.connect(func():
		room_builder.reset_cardboard_props()
		cam.snap_to_menu_instant()
	)
	GameState.cardboard_collapse_requested.connect(func():
		room_builder.set_chair_visible(true)
		cam.pull_back_cardboard_stage()
		room_builder.trigger_cardboard_collapse()
	)
	# 将全部 9 块显示器、桌面笔记本与 3D 键盘纳入第一波弹丸论破纸板多米诺倒塌
	for mi_idx in range(monitor_rig.anchors.size()):
		room_builder.register_external_cardboard_node(monitor_rig.anchors[mi_idx], 1, 0.30, 0.32 + float(mi_idx) * 0.08, -1.0)
	room_builder.register_external_cardboard_node(save_notebook, 1, 0.14, 0.26, -1.0)
	for ch in get_children():
		if ch is Keyboard3D:
			room_builder.register_external_cardboard_node(ch as Node3D, 1, 0.12, 0.22, -1.0)

	_build_desk_intro()
	GameState.desk_intro_requested.connect(_prepare_desk_intro)
	_on_camera_mode_changed(cam.mode, -1)

func _setup_input_controllers() -> void:
	var pointer_input := PointerInputController.new()
	pointer_input.name = "PointerInputController"
	add_child(pointer_input)
	pointer_input.setup(cam, monitor_rig, save_notebook, hud)
	pointer_input.focus_monitor_requested.connect(_on_focus_requested)
	pointer_input.focus_notebook_requested.connect(cam.focus_notebook.bind(save_notebook))
	pointer_input.unfocus_requested.connect(cam.unfocus_to_seated)
	pointer_input.back_requested.connect(_perform_back_action)

	var keyboard_input := KeyboardInputController.new()
	keyboard_input.name = "KeyboardInputController"
	add_child(keyboard_input)
	keyboard_input.setup(cam, hud, monitor_rig)
	keyboard_input.start_game_requested.connect(cam.walk_in_and_sit)
	keyboard_input.focus_monitor_requested.connect(_on_focus_requested)
	keyboard_input.focus_seated_requested.connect(cam.unfocus_to_seated)
	keyboard_input.cycle_monitor_requested.connect(_cycle_monitor)
	keyboard_input.back_requested.connect(_perform_back_action)

func _cycle_monitor(step: int) -> void:
	var cur: int = GameState.focused_monitor_id if GameState.focused_monitor_id >= 0 else 0
	var next_id: int = posmod(cur + step, Config.monitor_specs.size())
	_on_focus_requested(next_id)

func _on_camera_mode_changed(new_mode: String, mon_id: int) -> void:
	room_builder.set_chair_visible(new_mode == "MENU_OVERVIEW" or new_mode == "STAND_UP" or new_mode == "CTRL00_WALK_IN")
	GameState.player_in_room = (new_mode == "SEATED" or new_mode == "FOCUS_MONITOR" or new_mode == "FOCUS_NOTEBOOK")
	if new_mode != "FOCUS_MONITOR" or GameState.keyboard_navigation_monitor != mon_id:
		GameState.set_keyboard_navigation(-1)
	if new_mode != "FOCUS_MONITOR":
		monitor_rig.reset_all_zooms()
	hud.sync_mode(new_mode, mon_id)
	if new_mode == "FOCUS_NOTEBOOK" and not GameState.notebook_storage_notice.is_empty():
		GameState.toast_timed_requested.emit(GameState.notebook_storage_notice, 5.0)

func _on_focus_requested(mon_id: int) -> void:
	if mon_id >= 0 and mon_id < Config.monitor_specs.size():
		if GameState.focused_monitor_id >= 0 and GameState.focused_monitor_id != mon_id:
			monitor_rig.reset_monitor_zoom(GameState.focused_monitor_id)
		cam.focus_monitor(Config.monitor_specs[mon_id], monitor_rig.anchors[mon_id])

func _on_glitch_triggered(intensity: float) -> void:
	_glitch_pulse = maxf(_glitch_pulse, intensity)

func _perform_back_action() -> void:
	if hud.is_settings_open():
		hud.close_settings()
		return
	if hud.is_cmd_focused():
		hud.cmd_input.release_focus()
	if cam.is_transitioning():
		return
	if cam.mode == "FOCUS_MONITOR" or cam.mode == "FOCUS_NOTEBOOK":
		cam.unfocus_to_seated()
	elif cam.mode == "SEATED":
		cam.stand_up_to_menu()

func _process(delta: float) -> void:
	var fp: String = GameState.finale_phase
	if fp != _last_finale_phase:
		_last_finale_phase = fp
		if post_rect != null:
			post_rect.visible = (fp != "TRUE_END_WATER")
		if fp == "CTRL00_ROOM":
			_ctrl00_whip_done = false
			_ctrl00_m06_woke = false
			room_builder.set_ctrl00_finale_lighting("DARK_ENTRY")
			cam.walk_in_to_ctrl00_m06(Config.monitor_specs[5], monitor_rig.anchors[5])
		elif fp == "RED_TUI_PIP":
			room_builder.set_ctrl00_finale_lighting("M06_RED")
		else:
			room_builder.set_ctrl00_finale_lighting("NORMAL")
	if fp == "CTRL00_ROOM" and GameState.finale_timer >= Config.CTRL00_M06_WAKE and not _ctrl00_m06_woke:
		_ctrl00_m06_woke = true
		AudioManager.play_key_click()
		GameState.state_changed.emit()
	if fp == "CTRL00_ROOM":
		room_builder.update_ctrl00_approach_light(GameState.finale_timer)
	if fp == "RED_TUI_PIP" and GameState.finale_timer >= 3.45 and not _ctrl00_whip_done:
		_ctrl00_whip_done = true
		room_builder.set_ctrl00_finale_lighting("DOOR_SHADOW_BLOCK")
		AudioManager.play_walk_whoosh(true)
		cam.whip_turn_back_jumpscare()
	_update_desk_intro()
	var smat := post_rect.material as ShaderMaterial
	if smat != null:
		if GameState.reduced_effects:
			_glitch_pulse = 0.0
			smat.set_shader_parameter("glitch_pulse", 0.0)
		elif _glitch_pulse > 0.0:
			_glitch_pulse = maxf(0.0, _glitch_pulse - delta * 7.2)
			smat.set_shader_parameter("glitch_pulse", _glitch_pulse)
		var readable := 1.0 if cam.mode == "FOCUS_MONITOR" else 0.0
		_monitor_readability = move_toward(_monitor_readability, readable, delta * 5.0)
		smat.set_shader_parameter("monitor_readability", _monitor_readability)

func _build_desk_intro() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 25
	add_child(layer)
	_intro_root = Control.new()
	_intro_root.name = "DeskIntro"
	layer.add_child(_intro_root)
	_intro_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_intro_root.mouse_force_pass_scroll_events = false
	_intro_root.hide()

	_intro_panel = PanelContainer.new()
	_intro_root.add_child(_intro_panel)
	_intro_panel.set_anchor(SIDE_LEFT, 0.23)
	_intro_panel.set_anchor(SIDE_RIGHT, 0.77)
	_intro_panel.set_anchor(SIDE_TOP, 1.0)
	_intro_panel.set_anchor(SIDE_BOTTOM, 1.0)
	_intro_panel.offset_left = 0
	_intro_panel.offset_right = 0
	_intro_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_intro_panel.offset_top = -142
	_intro_panel.offset_bottom = -22

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.055, 0.043, 0.97)
	style.border_color = Color(0.34, 0.56, 0.40)
	style.set_border_width_all(1)
	style.set_content_margin_all(14)
	_intro_panel.add_theme_stylebox_override("panel", style)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	_intro_panel.add_child(content)
	_intro_title = Label.new()
	_intro_title.add_theme_color_override("font_color", Color(0.67, 0.89, 0.70))
	_intro_title.add_theme_font_size_override("font_size", 21)
	content.add_child(_intro_title)
	_intro_copy = Label.new()
	_intro_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_copy.add_theme_font_size_override("font_size", 22)
	content.add_child(_intro_copy)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	content.add_child(buttons)
	var skip := Button.new()
	skip.text = "跳过（Esc）"
	skip.pressed.connect(_finish_desk_intro)
	buttons.add_child(skip)
	_intro_next = Button.new()
	_intro_next.pressed.connect(_advance_desk_intro)
	buttons.add_child(_intro_next)

func _update_desk_intro() -> void:
	if _intro_returning:
		if not cam.is_transitioning():
			_intro_returning = false
			_intro_step = -1
			_intro_root.hide()
			hud.show()
		return
	if _intro_step >= 0:
		if not cam.is_transitioning() and not _intro_panel.visible:
			_intro_panel.show()
			if _intro_step == 0:
				monitor_rig.screen_uis[DESK_INTRO_SCREENS[0]].set_checklist_intro_preview(true)
		return
	if not GameState.desk_intro_pending or GameState.desk_intro_seen or GameState.current_day != 1:
		return
	if not _intro_preparing and GameState.player_in_room:
		_prepare_desk_intro()
		return
	if not _intro_preparing or GameState.desk_power_phase != "ONLINE":
		return
	if cam.mode != "SEATED" or cam.is_transitioning():
		return
	_intro_preparing = false
	hud.hide()
	_show_desk_intro_step(0)

func _prepare_desk_intro() -> void:
	if _intro_preparing or _intro_step >= 0:
		return
	_intro_preparing = true
	_intro_root.show()
	_intro_panel.hide()
	if hud.is_cmd_focused():
		hud.cmd_input.release_focus()
	cam.unfocus_to_seated()

func _show_desk_intro_step(step: int) -> void:
	if _intro_step == 0:
		monitor_rig.screen_uis[DESK_INTRO_SCREENS[0]].set_checklist_intro_preview(false)
	_intro_step = step
	_intro_panel.hide()
	_intro_title.text = DESK_INTRO_TITLES[step]
	_intro_copy.text = DESK_INTRO_COPY[step]
	_intro_next.text = "继续（Enter）" if step < DESK_INTRO_SCREENS.size() - 1 else "完成（Enter）"
	if DESK_INTRO_SCREENS[step] == INTRO_NOTEBOOK:
		cam.focus_notebook(save_notebook)
	else:
		_on_focus_requested(DESK_INTRO_SCREENS[step])

func _advance_desk_intro() -> void:
	if _intro_step < 0 or _intro_returning or cam.is_transitioning():
		return
	if _intro_step + 1 < DESK_INTRO_SCREENS.size():
		_show_desk_intro_step(_intro_step + 1)
	else:
		_finish_desk_intro()

func _finish_desk_intro() -> void:
	if _intro_step < 0 or _intro_returning:
		return
	monitor_rig.screen_uis[DESK_INTRO_SCREENS[0]].set_checklist_intro_preview(false)
	GameState.desk_intro_seen = true
	GameState.desk_intro_pending = false
	_intro_returning = true
	_intro_panel.hide()
	cam.unfocus_to_seated()

func _input(event: InputEvent) -> void:
	if _intro_preparing or _intro_returning or (_intro_step >= 0 and not _intro_panel.visible):
		# Drop early input instead of replaying it after the camera arrives.
		get_viewport().set_input_as_handled()
		return
	if _intro_step < 0 or not (event is InputEventKey):
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		_finish_desk_intro()
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_SPACE:
		_advance_desk_intro()

