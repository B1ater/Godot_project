extends Node

## 全局音频管理：机械键盘敲击、UI 提示音、机房电流/风扇无缝循环底噪与突脸惊吓音效

signal mute_changed(muted: bool)

var sound_muted: bool = false

var _key_streams: Array[AudioStream] = []
var _beep_low: AudioStream
var _beep_mid: AudioStream
var _beep_high: AudioStream
var _ambient_stream: AudioStream
var _jumpscare_stream: AudioStream
var _walk_forward_stream: AudioStream
var _walk_back_stream: AudioStream
var _white_noise_stream: AudioStream

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _ambient_player: AudioStreamPlayer

func _ready() -> void:
	for i in range(4):
		var path: String = "res://assets/audio/key_click_%d.wav" % i
		if ResourceLoader.exists(path):
			_key_streams.append(load(path) as AudioStream)

	_beep_low = load("res://assets/audio/ui_beep_low.wav") as AudioStream if ResourceLoader.exists("res://assets/audio/ui_beep_low.wav") else null
	_beep_mid = load("res://assets/audio/ui_beep_mid.wav") as AudioStream if ResourceLoader.exists("res://assets/audio/ui_beep_mid.wav") else null
	_beep_high = load("res://assets/audio/ui_beep_high.wav") as AudioStream if ResourceLoader.exists("res://assets/audio/ui_beep_high.wav") else null
	_ambient_stream = load("res://assets/audio/room_ambient_hum.wav") as AudioStream if ResourceLoader.exists("res://assets/audio/room_ambient_hum.wav") else null
	_jumpscare_stream = load("res://assets/audio/jumpscare_sting.wav") as AudioStream if ResourceLoader.exists("res://assets/audio/jumpscare_sting.wav") else null
	_walk_forward_stream = load("res://assets/audio/walk_forward_whoosh.wav") as AudioStream if ResourceLoader.exists("res://assets/audio/walk_forward_whoosh.wav") else null
	_walk_back_stream = load("res://assets/audio/walk_back_whoosh.wav") as AudioStream if ResourceLoader.exists("res://assets/audio/walk_back_whoosh.wav") else null
	_white_noise_stream = load("res://assets/audio/white_noise_rewind.wav") as AudioStream if ResourceLoader.exists("res://assets/audio/white_noise_rewind.wav") else null

	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.bus = "Master"
	_ambient_player.volume_db = -21.0
	add_child(_ambient_player)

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

func toggle_mute() -> void:
	sound_muted = not sound_muted
	if _ambient_player != null:
		_ambient_player.stream_paused = sound_muted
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
	p.volume_db = -14.0
	p.play()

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
