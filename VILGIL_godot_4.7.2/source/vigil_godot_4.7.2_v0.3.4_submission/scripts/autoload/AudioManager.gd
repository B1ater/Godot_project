extends Node

## 全局音频管理：机械键盘敲击、UI 提示音、机房电流/风扇无缝循环底噪与突脸惊吓音效

signal mute_changed(muted: bool)
signal mix_changed(bus_name: StringName, value: float)

const BUS_ENV: StringName = &"VigilEnvironment"
const BUS_SFX: StringName = &"VigilEffects"
const BUS_MUSIC: StringName = &"VigilMusic"
const MIX_BUSES: Array[StringName] = [BUS_ENV, BUS_SFX, BUS_MUSIC]
const MIX_SETTINGS_PATH := "user://vigil_mix.cfg"

var _mix_levels: Dictionary = {}
var _mix_save_timer: Timer
var _mix_dirty := false

var sound_muted: bool = false
const BATTLE_SOUNDS := {
	"shadow": preload("res://assets/audio/battle_shadow_hit.wav"),
	"rover": preload("res://assets/audio/battle_rover_hit.wav"),
	"guard": preload("res://assets/audio/battle_guard.wav"),
	"overload": preload("res://assets/audio/battle_overload.wav"),
}

var _key_streams: Array[AudioStream] = []
var _beep_low: AudioStream
var _beep_mid: AudioStream
var _beep_high: AudioStream
var _ambient_stream: AudioStream
var _jumpscare_stream: AudioStream
var _walk_forward_stream: AudioStream
var _walk_back_stream: AudioStream
var _white_noise_stream: AudioStream
var _item_get_stream: AudioStream
var _danmaku_absorb_stream: AudioStream
var _danmaku_hit_stream: AudioStream
var _cleave_slash_stream: AudioStream
var _tui_boot_stream: AudioStream
var _danmaku_bgm_stream: AudioStream

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _pipe_latch_stream: AudioStreamWAV
var _pipe_verified_stream: AudioStreamWAV
var _ambient_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _hospital_player: AudioStreamPlayer
var _vent_wind: AudioStreamPlayer
var _vent_knock: AudioStreamPlayer
var _vent_gain := 0.0
var _vent_next_knock := 0.75
var _vent_was_sealing := false
var _vent_rng := RandomNumberGenerator.new()

func _ready() -> void:
	_setup_mix()
	for i in range(4):
		var path: String = "res://assets/audio/key_click_%d.wav" % i
		if ResourceLoader.exists(path):
			_key_streams.append(load(path) as AudioStream)

	_beep_low = _load_stream("res://assets/audio/ui_beep_low.wav")
	_beep_mid = _load_stream("res://assets/audio/ui_beep_mid.wav")
	_beep_high = _load_stream("res://assets/audio/ui_beep_high.wav")
	_ambient_stream = _load_stream("res://assets/audio/room_ambient_hum.wav")
	_jumpscare_stream = _load_stream("res://assets/audio/jumpscare_sting.wav")
	_walk_forward_stream = _load_stream("res://assets/audio/walk_forward_whoosh.wav")
	_walk_back_stream = _load_stream("res://assets/audio/walk_back_whoosh.wav")
	_white_noise_stream = _load_stream("res://assets/audio/white_noise_rewind.wav")
	_item_get_stream = _load_stream("res://assets/audio/item_get.wav")
	_danmaku_absorb_stream = _load_stream("res://assets/audio/danmaku_absorb.wav")
	_danmaku_hit_stream = _load_stream("res://assets/audio/danmaku_hit.wav")
	_cleave_slash_stream = _load_stream("res://assets/audio/cleave_slash.wav")
	_tui_boot_stream = _load_stream("res://assets/audio/tui_hacker_boot.wav")
	_danmaku_bgm_stream = _load_stream("res://assets/audio/battle_bgm_danmaku.wav")

	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = BUS_SFX
		add_child(p)
		_sfx_pool.append(p)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.bus = BUS_ENV
	_ambient_player.volume_db = -21.0
	add_child(_ambient_player)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = BUS_MUSIC
	_bgm_player.volume_db = -14.5
	add_child(_bgm_player)
	if _danmaku_bgm_stream != null and _danmaku_bgm_stream is AudioStreamWAV:
		var bwav := _danmaku_bgm_stream as AudioStreamWAV
		bwav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		bwav.loop_begin = 0
		var bps: int = 2 if bwav.format == AudioStreamWAV.FORMAT_16_BITS else 1
		var chs: int = 2 if bwav.stereo else 1
		bwav.loop_end = int(bwav.data.size() / maxi(1, bps * chs))

	if _ambient_stream != null:
		if _ambient_stream is AudioStreamWAV:
			var wav := _ambient_stream as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var bytes_per_sample: int = 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var channels: int = 2 if wav.stereo else 1
			wav.loop_end = int(wav.data.size() / maxi(1, bytes_per_sample * channels))
		_ambient_player.stream = _ambient_stream
		_ambient_player.play()

