class_name BattlefieldViewportSettings
extends Resource
## How the battlefield camera uses the screen.
##
## One resource owns the margins, the fit, and the zoom limits. BattleView reads
## it; the scene tree does not hard-code a second copy.

## FIT_INSIDE keeps the whole projected arena on screen, including soldiers
## standing on its edge. FILL makes the arena as large as the available area
## allows. Its cropped edges stay reachable by panning.
enum FrameMode { FIT_INSIDE, FILL }

@export var inset_left := 16.0
@export var inset_top := 76.0
@export var inset_right := 16.0
@export var inset_bottom := 16.0
## Used when the preparation roster is open and its rect is not measured yet.
@export var roster_inset := 204.0
## Gap kept between the framed arena and the available area's edges.
@export var frame_margin := 12.0
@export var frame_mode: FrameMode = FrameMode.FIT_INSIDE
@export var auto_fit := true
@export var min_zoom := 0.85
@export var max_zoom := 2.0
@export var zoom_step := 1.08
## Extra world pixels the camera may show past the projected arena.
@export var pan_margin := 64.0


func insets() -> Vector4:
	return Vector4(inset_left, inset_top, inset_right, inset_bottom)


## Screen rectangle the battlefield may occupy. `override_insets` replaces the
## resource insets when its left component is zero or positive.
func available_rect(screen_size: Vector2, override_insets: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0)) -> Rect2:
	var used := insets()
	if override_insets.x >= 0.0:
		used = override_insets
	var origin := Vector2(used.x, used.y)
	var size := Vector2(screen_size.x - used.x - used.z, screen_size.y - used.y - used.w)
	size.x = maxf(size.x, 32.0)
	size.y = maxf(size.y, 32.0)
	return Rect2(origin, size)


## Fits `content` inside `available`. The rect is already the HUD-safe area, including
## the single frame gap, so this does not shrink it again.
func fit_zoom(content: Rect2, available: Rect2, respect_minimum := true) -> float:
	if not auto_fit:
		return clampf(1.0, min_zoom, max_zoom)
	var room := available.size
	room.x = maxf(room.x, 1.0)
	room.y = maxf(room.y, 1.0)
	var content_size := Vector2(maxf(content.size.x, 1.0), maxf(content.size.y, 1.0))
	var zoom_x := room.x / content_size.x
	var zoom_y := room.y / content_size.y
	var zoom := minf(zoom_x, zoom_y) if frame_mode == FrameMode.FIT_INSIDE else maxf(zoom_x, zoom_y)
	if respect_minimum:
		return clampf(zoom, min_zoom, max_zoom)
	return minf(zoom, max_zoom)


## Camera position that puts `content`'s centre on the available area's centre.
## The widget's own origin is not part of this; Camera2D moves with it.
func framed_camera_position(content: Rect2, available: Rect2, screen_size: Vector2, zoom: float) -> Vector2:
	var safe := zoom if not is_zero_approx(zoom) else 1.0
	var shift := (available.get_center() - screen_size * 0.5) / safe
	return content.get_center() - shift


## Axis-aligned view bounds of a logical rectangle after projection.
static func projected_bounds(logical: Rect2, projection: BattlefieldProjection) -> Rect2:
	var corners := PackedVector2Array([
		projection.project(logical.position),
		projection.project(Vector2(logical.end.x, logical.position.y)),
		projection.project(logical.end),
		projection.project(Vector2(logical.position.x, logical.end.y)),
	])
	var min_point := corners[0]
	var max_point := corners[0]
	for corner in corners:
		min_point = min_point.min(corner)
		max_point = max_point.max(corner)
	return Rect2(min_point, max_point - min_point)


## Arena plus its composition margin, in view space. This is what the camera
## must keep inside the HUD-safe area. It does not grow to fill the window.
## `margin` is logical padding on each side, already resolved from fractions.
func protected_frame(arena: Rect2, margin: Vector2, ground: Rect2, projection: BattlefieldProjection) -> Rect2:
	var padded := _padded_arena(arena, margin, ground)
	return projected_bounds(padded, projection).merge(projected_bounds(arena, projection))


## The visual rectangle the camera should fit.
## Starts at the arena plus `margin`, grows to `available`'s aspect, and stops
## at the projected ground. The arena's projected bounds always remain inside.
func composed_frame(arena: Rect2, margin: Vector2, ground: Rect2, projection: BattlefieldProjection, available: Rect2) -> Rect2:
	var arena_visual := projected_bounds(arena, projection)
	var limit := projected_bounds(_limit_rect(arena, ground), projection)
	var padded := _padded_arena(arena, margin, ground)
	var frame := projected_bounds(padded, projection).merge(arena_visual)
	var aspect := available.size.x / maxf(available.size.y, 1.0)
	frame = _expand_to_aspect(frame, aspect, limit)
	return frame.merge(arena_visual)


static func _limit_rect(arena: Rect2, ground: Rect2) -> Rect2:
	if ground.size.x <= 1.0 or ground.size.y <= 1.0:
		return arena
	return ground.merge(arena)


static func _padded_arena(arena: Rect2, margin: Vector2, ground: Rect2) -> Rect2:
	var pad := Vector2(maxf(margin.x, 0.0), maxf(margin.y, 0.0))
	var padded := arena.grow_individual(pad.x, pad.y, pad.x, pad.y)
	if ground.size.x <= 1.0 or ground.size.y <= 1.0:
		return padded
	var confined := padded
	confined.position.x = maxf(confined.position.x, ground.position.x)
	confined.position.y = maxf(confined.position.y, ground.position.y)
	confined.end = Vector2(minf(confined.end.x, ground.end.x), minf(confined.end.y, ground.end.y))
	if confined.size.x <= 1.0 or confined.size.y <= 1.0:
		return arena
	return confined.merge(arena)


static func _expand_to_aspect(frame: Rect2, aspect: float, limit: Rect2) -> Rect2:
	var result := frame
	if aspect <= 0.001 or result.size.y <= 0.001 or result.size.x <= 0.001:
		return result
	var current := result.size.x / result.size.y
	if current + 0.001 < aspect:
		result = _grow_width(result, result.size.y * aspect, limit)
	elif current > aspect + 0.001:
		result = _grow_height(result, result.size.x / aspect, limit)
	return result


static func _grow_width(rect: Rect2, want_width: float, limit: Rect2) -> Rect2:
	var extra := maxf(0.0, want_width - rect.size.x)
	var left_room := maxf(0.0, rect.position.x - limit.position.x)
	var right_room := maxf(0.0, limit.end.x - rect.end.x)
	var left := minf(extra * 0.5, left_room)
	var right := minf(extra - left, right_room)
	var remain := extra - left - right
	if remain > 0.0:
		var more_left := minf(remain, left_room - left)
		left += more_left
		remain -= more_left
		right += minf(remain, right_room - right)
	var grown := rect
	grown.position.x -= left
	grown.size.x += left + right
	return grown


static func _grow_height(rect: Rect2, want_height: float, limit: Rect2) -> Rect2:
	var extra := maxf(0.0, want_height - rect.size.y)
	var top_room := maxf(0.0, rect.position.y - limit.position.y)
	var bottom_room := maxf(0.0, limit.end.y - rect.end.y)
	var top := minf(extra * 0.5, top_room)
	var bottom := minf(extra - top, bottom_room)
	var remain := extra - top - bottom
	if remain > 0.0:
		var more_top := minf(remain, top_room - top)
		top += more_top
		remain -= more_top
		bottom += minf(remain, bottom_room - bottom)
	var grown := rect
	grown.position.y -= top
	grown.size.y += top + bottom
	return grown
