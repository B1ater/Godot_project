extends Node

## 全局常量、调色板、9 块显示器几何参数与镜头预设

const PAL := {
	"book_burgundy": Color("#4c261f"),
	"screen_bg": Color("#0a100c"),
	"screen_panel": Color("#121d15"),
	"glow_cyan": Color("#72c97e"),
	"glow_mint": Color("#68bf79"),
	"glow_amber": Color("#d99d43"),
	"glow_rose": Color("#c9423a"),
	"text_main": Color("#cdd6c4"),
	"text_muted": Color("#74826f"),
}

const CAMERA_PRESETS := {
	"menu_pos": Vector3(-2.08, 0.94, 1.24),
	"menu_target": Vector3(-0.52, 1.34, -1.28),
	"walk_mid_pos": Vector3(-0.42, 1.62, 0.56),
	"walk_mid_target": Vector3(0.0, 1.24, -1.32),
	"pre_sit_pos": Vector3(0.0, 1.48, 0.22),
	"pre_sit_target": Vector3(0.0, 1.26, -1.36),
	"seated_pos": Vector3(0.0, 1.29, 0.08),
	"seated_target": Vector3(0.0, 1.26, -1.38),
}

const CTRL00_APPROACH_END := 2.62
const CTRL00_M06_WAKE := 2.94

var monitor_specs: Array[Dictionary] = []

func _ready() -> void:
	_build_monitor_specs()

func _build_monitor_specs() -> void:
	monitor_specs.clear()
	var cols: Array[Dictionary] = [
		{ "yaw_deg": 24.0, "x": -0.964, "z": -1.252 },
		{ "yaw_deg": 8.0,  "x": -0.331, "z": -1.434 },
		{ "yaw_deg": -8.0, "x":  0.331, "z": -1.434 },
		{ "yaw_deg": -24.0,"x":  0.964, "z": -1.252 },
	]
	# 9 块屏全新内容分工：
	# M-01/02/04/07/08 = Sector-B 同一栋建筑的 5 路监控画面
	# M-03 = Sector-B 建筑俯视图 2D 示波器点阵雷达（呼应 5 路监控区域）
	# M-05 = 复古工业电脑桌面（含空文件夹“资料档案”）
	# M-06 = 桌面唯一主终端
	# LT-09 = 右侧笔记本屏保登录（whoami / 2147483648）-> 解锁后进入独立终端（统一回应 loading...）
	var meta: Array[Dictionary] = [
		{ "code": "M-01", "title": "CAM-01 // NORTH CORRIDOR", "subtitle": "监控 · 北翼主走廊",   "accent": PAL.glow_mint,   "app": "cctv",      "cctv_tex": "cctv_cam01", "cam_code": "CAM-01", "room_name": "B2-北翼主走廊" },
		{ "code": "M-02", "title": "CAM-02 // AIRLOCK",        "subtitle": "监控 · 气闸隔离门厅", "accent": PAL.glow_mint,   "app": "cctv",      "cctv_tex": "cctv_cam02", "cam_code": "CAM-02", "room_name": "B2-气闸隔离门厅" },
		{ "code": "M-03", "title": "RADAR // SECTOR-B FLOOR",  "subtitle": "建筑俯视声呐雷达",   "accent": PAL.glow_rose,   "app": "radar_map", "cctv_tex": "",           "cam_code": "",       "room_name": "" },
		{ "code": "M-04", "title": "CAM-04 // POWER CONDUIT",  "subtitle": "监控 · 配电管道间",   "accent": PAL.glow_mint,   "app": "cctv",      "cctv_tex": "cctv_cam04", "cam_code": "CAM-04", "room_name": "B2-配电管道间" },
		{ "code": "M-05", "title": "DESK // VIGIL-OS",         "subtitle": "本地电脑桌面",       "accent": PAL.glow_cyan,   "app": "desktop",   "cctv_tex": "",           "cam_code": "",       "room_name": "" },
		{ "code": "M-06", "title": "CORE://CONSOLE",           "subtitle": "主控指令终端",       "accent": PAL.glow_cyan,   "app": "terminal",  "cctv_tex": "",           "cam_code": "",       "room_name": "" },
		{ "code": "M-07", "title": "CAM-07 // EAST WING",      "subtitle": "监控 · 东翼观察走廊", "accent": PAL.glow_mint,   "app": "cctv",      "cctv_tex": "cctv_cam07", "cam_code": "CAM-07", "room_name": "B2-东翼观察走廊" },
		{ "code": "M-08", "title": "CAM-08 // FREIGHT LIFT",   "subtitle": "监控 · 货运电梯前厅", "accent": PAL.glow_mint,   "app": "cctv",      "cctv_tex": "cctv_cam08", "cam_code": "CAM-08", "room_name": "B2-货运电梯前厅" },
	]
	var rows: Array[Dictionary] = [
		{ "y": 1.506, "pitch_deg": 14.0, "normal_offset": 0.052 },
		{ "y": 1.078, "pitch_deg": -7.0, "normal_offset": 0.026 },
	]

	var id: int = 0
	for r: Dictionary in rows:
		for c: Dictionary in cols:
			var m: Dictionary = meta[id]
			var yaw_rad: float = deg_to_rad(float(c.yaw_deg))
			var nx: float = sin(yaw_rad)
			var nz: float = cos(yaw_rad)
			monitor_specs.append({
				"id": id,
				"code": m.code,
				"title": m.title,
				"subtitle": m.subtitle,
				"accent": m.accent,
				"app": m.app,
				"cctv_tex": m.cctv_tex,
				"cam_code": m.cam_code,
				"room_name": m.room_name,
				"pos": Vector3(float(c.x) + nx * float(r.normal_offset), float(r.y), float(c.z) + nz * float(r.normal_offset)),
				"rot_deg": Vector3(float(r.pitch_deg), float(c.yaw_deg), 0.0),
				"world_size": Vector2(0.66, 0.43),
				"px_size": Vector2i(880, 576),
				"focus_dist": 0.60,
				"is_laptop": false,
				"allow_zoom": true,
			})
			id += 1

	# 第 9 块屏：摆放在右侧大屁股 CRT 顶部的笔记本（屏保登录 -> 独立终端，不启用桌面 8 屏缩放）
	monitor_specs.append({
		"id": 8,
		"code": "LT-09",
		"title": "NODE://LAPTOP",
		"subtitle": "便携终端 · whoami",
		"accent": PAL.glow_cyan,
		"app": "laptop_login",
		"cctv_tex": "",
		"cam_code": "",
		"room_name": "",
		"pos": Vector3(1.869, 1.170, -0.910),
		"rot_deg": Vector3(-10.0, -46.0, 0.0),
		"world_size": Vector2(0.44, 0.28),
		"px_size": Vector2i(800, 512),
		"focus_dist": 0.49,
		"is_laptop": true,
		"allow_zoom": false,
	})
