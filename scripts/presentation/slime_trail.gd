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
## Sickly yellow-green. Green stays dominant. The middle is darker than the rim.
const CORE_COLOR := Color(0.18, 0.30, 0.08, 1.0)
const PATCH_COLOR := Color(0.30, 0.42, 0.11, 1.0)
const EDGE_COLOR := Color(0.40, 0.50, 0.15, 1.0)
const BUBBLE_COLOR := Color(0.55, 0.62, 0.28, 1.0)
const MAX_BUBBLES := 8
const BUBBLE_LIFE := 0.7
const BUBBLE_GAP := 0.48
## Enemies standing on the ribbon. Friendlies keep their full speed. Overlaps do not stack.
const SLOW_SCALE := 0.8

## Side that laid this ribbon. That side is not slowed by it.
var owner_team: BattleUnit.Team = BattleUnit.Team.FRIENDLY

var projection: BattlefieldProjection

var _stations: Array[Dictionary] = []
var _time := 0.0
var _settle := 0.0
var _cursor := Vector2.ZERO
var _cursor_dist := 0.0
var _live := Vector2.ZERO
var _has_live := false
var _moving := false
var _stretch := 1.0
var _sharp_joins := 0
var _head_radius_span := 0.0
var _tail_radius_span := 0.0
var _head_stretch := 1.0
var _bubbles: Array[Dictionary] = []
var _bubble_wait := 0.2
var _bubbles_finished := 0
var _tris := PackedVector2Array()
var _cols := PackedColorArray()
var _hit_points := PackedVector2Array()
var _hit_widths := PackedFloat32Array()
var _hit_bounds := Rect2()
var _hit_ready := false


func clear() -> void:
	_stations.clear()
	_time = 0.0
	_settle = 0.0
	_cursor = Vector2.ZERO
	_cursor_dist = 0.0
	_live = Vector2.ZERO
	_has_live = false
	_moving = false
	_stretch = 1.0
	_sharp_joins = 0
	_head_radius_span = 0.0
	_tail_radius_span = 0.0
	_head_stretch = 1.0
	_bubbles.clear()
	_bubble_wait = 0.2
	_bubbles_finished = 0
	_tris = PackedVector2Array()
	_cols = PackedColorArray()
	_hit_points = PackedVector2Array()
	_hit_widths = PackedFloat32Array()
	_hit_bounds = Rect2()
	_hit_ready = false
	queue_redraw()


func follow(point: Vector2, delta: float, moving: bool) -> void:
	if delta <= 0.0:
		return
	_time += delta
	var before := _settle
	var stretch_before := _stretch
	var goal := 0.0 if moving else 1.0
	_settle = move_toward(_settle, goal, delta / SETTLE_SECONDS)
	_moving = moving
	var stretch_goal := 1.0
	if moving and _settle > 0.12:
		stretch_goal = 1.42
	_stretch = move_toward(_stretch, stretch_goal, delta * 2.0)
	var bubbles_were := _bubbles.size()
	_tick_bubbles(delta)
	var live_shifted := not _has_live or _live.distance_to(point) > 0.05
	var inserted := _sample(point)
	_live = point
	_has_live = true
	_hold_head()
	var removed := _expire()
	var bubbles_dirty := not _bubbles.is_empty() or _bubbles.size() != bubbles_were
	var changed := inserted or removed or live_shifted or bubbles_dirty or _any_fading()
	changed = changed or not is_equal_approx(_settle, before) or not is_equal_approx(_stretch, stretch_before)
	if not changed and not _tris.is_empty():
		return
	if not changed and _stations.is_empty() and _tris.is_empty():
		return
	_rebuild()
	queue_redraw()


## Keeps a finished ribbon fading where it was laid. No new slime is deposited.
func age(delta: float) -> void:
	if delta <= 0.0:
		return
	var froze := false
	if _has_live:
		var frozen := true
		if not _stations.is_empty():
			var last: Vector2 = _stations[_stations.size() - 1]["point"]
			frozen = last.distance_to(_live) <= 0.35
		if not frozen or _stations.is_empty():
			_commit(_live)
		_has_live = false
		froze = true
	_time += delta
	_moving = false
	var bubbles_were := _bubbles.size()
	_tick_bubbles(delta)
	var removed := _expire()
	if froze or removed or _bubbles.size() != bubbles_were or not _bubbles.is_empty() or _any_fading():
		_hit_ready = false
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