# The CAM-02 feed has its own restrained mix; the main room hum is unchanged.
func _day1_vent_mix_target() -> float:
	var room := GameState.DAY1_VENT_ROOM
	if sound_muted or not GameState.player_in_room or GameState.focused_monitor_id != room or GameState.desk_power_phase != "ONLINE":
		return 0.0
	var stage := GameState.get_day1_vent_stage()
	if stage == GameState.Day1VentStage.COMPLETE or stage == GameState.Day1VentStage.INACTIVE or GameState.jumpscare_timer > 0.0 or GameState.is_world_frozen():
		return 0.0
	if not GameState.robot_powered or GameState.robot_room_id != room:
		return 0.035
	var distance := GameState.robot_pos.distance_to(GameState.get_room_vent_pos(room))
	return lerpf(0.13, 0.035, smoothstep(0.18, 0.66, distance))

func _process(delta: float) -> void:
	var target := _day1_vent_mix_target()
	if target > 0.0 and _vent_wind == null:
		_vent_wind = AudioStreamPlayer.new()
		_vent_wind.bus = BUS_ENV
		_vent_wind.stream = _make_vent_audio(true)
		_vent_wind.volume_db = -80.0
		add_child(_vent_wind)
		_vent_knock = AudioStreamPlayer.new()
		_vent_knock.bus = BUS_ENV
		_vent_knock.stream = _make_vent_audio(false)
		add_child(_vent_knock)
	if _vent_wind == null:
		return
	var sealing := target > 0.0 and GameState.vent_repair_room == GameState.DAY1_VENT_ROOM
	if sealing and not _vent_was_sealing:
		_vent_next_knock = minf(_vent_next_knock, _vent_rng.randf_range(0.65, 1.15))
	_vent_was_sealing = sealing
	_vent_gain = move_toward(_vent_gain, target, delta * (0.32 if target > 0.0 else 0.22))
	if _vent_gain <= 0.0001:
		if _vent_wind.playing:
			_vent_wind.stop()
			_vent_knock.stop()
		_vent_next_knock = 0.75
		return
	_vent_wind.volume_db = linear_to_db(_vent_gain * 0.40)
	_vent_knock.volume_db = linear_to_db(_vent_gain * (1.25 if sealing else 1.12))
	if not _vent_wind.playing:
		_vent_wind.play()
	if target <= 0.0:
		return
	_vent_next_knock -= delta
	if _vent_next_knock <= 0.0:
		_vent_knock.pitch_scale = _vent_rng.randf_range(0.88, 1.12)
		_vent_knock.play()
		_vent_next_knock = _vent_rng.randf_range(1.8, 3.8) if sealing else _vent_rng.randf_range(5.5, 9.5)

