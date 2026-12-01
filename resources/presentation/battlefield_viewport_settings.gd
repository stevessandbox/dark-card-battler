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


func fit_zoom(content: Rect2, available: Rect2) -> float:
	if not auto_fit:
		return clampf(1.0, min_zoom, max_zoom)
	var room := available.size - Vector2.ONE * frame_margin * 2.0
	room.x = maxf(room.x, 1.0)
	room.y = maxf(room.y, 1.0)
	var content_size := Vector2(maxf(content.size.x, 1.0), maxf(content.size.y, 1.0))
	var zoom_x := room.x / content_size.x
	var zoom_y := room.y / content_size.y
	var zoom := minf(zoom_x, zoom_y) if frame_mode == FrameMode.FIT_INSIDE else maxf(zoom_x, zoom_y)
	return clampf(zoom, min_zoom, max_zoom)


## Camera position that puts the projected arena's centre on the available area's
## centre. The widget's own origin is not part of this; Camera2D moves with it.
func framed_camera_position(content: Rect2, available: Rect2, screen_size: Vector2, zoom: float) -> Vector2:
	var safe := zoom if not is_zero_approx(zoom) else 1.0
	var shift := (available.get_center() - screen_size * 0.5) / safe
	return content.get_center() - shift