## True when this ground point sits inside the ribbon or its head, not merely
## inside the trail's bounding rectangle. A faded stretch does not count.
func covers(point: Vector2) -> bool:
	if not _hit_ready:
		_refresh_hit_cache()
	var count := _hit_points.size()
	if count == 0 or not _hit_bounds.has_point(point):
		return false
	for index in count - 1:
		var width := _width_at(point, _hit_points[index], _hit_points[index + 1], _hit_widths[index], _hit_widths[index + 1])
		if width > 0.4:
			return true
	var radius := _hit_widths[count - 1]
	return radius > 0.4 and point.distance_to(_hit_points[count - 1]) <= radius


## Movement multiplier for one ground point. 1 off the slime, and for the side
## that laid it. On the slime an enemy keeps 80 percent, however many loops
## cross that point.
func travel_scale(team: BattleUnit.Team, point: Vector2) -> float:
	if team == owner_team or not covers(point):
		return 1.0
	return SLOW_SCALE


func sharp_joins() -> int:
	return _sharp_joins


func head_radius_span() -> float:
	return _head_radius_span


func tail_radius_span() -> float:
	return _tail_radius_span


func head_stretch() -> float:
	return _head_stretch


func bubble_count() -> int:
	return _bubbles.size()


func bubbles_finished() -> int:
	return _bubbles_finished


## Every bubble sits in the ribbon, rises only a few pixels, and stays under the cap.
func bubbles_contained() -> bool:
	if _bubbles.is_empty():
		return false
	for bubble in _bubbles:
		var at: Vector2 = bubble["at"]
		var rise: float = bubble["rise"]
		if not covers(at) or rise < 0.0 or rise > 4.2:
			return false
		if _has_live and at.distance_to(_live) < 14.0:
			return false
	return true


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
	_sharp_joins = 0
	_head_radius_span = 0.0
	_tail_radius_span = 0.0
	_head_stretch = 1.0
	var points := _path()
	if points.is_empty():
		return
	var rows := _metrics(points)
	for index in points.size() - 1:
		_add_segment(points, rows, index)
	for index in range(1, points.size() - 1):
		_add_round_join(points, rows, index)
	_add_tail(points, rows)
	_add_head(points, rows)
	_draw_bubbles(points, rows)
	_refresh_hit_cache()


func _add_segment(points: PackedVector2Array, rows: Array[Dictionary], index: int) -> void:
	var next := index + 1
	var step: Vector2 = points[next] - points[index]
	if step.length_squared() <= 0.0001:
		return
	var tangent := step.normalized()
	var normal := Vector2(-tangent.y, tangent.x)
	var width_a: float = rows[index]["width"]
	var width_b: float = rows[next]["width"]
	var centre_a := _view_of(points[index])
	var centre_b := _view_of(points[next])
	var left_a := centre_a + normal * width_a
	var right_a := centre_a - normal * width_a
	var left_b := centre_b + normal * width_b
	var right_b := centre_b - normal * width_b
	_tri(left_a, centre_a, left_b, _edge(rows, index), _core(rows, index), _edge(rows, next))
	_tri(left_b, centre_a, centre_b, _edge(rows, next), _core(rows, index), _core(rows, next))
	_tri(centre_a, right_a, centre_b, _core(rows, index), _edge(rows, index), _core(rows, next))
	_tri(centre_b, right_a, right_b, _core(rows, next), _edge(rows, index), _edge(rows, next))


## A disc of the local width rounds a corner. It stays inside that radius, so a
## tight turn overlaps itself instead of growing a spike or opening a gap.
func _add_round_join(points: PackedVector2Array, rows: Array[Dictionary], index: int) -> void:
	var width: float = rows[index]["width"]
	if width <= 0.4:
		return
	var incoming: Vector2 = points[index] - points[index - 1]
	var outgoing: Vector2 = points[index + 1] - points[index]
	if incoming.length_squared() <= 0.0001 or outgoing.length_squared() <= 0.0001:
		return
	var tin := incoming.normalized()
	var tout := outgoing.normalized()
	var turn := tin.dot(tout)
	if turn > 0.985:
		return
	var steps := 8 if turn > 0.45 else 12
	var centre := _view_of(points[index])
	var core := _core(rows, index)
	var edge := _edge(rows, index)
	var previous := centre + Vector2(width, 0.0)
	for step in steps:
		var angle := TAU * float(step + 1) / float(steps)
		var around := centre + Vector2(cos(angle), sin(angle)) * width
		_tri(centre, previous, around, core, edge, edge)
		previous = around
	if turn < 0.9:
		_sharp_joins += 1


