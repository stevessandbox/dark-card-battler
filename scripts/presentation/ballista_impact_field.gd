extends Control
## Development preview for the Ballista bolt's impact dust.
##
## Open scenes/dev/ballista_impact_field.tscn and run the current scene. It is
## not on the main menu. The sheet's first cell is the glitched export and the
## last cell is empty. Playback uses the shortened cloud in BallistaImpactDust.
## Space replays. R restores the marker, the scale, and a cleared effect.
## + and - change scale. Arrows move the ground anchor.


const DEFAULT_SCALE := BallistaImpactDust.DEFAULT_SCALE
const SCALE_STEP := 0.1
const MIN_SCALE := 0.2
const MAX_SCALE := 2.0
const HOME := Vector2(640, 400)

var projection := BattlefieldProjection.new()
var anchor := HOME
var preview_scale := DEFAULT_SCALE

var _stage: Node2D
var _surface: Node2D
var _mark: Node2D
var _camera: Camera2D
var _dust: BallistaImpactDust


func _ready() -> void:
	_stage = Node2D.new()
	_stage.name = "Stage"
	add_child(_stage)
	_surface = Surface.new()
	_surface.name = "Surface"
	_surface.host = self
	_surface.z_index = 0
	_stage.add_child(_surface)
	_dust = BallistaImpactDust.new()
	_dust.name = "ImpactDust"
	_dust.z_index = 1
	_dust.anchor = anchor
	_dust.preview_scale = preview_scale
	_dust.projection = projection
	_stage.add_child(_dust)
	_mark = AnchorMark.new()
	_mark.name = "ImpactAnchor"
	_mark.host = self
	_mark.z_index = 2
	_stage.add_child(_mark)
	_camera = Camera2D.new()
	_camera.name = "BattlefieldCamera"
	_camera.enabled = true
	_stage.add_child(_camera)
	_apply_pose()
	_refresh_status()


## Starts the one-shot from its first frame. A second call replays it.
func play() -> void:
	_bind_dust()
	_dust.start()


func advance(delta: float) -> void:
	if _dust == null:
		return
	_dust.advance(delta)


func reset_preview() -> void:
	preview_scale = DEFAULT_SCALE
	anchor = HOME
	if _dust != null:
		_dust.clear()
	_apply_pose()
	_refresh_status()


func nudge_scale(direction: float) -> void:
	preview_scale = clampf(snappedf(preview_scale + direction * SCALE_STEP, SCALE_STEP), MIN_SCALE, MAX_SCALE)
	_apply_pose()
	_refresh_status()


func move_anchor(step: Vector2) -> void:
	var arena := BattleSetup.ARENA
	anchor = Vector2(
		clampf(anchor.x + step.x, arena.position.x, arena.end.x),
		clampf(anchor.y + step.y, arena.position.y, arena.end.y)
	)
	_apply_pose()
	_refresh_status()


## 1-based frame while the dust is on screen. 0 before play and after it clears.
func playback_frame() -> int:
	if _dust == null:
		return 0
	return _dust.playback_frame()


func playback_progress() -> float:
	if _dust == null:
		return 0.0
	return _dust.playback_progress()


func playing() -> bool:
	return _dust != null and _dust.playing()


## Local shift that puts the dust anchor on the sprite origin at the given scale.
static func anchor_shift(sprite_scale: float) -> Vector2:
	return BallistaImpactDust.anchor_shift(sprite_scale)


func _process(delta: float) -> void:
	advance(delta)
	_refresh_status()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed:
		return
	if key.keycode == KEY_SPACE and not key.echo:
		play()
		_refresh_status()
		return
	if key.keycode == KEY_R and not key.echo:
		reset_preview()
		return
	if key.keycode == KEY_LEFT or key.keycode == KEY_RIGHT or key.keycode == KEY_UP or key.keycode == KEY_DOWN:
		var step := BattlefieldMeasure.PIXELS_PER_TILE
		var move := Vector2.ZERO
		if key.keycode == KEY_LEFT:
			move.x = -step
		elif key.keycode == KEY_RIGHT:
			move.x = step
		elif key.keycode == KEY_UP:
			move.y = -step
		else:
			move.y = step
		move_anchor(move)
		return
	if _is_plus(key):
		nudge_scale(1.0)
	elif _is_minus(key):
		nudge_scale(-1.0)


func _apply_pose() -> void:
	if _dust == null or _camera == null:
		return
	_bind_dust()
	_dust.apply_pose()
	var grounded: Vector2 = projection.project(anchor)
	_camera.position = grounded
	_camera.zoom = Vector2.ONE
	if _surface != null:
		_surface.queue_redraw()
	if _mark != null:
		_mark.queue_redraw()


func _refresh_status() -> void:
	var label := get_node_or_null("%StatusLabel") as Label
	if label == null:
		return
	var shown := playback_frame()
	var frame_text := "cleared" if shown == 0 else "%d/%d" % [shown, BallistaImpactDust.FRAME_COUNT]
	label.text = "frame %s    fps %.0f    progress %.2f    scale %.1f    anchor (%.0f, %.0f)\nSpace replay    R reset    + - scale    arrows move the anchor" % [frame_text, BallistaImpactDust.PLAYBACK_FPS, playback_progress(), preview_scale, anchor.x, anchor.y]


func _bind_dust() -> void:
	_dust.anchor = anchor
	_dust.preview_scale = preview_scale
	_dust.projection = projection


func _is_plus(key: InputEventKey) -> bool:
	return key.keycode == KEY_EQUAL or key.keycode == KEY_KP_ADD or key.unicode == 43


func _is_minus(key: InputEventKey) -> bool:
	return key.keycode == KEY_MINUS or key.keycode == KEY_KP_SUBTRACT or key.unicode == 45


func _draw_field(canvas: CanvasItem) -> void:
	var arena := BattleSetup.ARENA
	projection.draw_rect(canvas, arena, Color(0.24, 0.32, 0.22), true)
	projection.draw_rect(canvas, arena, Color(0.86, 0.9, 0.78, 0.35), false, 2.0)
	projection.draw_line(canvas, Vector2(arena.position.x, anchor.y), Vector2(arena.end.x, anchor.y), Color(0.55, 0.42, 0.28), 3.0)


func _draw_mark(canvas: CanvasItem) -> void:
	var color := Color(0.95, 0.84, 0.45, 0.95)
	projection.draw_line(canvas, anchor + Vector2(-16.0, 0.0), anchor + Vector2(16.0, 0.0), color, 2.0)
	projection.draw_line(canvas, anchor + Vector2(0.0, -16.0), anchor + Vector2(0.0, 16.0), color, 2.0)
	projection.draw_circle(canvas, anchor, 3.0, color)


class Surface extends Node2D:
	var host

	func _draw() -> void:
		if host != null:
			host._draw_field(self)


class AnchorMark extends Node2D:
	var host

	func _draw() -> void:
		if host != null:
			host._draw_mark(self)
