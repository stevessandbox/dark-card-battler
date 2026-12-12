extends Node2D
## A viscous ribbon that follows one ground point.
##
## The path is sampled by distance, so a fast and a slow crawl lay the same
## curve. The newest point stays on the follower. Older samples thin out and
## fade, then drop off only after they have already gone transparent. A stop
## widens the head into a puddle; the next step pulls that puddle out into the
## ribbon again.
##
## Points are stored in logical ground space. Set `projection` to the
## battlefield's projection and the mesh is drawn in the same view space as a
## UnitView. With no projection, logical and view space are the same.


## Distance between committed samples. The live head closes anything shorter.
const SAMPLE_DISTANCE := 7.0
const LIFE := 4.8
const FADE_START := 1.6
const HALF_NEAR := 10.5
const PUDDLE_HALF := 22.0
const PUDDLE_REACH := 26.0
const SETTLE_SECONDS := 0.28

var projection: BattlefieldProjection

var _stations: Array[Dictionary] = []
var _time := 0.0
var _settle := 0.0
var _cursor := Vector2.ZERO
var _cursor_dist := 0.0
var _live := Vector2.ZERO
var _has_live := false
var _tris := PackedVector2Array()
var _cols := PackedColorArray()


func clear() -> void:
	_stations.clear()
	_time = 0.0
	_settle = 0.0
	_cursor = Vector2.ZERO
	_cursor_dist = 0.0
	_live = Vector2.ZERO
	_has_live = false
	_tris = PackedVector2Array()
	_cols = PackedColorArray()
	queue_redraw()


func follow(point: Vector2, delta: float, moving: bool) -> void:
	if delta <= 0.0:
		return
	_time += delta
	var before := _settle
	var goal := 0.0 if moving else 1.0
	_settle = move_toward(_settle, goal, delta / SETTLE_SECONDS)
	var inserted := _sample(point)
	_live = point
	_has_live = true
	_hold_head()
	var removed := _expire()
	var head_moved := inserted or removed or not is_equal_approx(_settle, before)
	if not head_moved and _stations.is_empty() and _tris.is_empty():
		return
	_rebuild()
	queue_redraw()


func station_count() -> int:
	return _path().size()


func station_point(index: int) -> Vector2:
	return _path()[index]


func station_half_width(index: int) -> float:
	return _metrics(_path())[index]["width"]


func station_alpha(index: int) -> float:
	return _metrics(_path())[index]["alpha"]


func station_view_point(index: int) -> Vector2:
	return _view_of(station_point(index))


func head_point() -> Vector2:
	if _has_live:
		return _live
	if _stations.is_empty():
		return Vector2.ZERO
	return _stations[-1]["point"]


func _sample(point: Vector2) -> bool:
	if _stations.is_empty():
		_commit(point)
		return true
	var turned := _commit_corner(point)
	var gap := point.distance_to(_cursor)
	if gap < SAMPLE_DISTANCE:
		return false
	var direction := (point - _cursor) / gap
	var remain := gap
	var inserted := turned
	while remain >= SAMPLE_DISTANCE:
		_cursor += direction * SAMPLE_DISTANCE
		_cursor_dist += SAMPLE_DISTANCE
		_stations.append({"point": _cursor, "born": _time, "dist": _cursor_dist})
		remain -= SAMPLE_DISTANCE
		inserted = true
	return inserted


## Keep the point where the crawl actually changed direction. Distance sampling
## would otherwise cut across that corner from the previous committed point.
func _commit_corner(point: Vector2) -> bool:
	if not _has_live or _live.distance_to(_cursor) <= 0.35 or _live.distance_to(point) <= 0.35:
		return false
	var inbound := _live - _cursor
	var outbound := point - _live
	if inbound.length_squared() <= 0.0001 or outbound.length_squared() <= 0.0001:
		return false
	if inbound.normalized().dot(outbound.normalized()) >= 0.85:
		return false
	_commit(_live)
	return true


func _commit(point: Vector2) -> void:
	var step := point.distance_to(_cursor) if not _stations.is_empty() else 0.0
	_cursor = point
	_cursor_dist += step
	_stations.append({"point": point, "born": _time, "dist": _cursor_dist})


## The sample under the follower stays fresh, so a puddle does not dry up and
## pop back while the Slimebug is still standing on it.
func _hold_head() -> void:
	if _stations.is_empty() or not _has_live:
		return
	var last := _stations.size() - 1
	var station: Dictionary = _stations[last]
	var at: Vector2 = station["point"]
	if at.distance_to(_live) > SAMPLE_DISTANCE:
		return
	station["born"] = _time
	_stations[last] = station


func _expire() -> bool:
	var removed := false
	while not _stations.is_empty() and _time - float(_stations[0]["born"]) >= LIFE:
		_stations.pop_front()
		removed = true
	return removed


func _path() -> PackedVector2Array:
	var points := PackedVector2Array()
	for station in _stations:
		points.append(station["point"])
	if _has_live and (points.is_empty() or points[points.size() - 1].distance_to(_live) > 0.35):
		points.append(_live)
	return points


