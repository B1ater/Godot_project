extends Control
class_name BattleOverlayUI

## 宝可梦式回合制守护战（小黑 40HP/5攻，小车 20HP/4攻，防御减伤至3并反伤2，撤离不可，第4回合解锁必杀技击退小黑）

var _clock: float = 0.0
var _msg_lbl: Label
var _btn_atk: Button
var _btn_def: Button
var _btn_flee: Button
var _popup_box: PanelContainer
var _popup_lbl: Label

func setup(vp_size: Vector2) -> void:
	size = vp_size
	custom_minimum_size = vp_size
	visible = false
	clip_contents = true
	_build_ui()

func _make_sb(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _style_btn(btn: Button, bg: Color, border: Color, fsize: int = 19) -> void:
	btn.add_theme_stylebox_override("normal", _make_sb(bg, border, 2))
	btn.add_theme_stylebox_override("hover", _make_sb(bg.lightened(0.15), border.lightened(0.20), 2))
	btn.add_theme_stylebox_override("pressed", _make_sb(bg.darkened(0.12), border, 2))
	btn.add_theme_stylebox_override("focus", _make_sb(bg, border, 2))
	btn.add_theme_color_override("font_color", Color("#f2f4ee"))
	btn.add_theme_font_size_override("font_size", fsize)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _build_ui() -> void:
	# 底部经典宝可梦战斗栏（左侧战报 + 右侧 3 个指令按钮）
	var bar := PanelContainer.new()
	bar.position = Vector2(20, size.y - 148)
	bar.size = Vector2(size.x - 40, 132)
	bar.add_theme_stylebox_override("panel", _make_sb(Color(0.05, 0.08, 0.068, 0.96), Color("#72c97e"), 3))
	add_child(bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	bar.add_child(hb)

	_msg_lbl = Label.new()
	_msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_msg_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_lbl.add_theme_font_size_override("font_size", 19)
	_msg_lbl.add_theme_color_override("font_color", Color("#e8f0e4"))
	hb.add_child(_msg_lbl)

	var btn_col := VBoxContainer.new()
	btn_col.custom_minimum_size = Vector2(290, 0)
	btn_col.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_col.add_theme_constant_override("separation", 8)
	hb.add_child(btn_col)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	btn_col.add_child(top_row)

	_btn_atk = Button.new()
	_btn_atk.text = "攻击"
	_btn_atk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_atk.custom_minimum_size = Vector2(0, 48)
	_style_btn(_btn_atk, Color("#3a1e1a"), Color("#e06852"))
	_btn_atk.pressed.connect(func(): GameState.battle_choose_action("ATTACK"))
	top_row.add_child(_btn_atk)

	_btn_def = Button.new()
	_btn_def.text = "防御"
	_btn_def.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_def.custom_minimum_size = Vector2(0, 48)
	_style_btn(_btn_def, Color("#1b2e38"), Color("#5ab4d4"))
	_btn_def.pressed.connect(func(): GameState.battle_choose_action("DEFEND"))
	top_row.add_child(_btn_def)

	_btn_flee = Button.new()
	_btn_flee.text = "撤离"
	_btn_flee.custom_minimum_size = Vector2(0, 40)
	_style_btn(_btn_flee, Color("#242824"), Color("#687468"), 17)
	_btn_flee.pressed.connect(func(): GameState.battle_choose_action("FLEE"))
	btn_col.add_child(_btn_flee)

	# 战内提示弹窗（撤离不可 / 必杀技已就绪）
	_popup_box = PanelContainer.new()
	_popup_box.size = Vector2(470, 162)
	_popup_box.position = (size - _popup_box.size) * 0.5
	_popup_box.visible = false
	_popup_box.add_theme_stylebox_override("panel", _make_sb(Color(0.11, 0.05, 0.05, 0.98), Color("#e69a38"), 3))
	add_child(_popup_box)

	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 16)
	_popup_box.add_child(pv)

	_popup_lbl = Label.new()
	_popup_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_lbl.add_theme_font_size_override("font_size", 19)
	_popup_lbl.add_theme_color_override("font_color", Color("#f6e6d0"))
	pv.add_child(_popup_lbl)

	var ok_b := Button.new()
	ok_b.text = "确定"
	ok_b.custom_minimum_size = Vector2(130, 40)
	ok_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_btn(ok_b, Color("#2d2216"), Color("#e69a38"), 17)
	ok_b.pressed.connect(func(): GameState.close_battle_popup())
	pv.add_child(ok_b)

func sync_state(mon_id: int) -> void:
	visible = (GameState.story_phase == "BATTLE" and mon_id == GameState.story_room_id and GameState.desk_power_phase == "ONLINE")
	if not visible:
		return
	_msg_lbl.text = GameState.battle_msg
	var is_ult: bool = (GameState.battle_round >= 4)
	_btn_atk.text = "★ 必杀技" if is_ult else "攻击"
	if is_ult:
		_style_btn(_btn_atk, Color("#5c2410"), Color("#ffbe42"), 20)
		_style_btn(_btn_def, Color("#1d2022"), Color("#4d5558"), 18)
	else:
		_style_btn(_btn_atk, Color("#3a1e1a"), Color("#e06852"), 19)
		_style_btn(_btn_def, Color("#1b2e38"), Color("#5ab4d4"), 19)

	var busy: bool = not GameState.battle_anim_phase.is_empty()
	_btn_atk.disabled = busy
	_btn_def.disabled = busy
	_btn_flee.disabled = busy

	_popup_box.visible = not GameState.battle_popup_msg.is_empty()
	_popup_lbl.text = GameState.battle_popup_msg
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	queue_redraw()

func _draw_hp_card(pos: Vector2, title: String, hp: int, max_hp: int, accent: Color) -> void:
	var rc := Rect2(pos, Vector2(276, 68))
	draw_rect(rc, Color(0.05, 0.08, 0.07, 0.94))
	draw_rect(rc, accent, false, 2.2)
	var fnt: Font = ThemeDB.fallback_font
	draw_string(fnt, pos + Vector2(12, 24), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#edf2ea"))
	draw_string(fnt, pos + Vector2(182, 24), "HP %d/%d" % [hp, max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, accent)
	var bar_rc := Rect2(pos + Vector2(12, 38), Vector2(252, 16))
	draw_rect(bar_rc, Color("#121a16"))
	var frac: float = clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	draw_rect(Rect2(bar_rc.position + Vector2(2, 2), Vector2((bar_rc.size.x - 4) * frac, bar_rc.size.y - 4)), accent)
	draw_rect(bar_rc, Color("#4c5e52"), false, 1.5)

func _draw_impact(center: Vector2, age: float, tone: Color, strength: float) -> void:
	if age < 0.0 or age > 0.36: return
	var t := age / 0.36
	var ink := tone
	ink.a = 1.0 - t
	for i in range(8):
		var ray := Vector2.from_angle(float(i) * TAU / 8.0 + 0.22)
		var tip := center + ray * (24.0 + 38.0 * t) * strength
		var root := center + ray * (5.0 + 30.0 * t) * strength
		var spur := ray.orthogonal() * (4.0 - 3.0 * t) * strength
		draw_colored_polygon(PackedVector2Array([root - spur, tip, root + spur]), ink)
	if age < 0.09:
		draw_circle(center, (10.0 - 7.0 * t) * strength, Color("#fff6d5"))

func _draw() -> void:
	# 宝可梦暗室对战舞台背景
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0a100e"))
	for gy in range(0, int(size.y - 150), 28):
		draw_line(Vector2(0, gy), Vector2(size.x, gy), Color(0.14, 0.22, 0.18, 0.28), 1.0)

	# 敌方与我方椭圆形站台
	var enemy_base := Vector2(640.0, 224.0)
	var ally_base := Vector2(246.0, 366.0)
	draw_circle(enemy_base, 72.0, Color(0.12, 0.18, 0.16, 0.65))
	draw_circle(ally_base, 84.0, Color(0.14, 0.22, 0.18, 0.72))

	var anim: String = GameState.battle_anim_phase
	var e_off := Vector2.ZERO
	var a_off := Vector2.ZERO
	var age := GameState.battle_hit_age()
	var kick := sin(clampf(age / 0.32, 0.0, 1.0) * PI) * maxf(0.0, 1.0 - age / 0.36) if age > 0.0 else 0.0
	var flash := age >= 0.0 and (age < 0.075 or (age > 0.15 and age < 0.21))
	if anim == "BOT_ATK":
		var swing := smoothstep(-0.24, 0.0, age) * (1.0 - smoothstep(0.0, 0.26, age))
		a_off = Vector2(40.0, -14.0) * swing
		e_off = Vector2(24.0, -8.0) * kick
	elif anim == "SHADOW_ATK":
		var swing := smoothstep(-0.26, 0.0, age) * (1.0 - smoothstep(0.0, 0.29, age))
		e_off = Vector2(-48.0, 22.0) * swing
		a_off = Vector2(-24.0, 7.0) * kick
	elif anim == "ULT_FX":
		e_off = Vector2(42.0, -18.0) * kick
	elif anim == "SHADOW_RETREAT":
		var rp: float = clampf(1.0 - GameState.battle_anim_timer / 1.25, 0.0, 1.0)
		e_off = Vector2(rp * 340.0, -rp * 30.0)

	# 敌方小黑剪影
	var shadow_ink := Color("#f5e6ba") if flash and (anim in ["BOT_ATK", "ULT_FX"] or (anim == "SHADOW_ATK" and GameState.battle_guarding)) else Color("#060807")
	var ec: Vector2 = enemy_base + e_off
	draw_line(ec + Vector2(-12, 0), ec + Vector2(-18, -72), shadow_ink, 9.0, true)
	draw_line(ec + Vector2(12, 0), ec + Vector2(18, -72), shadow_ink, 9.0, true)
	draw_rect(Rect2(ec.x - 20, ec.y - 134, 40, 66), shadow_ink)
	draw_line(ec + Vector2(-20, -124), ec + Vector2(-48, -56), shadow_ink, 7.0, true)
	draw_line(ec + Vector2(20, -124), ec + Vector2(48, -56), shadow_ink, 7.0, true)
	draw_circle(ec + Vector2(0, -154), 19.0, shadow_ink)
	draw_circle(ec + Vector2(-6, -156), 3.0, Color("#eef5f0"))
	draw_circle(ec + Vector2(6, -156), 3.0, Color("#eef5f0"))

	# 我方后排 Lian 简影 + 前排守护小车
	var lc := ally_base + Vector2(-86, -18)
	draw_circle(lc + Vector2(0, -76), 14.0, Color("#4ea09a"))
	draw_rect(Rect2(lc.x - 14, lc.y - 62, 28, 46), Color("#252930"))

	var chassis := Color("#d9f5f7") if anim == "SHADOW_ATK" and flash else Color("#46523b")
	var ac: Vector2 = ally_base + a_off
	for wx: float in [-34.0, 0.0, 34.0]:
		draw_circle(ac + Vector2(wx, -12), 16.0, Color("#1a1f1c"))
	draw_rect(Rect2(ac.x - 48, ac.y - 46, 96, 28), chassis)
	draw_rect(Rect2(ac.x - 26, ac.y - 114, 54, 70), chassis)
	draw_rect(Rect2(ac.x - 16, ac.y - 84, 34, 30), Color("#dfe3dc"))
	draw_rect(Rect2(ac.x - 12, ac.y - 80, 26, 22), Color("#e88c2c"))

	if anim == "BOT_DEF" or (anim == "SHADOW_ATK" and GameState.battle_guarding):
		draw_arc(ac + Vector2(12,-54), 57, -1.45, 1.18, 26, Color("#95d6e2"), 4, true)
	if anim in ["BOT_ATK", "ULT_FX"] or (anim == "SHADOW_ATK" and GameState.battle_guarding):
		_draw_impact(ec + Vector2(0, -92), age, Color("#f3b468"), 1.6 if anim == "ULT_FX" else 1.0)
	if anim == "SHADOW_ATK":
		_draw_impact(ac + Vector2(10, -63), age, Color("#98e7ed") if GameState.battle_guarding else Color("#ffe299"), 1.0)

	# 必杀蓄力后在命中帧放出一道脉冲。
	if anim == "ULT_FX" and age >= 0.0 and age < 0.32:
		draw_line(ac + Vector2(24, -70), ec + Vector2(0, -90), Color("#ffbe42"), 28.0, true)
		draw_line(ac + Vector2(24, -70), ec + Vector2(0, -90), Color("#fff6d6"), 12.0, true)
		draw_circle(ec + Vector2(0, -90), 68.0 + sin(_clock * 40.0) * 16.0, Color(1.0, 0.72, 0.24, 0.55))
		if age < 0.06:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.94, 0.78, 0.32))

	# 双方血条面板 + 回合指示
	_draw_hp_card(Vector2(38, 30), "不明黑影 // ENT-01", GameState.battle_shadow_hp, GameState.battle_shadow_max_hp, Color("#e04a3f"))
	_draw_hp_card(Vector2(size.x - 314, size.y - 236), "ROVER-01 (第%d回合)" % GameState.battle_round, GameState.battle_bot_hp, GameState.battle_bot_max_hp, Color("#5ee872"))
