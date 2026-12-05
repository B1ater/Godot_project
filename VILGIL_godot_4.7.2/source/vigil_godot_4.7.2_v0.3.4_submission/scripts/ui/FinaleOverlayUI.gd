extends Control
class_name FinaleOverlayUI

## v20 终章与双结局全屏 HUD/演出覆层（强制同步 viewport 尺寸，与真实 3D 舞台透明叠合）
## 注意：SACRIFICE_ANIM 已移入 M-05 显示屏内部实景播放；CORRIDOR_3D / CTRL00_ROOM / TRUE_END_WATER 均透出底层真实 3D 场景！

var _hosp_tex_1: Texture2D
var _hosp_tex_2: Texture2D
var _hosp_tex_3: Texture2D
var _hosp_card_1: Texture2D
var _hosp_card_2: Texture2D
var _hosp_card_3: Texture2D
var _clock: float = 0.0

# 底部 Galgame 对话框（用于病房服药）
var _dlg_panel: PanelContainer
var _dlg_speaker: Label
var _dlg_text: Label

# 纯白 3D 镜面水世界 Esc 弹窗（仅有「退出」选项）
var _water_exit_modal: PanelContainer

# 致谢界面返回按钮
var _credits_back_btn: Button

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sync_viewport_size()
	if ResourceLoader.exists("res://assets/textures/hosp_mad_1.png"):
		_hosp_tex_1 = load("res://assets/textures/hosp_mad_1.png")
	if ResourceLoader.exists("res://assets/textures/hosp_mad_2.png"):
		_hosp_tex_2 = load("res://assets/textures/hosp_mad_2.png")
	if ResourceLoader.exists("res://assets/textures/hosp_mad_3.png"):
		_hosp_tex_3 = load("res://assets/textures/hosp_mad_3.png")
	if ResourceLoader.exists("res://assets/textures/hosp_card_1.png"):
		_hosp_card_1 = load("res://assets/textures/hosp_card_1.png")
	if ResourceLoader.exists("res://assets/textures/hosp_card_2.png"):
		_hosp_card_2 = load("res://assets/textures/hosp_card_2.png")
	if ResourceLoader.exists("res://assets/textures/hosp_card_3.png"):
		_hosp_card_3 = load("res://assets/textures/hosp_card_3.png")
	_build_ui()
	GameState.state_changed.connect(_sync_state)
	_sync_state()

func _sync_viewport_size() -> void:
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz.x > 1.0 and vp_sz.y > 1.0 and size != vp_sz:
		position = Vector2.ZERO
		size = vp_sz
		_layout_children()

func _make_sb(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb

func _style_btn(btn: Button, bg: Color, border: Color, txt_col: Color, fsize: int = 18) -> void:
	btn.add_theme_stylebox_override("normal", _make_sb(bg, border, 2))
	btn.add_theme_stylebox_override("hover", _make_sb(bg.lightened(0.12), border.lightened(0.12), 2))
	btn.add_theme_stylebox_override("pressed", _make_sb(bg.darkened(0.10), border, 2))
	btn.add_theme_stylebox_override("focus", _make_sb(bg, border, 2))
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_font_size_override("font_size", fsize)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _build_ui() -> void:
	# 病房对话框（病房服药）
	_dlg_panel = PanelContainer.new()
	_dlg_panel.visible = false
	_dlg_panel.add_theme_stylebox_override("panel", _make_sb(Color(0.05, 0.07, 0.08, 0.92), Color("#7ad8c8"), 2))
	add_child(_dlg_panel)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	_dlg_panel.add_child(dv)

	_dlg_speaker = Label.new()
	_dlg_speaker.add_theme_font_size_override("font_size", 22)
	_dlg_speaker.add_theme_color_override("font_color", Color("#98ede0"))
	dv.add_child(_dlg_speaker)

	_dlg_text = Label.new()
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dlg_text.add_theme_font_size_override("font_size", 20)
	_dlg_text.add_theme_color_override("font_color", Color("#eef6f4"))
	dv.add_child(_dlg_text)

	var hint := Label.new()
	hint.text = "▼ 点击对话框或按 Space / Enter 继续"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color("#9cc2bc"))
	dv.add_child(hint)

	var dbtn := Button.new()
	dbtn.set_anchors_preset(Control.PRESET_FULL_RECT)
	dbtn.flat = true
	var esb := StyleBoxEmpty.new()
	dbtn.add_theme_stylebox_override("normal", esb)
	dbtn.add_theme_stylebox_override("hover", esb)
	dbtn.add_theme_stylebox_override("pressed", esb)
	dbtn.add_theme_stylebox_override("focus", esb)
	dbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	dbtn.pressed.connect(func(): GameState.advance_finale_dialogue())
	_dlg_panel.add_child(dbtn)

	# 纯白 3D 镜面水世界 Esc 弹窗（仅有「退出」选项）
	_water_exit_modal = PanelContainer.new()
	_water_exit_modal.visible = false
	_water_exit_modal.add_theme_stylebox_override("panel", _make_sb(Color(0.98, 0.99, 1.0, 0.96), Color("#b4c2cc"), 2))
	add_child(_water_exit_modal)

	var wv := VBoxContainer.new()
	wv.alignment = BoxContainer.ALIGNMENT_CENTER
	wv.add_theme_constant_override("separation", 18)
	_water_exit_modal.add_child(wv)

	var wl := Label.new()
	wl.text = "V I G I L"
	wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wl.add_theme_font_size_override("font_size", 24)
	wl.add_theme_color_override("font_color", Color("#4a5862"))
	wv.add_child(wl)

	var wbtn := Button.new()
	wbtn.text = "结束漫步，看片尾"
	wbtn.custom_minimum_size = Vector2(180, 46)
	wbtn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_btn(wbtn, Color("#eef3f6"), Color("#8ca0ad"), Color("#2c3840"), 20)
	wbtn.pressed.connect(func(): GameState.open_ending_credits())
	wv.add_child(wbtn)

	# 致谢界面返回按钮
	_credits_back_btn = Button.new()
	_credits_back_btn.text = "返回主菜单"
	_credits_back_btn.visible = false
	_style_btn(_credits_back_btn, Color("#141a18"), Color("#72c97e"), Color("#e8f2ea"), 18)
	_credits_back_btn.pressed.connect(func(): GameState.exit_credits_to_menu())
	add_child(_credits_back_btn)

	_layout_children()

