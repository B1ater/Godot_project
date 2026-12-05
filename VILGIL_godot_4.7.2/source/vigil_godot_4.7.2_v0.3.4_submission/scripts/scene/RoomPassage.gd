class_name RoomPassage
extends RefCounted

# 每条绿门边同时定义可达性、两侧门框与监控画面的出入方向。
const FRAMES := {
	0: {
		1: [Vector2(720, 161), Vector2(810, 121), Vector2(810, 536), Vector2(720, 484)],
		7: [Vector2(402, 216), Vector2(477, 216), Vector2(477, 341), Vector2(402, 341)],
	},
	1: {
		0: [Vector2(65, 136), Vector2(155, 173), Vector2(155, 478), Vector2(65, 526)],
		3: [Vector2(725, 174), Vector2(814, 136), Vector2(814, 526), Vector2(725, 478)],
	},
	3: {
		1: [Vector2(59, 139), Vector2(167, 179), Vector2(167, 474), Vector2(59, 525)],
		6: [Vector2(379, 231), Vector2(464, 231), Vector2(464, 360), Vector2(379, 360)],
	},
	6: {
		3: [Vector2(420, 217), Vector2(494, 217), Vector2(494, 338), Vector2(420, 338)],
		7: [Vector2(59, 132), Vector2(155, 175), Vector2(155, 481), Vector2(59, 527)],
	},
	7: {
		0: [Vector2(65, 150), Vector2(153, 186), Vector2(153, 477), Vector2(65, 529)],
		6: [Vector2(728, 186), Vector2(814, 150), Vector2(814, 529), Vector2(728, 477)],
	},
}

const OPEN_TIME := 0.32
const WALK_TIME := 0.65
const HANDOFF := OPEN_TIME + WALK_TIME
const TOTAL_TIME := HANDOFF + WALK_TIME + 0.34

var from_room := -1
var to_room := -1
var elapsed := 0.0
var origin := Vector2.ZERO
var landing := Vector2.ZERO

static func side(room: int, neighbor: int) -> Vector2:
	var frame: Array = FRAMES[room][neighbor]
	var x: float = (frame[2].x + frame[3].x) * 0.5
	if x < 250.0:
		return Vector2.LEFT
	if x > 630.0:
		return Vector2.RIGHT
	return Vector2.UP

static func approach(room: int, neighbor: int) -> Vector2:
	var direction := side(room, neighbor)
	if direction == Vector2.UP:
		return Vector2(0.50, 0.38)
	return Vector2(0.50 + 0.29 * direction.x, 0.60)

static func exit_requested(room: int, neighbor: int, pos: Vector2, motion: Vector2) -> bool:
	var direction := side(room, neighbor)
	if motion.dot(direction) <= 0.1:
		return false
	if direction == Vector2.UP:
		return pos.y <= 0.38 and absf(pos.x - 0.50) <= 0.10
	return (pos.x - 0.50) * direction.x >= 0.289 and absf(pos.y - 0.59) <= 0.15

static func shortest_route(start: int, goal: int) -> Array[int]:
	var result: Array[int] = []
	if not FRAMES.has(start) or not FRAMES.has(goal) or start == goal:
		return result
	var frontier: Array[int] = [start]
	var previous: Dictionary = {start: -1}
	while not frontier.is_empty():
		var here: int = frontier.pop_front()
		if here == goal:
			break
		for neighbor: int in FRAMES[here]:
			if not previous.has(neighbor):
				previous[neighbor] = here
				frontier.append(neighbor)
	if previous.has(goal):
		var room := goal
		while room != start:
			result.push_front(room)
			room = previous[room]
	return result

func begin(room: int, neighbor: int, pos: Vector2) -> void:
	from_room = room
	to_room = neighbor
	origin = pos
	landing = approach(neighbor, room) - side(neighbor, room) * 0.10
	elapsed = 0.0

func reset() -> void:
	from_room = -1
	to_room = -1
	elapsed = 0.0

func includes(room: int) -> bool:
	return to_room >= 0 and (room == from_room or room == to_room)

func other(room: int) -> int:
	return to_room if room == from_room else from_room

func travel() -> float:
	return smoothstep(OPEN_TIME, HANDOFF + WALK_TIME, elapsed)

func depth(room: int) -> float:
	if room == from_room:
		return smoothstep(OPEN_TIME, HANDOFF, elapsed)
	return 1.0 - smoothstep(HANDOFF, HANDOFF + WALK_TIME, elapsed)

func openness(room: int) -> float:
	var start := 0.0 if room == from_room else HANDOFF - OPEN_TIME
	var end := HANDOFF if room == from_room else HANDOFF + WALK_TIME
	return smoothstep(start, start + OPEN_TIME, elapsed) * (1.0 - smoothstep(end, end + 0.34, elapsed))

func screen_pose(room: int, foot: Vector2, scale_factor: float, actor_size: Vector2) -> Vector3:
	var frame: Array = FRAMES[room][other(room)]
	var lower: Vector2 = (frame[2] + frame[3]) * 0.5
	var upper: Vector2 = (frame[0] + frame[1]) * 0.5
	var width: float = absf(frame[1].x - frame[0].x)
	var fit := minf(width / actor_size.x, (lower.y - upper.y) / actor_size.y)
	var inside := lower.lerp(upper, 0.10) + side(room, other(room)) * Vector2(8, 2)
	var t := depth(room)
	var p := foot.lerp(inside, t)
	return Vector3(p.x, p.y, lerpf(scale_factor, minf(scale_factor, fit * 0.83), t))
