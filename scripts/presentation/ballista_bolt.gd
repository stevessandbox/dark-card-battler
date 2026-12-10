class_name BallistaBolt
extends Node2D
## The Solace Ballista bolt. Presentation only.
##
## The drawing faces right and does not animate. The ground track is a straight
## logical line at constant speed. A shallow parabola lifts the bolt and sets
## it back down on the target. Rotation follows that projected tangent.


const TEXTURE_PATH := "res://assets/units/solace_human/ballista/animations/projectile/solace_ballista_bolt.png"
## 244px of art. 0.4 is two thirds of the previous 0.6 preview size.
const DEFAULT_SCALE := 0.4
const DEFAULT_SPEED := 480.0
## Peak of the siege arc, in logical pixels. Zero is a flat shot.
const DEFAULT_ARC_HEIGHT := 56.0
## Distance from the texture centre to the tail, at scale 1.
## The opaque tail starts at x=7 in the 256-wide texture.
const VISIBLE_HALF_LENGTH := 121.0
## Where the shaft meets the arrowhead, in texture pixels from the centre.
## Pixel 195 is the first full-width head column. The axis there is y=127.5.
const ENTRY_LOCAL := Vector2(67.5, -0.5)

var logical_position := Vector2.ZERO
var destination := Vector2.ZERO
var origin := Vector2.ZERO
var flight_speed := DEFAULT_SPEED
var visual_scale := DEFAULT_SCALE
## Muzzle height passed to the projection. The arc is added on top.
var flight_height := 0.0
var arc_height := DEFAULT_ARC_HEIGHT
var projection: BattlefieldProjection
var flying := false
var arrived := false
## Height of the target above the ground. The arc is added on the way.
var _impact_height := 0.0

var _sprite: Sprite2D
var _heading := Vector2.RIGHT
var _span := 1.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.name = "BoltSprite"
	_sprite.centered = true
	_sprite.texture = load(TEXTURE_PATH)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	visible = false
	_apply_scale()


func set_visual_scale(value: float) -> void:
	visual_scale = value
	_apply_scale()


func launch(from: Vector2, to: Vector2, speed: float, sprite_scale: float, height: float, ground: BattlefieldProjection, arc: float = DEFAULT_ARC_HEIGHT, impact_height: float = NAN) -> void:
	origin = from
	destination = to
	logical_position = from
	flight_speed = speed
	flight_height = height
	_impact_height = height if is_nan(impact_height) else impact_height
	arc_height = arc
	projection = ground
	var offset := to - from
	_span = offset.length()
	_heading = offset / _span if offset.length_squared() > 0.0001 else Vector2.RIGHT
	flying = true
	arrived = false
	visible = true
	set_visual_scale(sprite_scale)
	_place()


## Launch angle over the first chord. Matches the first step of _travel_angle.
## start_height and end_height are the centre's height at release and impact.
static func launch_tangent(span: float, arc: float, start_height: float = 0.0, end_height: float = 0.0) -> float:
	var distance := maxf(span, 1.0)
	var step := minf(16.0, maxf(distance * 0.05, 1.0))
	var progress := step / distance
	var rise := altitude_at(progress, start_height, end_height, arc) - start_height
	return atan2(-rise, step)


## Arrival angle over the last chord. Matches _travel_angle at the end of the flight.
static func arrival_tangent(span: float, arc: float, start_height: float, end_height: float) -> float:
	var distance := maxf(span, 1.0)
	var step := minf(16.0, maxf(distance * 0.05, 1.0))
	var earlier := 1.0 - step / distance
	var rise := altitude_at(1.0, start_height, end_height, arc) - altitude_at(earlier, start_height, end_height, arc)
	return atan2(-rise, step)


## A local texture offset rotated into view space.
static func world_offset(rotation: float, sprite_scale: float, local: Vector2) -> Vector2:
	var scaled := local * sprite_scale
	var c := cos(rotation)
	var s := sin(rotation)
	return Vector2(c * scaled.x - s * scaled.y, s * scaled.x + c * scaled.y)