func _layout_children() -> void:
	if _dlg_panel == null or size.x <= 1.0:
		return
	_dlg_panel.position = Vector2(size.x * 0.08, size.y * 0.74)
	_dlg_panel.size = Vector2(size.x * 0.84, size.y * 0.21)

	var ww: float = 320.0
	var wh: float = 164.0
	_water_exit_modal.position = Vector2((size.x - ww) * 0.5, (size.y - wh) * 0.5)
	_water_exit_modal.size = Vector2(ww, wh)

	_credits_back_btn.position = Vector2((size.x - 220.0) * 0.5, size.y - 96.0)
	_credits_back_btn.size = Vector2(220.0, 48.0)

func _sync_state() -> void:
	_sync_viewport_size()
	var fp: String = GameState.finale_phase
	# SACRIFICE_ANIM 已移入 M-05 屏幕内部实景演出，此处不遮挡
	visible = (not fp.is_empty()) and (fp != "SACRIFICE_ANIM")
	if not visible:
		return

	var need_mouse: bool = (fp == "TRUE_END_HOSPITAL" or fp == "ENDING_CREDITS" or (fp == "TRUE_END_WATER" and GameState.water_exit_modal_open))
	mouse_filter = Control.MOUSE_FILTER_STOP if need_mouse else Control.MOUSE_FILTER_IGNORE

	var lines: Array[Dictionary] = []
	if fp == "TRUE_END_HOSPITAL":
		lines = GameState.get_finale_dialogue_lines()
	_dlg_panel.visible = GameState.finale_dlg_idx < lines.size()
	if _dlg_panel.visible:
		var cur: Dictionary = lines[GameState.finale_dlg_idx]
		_dlg_speaker.text = str(cur.speaker)
		_dlg_text.text = str(cur.text)

	_water_exit_modal.visible = (fp == "TRUE_END_WATER" and GameState.water_exit_modal_open)
	_credits_back_btn.visible = (fp == "ENDING_CREDITS")
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	_sync_viewport_size()
	_clock += delta
	queue_redraw()