func _make_vent_audio(wind: bool) -> AudioStreamWAV:
	const RATE := 24000
	var seconds := 4.0 if wind else 0.48
	var count := roundi(seconds * RATE)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5720081 # Repeatable audio; does not consume any gameplay randomness.
	var low := 0.0
	var mid := 0.0
	if wind:
		# Warm up noise filters using their own tail, so the four-second loop joins cleanly.
		rng.seed = 5720081
		for i in range(count):
			var white := rng.randf_range(-1.0, 1.0)
			low = lerpf(low, white, 0.017)
			mid = lerpf(mid, white, 0.095)
		rng.seed = 5720081
	for i in range(count):
		var t := float(i) / RATE
		var signal_value: float
		if wind:
			var white := rng.randf_range(-1.0, 1.0)
			low = lerpf(low, white, 0.017)
			mid = lerpf(mid, white, 0.095)
			var breath := 0.85 + 0.15 * sin(TAU * 0.50 * t + 0.4) + 0.09 * sin(TAU * 0.75 * t)
			signal_value = ((mid - low) * 1.48 + low * 1.5 + 0.10 * sin(TAU * 78.0 * t) + 0.048 * sin(TAU * 143.5 * t)) * breath
		else:
			var env := smoothstep(0.0, 0.017, t) * (1.0 - smoothstep(0.20, seconds, t))
			var thud := 0.54 * sin(TAU * 148.0 * t) * exp(-16.0 * t)
			var ring := 0.38 * sin(TAU * 415.0 * t) * exp(-10.0 * t) + 0.16 * sin(TAU * 693.0 * t) * exp(-24.0 * t)
			signal_value = env * (thud + ring + 0.11 * rng.randf_range(-1.0, 1.0) * exp(-32.0 * t))
		pcm.encode_s16(i * 2, roundi(clampf(signal_value, -1.0, 1.0) * 32767.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	if wind:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = count
	return clip

func play_day2_pipe_latch() -> void:
	_play_pipe_repair_cue(false)

func play_day2_pipe_verified() -> void:
	_play_pipe_repair_cue(true)

func _play_pipe_repair_cue(verified: bool) -> void:
	if sound_muted or _sfx_pool.is_empty():
		return
	var clip: AudioStreamWAV = _pipe_verified_stream if verified else _pipe_latch_stream
	if clip == null:
		clip = _make_pipe_repair_cue(verified)
		if verified:
			_pipe_verified_stream = clip
		else:
			_pipe_latch_stream = clip
	var player := _next_player()
	player.stream = clip
	player.pitch_scale = 1.0
	player.volume_db = -18.0 if verified else -16.0
	player.play()

func _make_pipe_repair_cue(verified: bool) -> AudioStreamWAV:
	const RATE := 24000
	var duration := 0.18 if verified else 0.12
	var frames := roundi(duration * RATE)
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41202
	for i in range(frames):
		var t := float(i) / RATE
		var sample: float
		if verified:
			var env := smoothstep(0.0, 0.012, t) * (1.0 - smoothstep(0.08, duration, t))
			sample = 0.44 * env * (sin(TAU * 740.0 * t) + 0.20 * sin(TAU * 1480.0 * t))
		else:
			var tap := maxf(0.0, t - 0.033)
			var second := 0.0 if t < 0.033 else sin(TAU * 425.0 * tap) * exp(-85.0 * tap)
			sample = smoothstep(0.0, 0.002, t) * (1.0 - smoothstep(0.08, duration, t)) * (0.32 * sin(TAU * 255.0 * t) * exp(-56.0 * t) + 0.32 * second + 0.25 * rng.randf_range(-1.0, 1.0) * exp(-100.0 * t))
		pcm.encode_s16(i * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	return clip

func _setup_mix() -> void:
	var cfg := ConfigFile.new()
	var has_file := cfg.load(MIX_SETTINGS_PATH) == OK
	for bus_name: StringName in MIX_BUSES:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx < 0:
			AudioServer.add_bus()
			idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")
		var raw: Variant = cfg.get_value("mix", String(bus_name), 1.0) if has_file else 1.0
		var level := 1.0
		if (raw is float or raw is int) and is_finite(float(raw)):
			level = clampf(float(raw), 0.0, 1.0)
		_mix_levels[bus_name] = level
		_apply_mix(bus_name)
	_mix_save_timer = Timer.new()
	_mix_save_timer.one_shot = true
	_mix_save_timer.wait_time = 0.4
	_mix_save_timer.timeout.connect(flush_mix_settings)
	add_child(_mix_save_timer)

func get_mix_level(bus_name: StringName) -> float:
	return float(_mix_levels.get(bus_name, 1.0))

func set_mix_level(bus_name: StringName, level: float) -> void:
	if not MIX_BUSES.has(bus_name) or not is_finite(level):
		return
	var clean := clampf(level, 0.0, 1.0)
	if is_equal_approx(clean, get_mix_level(bus_name)):
		return
	_mix_levels[bus_name] = clean
	_apply_mix(bus_name)
	_mix_dirty = true
	if _mix_save_timer != null:
		_mix_save_timer.start()
	mix_changed.emit(bus_name, clean)

func _apply_mix(bus_name: StringName) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var level := get_mix_level(bus_name)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.0001, level)))
	AudioServer.set_bus_mute(idx, sound_muted or level <= 0.0)

