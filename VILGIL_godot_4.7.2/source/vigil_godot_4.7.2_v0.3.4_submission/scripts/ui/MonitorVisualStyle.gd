extends RefCounted

const PROFILES := {
	"cctv": {"name": "监控", "mark": "FRAME", "ink": "#91b2a5",
		"shape": "<path d='M10 15v-7h10m14 0h10v7m0 7v7H34m-14 0H10v-7'/><circle cx='27' cy='18.5' r='4'/>"},
	"radar_map": {"name": "雷达", "mark": "SWEEP", "ink": "#c0a879",
		"shape": "<circle cx='27' cy='18' r='13'/><path d='M27 18l9-9M20 23a8 8 0 0 1 5-12'/><circle cx='28' cy='18' r='1'/>"},
	"desktop": {"name": "工作台", "mark": "WINDOWS", "ink": "#8eb2bd",
		"shape": "<rect x='10' y='6' width='28' height='20' rx='1'/><path d='M10 11h28M39 12h7v17H18v-3'/><path d='M15 17h15m-15 4h10'/>"},
	"terminal": {"name": "主终端", "mark": "PROMPT", "ink": "#b0baa1",
		"shape": "<path d='M12 9l11 9-11 9m16 0h16'/>"},
	"laptop_login": {"name": "便携终端", "mark": "NODE", "ink": "#91b2bd",
		"shape": "<rect x='13' y='7' width='27' height='17' rx='2'/><path d='M13 24l-5 6h37l-5-6M23 27h7'/>"},
}

const STATES := {
	"pending": {"caption": "待处理", "tint": Color("#ffcf8a"), "bg": Color("#211911")},
	"complete": {"caption": "已完成", "tint": Color("#a6edbe"), "bg": Color("#101914")},
	"blocked": {"caption": "受阻", "tint": Color("#ffad99"), "bg": Color("#271817")},
	"info": {"caption": "观察", "tint": Color("#b6cfdd"), "bg": Color("#131c22")},
}

static func screen_profile(app: String) -> Dictionary:
	return PROFILES.get(app, PROFILES["cctv"])

static func state_style(state: String) -> Dictionary:
	return STATES.get(state, STATES["info"])

static func create_badge_texture(app: String) -> ImageTexture:
	var profile := screen_profile(app)
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='54' height='36' viewBox='0 0 54 36'><rect x='1' y='1' width='52' height='34' rx='4' fill='#1a211d' stroke='#48564e' stroke-width='2'/><g fill='none' stroke='%s' stroke-width='2.7' stroke-linecap='round' stroke-linejoin='round'>%s</g></svg>" % [profile.ink, profile.shape]
	var img := Image.new()
	if img.load_svg_from_string(svg, 2.0) != OK:
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func draw_state_mark(canvas: CanvasItem, center: Vector2, state: String, tint: Color, radius: float = 9.0) -> void:
	match state:
		"complete":
			canvas.draw_arc(center, radius, 0.0, TAU, 16, tint, 1.8, true)
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-4, 0), center + Vector2(-1, 3), center + Vector2(5, -4)]), tint, 2.0, true)
		"blocked":
			var top := center + Vector2(0, -radius)
			var a := center + Vector2(-radius, radius * 0.8)
			var b := center + Vector2(radius, radius * 0.8)
			canvas.draw_polyline(PackedVector2Array([top, a, b, top]), tint, 2.0, true)
			canvas.draw_line(center + Vector2(0, -4), center, tint, 1.8, true)
			canvas.draw_circle(center + Vector2(0, 4), 1.1, tint)
		"pending":
			canvas.draw_polyline(PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0), center + Vector2(0, radius), center + Vector2(-radius, 0), center + Vector2(0, -radius)]), tint, 2.0, true)
		_:
			canvas.draw_arc(center, radius, 0.0, TAU, 16, tint, 1.8, true)
			canvas.draw_circle(center, 2.0, tint)

static func box(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

static func style_chip(btn: Button, bg: Color, border: Color = Color("#4c5944"), font_size: int = 20) -> void:
	btn.add_theme_stylebox_override("normal", box(bg, border))
	btn.add_theme_stylebox_override("hover", box(bg.lightened(0.14), Color("#d49a45")))
	btn.add_theme_stylebox_override("pressed", box(bg.darkened(0.12), Color("#72c97e")))
	btn.add_theme_stylebox_override("focus", box(bg, border))
	btn.add_theme_color_override("font_color", Config.PAL.text_main)
	btn.add_theme_color_override("font_hover_color", Color("#f2e5c6"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
