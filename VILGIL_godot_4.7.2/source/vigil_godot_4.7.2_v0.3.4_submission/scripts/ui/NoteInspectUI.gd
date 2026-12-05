extends Control
class_name NoteInspectUI

## 小黑首次被赶出房间后掉落纸条的特写查看界面（内容：密码：2147483648，支持鼠标拖选复制）

var _pwd_rtl: RichTextLabel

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
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.size = size
	bg.color = Color(0.03, 0.045, 0.04, 0.96)
	add_child(bg)

	var paper := Control.new()
	paper.size = size
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.draw.connect(func():
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.47
		var pw: float = 470.0
		var ph: float = 250.0
		var rc := Rect2(cx - pw * 0.5, cy - ph * 0.5, pw, ph)
		# 纸张阴影与微皱旧纸底
		paper.draw_rect(Rect2(rc.position + Vector2(8, 10), rc.size), Color(0.0, 0.0, 0.0, 0.55))
		paper.draw_rect(rc, Color("#cfc6a8"))
		paper.draw_rect(rc, Color("#241e15"), false, 3.0)
		# 折痕与污渍线
		paper.draw_line(Vector2(rc.position.x + 12, cy), Vector2(rc.end.x - 12, cy - 6), Color(0.32, 0.28, 0.22, 0.25), 2.0)
		paper.draw_line(Vector2(cx - 24, rc.position.y + 10), Vector2(cx - 10, rc.end.y - 10), Color(0.32, 0.28, 0.22, 0.22), 2.0)
		var fnt: Font = ThemeDB.fallback_font
		paper.draw_string(fnt, Vector2(rc.position.x + 34, rc.position.y + 52), "【拾获纸条 // 凌乱字迹】", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#4c4232"))
		paper.draw_string(fnt, Vector2(rc.position.x + 34, rc.end.y - 18), "（可鼠标拖选下方密码按 Ctrl+C 复制）", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#5c503d"))
	)
	add_child(paper)

	_pwd_rtl = RichTextLabel.new()
	_pwd_rtl.bbcode_enabled = false
	_pwd_rtl.scroll_active = false
	_pwd_rtl.selection_enabled = true
	_pwd_rtl.deselect_on_focus_loss_enabled = false
	_pwd_rtl.context_menu_enabled = false
	_pwd_rtl.size = Vector2(360, 56)
	_pwd_rtl.position = Vector2((size.x - 360.0) * 0.5, size.y * 0.47 - 14.0)
	_pwd_rtl.add_theme_font_size_override("normal_font_size", 32)
	_pwd_rtl.add_theme_color_override("default_color", Color("#17130d"))
	_pwd_rtl.add_theme_color_override("selection_color", Color(0.24, 0.58, 0.34, 0.48))
	_pwd_rtl.text = "密码：2147483648"
	add_child(_pwd_rtl)

	var close_btn := Button.new()
	close_btn.text = "收起并记录  [E / Esc / 右键]"
	close_btn.size = Vector2(280, 44)
	close_btn.position = Vector2((size.x - 280.0) * 0.5, size.y - 84.0)
	close_btn.add_theme_stylebox_override("normal", _make_sb(Color("#192c21"), Color("#72c97e"), 2))
	close_btn.add_theme_stylebox_override("hover", _make_sb(Color("#254231"), Color("#a6e8ad"), 2))
	close_btn.add_theme_font_size_override("font_size", 17)
	close_btn.add_theme_color_override("font_color", Color("#e4f0e2"))
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.pressed.connect(func(): GameState.finish_inspect_dropped_note())
	add_child(close_btn)

func get_selected_text() -> String:
	if _pwd_rtl != null and visible:
		return _pwd_rtl.get_selected_text()
	return ""