func reset_mix_levels() -> void:
	for bus_name: StringName in MIX_BUSES:
		set_mix_level(bus_name, 1.0)
	flush_mix_settings()

func flush_mix_settings() -> void:
	if not _mix_dirty:
		return
	var cfg := ConfigFile.new()
	for bus_name: StringName in MIX_BUSES:
		cfg.set_value("mix", String(bus_name), get_mix_level(bus_name))
	var result := cfg.save(MIX_SETTINGS_PATH)
	if result == OK:
		_mix_dirty = false
	else:
		push_warning("Unable to save the audio mix (%d)." % result)

func _exit_tree() -> void:
	flush_mix_settings()

func toggle_mute() -> void:
	sound_muted = not sound_muted
	for bus_name: StringName in MIX_BUSES:
		_apply_mix(bus_name)
	if _ambient_player != null:
		_ambient_player.stream_paused = sound_muted
	if _bgm_player != null:
		_bgm_player.stream_paused = sound_muted
	if _hospital_player != null:
		_hospital_player.stream_paused = sound_muted
	if sound_muted and _vent_wind != null:
		_vent_wind.stop()
		_vent_knock.stop()
		_vent_gain = 0.0
	mute_changed.emit(sound_muted)

func play_key_click() -> void:
	if sound_muted or _key_streams.is_empty():
		return
	var p: AudioStreamPlayer = _next_player()
	p.stream = _key_streams[randi() % _key_streams.size()]
	p.pitch_scale = randf_range(0.98, 1.02)
	p.volume_db = -7.0
	p.play()

func play_ui_beep(freq: float = 660.0) -> void:
	if sound_muted:
		return
	var stream: AudioStream = _beep_mid
	var base_freq: float = 620.0
	if freq < 500.0 and _beep_low != null:
		stream = _beep_low
		base_freq = 440.0
	elif freq >= 700.0 and _beep_high != null:
		stream = _beep_high
		base_freq = 740.0
	if stream == null:
		return
	var p: AudioStreamPlayer = _next_player()
	p.stream = stream
	p.pitch_scale = clampf(freq / base_freq, 0.72, 1.38)
	p.volume_db = -13.0
	p.play()

func play_battle_hit(kind: String) -> void:
	if sound_muted: return
	var player := _next_player()
	player.stream = BATTLE_SOUNDS[kind]
	player.pitch_scale = 1.0
	player.volume_db = -14.2
	player.play()

func play_walk_whoosh(forward: bool) -> void:
	if sound_muted:
		return
	var stream: AudioStream = _walk_forward_stream if forward else _walk_back_stream
	if stream == null:
		return
	var p: AudioStreamPlayer = _next_player()
	p.stream = stream
	p.pitch_scale = 1.0
	p.volume_db = -21.9
	p.play()

func play_white_noise_rewind() -> void:
	if sound_muted or _white_noise_stream == null:
		return
	var p: AudioStreamPlayer = _next_player()
	p.stream = _white_noise_stream
	p.pitch_scale = 1.0
	p.volume_db = -17.1
	p.play()

