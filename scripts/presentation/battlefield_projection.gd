class_name BattlefieldProjection
extends RefCounted
## Maps the battlefield's logical ground plane into view space.
##
## The simulation keeps its own coordinates. This type is presentation only:
## it does not reference nodes, a camera, or combat rules. Identity settings
## reproduce today's pixels:
##
##   visual.x = logical.x + logical.y * shear
##   visual.y = logical.y * y_scale - height * height_scale
##
## unproject() recovers a point on the ground (height 0). A raised point is
## brought back to the ground by undoing the height term first.
##
## A new projection uses the elevated battlefield: a shallow vertical squash and
## a small sideways shear. y_scale 1 and shear 0 are the identity map.

## Vertical squash of the ground plane. 1 is a flat top-down view.
const REST_Y_SCALE := 0.96
## Sideways lean of the ground plane. 0 keeps vertical lines vertical.
const REST_SHEAR := 0.08

var y_scale := REST_Y_SCALE
var shear := REST_SHEAR
## How many view pixels one unit of height lifts a point. Ground points use height 0.
var height_scale := 1.0


func project(logical_position: Vector2, height: float = 0.0) -> Vector2:
	return Vector2(
		logical_position.x + logical_position.y * shear,
		logical_position.y * y_scale - height * height_scale
	)


func unproject(visual_position: Vector2) -> Vector2:
	var scale := y_scale if not is_zero_approx(y_scale) else 1.0
	var logical_y := visual_position.y / scale
	return Vector2(visual_position.x - logical_y * shear, logical_y)


## Basis that project() applies to a ground point, plus the height lift in the origin.
func ground_transform(height: float = 0.0) -> Transform2D:
	return Transform2D(Vector2(1.0, 0.0), Vector2(shear, y_scale), Vector2(0.0, -height * height_scale))


## True when a logical circle is still a circle of the same radius in view space.
func preserves_circles() -> bool:
	return is_equal_approx(y_scale, 1.0) and is_equal_approx(shear, 0.0)


## Length of the projected logical X radius, then the projected logical Y radius.
func project_radius(radius: float) -> Vector2:
	var origin := project(Vector2.ZERO)
	var across := project(Vector2(radius, 0.0)) - origin
	var along := project(Vector2(0.0, radius)) - origin
	return Vector2(across.length(), along.length())


## Outline of a logical circle after projection. Samples run counter-clockwise from +X.
func project_circle(center: Vector2, radius: float, height: float = 0.0, segments: int = 32) -> PackedVector2Array:
	var count := maxi(segments, 3)
	var points := PackedVector2Array()
	points.resize(count)
	for index in count:
		var angle := TAU * float(index) / float(count)
		points[index] = project(center + Vector2(cos(angle), sin(angle)) * radius, height)
	return points


func draw_circle(canvas: CanvasItem, center: Vector2, radius: float, color: Color, height: float = 0.0) -> void:
	if preserves_circles():
		canvas.draw_circle(project(center, height), radius, color)
		return
	var outline := project_circle(center, radius, height)
	if outline.size() >= 3:
		canvas.draw_colored_polygon(outline, color)


func draw_arc(canvas: CanvasItem, center: Vector2, radius: float, start_angle: float, end_angle: float, point_count: int, color: Color, width: float = -1.0, height: float = 0.0) -> void:
	if preserves_circles():
		canvas.draw_arc(project(center, height), radius, start_angle, end_angle, point_count, color, width)
		return
	var count := maxi(point_count, 2)
	var points := PackedVector2Array()
	points.resize(count)
	for index in count:
		var angle := lerpf(start_angle, end_angle, float(index) / float(count - 1))
		points[index] = project(center + Vector2.from_angle(angle) * radius, height)
	canvas.draw_polyline(points, color, width if width > 0.0 else 1.0)


func draw_rect(canvas: CanvasItem, rect: Rect2, color: Color, filled: bool = true, width: float = -1.0, height: float = 0.0) -> void:
	if preserves_circles() and is_zero_approx(height):
		canvas.draw_rect(rect, color, filled, width)
		return
	var corners := PackedVector2Array([
		project(rect.position, height),
		project(Vector2(rect.end.x, rect.position.y), height),
		project(rect.end, height),
		project(Vector2(rect.position.x, rect.end.y), height),
	])
	if filled:
		canvas.draw_colored_polygon(corners, color)
		return
	var line := PackedVector2Array()
	line.append_array(corners)
	line.append(corners[0])
	canvas.draw_polyline(line, color, width if width > 0.0 else 1.0)


func draw_line(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color, width: float = -1.0, height: float = 0.0) -> void:
	if preserves_circles() and is_zero_approx(height):
		canvas.draw_line(from, to, color, width)
		return
	canvas.draw_line(project(from, height), project(to, height), color, width)
