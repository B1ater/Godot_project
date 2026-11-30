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

func _ready() -> void:
	room_builder.setup(world_env)
	monitor_rig.setup()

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
	GameState.return_to_menu_immediate_requested.connect(cam.snap_to_menu_instant)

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
	keyboard_input.setup(cam, hud)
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
	room_builder.set_chair_visible(new_mode == "MENU_OVERVIEW" or new_mode == "STAND_UP")
	GameState.player_in_room = (new_mode == "SEATED" or new_mode == "FOCUS_MONITOR" or new_mode == "FOCUS_NOTEBOOK")
	if new_mode != "FOCUS_MONITOR":
		monitor_rig.reset_all_zooms()
	hud.sync_mode(new_mode, mon_id)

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
	if _glitch_pulse > 0.0:
		_glitch_pulse = maxf(0.0, _glitch_pulse - delta * 7.2)
		var smat := post_rect.material as ShaderMaterial
		if smat != null:
			smat.set_shader_parameter("glitch_pulse", _glitch_pulse)
