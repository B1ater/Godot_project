class_name PipeMap
extends RefCounted

## 管道连接、雷达坐标及小车和实体共用的路径采样。

const PIPE_GRAPH := {
	0: [1, 7],
	1: [0, 3],
	3: [1, 6],
	6: [3, 7],
	7: [0, 6],
}

const ROOM_RADAR_POS := {
	0: Vector2(0.22, 0.22),
	1: Vector2(0.50, 0.22),
	3: Vector2(0.78, 0.22),
	6: Vector2(0.78, 0.78),
	7: Vector2(0.22, 0.78),
}

const EDGES: Array[Array] = [[0, 1], [1, 3], [3, 6], [6, 7], [7, 0]]

const BENDS := {
	Vector2i(0, 1): [Vector2(0.22, 0.11), Vector2(0.50, 0.11)],
	Vector2i(1, 3): [Vector2(0.50, 0.11), Vector2(0.78, 0.11)],
	Vector2i(3, 6): [Vector2(0.90, 0.22), Vector2(0.90, 0.78)],
	Vector2i(6, 7): [Vector2(0.78, 0.90), Vector2(0.22, 0.90)],
	Vector2i(0, 7): [Vector2(0.10, 0.22), Vector2(0.10, 0.78)],
}

var _pipe_paths: Dictionary = {}

func waypoints(from_id: int, to_id: int) -> Array[Vector2]:
	var edge := Vector2i(from_id, to_id)
	if _pipe_paths.has(edge):
		return _pipe_paths[edge]
	var p_from: Vector2 = ROOM_RADAR_POS[from_id] as Vector2
	var p_to: Vector2 = ROOM_RADAR_POS[to_id] as Vector2
	var ordered_pair := Vector2i(mini(from_id, to_id), maxi(from_id, to_id))
	var path: Array[Vector2] = [p_from]
	var bends: Array = BENDS.get(ordered_pair, [])
	if from_id > to_id:
		for i in range(bends.size() - 1, -1, -1):
			path.append(bends[i])
	else:
		path.append_array(bends)
	path.append(p_to)
	path.make_read_only()
	_pipe_paths[edge] = path
	return path

static func sample_polyline(pts: Array[Vector2], t: float) -> Vector2:
	if pts.size() < 2:
		return pts[0] if pts.size() == 1 else Vector2(0.5, 0.5)
	var total_len: float = 0.0
	var seg_lens: Array[float] = []
	for i in range(pts.size() - 1):
		var d: float = pts[i].distance_to(pts[i + 1])
		seg_lens.append(d)
		total_len += d
	var target_d: float = clampf(t, 0.0, 1.0) * total_len
	var acc: float = 0.0
	for i in range(seg_lens.size()):
		var sl: float = seg_lens[i]
		if acc + sl >= target_d or i == seg_lens.size() - 1:
			var local_t: float = (target_d - acc) / maxf(0.0001, sl)
			return pts[i].lerp(pts[i + 1], clampf(local_t, 0.0, 1.0))
		acc += sl
	return pts[pts.size() - 1]

static func room_radar_position(room_id: int, local_pos: Vector2) -> Vector2:
	var base: Vector2 = ROOM_RADAR_POS[room_id] as Vector2
	var off := Vector2((local_pos.x - 0.5) * 0.09, (local_pos.y - 0.5) * 0.06)
	return base + off
