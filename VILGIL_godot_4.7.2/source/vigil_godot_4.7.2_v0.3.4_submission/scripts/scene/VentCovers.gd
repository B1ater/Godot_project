class_name VentCovers
extends RefCounted

const FRAMES := {
	0: [Vector2(115, 330), Vector2(205, 308), Vector2(205, 384), Vector2(115, 432)],
	1: [Vector2(314, 282), Vector2(365, 282), Vector2(365, 344), Vector2(314, 344)],
	3: [Vector2(476, 282), Vector2(530, 282), Vector2(530, 343), Vector2(476, 343)],
	6: [Vector2(685, 340), Vector2(770, 375), Vector2(770, 463), Vector2(685, 411)],
	7: [Vector2(536, 287), Vector2(587, 287), Vector2(587, 350), Vector2(536, 350)],
}

const SEAL_TIME := 10.0
const TOSS_TIME := 0.76
var rooms: Dictionary = {}
var completions := 0
var day1_cam02_done := false

func _init() -> void:
	for id: int in FRAMES:
		rooms[id] = {"mounted": id != 1, "sealed": false, "lock": 0.0, "flight": 0.0, "lifted": false}

func can_repair(day: int, id: int) -> bool:
	if not rooms.has(id) or float(rooms[id].flight) > 0.0:
		return false
	if day > 1:
		return (not bool(rooms[id].mounted)) or (not bool(rooms[id].sealed))
	return id == 1 and not bool(rooms[id].mounted)

func reinforce(day: int, id: int) -> void:
	if not can_repair(day, id):
		return
	rooms[id].mounted = true
	rooms[id].sealed = true
	rooms[id].lock = SEAL_TIME
	completions += 1
	if day == 1 and id == 1:
		day1_cam02_done = true

func dislodge(id: int, lifted: bool) -> void:
	if not rooms[id].mounted:
		return
	rooms[id].mounted = false
	rooms[id].sealed = false
	rooms[id].flight = TOSS_TIME
	rooms[id].lifted = lifted

func tick(delta: float) -> void:
	for id: int in rooms:
		var room: Dictionary = rooms[id]
		room.lock = maxf(0.0, float(room.lock) - delta)
		room.flight = maxf(0.0, float(room.flight) - delta)

func snapshot() -> Dictionary:
	var data := {}
	for id: int in rooms:
		var room: Dictionary = rooms[id]
		data[str(id)] = {"mounted": room.mounted, "sealed": room.sealed, "lock": room.lock}
	return {"rooms": data, "count": completions, "cam02_done": day1_cam02_done}

func restore(data: Dictionary, day: int) -> void:
	completions = maxi(0, int(data.get("count", 0)))
	day1_cam02_done = bool(data.get("cam02_done", day > 1))
	var saved: Dictionary = data.get("rooms", {})
	for id: int in rooms:
		var slot: Dictionary = saved.get(str(id), {})
		var mounted := bool(slot.get("mounted", id != 1))
		rooms[id] = {"mounted": mounted, "sealed": mounted and bool(slot.get("sealed", false)),
			"lock": clampf(float(slot.get("lock", 0.0)), 0.0, SEAL_TIME), "flight": 0.0, "lifted": false}

func held(id: int) -> bool:
	return rooms[id].lifted and rooms[id].flight > TOSS_TIME * 0.72

func plate_points(id: int) -> PackedVector2Array:
	var frame := PackedVector2Array(FRAMES[id])
	var center := (frame[0] + frame[1] + frame[2] + frame[3]) * 0.25
	var sign_x := 1.0 if center.x < 440.0 else -1.0
	var floor_center := Vector2(center.x + sign_x * 53.0, maxf(frame[2].y, frame[3].y) + 48.0)
	var t := 1.0 - float(rooms[id].flight) / TOSS_TIME
	var lifted := bool(rooms[id].lifted)
	var start := center + Vector2(sign_x * 12.0, -10.0) if lifted else center
	var u := clampf((t - 0.27) / 0.73, 0.0, 1.0) if lifted else t
	var point := start.lerp(floor_center, u)
	point.y -= sin(PI * u) * (37.0 if lifted else 58.0)
	if lifted and t < 0.27:
		point = center.lerp(start, smoothstep(0.0, 0.27, t))
	var result := PackedVector2Array()
	for corner in frame:
		var v := corner - center
		var flattened := Vector2(v.x + v.y * sign_x * 0.27, v.y * 0.26)
		result.append(point + v.lerp(flattened, u).rotated(sign_x * (0.17 * u + 0.38 * sin(PI * u))))
	return result

func draw_room(canvas: CanvasItem, id: int) -> void:
	var room: Dictionary = rooms[id]
	if room.mounted and not room.sealed:
		return
	var frame := PackedVector2Array(FRAMES[id])
	var plate := frame if room.mounted else plate_points(id)
	if not room.mounted:
		canvas.draw_colored_polygon(frame, Color("#0a1110"))
		for i in range(1, 4):
			var depth := float(i) * 0.18
			var center := (frame[0] + frame[2]) * 0.5
			var lip := PackedVector2Array()
			for corner in frame:
				lip.append(corner.lerp(center, depth))
			lip.append(lip[0])
			canvas.draw_polyline(lip, Color("#1d2b27").darkened(depth * 0.8), 1.5, true)
	canvas.draw_colored_polygon(plate, Color("#343e39"))
	for n in range(1, 7):
		var v := float(n) / 7.0
		var a := plate[0].lerp(plate[3], v)
		var b := plate[1].lerp(plate[2], v)
		canvas.draw_line(a.lerp(b, 0.10), b.lerp(a, 0.10), Color("#151e1a"), 2.5, true)
	var rim := plate.duplicate()
	rim.append(plate[0])
	canvas.draw_polyline(rim, Color("#9a9a71") if room.sealed else Color("#687269"), 2.8, true)
	for corner in plate:
		canvas.draw_circle(corner.lerp((plate[0] + plate[2]) * 0.5, 0.14), 1.7, Color("#bab89a"))
