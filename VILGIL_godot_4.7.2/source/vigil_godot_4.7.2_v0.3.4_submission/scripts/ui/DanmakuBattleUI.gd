extends Control
class_name DanmakuBattleUI

## 第二次小黑交锋：东方 Project 风格弹幕吸收战 + 宿傩「解」横向斩击特写

const ARENA_RECT := Rect2(56.0, 62.0, 768.0, 466.0)
const ABSORB_TARGET: int = 10
const LIAN_MAX_HP: int = 5
const ROBOT_ABSORB_RADIUS: float = 36.0
const LIAN_HIT_RADIUS: float = 22.0

var _cleave_tex: Texture2D
var _clock: float = 0.0
var _active_session: bool = false

var _robot_pos: Vector2 = Vector2(440.0, 390.0)
var _robot_target: Vector2 = Vector2(440.0, 390.0)
var _lian_pos: Vector2 = Vector2(440.0, 492.0)
var _shadow_pos: Vector2 = Vector2(440.0, 118.0)

var _bullets: Array[Dictionary] = []
var _ripples: Array[Dictionary] = []
var _wave_timer: float = 0.75
var _wave_idx: int = 0
var _absorbed_count: int = 0
var _lian_hp: int = LIAN_MAX_HP
var _lian_invuln: float = 0.0
var _shake_timer: float = 0.0

func setup(vp_size: Vector2) -> void:
	size = vp_size
	custom_minimum_size = vp_size
	visible = false
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists("res://assets/textures/cleave_closeup.png"):
		_cleave_tex = load("res://assets/textures/cleave_closeup.png")

func reset_battle() -> void:
	_clock = 0.0
	_robot_pos = Vector2(440.0, 385.0)
	_robot_target = _robot_pos
	_lian_pos = Vector2(440.0, 492.0)
	_shadow_pos = Vector2(440.0, 118.0)
	_bullets.clear()
	_ripples.clear()
	_wave_timer = 0.70
	_wave_idx = 0
	_absorbed_count = 0
	_lian_hp = LIAN_MAX_HP
	_lian_invuln = 0.0
	_shake_timer = 0.0
	_active_session = true
	queue_redraw()

func sync_state(mon_id: int) -> void:
	var sp: String = GameState.story_phase
	var want_vis: bool = (mon_id == GameState.story_room_id and (sp == "DANMAKU_BATTLE" or sp == "CLEAVE_CLOSEUP") and GameState.desk_power_phase == "ONLINE")
	if want_vis and sp == "DANMAKU_BATTLE" and not _active_session:
		reset_battle()
	elif not want_vis:
		_active_session = false
	visible = want_vis
	if visible:
		queue_redraw()

func trigger_cleave_if_ready() -> void:
	if not visible or GameState.story_phase != "DANMAKU_BATTLE":
		return
	if _absorbed_count < ABSORB_TARGET:
		return
	_bullets.clear()
	GameState.start_cleave_closeup()

func _gui_input(ev: InputEvent) -> void:
	if not visible or GameState.story_phase != "DANMAKU_BATTLE":
		return
	if ev is InputEventMouseMotion:
		var mm: InputEventMouseMotion = ev as InputEventMouseMotion
		_robot_target = Vector2(
			clampf(mm.position.x, ARENA_RECT.position.x + 28.0, ARENA_RECT.end.x - 28.0),
			clampf(mm.position.y, ARENA_RECT.position.y + 88.0, ARENA_RECT.end.y - 34.0)
		)
	elif ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_robot_target = Vector2(
				clampf(mb.position.x, ARENA_RECT.position.x + 28.0, ARENA_RECT.end.x - 28.0),
				clampf(mb.position.y, ARENA_RECT.position.y + 88.0, ARENA_RECT.end.y - 34.0)
			)

func _spawn_wave() -> void:
	_wave_idx += 1
	var mode: int = _wave_idx % 3
	if mode == 1:
		# 3-way aimed fan toward Lian
		var base_dir: Vector2 = (_lian_pos - _shadow_pos).normalized()
		var base_ang: float = base_dir.angle()
		for k in range(-1, 2):
			var ang: float = base_ang + float(k) * 0.24
			var spd: float = 158.0
			_bullets.append({
				"pos": _shadow_pos + Vector2(0.0, 18.0),
				"vel": Vector2(cos(ang), sin(ang)) * spd,
				"col": Color("#ff5c66"),
				"r": 8.0,
			})
	elif mode == 2:
		# 6-bullet gentle arc curtain
		for k in range(6):
			var ang: float = lerpf(PI * 0.22, PI * 0.78, float(k) / 5.0)
			var spd: float = 142.0
			_bullets.append({
				"pos": _shadow_pos + Vector2(0.0, 14.0),
				"vel": Vector2(cos(ang), sin(ang)) * spd,
				"col": Color("#e068ff"),
				"r": 7.5,
			})
	else:
		# Aimed pair + flanking slow orbs
		var base_ang: float = (_lian_pos - _shadow_pos).angle()
		var offsets: Array[float] = [-0.14, 0.14, -0.44, 0.44]
		for off: float in offsets:
			var ang: float = base_ang + off
			var spd: float = 150.0 if absf(off) < 0.2 else 128.0
			_bullets.append({
				"pos": _shadow_pos + Vector2(0.0, 16.0),
				"vel": Vector2(cos(ang), sin(ang)) * spd,
				"col": Color("#ff9248"),
				"r": 8.0,
			})