func _draw() -> void:
	var fp: String = GameState.finale_phase
	var fnt: Font = ThemeDB.fallback_font
	match fp:
		"CORRIDOR_3D":
			# 底层为真实 3D 极简平墙漆黑通道，此处仅绘制 16mm 胶片颗粒与极简台词
			var t: float = GameState.finale_timer
			_draw_16mm_specks(0.85)
			draw_rect(Rect2(0.0, 0.0, size.x, 46.0), Color(0.01, 0.01, 0.01, 0.92))
			draw_string(fnt, Vector2(24.0, 30.0), "LIAN // 正穿过过道", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#acbcb5"))
			draw_rect(Rect2(0.0, size.y - 68.0, size.x, 68.0), Color(0.01, 0.01, 0.01, 0.92))
			if t < 3.4:
				draw_string(fnt, Vector2(0.0, size.y - 26.0), "「沿这条走廊……主控室在前面。」", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 20, Color("#dce6e2"))
			elif t < 6.0:
				draw_string(fnt, Vector2(0.0, size.y - 26.0), "「……后面有脚步。」", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 22, Color("#ff8a80"))
			elif t < 9.0:
				draw_string(fnt, Vector2(0.0, size.y - 26.0), "guy：「我拦住它，去 CTRL-00！」", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 22, Color("#ffffff"))
			else:
				draw_string(fnt, Vector2(0.0, size.y - 26.0), "CTRL-00 →", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 20, Color("#efc991"))
				var p4 := smoothstep(10.38, 10.8, t)
				draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.015, p4 * 0.96))
			if GameState.reduced_effects:
				# Two brief, eased dark occlusions hide the direction cuts.
				var turn_cover := 1.0 - smoothstep(0.01, 0.24, absf(t - 3.77))
				var exit_cover := 1.0 - smoothstep(0.01, 0.24, absf(t - 9.30))
				draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.015, maxf(turn_cover, exit_cover)))
		"CTRL00_ROOM":
			# 底层为真实主菜单 3D 00 室，仅叠加轻微 16mm 黑色胶片噪点
			_draw_16mm_specks(0.55)
			draw_string(fnt, Vector2(24.0, 30.0), "CTRL-00 // Lian 正在操作", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#acbcb5"))
		"RED_TUI_PIP":
			# M-06 屏内纯红终端解锁防御系统 -> 3D 猛然转身 -> 0.25s 死寂黑场 -> 闪白露出真实 3D 门框贴脸小黑！
			var rt: float = GameState.finale_timer
			_draw_16mm_specks(0.75)
			if rt >= 2.85 and rt < 3.55:
				draw_string(fnt, Vector2(0.0, size.y - 44.0), "「好了……得马上去找 guy！」", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 21, Color("#ffe8e8"))
			elif rt >= 3.78 and rt < 4.03:
				# 0.25 秒绝对死寂黑场停顿
				draw_rect(Rect2(Vector2.ZERO, size), Color("#020102"))
			elif rt >= 4.03 and rt < 4.36:
				# Let the door and silhouette emerge from darkness instead of a white flash.
				var reveal := smoothstep(4.03, 4.36, rt)
				draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.022, 0.018, 1.0 - reveal))
		"NORMAL_END_FADE":
			# Hold the workroom for one beat before ending the ordinary shift.
			var a := smoothstep(0.65, 2.25, GameState.finale_timer)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.025, a))
			if GameState.finale_timer > 1.85:
				var ta := smoothstep(1.85, 2.9, GameState.finale_timer)
				draw_string(fnt, Vector2(0.0, size.y * 0.46), "你按时结束了 2048.11.30 的值班。", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 24, Color(0.88, 0.92, 0.88, ta))
				draw_string(fnt, Vector2(0.0, size.y * 0.54), "一切如常，仿佛地下从未有过任何人。", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 20, Color(0.68, 0.76, 0.70, ta))
		"TRUE_END_CARDBOARD":
			# 前 2.65 秒完全透明，让玩家看清弹丸论破式三波全房间纸板多米诺塌倒，随后纯白渐入医院
			if GameState.finale_timer > 2.85:
				var wa := smoothstep(2.85, 3.85, GameState.finale_timer)
				var veil := Color("#b4bcb9") if GameState.reduced_effects else Color("#dedbd2")
				veil.a = wa
				draw_rect(Rect2(Vector2.ZERO, size), veil)
		"TRUE_END_HOSPITAL":
			_draw_fujimoto_hospital_mad()
		"TRUE_END_WATER":
			# 底层为真实 3D 纯白镜面 Shader 水世界，开场 1.2s 从纯白仰头甩镜柔光淡入
			if GameState.finale_timer < 1.25:
				var veil := Color("#e3e7e5")
				veil.a = 1.0 - smoothstep(0.0, 1.25, GameState.finale_timer)
				draw_rect(Rect2(Vector2.ZERO, size), veil)
			if GameState.finale_timer >= 1.15 and not GameState.water_exit_modal_open:
				var guide := "WASD 漫步 · 鼠标环顾 · Esc 结束" if GameState.finale_timer < 8.0 else "Esc 结束漫步"
				draw_rect(Rect2(18.0, 17.0, fnt.get_string_size(guide, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20.0, 28.0), Color(0.93, 0.96, 0.97, 0.82))
				draw_string(fnt, Vector2(28.0, 37.0), guide, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#344b58"))
				if GameState.finale_timer < 6.0:
					var cue := "向白墙走近，看看墙后的桌子。"
					draw_string(fnt, Vector2(0.0, size.y - 38.0), cue, HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 18, Color("#344b58"))
		"ENDING_CREDITS":
			_draw_ending_credits(fnt)

func _draw_16mm_specks(alpha_scale: float) -> void:
	if GameState.reduced_effects:
		return
	var tick: int = int(floor(_clock * 18.0))
	for i in range(14):
		var h1: float = fmod(sin(float(tick * 37 + i * 91)) * 43758.5453, 1.0)
		var h2: float = fmod(cos(float(tick * 53 + i * 67)) * 28461.1234, 1.0)
		var px: float = absf(h1) * size.x
		var py: float = absf(h2) * size.y
		var r: float = 1.2 + fmod(float(i), 2.0)
		draw_circle(Vector2(px, py), r, Color(0.02, 0.02, 0.02, 0.55 * alpha_scale))
	if tick % 5 == 0:
		var lx: float = absf(fmod(sin(float(tick * 17)) * 12345.67, 1.0)) * size.x
		draw_line(Vector2(lx, 0.0), Vector2(lx + 1.5, size.y), Color(0.05, 0.05, 0.06, 0.22 * alpha_scale), 1.0)

func _draw_ending_credits(fnt: Font) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#050708"))
	var is_true: bool = (GameState.ending_kind == "TRUE")
	var badge: String = "TRUE ENDING // 镜面之外" if is_true else "NORMAL ENDING // 如常值班"
	var bcol: Color = Color("#88e8d8") if is_true else Color("#a8c4a8")
	draw_string(fnt, Vector2(0.0, 110.0), badge, HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 22, bcol)
	draw_string(fnt, Vector2(0.0, 180.0), "VIGIL // A Game by guy & lian", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 34, Color("#f2f6f0"))

	var credits: Array[String] = [
		"策划 & 叙事设计  ——  guy & lian",
		"场景美术 & 演出分镜  ——  Dark Atelier Studio",
		"系统程序 & 监控终端  ——  Godot 4.7.2 Forward Plus",
		"音频设计 & 弹幕配乐  ——  VIGIL Sound Lab",
		"",
		"感谢你陪伴 ROVER-01、lian 与 guy 走完这场值守。",
	]
	for i in range(credits.size()):
		draw_string(fnt, Vector2(0.0, 265.0 + float(i) * 44.0), credits[i], HORIZONTAL_ALIGNMENT_CENTER, int(size.x), 19, Color("#cfd8d2"))

func _draw_fujimoto_hospital_mad() -> void:
	var t: float = GameState.finale_timer
	var gate: int = int(_clock * 12.0)
	var jx: float = 0.0 if GameState.reduced_effects else sin(float(gate) * 19.3) * 2.2
	var jy: float = 0.0 if GameState.reduced_effects else cos(float(gate) * 23.7) * 2.0
	var is_card: bool = false
	var is_black: bool = false
	var white_wash: float = 0.0

	if t < 0.35:
		is_black = true
		draw_rect(Rect2(Vector2.ZERO, size), Color("#08090a"))
	elif t < 1.55:
		is_card = true
		if _hosp_card_1 != null:
			draw_texture_rect(_hosp_card_1, Rect2(Vector2(jx, jy), size), false)
	elif t < 1.75:
		is_black = true
		draw_rect(Rect2(Vector2.ZERO, size), Color("#08090a"))
	elif t < 4.75:
		var lt1: float = t - 1.75
		var p1: float = lt1 / 3.0
		var e1: float = 1.0 - pow(1.0 - p1, 2.2)
		var sc1: float = 1.02 + 0.065 * e1
		var dsz1: Vector2 = size * sc1
		var dpos1: Vector2 = (size - dsz1) * 0.5 + Vector2(-size.x * 0.015 * e1 + jx, -size.y * 0.008 * e1 + jy)
		if _hosp_tex_1 != null:
			draw_texture_rect(_hosp_tex_1, Rect2(dpos1, dsz1), false)
		# 失焦->对焦的视觉柔和光幕
		if lt1 < 0.45:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.90, 0.94, (1.0 - lt1 / 0.45) * 0.38))
	elif t < 5.05:
		is_black = true
		draw_rect(Rect2(Vector2.ZERO, size), Color("#08090a"))
	elif t < 6.10:
		is_card = true
		if _hosp_card_2 != null:
			draw_texture_rect(_hosp_card_2, Rect2(Vector2(jx, jy), size), false)
	elif t < 6.30:
		is_black = true
		draw_rect(Rect2(Vector2.ZERO, size), Color("#08090a"))
	elif t < 9.20:
		var lt2: float = t - 6.30
		var p2: float = lt2 / 2.90
		var e2: float = 1.0 - pow(1.0 - p2, 2.2)
		var sc2: float = 1.04 + 0.095 * e2
		var dsz2: Vector2 = size * sc2
		var dpos2: Vector2 = (size - dsz2) * 0.5 + Vector2(-size.x * 0.028 * e2 + jx, -size.y * 0.022 * e2 + jy)
		if _hosp_tex_2 != null:
			draw_texture_rect(_hosp_tex_2, Rect2(dpos2, dsz2), false)
		if lt2 < 0.38:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.90, 0.94, (1.0 - lt2 / 0.38) * 0.35))
	elif t < 9.45:
		is_black = true
		draw_rect(Rect2(Vector2.ZERO, size), Color("#08090a"))
	elif t < 10.30:
		is_card = true
		if _hosp_card_3 != null:
			draw_texture_rect(_hosp_card_3, Rect2(Vector2(jx, jy), size), false)
	else:
		# 分镜三：喝水后「头往上甩」——画面急剧向下甩出并纵向拉伸，顺势过曝白闪转场进纯白 3D 水世界！
		var lt3: float = t - 10.30
		var p3: float = clampf(lt3 / 1.85, 0.0, 1.0)
		var sc3: float = 1.02 + 0.07 * p3
		var whip_t: float = clampf((lt3 - 1.80) / 1.10, 0.0, 1.0)
		var whip_ease: float = 0.0 if GameState.reduced_effects else whip_t * whip_t * whip_t
		var stretch_y: float = 1.0 + whip_ease * 0.42
		var dsz3 := Vector2(size.x * sc3, size.y * sc3 * stretch_y)
		# 仰头甩镜：原病房与水杯高速向下掠出画外，头顶白光涌入
		var whip_drop_y: float = whip_ease * size.y * 1.18
		var dpos3: Vector2 = (size - dsz3) * 0.5 + Vector2(jx, whip_drop_y + jy)
		draw_rect(Rect2(Vector2.ZERO, size), Color("#fafdff"))
		if _hosp_tex_3 != null:
			draw_texture_rect(_hosp_tex_3, Rect2(dpos3, dsz3), false)
		white_wash = clampf((lt3 - 1.75) / 1.15, 0.0, 1.0)
		if white_wash > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, white_wash))

	if not is_black and not GameState.reduced_effects:
		# 实时 16mm 有机黑色胶片噪点（黑墨斑点、弯曲毛发、细垂直划痕、微环水渍）
		var fade_noise: float = 1.0 - white_wash * 0.85
		if fade_noise > 0.05:
			for s_i in range(10):
				var sx: float = fmod(absf(sin(float(gate) * 12.98 + float(s_i) * 78.23)) * 43758.5, size.x)
				var sy: float = fmod(absf(cos(float(gate) * 39.34 + float(s_i) * 11.13)) * 24634.6, size.y)
				var sr: float = 1.2 + fmod(float(s_i) * 1.7, 2.4)
				draw_circle(Vector2(sx, sy), sr, Color(0.06, 0.07, 0.08, 0.72 * fade_noise))
			if gate % 3 == 0:
				var vx: float = fmod(absf(sin(float(gate) * 91.7)) * 15731.0, size.x)
				draw_line(Vector2(vx, 0.0), Vector2(vx, size.y), Color(0.08, 0.09, 0.10, 0.36 * fade_noise), 1.2)
			if gate % 4 == 1:
				var hx: float = fmod(absf(cos(float(gate) * 53.1)) * 12345.0, size.x * 0.8) + size.x * 0.1
				var hy: float = fmod(absf(sin(float(gate) * 29.4)) * 9876.0, size.y * 0.7) + size.y * 0.15
				var hpts := PackedVector2Array([Vector2(hx, hy), Vector2(hx + 8.0, hy - 6.0), Vector2(hx + 15.0, hy + 4.0), Vector2(hx + 22.0, hy - 2.0)])
				draw_polyline(hpts, Color(0.06, 0.07, 0.08, 0.65 * fade_noise), 1.3, true)
		if not is_card and white_wash < 0.92:
			var bar_h: float = 48.0 * (1.0 - white_wash)
			draw_rect(Rect2(0.0, 0.0, size.x, bar_h), Color(0.03, 0.035, 0.04, 0.94))
			draw_rect(Rect2(0.0, size.y - bar_h, size.x, bar_h), Color(0.03, 0.035, 0.04, 0.94))