## The first sample is a blob, not a cut ribbon. It stays put while the crawl
## pulls the body out of it, and the facing follows whichever way that crawl left.
func _add_tail(points: PackedVector2Array, rows: Array[Dictionary]) -> void:
	if points.size() < 2:
		return
	var radius: float = rows[0]["width"]
	if radius <= 0.4:
		return
	var centre: Vector2 = _view_of(points[0])
	var outward: Vector2 = points[0] - points[1]
	if outward.length_squared() <= 0.0001:
		outward = Vector2.LEFT
	else:
		outward = outward.normalized()
	var side := Vector2(-outward.y, outward.x)
	var span := _add_blob(centre, outward, side, radius, _distance_at(points[0], 0, points.size()), _core(rows, 0), _edge(rows, 0), 1.0, true)
	_tail_radius_span = span


func _add_head(points: PackedVector2Array, rows: Array[Dictionary]) -> void:
	var last := points.size() - 1
	var radius: float = rows[last]["width"]
	if radius <= 0.4:
		return
	var centre: Vector2 = _view_of(points[last])
	var forward := Vector2.RIGHT
	if points.size() >= 2:
		var step: Vector2 = points[last] - points[last - 1]
		if step.length_squared() > 0.0001:
			forward = step.normalized()
	var side := Vector2(-forward.y, forward.x)
	var stretch := _stretch
	_head_stretch = stretch
	var dist := _distance_at(points[last], last, points.size())
	_head_radius_span = _add_blob(centre, forward, side, radius, dist, _core(rows, last), _edge(rows, last), stretch, _settle > 0.2)
	if points.size() == 1:
		_tail_radius_span = _head_radius_span


## One closed, lumpy disc. `forward` is the axis the blob is allowed to stretch along.
func _add_blob(centre: Vector2, forward: Vector2, side: Vector2, radius: float, dist: float, core: Color, edge: Color, stretch: float, puddle: bool) -> float:
	var turns := 12 if puddle else 8
	var smallest := radius * 4.0
	var largest := 0.0
	var previous := centre
	var started := false
	var first := centre
	for step in turns:
		var angle := TAU * float(step) / float(turns)
		var lump := 1.0 + 0.08 * sin(angle * 3.0 + dist * 0.2) + 0.05 * sin(angle * 5.0 + 1.3)
		if puddle:
			lump += 0.11 * sin(angle * 2.0 + dist) + 0.07 * sin(angle * 4.0 + 0.6)
		var spoke_radius := radius * lump
		smallest = minf(smallest, spoke_radius)
		largest = maxf(largest, spoke_radius)
		var spoke := forward * cos(angle) * spoke_radius * stretch + side * sin(angle) * spoke_radius
		var around := centre + spoke
		if step == 0:
			first = around
		if started:
			_tri(centre, previous, around, core, edge, edge)
		previous = around
		started = true
	if started:
		_tri(centre, previous, first, core, edge, edge)
	return largest - smallest


