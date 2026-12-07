class_name BloodRainView
extends Node2D
## Falling blood. Each droplet is its own point in view space with a downward velocity.
##
## Spawn points are chosen inside the gameplay circle, uniformly, not on its rim.
## The streak is drawn straight down the screen. The caster only affects where new
## droplets are born. Droplets already falling are not moved sideways.


const TARGET_DROPS := 90

## The battle view. Untyped so this script does not pull the battle scene into headless test compilation.
var view

var _drops: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []
var _elapsed := -1.0
var _serial := 1
var _projection: BattlefieldProjection


static func edge_alpha(distance: float, radius: float) -> float:
	if radius <= 0.0:
		return 0.0
	var t := distance / radius
	if t >= 1.0:
		return 0.0
	if t <= 0.55:
		return 1.0
	var edge := (t - 0.55) / 0.45
	return 1.0 - edge * edge * (3.0 - 2.0 * edge)


static func _hash01(n: int) -> float:
	var mixed := (n * 1103515245 + 12345) & 0x7fffffff
	return float(mixed) / 2147483647.0


## Steps the rainfall to this simulation time. `ground` maps the caster into view space.
## A backwards clock, such as a rebuilt battle, starts the rain over.
func present(elapsed: float, rains: Array, ground: BattlefieldProjection = null) -> void:
	if ground != null:
		_projection = ground
	elif _projection == null:
		_projection = BattlefieldProjection.new()
	var dt := 0.0
	if _elapsed < 0.0:
		dt = 0.0
	elif elapsed + 0.000001 < _elapsed:
		dt = 0.0
		_drops.clear()
		_splashes.clear()
	else:
		dt = elapsed - _elapsed
	_elapsed = elapsed
	var living := {}
	for rain in rains:
		if rain == null or not rain.active or float(rain.radius) <= 0.0:
			continue
		living[rain.id] = rain
	_advance(dt, living)
	for rain_id in living:
		_top_up(living[rain_id])


func live_droplets() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for drop in _drops:
		copy.append(drop.duplicate())
	return copy


func splash_count() -> int:
	return _splashes.size()


func _unit(rain_id: int) -> float:
	_serial += 1
	return _hash01(rain_id * 10007 + _serial * 13)


## A point inside the circle. X and Y come from separate bits, then points outside the disk are rejected.
## Consecutive values from one linear hash sit on a ring, which is the pattern this avoids.
func _interior(rain_id: int, radius: float) -> Vector2:
	var limit := radius * 0.9
	for _attempt in 8:
		var sample := _pair(rain_id)
		var x := (sample.x * 2.0 - 1.0) * limit
		var y := (sample.y * 2.0 - 1.0) * limit
		if x * x + y * y <= limit * limit:
			return Vector2(x, y)
	return Vector2.ZERO


func _pair(rain_id: int) -> Vector2:
	_serial += 1
	var n := rain_id * 10007 + _serial * 13
	n = (n ^ (n >> 16)) * 0x7feb352d
	n = n & 0xffffffff
	n = (n ^ (n >> 15)) * 0x846ca68b
	n = n & 0xffffffff
	n = (n ^ (n >> 16)) & 0xffffffff
	return Vector2(float(n & 0xffff) / 65535.0, float((n >> 16) & 0xffff) / 65535.0)


func _advance(dt: float, living: Dictionary) -> void:
	var kept: Array[Dictionary] = []
	var impacts: Array[Dictionary] = []
	for drop in _drops:
		if not living.has(drop["rain_id"]):
			continue
		var pos: Vector2 = drop["pos"]
		pos.x += float(drop["vx"]) * dt
		pos.y += float(drop["vy"]) * dt
		if pos.y >= float(drop["floor_y"]):
			impacts.append({
				"rain_id": drop["rain_id"],
				"pos": Vector2(pos.x, float(drop["floor_y"])),
				"age": 0.0,
				"life": 0.14,
				"radius": drop["splash"],
				"alpha": drop["alpha"],
			})
			continue
		drop["pos"] = pos
		kept.append(drop)
	_drops = kept
	var fading: Array[Dictionary] = []
	for splash in _splashes:
		var rain_id: int = splash["rain_id"]
		if not living.has(rain_id):
			continue
		splash["age"] = float(splash["age"]) + dt
		if float(splash["age"]) < float(splash["life"]):
			fading.append(splash)
	_splashes = fading
	for impact in impacts:
		_splashes.append(impact)


func _top_up(rain) -> void:
	var have := 0
	for drop in _drops:
		if drop["rain_id"] == rain.id:
			have += 1
	var stagger := have == 0
	while have < TARGET_DROPS:
		_drops.append(_spawn(rain, stagger))
		have += 1


## Born above a random interior point, then falls in +Y view pixels. vx stays 0.
func _spawn(rain, stagger: bool) -> Dictionary:
	var rain_id: int = rain.id
	var radius := float(rain.radius)
	var offset := _interior(rain_id, radius)
	var logical: Vector2 = rain.position + offset
	var floor_point := _projection.project(logical)
	var height := 140.0 + _unit(rain_id) * 80.0
	var progress := 0.0
	if stagger:
		progress = minf(_unit(rain_id) * height, height - 12.0)
	var dist := offset.length()
	return {
		"id": _serial,
		"rain_id": rain_id,
		"logical": logical,
		"pos": Vector2(floor_point.x, floor_point.y - height + progress),
		"floor_y": floor_point.y,
		"vx": 0.0,
		"vy": 220.0 + _unit(rain_id) * 160.0,
		"length": 36.0 + _unit(rain_id) * 28.0,
		"width": 2.4 + _unit(rain_id) * 1.1,
		"alpha": (0.82 + _unit(rain_id) * 0.16) * edge_alpha(dist, radius),
		"splash": 2.6 + _unit(rain_id) * 1.4,
	}


func _draw() -> void:
	for drop in _drops:
		var fade: float = drop["alpha"]
		if fade <= 0.03:
			continue
		var pos: Vector2 = drop["pos"]
		var length: float = drop["length"]
		var width: float = drop["width"]
		var tail := Vector2(pos.x, pos.y - length)
		draw_line(tail, pos, Color(0.93, 0.04, 0.07, fade), width, true)
		draw_circle(pos, maxf(1.4, width * 0.45), Color(1.0, 0.12, 0.1, fade))
	for splash in _splashes:
		var life: float = splash["life"]
		if life <= 0.0:
			continue
		var age: float = splash["age"]
		var fade := (1.0 - age / life) * float(splash["alpha"]) * 0.45
		if fade <= 0.02:
			continue
		var radius: float = float(splash["radius"]) * (0.5 + 0.5 * age / life)
		var at: Vector2 = splash["pos"]
		draw_circle(at, radius, Color(0.75, 0.08, 0.1, fade))