## Centre path whose tail leaves the muzzle and whose head base arrives on the impact.
## "start" and "end" are view positions of the centre. The impact sits `distance` pixels
## to the right of the start, on the fixed impact line.
static func plan_flight(muzzle: Vector2, view_y: float, impact_y: float, distance: float, arc: float, sprite_scale: float) -> Dictionary:
	var span := maxf(distance, 1.0)
	var start_height := view_y - muzzle.y
	var end_height := view_y - impact_y
	var start := muzzle
	var end := Vector2(muzzle.x + distance, impact_y)
	var impact := end
	for _pass in 8:
		var launch := launch_tangent(span, arc, start_height, end_height)
		start = muzzle + world_offset(launch, sprite_scale, Vector2(VISIBLE_HALF_LENGTH, 0.0))
		start_height = view_y - start.y
		var arrive := arrival_tangent(span, arc, start_height, end_height)
		impact = Vector2(start.x + distance, impact_y)
		end = impact - world_offset(arrive, sprite_scale, ENTRY_LOCAL)
		end_height = view_y - end.y
		span = maxf(end.x - start.x, 1.0)
	return {
		"start": start,
		"end": end,
		"impact": impact,
		"start_height": start_height,
		"end_height": end_height,
		"span": span,
	}


## Centre of the bolt when its tail sits on the muzzle and the nose follows the launch tangent.
static func center_from_muzzle(muzzle: Vector2, span: float, arc: float, sprite_scale: float, start_height: float = 0.0, end_height: float = 0.0) -> Vector2:
	var angle := launch_tangent(span, arc, start_height, end_height)
	return muzzle + Vector2(cos(angle), sin(angle)) * VISIBLE_HALF_LENGTH * sprite_scale


## Height above the ground. The arc is zero at both ends and peaks in the middle.
static func altitude_at(progress: float, start_height: float, end_height: float, arc: float) -> float:
	var t := clampf(progress, 0.0, 1.0)
	return lerpf(start_height, end_height, t) + arc_lift(t, arc)


## Height above the muzzle line. Zero at launch and on arrival, peak at the midpoint.
static func arc_lift(progress: float, height: float) -> float:
	var t := clampf(progress, 0.0, 1.0)
	return 4.0 * height * t * (1.0 - t)


func flight_progress() -> float:
	if _span <= 0.001:
		return 1.0 if arrived else 0.0
	return clampf(origin.distance_to(logical_position) / _span, 0.0, 1.0)


func advance(delta: float) -> void:
	if not flying:
		return
	var offset := destination - logical_position
	var remaining := offset.length()
	var step := maxf(flight_speed, 0.0) * maxf(delta, 0.0)
	if remaining <= step or remaining <= 0.001:
		logical_position = destination
		flying = false
		arrived = true
	else:
		logical_position += offset / remaining * step
	_place()


func distance_travelled() -> float:
	return origin.distance_to(logical_position)


func flight_span() -> float:
	return _span


func end_height() -> float:
	return _impact_height


func hide_bolt() -> void:
	flying = false
	arrived = false
	visible = false
	logical_position = origin


func _apply_scale() -> void:
	if _sprite == null:
		return
	_sprite.scale = Vector2(visual_scale, visual_scale)


func _place() -> void:
	if projection == null:
		position = logical_position
		return
	position = projection.project(logical_position, _altitude(flight_progress()))
	rotation = _travel_angle()


## Nose follows the arc: up on the climb, level at the top, down on the fall.
func _travel_angle() -> float:
	if projection == null or _span <= 0.001:
		return 0.0
	var step := minf(16.0, maxf(_span * 0.05, 1.0))
	var t := flight_progress()
	var forward := t + step / _span <= 1.0
	var t2 := t + step / _span if forward else t - step / _span
	var logical2 := logical_position + _heading * step * (1.0 if forward else -1.0)
	var here := projection.project(logical_position, _altitude(t))
	var there := projection.project(logical2, _altitude(t2))
	var delta := (there - here) if forward else (here - there)
	if delta.length_squared() <= 0.0001:
		return 0.0
	return atan2(delta.y, delta.x)


func _altitude(progress: float) -> float:
	return altitude_at(progress, flight_height, _impact_height, arc_height)