func play_item_get() -> void:
	if sound_muted or _item_get_stream == null:
		return
	var p: AudioStreamPlayer = _next_player()
	p.stream = _item_get_stream
	p.pitch_scale = 1.0
	p.volume_db = -10.5
	p.play()

func play_danmaku_absorb() -> void:
	if sound_muted or _danmaku_absorb_stream == null:
		return
	var p: AudioStreamPlayer = _next_player()
	p.stream = _danmaku_absorb_stream
	p.pitch_scale = randf_range(0.95, 1.12)
	p.volume_db = -12.0
	p.play()

func play_danmaku_hit() -> void:
	if sound_muted or _danmaku_hit_stream == null:
		return
	var p: AudioStreamPlayer = _next_player()
	p.stream = _danmaku_hit_stream
	p.pitch_scale = 1.0
	p.volume_db = -11.0
	p.play()

func play_cleave_slash() -> void:
	if sound_muted or _cleave_slash_stream == null:
		return
	var p: AudioStreamPlayer = _next_player()
	p.stream = _cleave_slash_stream
	p.pitch_scale = 1.0
	p.volume_db = -8.5
	p.play()

func play_tui_boot() -> void:
	if sound_muted or _tui_boot_stream == null:
		return
	var p: AudioStreamPlayer = _next_player()
	p.stream = _tui_boot_stream
	p.pitch_scale = 1.0
	p.volume_db = -12.5
	p.play()

func play_red_tui_breach() -> void:
	_play_file("res://assets/audio/red_tui_breach.wav", -12.0, 1.0)

func play_cardboard_fall() -> void:
	_play_file("res://assets/audio/cardboard_fall.wav", -10.5, 1.0)

func play_hospital_mad_bgm() -> void:
	if _hospital_player == null:
		_hospital_player = AudioStreamPlayer.new()
		_hospital_player.bus = BUS_MUSIC
		_hospital_player.stream = _load_stream("res://assets/audio/hosp_mad_bgm.wav")
		_hospital_player.volume_db = -9.0
		add_child(_hospital_player)
	if _hospital_player.stream != null:
		_hospital_player.stream_paused = false
		_hospital_player.play()
		_hospital_player.stream_paused = sound_muted

func stop_hospital_mad_bgm() -> void:
	if _hospital_player != null:
		_hospital_player.stop()

func play_water_step() -> void:
	_play_file("res://assets/audio/water_step.wav", -13.0, randf_range(0.92, 1.08))

func set_credits_bgm(active: bool) -> void:
	if _bgm_player == null:
		return
	if active:
		var st: AudioStream = _load_stream("res://assets/audio/credits_ambient.wav")
		if st != null:
			_bgm_player.stream = st
			_bgm_player.volume_db = -13.5
			_bgm_player.play()
	else:
		_bgm_player.stop()

func set_danmaku_bgm(active: bool) -> void:
	if _bgm_player == null or _danmaku_bgm_stream == null:
		return
	if active:
		if not _bgm_player.playing:
			_bgm_player.stream = _danmaku_bgm_stream
			_bgm_player.play()
			_bgm_player.stream_paused = sound_muted
	else:
		if _bgm_player.playing:
			_bgm_player.stop()

func play_jumpscare() -> void:
	if sound_muted or _jumpscare_stream == null:
		return
	var p: AudioStreamPlayer = _next_player()
	p.stream = _jumpscare_stream
	p.pitch_scale = 1.0
	p.volume_db = -4.5
	p.play()

func _next_player() -> AudioStreamPlayer:
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	return p

func _load_stream(res_path: String) -> AudioStream:
	if not ResourceLoader.exists(res_path):
		return null
	return load(res_path) as AudioStream

func _play_file(res_path: String, vol_db: float = -12.0, pitch: float = 1.0) -> void:
	if sound_muted:
		return
	var st: AudioStream = _load_stream(res_path)
	if st == null:
		return
	var p: AudioStreamPlayer = _next_player()
	p.stream = st
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()