func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	if GameState.story_phase == "CLEAVE_CLOSEUP":
		queue_redraw()
		return
	if GameState.story_phase != "DANMAKU_BATTLE":
		return

	if _lian_invuln > 0.0:
		_lian_invuln = maxf(0.0, _lian_invuln - delta)
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)

	# Smoothly move Robot to mouse cursor
	_robot_pos = _robot_pos.lerp(_robot_target, clampf(delta * 18.0, 0.0, 1.0))

	# Shadow glides left-right at top of arena
	_shadow_pos.x = 440.0 + sin(_clock * 1.45) * 210.0
	_shadow_pos.y = 114.0 + cos(_clock * 2.1) * 14.0

	# Spawn waves
	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_spawn_wave()
		_wave_timer = 1.05

	# Update ripples
	var next_ripples: Array[Dictionary] = []
	for rp: Dictionary in _ripples:
		var t: float = float(rp.t) + delta
		if t < 0.36:
			rp.t = t
			next_ripples.append(rp)
	_ripples = next_ripples

	# Update bullets & collisions
	var next_bullets: Array[Dictionary] = []
	for b: Dictionary in _bullets:
		var bp: Vector2 = (b.pos as Vector2) + (b.vel as Vector2) * delta
		b.pos = bp
		if not ARENA_RECT.grow(16.0).has_point(bp):
			continue
		# Check Robot absorption
		if bp.distance_to(_robot_pos) <= ROBOT_ABSORB_RADIUS + float(b.r):
			_absorbed_count = mini(ABSORB_TARGET, _absorbed_count + 1)
			AudioManager.play_danmaku_absorb()
			_ripples.append({ "pos": bp, "t": 0.0, "col": Color("#72f0a8") })
			continue
		# Check Lian hit
		if bp.distance_to(_lian_pos) <= LIAN_HIT_RADIUS + float(b.r):
			if _lian_invuln <= 0.0:
				_lian_hp = maxi(0, _lian_hp - 1)
				_lian_invuln = 0.85
				_shake_timer = 0.25
				AudioManager.play_danmaku_hit()
				_ripples.append({ "pos": _lian_pos, "t": 0.0, "col": Color("#ff4c58") })
				if _lian_hp <= 0:
					_active_session = false
					GameState.trigger_danmaku_defeat_rewind()
					return
			continue
		next_bullets.append(b)
	_bullets = next_bullets
	queue_redraw()