func _tick_bubbles(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for bubble in _bubbles:
		bubble["age"] = float(bubble["age"]) + delta
		var life: float = bubble["life"]
		var age: float = bubble["age"]
		if age >= life:
			_bubbles_finished += 1
			continue
		bubble["rise"] = minf(4.0, age / life * 4.0)
		if not covers(bubble["at"]):
			_bubbles_finished += 1
			continue
		kept.append(bubble)
	_bubbles = kept
	_bubble_wait -= delta
	if _bubble_wait > 0.0 or _bubbles.size() >= MAX_BUBBLES:
		return
	_bubble_wait = BUBBLE_GAP
	_spawn_bubble()


func _spawn_bubble() -> void:
	var points := _path()
	if points.size() < 4:
		return
	var rows := _metrics(points)
	var newest := points.size() - 4
	var oldest := maxi(1, newest - 6)
	if newest < oldest:
		return
	var slot := oldest + posmod(int(_time * 5.0), newest - oldest + 1)
	var width: float = rows[slot]["width"]
	var alpha: float = rows[slot]["alpha"]
	if width < 2.0 or alpha < 0.12:
		return
	var incoming := Vector2.RIGHT
	if slot > 0:
		incoming = points[slot] - points[slot - 1]
	if incoming.length_squared() <= 0.0001:
		incoming = Vector2.RIGHT
	var normal := Vector2(-incoming.normalized().y, incoming.normalized().x)
	var sway := sin(_time * 8.0 + float(slot)) * width * 0.35
	var at: Vector2 = points[slot] + normal * sway
	if _has_live and at.distance_to(_live) < 16.0:
		return
	if not covers(at):
		return
	var scale := 0.75 + 0.5 * absf(sin(_time * 3.1 + float(slot)))
	_bubbles.append({
		"at": at,
		"age": 0.0,
		"life": BUBBLE_LIFE * scale,
		"radius": lerpf(1.15, 2.35, absf(sin(_time * 2.2 + float(slot) * 0.7))),
		"rise": 0.0,
	})


func _draw_bubbles(points: PackedVector2Array, rows: Array[Dictionary]) -> void:
	for bubble in _bubbles:
		var at: Vector2 = bubble["at"]
		if not covers(at):
			continue
		var age: float = bubble["age"]
		var life: float = bubble["life"]
		var along := clampf(age / life, 0.0, 1.0)
		var swell := 1.0 + 0.35 * sin(along * PI)
		if along > 0.72:
			swell *= lerpf(1.0, 1.25, (along - 0.72) / 0.28)
		var fade := 1.0
		if along < 0.18:
			fade = along / 0.18
		elif along > 0.72:
			fade = 1.0 - (along - 0.72) / 0.28
		var presence := _bubble_presence(at, points, rows)
		var alpha := clampf(fade, 0.0, 1.0) * presence * 0.42
		if alpha <= 0.02:
			continue
		var radius: float = float(bubble["radius"]) * swell
		var centre := _view_of(at) + Vector2(0.0, -float(bubble["rise"]))
		var fill := Color(BUBBLE_COLOR.r, BUBBLE_COLOR.g, BUBBLE_COLOR.b, alpha)
		var rim := Color(EDGE_COLOR.r, EDGE_COLOR.g, EDGE_COLOR.b, alpha * 0.65)
		var previous := centre + Vector2(radius, 0.0)
		for step in 5:
			var angle := TAU * float(step + 1) / 5.0
			var around := centre + Vector2(cos(angle), sin(angle)) * radius
			_tri(centre, previous, around, fill, rim, rim)
			previous = around


func _bubble_presence(at: Vector2, points: PackedVector2Array, rows: Array[Dictionary]) -> float:
	var best := 0.0
	for index in points.size():
		var span: float = at.distance_to(points[index])
		var width: float = rows[index]["width"]
		if width <= 0.4 or span > width:
			continue
		best = maxf(best, float(rows[index]["alpha"]))
	return best


func _core(rows: Array[Dictionary], index: int) -> Color:
	var alpha: float = rows[index]["alpha"]
	var patch: float = rows[index]["patch"]
	var color := Color(CORE_COLOR.r, CORE_COLOR.g, CORE_COLOR.b, alpha)
	return color.lerp(Color(PATCH_COLOR.r, PATCH_COLOR.g, PATCH_COLOR.b, alpha), patch * 0.55)


func _edge(rows: Array[Dictionary], index: int) -> Color:
	var alpha: float = rows[index]["alpha"] * 0.55
	return Color(EDGE_COLOR.r, EDGE_COLOR.g, EDGE_COLOR.b, alpha)


## Half-width where the point meets this segment, or -1 when it misses the slime.
func _width_at(point: Vector2, start: Vector2, finish: Vector2, start_width: float, finish_width: float) -> float:
	var span := finish - start
	var length_sq := span.length_squared()
	var along := 0.0
	if length_sq > 0.0001:
		along = clampf((point - start).dot(span) / length_sq, 0.0, 1.0)
	var closest := start + span * along
	var width := lerpf(start_width, finish_width, along)
	if width <= 0.4 or point.distance_to(closest) > width:
		return -1.0
	return width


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


func _any_fading() -> bool:
	for station in _stations:
		var age := _time - float(station["born"])
		if age >= FADE_START and age < LIFE:
			return true
	return false


func _refresh_hit_cache() -> void:
	var points := _path()
	var rows := _metrics(points)
	_hit_points = points
	_hit_widths = PackedFloat32Array()
	_hit_widths.resize(points.size())
	if points.is_empty():
		_hit_bounds = Rect2()
		_hit_ready = true
		return
	var least: Vector2 = points[0]
	var most: Vector2 = points[0]
	var widest := 0.0
	for index in points.size():
		var width: float = rows[index]["width"]
		_hit_widths[index] = width
		widest = maxf(widest, width)
		least = least.min(points[index])
		most = most.max(points[index])
	_hit_bounds = Rect2(least, most - least).grow(widest)
	_hit_ready = true


func _draw() -> void:
	if _tris.is_empty():
		return
	var indices := PackedInt32Array()
	indices.resize(_tris.size())
	for index in _tris.size():
		indices[index] = index
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, _tris, _cols)