func _metrics(points: PackedVector2Array) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var total := points.size()
	for index in total:
		var logical: Vector2 = points[index]
		var dist := _distance_at(logical, index, total)
		var age := _age_at(logical, index, total)
		var presence := 1.0 - smoothstep(FADE_START, LIFE, age)
		var wave := 0.84 + 0.16 * sin(dist * 0.23) + 0.07 * sin(dist * 0.57 + 1.4)
		var patch := exp(-pow((fposmod(dist, 44.0) / 44.0 - 0.32) / 0.07, 2.0))
		wave += patch * 0.5
		var half := HALF_NEAR * presence * wave
		var from_head := 0.0 if index == total - 1 else points[total - 1].distance_to(logical)
		if from_head < PUDDLE_REACH:
			var reach := 1.0 - from_head / PUDDLE_REACH
			half = lerpf(half, PUDDLE_HALF * reach, _settle)
		rows.append({
			"width": maxf(half, 0.0),
			"alpha": clampf(presence, 0.0, 1.0) * 0.66,
			"patch": patch,
		})
	return rows


func _distance_at(point: Vector2, index: int, total: int) -> float:
	if index < _stations.size():
		return float(_stations[index]["dist"])
	if _stations.is_empty():
		return 0.0
	return _cursor_dist + _cursor.distance_to(point)


func _age_at(_point: Vector2, index: int, _total: int) -> float:
	if index < _stations.size():
		return maxf(0.0, _time - float(_stations[index]["born"]))
	return 0.0


func _rebuild() -> void:
	_tris = PackedVector2Array()
	_cols = PackedColorArray()
	var points := _path()
	if points.is_empty():
		return
	var rows := _metrics(points)
	var normals := _normals(points)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var center := PackedVector2Array()
	for index in points.size():
		var width: float = rows[index]["width"]
		var view: Vector2 = _view_of(points[index])
		var normal: Vector2 = normals[index]
		center.append(view)
		left.append(view + normal * width)
		right.append(view - normal * width)
	for index in points.size() - 1:
		_add_joint(left, center, right, rows, index)
	_add_cap(points, rows, normals)


func _add_joint(left: PackedVector2Array, center: PackedVector2Array, right: PackedVector2Array, rows: Array[Dictionary], index: int) -> void:
	var next := index + 1
	_tri(left[index], center[index], left[next], _edge(rows, index), _core(rows, index), _edge(rows, next))
	_tri(left[next], center[index], center[next], _edge(rows, next), _core(rows, index), _core(rows, next))
	_tri(center[index], right[index], center[next], _core(rows, index), _edge(rows, index), _core(rows, next))
	_tri(center[next], right[index], right[next], _core(rows, next), _edge(rows, index), _edge(rows, next))


func _add_cap(points: PackedVector2Array, rows: Array[Dictionary], normals: PackedVector2Array) -> void:
	var last := points.size() - 1
	var radius: float = rows[last]["width"]
	if radius <= 0.4:
		return
	var centre: Vector2 = _view_of(points[last])
	var forward := Vector2.RIGHT
	if points.size() >= 2:
		var step: Vector2 = points[last] - points[last - 1]
		if step.length_squared() > 0.0001:
			forward = _view_dir(step).normalized()
	var normal := Vector2(-forward.y, forward.x)
	if normals.size() == points.size():
		normal = normals[last]
		forward = Vector2(normal.y, -normal.x)
	var core := _core(rows, last)
	var edge := _edge(rows, last)
	var turns := 8 if _settle < 0.65 else 14
	var sweep := PI if _settle < 0.65 else TAU
	var start := -PI * 0.5
	var previous := centre + normal * radius
	for step in turns:
		var angle := start + sweep * float(step + 1) / float(turns)
		var spoke := forward * sin(angle) + normal * cos(angle)
		var around := centre + spoke * radius
		_tri(centre, previous, around, core, edge, edge)
		previous = around


func _normals(points: PackedVector2Array) -> PackedVector2Array:
	var normals := PackedVector2Array()
	for index in points.size():
		var incoming := Vector2.ZERO
		var outgoing := Vector2.ZERO
		if index > 0:
			incoming = points[index] - points[index - 1]
		if index + 1 < points.size():
			outgoing = points[index + 1] - points[index]
		var tangent := outgoing if incoming.length_squared() <= 0.0001 else incoming
		if incoming.length_squared() > 0.0001 and outgoing.length_squared() > 0.0001:
			var a := incoming.normalized()
			var b := outgoing.normalized()
			if a.dot(b) > 0.45:
				tangent = (a + b).normalized()
		if tangent.length_squared() <= 0.0001:
			tangent = Vector2.RIGHT
		else:
			tangent = tangent.normalized()
		normals.append(Vector2(-tangent.y, tangent.x))
	return normals


func _core(rows: Array[Dictionary], index: int) -> Color:
	var alpha: float = rows[index]["alpha"]
	var patch: float = rows[index]["patch"]
	var color := Color(0.13, 0.34, 0.11, alpha)
	return color.lerp(Color(0.30, 0.46, 0.16, alpha), patch * 0.55)


func _edge(rows: Array[Dictionary], index: int) -> Color:
	var alpha: float = rows[index]["alpha"] * 0.55
	return Color(0.40, 0.55, 0.22, alpha)


func _tri(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	_tris.append(a)
	_tris.append(b)
	_tris.append(c)
	_cols.append(ca)
	_cols.append(cb)
	_cols.append(cc)


func _view_of(logical: Vector2) -> Vector2:
	if projection == null:
		return logical
	return projection.project(logical)


func _view_dir(logical_delta: Vector2) -> Vector2:
	return _view_of(logical_delta) - _view_of(Vector2.ZERO)


func _draw() -> void:
	var count := int(_tris.size() / 3.0)
	for index in count:
		var at := index * 3
		draw_polygon(
			PackedVector2Array([_tris[at], _tris[at + 1], _tris[at + 2]]),
			PackedColorArray([_cols[at], _cols[at + 1], _cols[at + 2]])
		)