func _draw() -> void:
	var fnt: Font = ThemeDB.fallback_font
	if GameState.story_phase == "CLEAVE_CLOSEUP":
		_draw_cleave_closeup(fnt)
		return

	var shake_off := Vector2.ZERO
	if _shake_timer > 0.0:
		shake_off = Vector2(sin(_clock * 85.0), cos(_clock * 92.0)) * 7.0
	draw_set_transform(shake_off)

	# Dark domain backdrop
	draw_rect(Rect2(Vector2.ZERO, size), Color("#050809"))
	draw_rect(ARENA_RECT, Color("#0a1210"))

	# Top-down wireframe floor grid
	var grid_col := Color(0.22, 0.42, 0.32, 0.22)
	var gx: float = ARENA_RECT.position.x
	while gx <= ARENA_RECT.end.x:
		draw_line(Vector2(gx, ARENA_RECT.position.y), Vector2(gx, ARENA_RECT.end.y), grid_col, 1.0)
		gx += 48.0
	var gy: float = ARENA_RECT.position.y
	while gy <= ARENA_RECT.end.y:
		draw_line(Vector2(ARENA_RECT.position.x, gy), Vector2(ARENA_RECT.end.x, gy), grid_col, 1.0)
		gy += 48.0

	# Domain outer border
	var border_col: Color = Color("#ff5c5c") if _absorbed_count >= ABSORB_TARGET else Color("#4fa86c")
	draw_rect(ARENA_RECT, border_col, false, 2.5)

	# Lian protective arc at bottom
	var lian_flash: bool = (_lian_invuln > 0.0 and int(_clock * 20.0) % 2 == 0)
	if not lian_flash:
		draw_arc(_lian_pos, 32.0, PI, TAU, 24, Color(0.45, 0.88, 0.78, 0.48), 2.5, true)
		draw_circle(_lian_pos, 18.0, Color("#242a34"))
		draw_circle(_lian_pos, 14.0, Color("#4ea09a"))
		draw_circle(_lian_pos + Vector2(0.0, -2.0), 9.0, Color("#f0dccb"))
		# Left-eye white eyepatch indicator
		draw_rect(Rect2(_lian_pos.x + 1.0, _lian_pos.y - 5.0, 6.0, 4.5), Color("#f6f8f4"))
	draw_string(fnt, _lian_pos + Vector2(-24.0, 32.0), "LIAN", HORIZONTAL_ALIGNMENT_CENTER, 48, 13, Color("#8ce0cc"))

	# Shadow boss at top
	draw_circle(_shadow_pos, 30.0 + sin(_clock * 6.0) * 3.0, Color(0.12, 0.02, 0.04, 0.55))
	draw_circle(_shadow_pos, 22.0, Color("#050507"))
	draw_circle(_shadow_pos + Vector2(-6.5, -2.0), 3.2, Color("#f4f8f4"))
	draw_circle(_shadow_pos + Vector2(6.5, -2.0), 3.2, Color("#f4f8f4"))
	draw_string(fnt, _shadow_pos + Vector2(-42.0, -30.0), "ENT-01", HORIZONTAL_ALIGNMENT_CENTER, 84, 13, Color("#ff7878"))

	# Bullets
	for b: Dictionary in _bullets:
		var bp: Vector2 = b.pos as Vector2
		var r: float = float(b.r)
		var col: Color = b.col as Color
		draw_circle(bp, r + 3.5, Color(col.r, col.g, col.b, 0.28))
		draw_circle(bp, r, col)
		draw_circle(bp, r * 0.45, Color("#fff8f0"))

	# Absorption & hit ripples
	for rp: Dictionary in _ripples:
		var t: float = float(rp.t) / 0.36
		var col: Color = rp.col as Color
		draw_arc(rp.pos as Vector2, lerpf(10.0, 44.0, t), 0.0, TAU, 20, Color(col.r, col.g, col.b, 1.0 - t), 2.5, true)

	# Player-controlled Robot (top-down 6-wheel chassis + absorption shield)
	var ready: bool = (_absorbed_count >= ABSORB_TARGET)
	var ring_col: Color = Color(1.0, 0.42, 0.36, 0.72 + sin(_clock * 12.0) * 0.25) if ready else Color(0.45, 0.92, 0.62, 0.58)
	draw_arc(_robot_pos, ROBOT_ABSORB_RADIUS, 0.0, TAU, 28, ring_col, 3.0 if ready else 2.2, true)
	draw_circle(_robot_pos, ROBOT_ABSORB_RADIUS, Color(ring_col.r, ring_col.g, ring_col.b, 0.12))
	# Wheels (3 left, 3 right)
	for wy in [-12.0, 0.0, 12.0]:
		draw_rect(Rect2(_robot_pos.x - 19.0, _robot_pos.y + wy - 4.0, 5.0, 8.0), Color("#1e2420"))
		draw_rect(Rect2(_robot_pos.x + 14.0, _robot_pos.y + wy - 4.0, 5.0, 8.0), Color("#1e2420"))
	draw_rect(Rect2(_robot_pos.x - 14.0, _robot_pos.y - 16.0, 28.0, 32.0), Color("#58684e"))
	draw_rect(Rect2(_robot_pos.x - 14.0, _robot_pos.y - 16.0, 28.0, 32.0), Color("#0d120e"), false, 2.0)
	draw_rect(Rect2(_robot_pos.x - 7.0, _robot_pos.y - 8.0, 14.0, 12.0), Color("#f2a43c"))

	draw_set_transform(Vector2.ZERO)

	# Top HUD bar
	draw_rect(Rect2(0.0, 0.0, size.x, 54.0), Color(0.04, 0.06, 0.05, 0.94))
	draw_string(fnt, Vector2(20.0, 34.0), "领域展开 // 弹幕拦截战", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f2b65a"))

	# Lian HP gauge
	draw_string(fnt, Vector2(268.0, 34.0), "Lian 护盾:", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#98d8c4"))
	for i in range(LIAN_MAX_HP):
		var hx: float = 356.0 + float(i) * 26.0
		var hcol: Color = Color("#5ce0a8") if i < _lian_hp else Color("#24302c")
		draw_rect(Rect2(hx, 18.0, 20.0, 20.0), hcol)
		draw_rect(Rect2(hx, 18.0, 20.0, 20.0), Color("#0e1612"), false, 1.5)

	# Charge gauge
	draw_string(fnt, Vector2(515.0, 34.0), "吸收充能 %d/%d" % [_absorbed_count, ABSORB_TARGET], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ffbe6b") if ready else Color("#cbe0ce"))
	var bar_rc := Rect2(648.0, 19.0, 196.0, 18.0)
	draw_rect(bar_rc, Color("#121a16"))
	var fill_w: float = bar_rc.size.x * (float(_absorbed_count) / float(ABSORB_TARGET))
	draw_rect(Rect2(bar_rc.position, Vector2(fill_w, bar_rc.size.y)), Color("#ff5454") if ready else Color("#72c97e"))
	draw_rect(bar_rc, Color("#6b8874"), false, 1.5)

	# Bottom instruction / Ultimate prompt
	draw_rect(Rect2(0.0, size.y - 40.0, size.x, 40.0), Color(0.04, 0.06, 0.05, 0.94))
	if ready:
		var pulse: float = 0.65 + 0.35 * sin(_clock * 11.0)
		draw_string(fnt, Vector2(0.0, size.y - 13.0), "【绝招已就绪！】按 SPACE 释放「解 · 横向斩击」劈开小黑！！", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 18, Color(1.0, 0.42, 0.38, pulse))
	else:
		draw_string(fnt, Vector2(0.0, size.y - 14.0), "移动鼠标操控小车触碰并吸收弹幕，保护下方的 Lian（吸收满 10 发即可按 SPACE 释放绝招）", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 15, Color("#a8c4b0"))

func _draw_cleave_closeup(fnt: Font) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#040406"))
	var p: float = clampf(1.0 - GameState.story_mad_timer / 2.6, 0.0, 1.0)

	# Background art (`cleave_closeup.png`) with split offset after slash impact (p > 0.35)
	if _cleave_tex != null:
		var mid_y: float = size.y * 0.5
		if p < 0.35:
			var sc: float = lerpf(1.16, 1.04, p / 0.35)
			var dsz: Vector2 = size * sc
			var dpos: Vector2 = (size - dsz) * 0.5
			draw_texture_rect(_cleave_tex, Rect2(dpos, dsz), false)
		else:
			var sp_t: float = clampf((p - 0.35) / 0.65, 0.0, 1.0)
			var ease_s: float = 1.0 - pow(1.0 - sp_t, 3.0)
			var slide_x: float = ease_s * 54.0
			var slide_y: float = ease_s * 18.0
			var tex_sz: Vector2 = _cleave_tex.get_size()
			var half_src_h: float = tex_sz.y * 0.5
			# Upper half slides right-up
			draw_texture_rect_region(
				_cleave_tex,
				Rect2(Vector2(slide_x, -slide_y), Vector2(size.x, mid_y)),
				Rect2(Vector2(0.0, 0.0), Vector2(tex_sz.x, half_src_h))
			)
			# Lower half slides left-down
			draw_texture_rect_region(
				_cleave_tex,
				Rect2(Vector2(-slide_x, mid_y + slide_y), Vector2(size.x, mid_y)),
				Rect2(Vector2(0.0, half_src_h), Vector2(tex_sz.x, half_src_h))
			)
			# Crimson cleave void gap between halves
			draw_rect(Rect2(0.0, mid_y - slide_y, size.x, slide_y * 2.0), Color(0.14, 0.02, 0.03, 0.92))

	# Dramatic horizontal Sukuna cleave beam flash
	if p >= 0.24 and p <= 0.55:
		var bt: float = 1.0 - absf((p - 0.36) / 0.19)
		var beam_h: float = lerpf(4.0, 34.0, clampf(bt, 0.0, 1.0))
		draw_rect(Rect2(0.0, size.y * 0.5 - beam_h * 0.5, size.x, beam_h), Color(1.0, 0.24, 0.22, 0.72 * clampf(bt, 0.0, 1.0)))
		draw_rect(Rect2(0.0, size.y * 0.5 - beam_h * 0.18, size.x, beam_h * 0.36), Color(1.0, 0.98, 0.96, 0.96 * clampf(bt, 0.0, 1.0)))

	# Initial white impact flash
	if p >= 0.32 and p <= 0.44:
		var fa: float = 1.0 - absf((p - 0.36) / 0.08)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.96, 0.95, clampf(fa, 0.0, 0.75)))

	# Cinematic letterbox + Japanese/Chinese slash callout
	draw_rect(Rect2(0.0, 0.0, size.x, 54.0), Color(0.02, 0.02, 0.02, 0.95))
	draw_rect(Rect2(0.0, size.y - 54.0, size.x, 54.0), Color(0.02, 0.02, 0.02, 0.95))
	draw_string(fnt, Vector2(0.0, 36.0), "—— 领域绝招 · 横 向 斩 击 ——", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 22, Color("#ff6b6b"))
	draw_string(fnt, Vector2(0.0, size.y - 18.0), "目标 ENT-01 已被横向斩断！", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 18, Color("#f2e4d8"))
