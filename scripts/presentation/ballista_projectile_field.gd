extends Control
## Development preview for the Solace Ballista bolt and its impact.
##
## Open scenes/dev/ballista_projectile_field.tscn and run the current scene.
## It is not on the main menu. The engine is the existing presentation harness.
## Space launches. The bolt flies the existing arc, then the shared impact dust
## plays where it meets the ground and the bolt stays lodged there.
## R restores the preview. + and - change scale. Left and right change speed.
## Up and down change how far the marker sits.


const BALLISTA_FEET := Vector2(220.0, 460.0)
## Empty launcher on attack frame 6. The groove that held the bolt is y=96–102
## and the wood stops at x=213. Frame 4's bolt leaves that same mouth at x=214.
const MUZZLE_PIXEL := Vector2(213.0, 99.0)
const FRAME_CENTER := Vector2(128.0, 128.0)
## Playback index of the release. File 5 is not shown, so this index is file 6,
## and it begins at the same time file 5 used to begin.
const RELEASE_FRAME := 5
const DEFAULT_DISTANCE := 640.0
const MIN_DISTANCE := 160.0
const MAX_DISTANCE := 1100.0
const SCALE_STEP := 0.1
const MIN_SCALE := 0.2
const MAX_SCALE := 2.0
const SPEED_STEP := 40.0
const MIN_SPEED := 40.0
const MAX_SPEED := 1600.0
## Height of the impact above the ground line. A knight's shin sits about here:
## the feet are near texture row 249 and the lower leg reaches row 210, which
## is roughly 20px at the knight's scale.
const IMPACT_HEIGHT := 24.0
## Half of the dust sheet's native scale.
const IMPACT_DUST_SCALE := 0.5
const CLIP_SHADER := "res://scripts/presentation/ballista_ground_clip.gdshader"

var projection := BattlefieldProjection.new()
var projectile_scale := BallistaBolt.DEFAULT_SCALE
var flight_speed := BallistaBolt.DEFAULT_SPEED
var arc_height := BallistaBolt.DEFAULT_ARC_HEIGHT
var target_distance := DEFAULT_DISTANCE

var _stage: Node2D
var _surface: Node2D
var _mark: Node2D
var _camera: Camera2D
var _bolt: BallistaBolt
var _ballista: BattleUnit
var _view: UnitView
var _simulation: BattleSimulation
var _view_customized := false
var _dragging := false
var _awaiting_release := false
var _lodged_root: Node2D
var _impact_root: Node2D
var _lodged: Array[Sprite2D] = []
var _impacts: Array[BallistaImpactDust] = []
var _clip: ShaderMaterial


func _ready() -> void:
	_stage = Node2D.new()
	_stage.name = "Stage"
	add_child(_stage)
	_surface = Surface.new()
	_surface.name = "Surface"
	_surface.host = self
	_surface.z_index = 0
	_stage.add_child(_surface)
	_simulation = BattleSimulation.new(BattleSetup.ARENA)
	var strike: AbilityData = load("res://data/abilities/strike.tres")
	_ballista = _simulation.add_unit(_harness(), strike, BattleUnit.Team.FRIENDLY, BALLISTA_FEET)
	_ballista.facing = Vector2.RIGHT
	_view = UnitView.new()
	_view.name = "BallistaView"
	_stage.add_child(_view)
	_view.setup(_ballista, projection)
	_lodged_root = Node2D.new()
	_lodged_root.name = "LodgedBolts"
	_lodged_root.z_index = 2
	_stage.add_child(_lodged_root)
	_bolt = BallistaBolt.new()
	_bolt.name = "BallistaBolt"
	_bolt.z_index = 3
	_stage.add_child(_bolt)
	_impact_root = Node2D.new()
	_impact_root.name = "Impacts"
	_impact_root.z_index = 4
	_stage.add_child(_impact_root)
	_mark = TargetMark.new()
	_mark.name = "TargetMark"
	_mark.host = self
	_mark.z_index = 5
	_stage.add_child(_mark)
	_camera = Camera2D.new()
	_camera.name = "BattlefieldCamera"
	_camera.enabled = true
	_stage.add_child(_camera)
	_frame_camera()
	_refresh_status()


func launch_projectile() -> void:
	var plan := _flight_plan()
	var origin := launch_origin()
	var end_visual: Vector2 = plan["end"]
	var end := Vector2(_ballista.position.x + (end_visual.x - _view.position.x), _ballista.position.y)
	_bolt.launch(origin, end, flight_speed, projectile_scale, float(plan["start_height"]), projection, arc_height, float(plan["end_height"]))
	if not _view_customized:
		_frame_camera()
	_refresh_status()


func advance_projectile(delta: float) -> void:
	if _bolt == null:
		return
	var was_flying := _bolt.flying
	advance_impacts(delta)
	_bolt.advance(delta)
	if was_flying and _bolt.arrived:
		_plant_impact()
	_refresh_status()


func advance_impacts(delta: float) -> void:
	for dust in _impacts:
		if dust != null:
			dust.advance(delta)


func reset_preview() -> void:
	projectile_scale = BallistaBolt.DEFAULT_SCALE
	flight_speed = BallistaBolt.DEFAULT_SPEED
	arc_height = BallistaBolt.DEFAULT_ARC_HEIGHT
	target_distance = DEFAULT_DISTANCE
	_view_customized = false
	_dragging = false
	_awaiting_release = false
	_clear_impacts()
	if _bolt != null:
		_bolt.hide_bolt()
		_bolt.set_visual_scale(projectile_scale)
	if _view != null:
		var body := _view.get_node("UnitSprite") as UnitBattleSprite
		if body.is_striking():
			body.cancel_strike()
		if body.sprite_frames != null and body.sprite_frames.has_animation(&"idle"):
			body.play(&"idle")
	_frame_camera()
	_refresh_status()


func nudge_scale(direction: float) -> void:
	projectile_scale = clampf(snappedf(projectile_scale + direction * SCALE_STEP, SCALE_STEP), MIN_SCALE, MAX_SCALE)
	if _bolt != null:
		_bolt.set_visual_scale(projectile_scale)
	_refresh_status()


func nudge_speed(direction: float) -> void:
	flight_speed = clampf(flight_speed + direction * SPEED_STEP, MIN_SPEED, MAX_SPEED)
	if _bolt != null and _bolt.flying:
		_bolt.flight_speed = flight_speed
	_refresh_status()


func nudge_distance(direction: float) -> void:
	target_distance = clampf(target_distance + direction * BattlefieldMeasure.PIXELS_PER_TILE, MIN_DISTANCE, MAX_DISTANCE)
	if not _view_customized:
		_frame_camera()
	_refresh_status()


func bolt_position() -> Vector2:
	if _bolt == null:
		return Vector2.ZERO
	return _bolt.logical_position


func distance_travelled() -> float:
	if _bolt == null:
		return 0.0
	return _bolt.distance_travelled()


func in_flight() -> bool:
	return _bolt != null and _bolt.flying


func has_arrived() -> bool:
	return _bolt != null and _bolt.arrived


func embedded_count() -> int:
	return _lodged.size()


func embedded_position(index: int) -> Vector2:
	return _lodged[index].position


func embedded_rotation(index: int) -> float:
	return _lodged[index].rotation


func embedded_scale(index: int) -> float:
	return _lodged[index].scale.x


func embedded_visible(index: int) -> bool:
	return _lodged[index].visible


func embedded_clipped(index: int) -> bool:
	var material := _lodged[index].material as ShaderMaterial
	if material == null:
		return false
	return is_equal_approx(float(material.get_shader_parameter("ground_y")), _impact_visual().y)


func impact_playing() -> bool:
	for dust in _impacts:
		if dust != null and dust.playing():
			return true
	return false


func impact_height() -> float:
	return IMPACT_HEIGHT


func impact_scale() -> float:
	if _impacts.is_empty():
		return 0.0
	return _impacts[0].preview_scale


func impact_position(index: int) -> Vector2:
	return _impacts[index].position


func _plant_impact() -> void:
	var ground := target_point()
	var lodged := Sprite2D.new()
	lodged.name = "LodgedBolt"
	lodged.centered = true
	lodged.texture = load(BallistaBolt.TEXTURE_PATH)
	lodged.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lodged.scale = Vector2(projectile_scale, projectile_scale)
	lodged.position = _bolt.position
	lodged.rotation = _bolt.rotation
	lodged.material = _ground_material()
	_lodged_root.add_child(lodged)
	_lodged.append(lodged)
	var dust := BallistaImpactDust.new()
	dust.name = "ImpactDust"
	dust.anchor = ground
	dust.anchor_height = impact_height()
	dust.preview_scale = IMPACT_DUST_SCALE
	dust.projection = projection
	_impact_root.add_child(dust)
	dust.start()
	_impacts.append(dust)
	_bolt.visible = false


func _clear_impacts() -> void:
	for lodged in _lodged:
		if lodged != null:
			lodged.queue_free()
	for dust in _impacts:
		if dust != null:
			dust.queue_free()
	_lodged.clear()
	_impacts.clear()


func center_end_height() -> float:
	if _bolt == null:
		return impact_height()
	return _bolt.end_height()


func flight_span() -> float:
	if _bolt == null:
		return target_distance
	return _bolt.flight_span()


func _impact_visual() -> Vector2:
	return projection.project(target_point(), impact_height())


func _ground_material() -> ShaderMaterial:
	if _clip == null:
		_clip = ShaderMaterial.new()
		_clip.shader = load(CLIP_SHADER)
	_clip.set_shader_parameter("ground_y", _impact_visual().y)
	return _clip


func _flight_plan() -> Dictionary:
	var impact_y := projection.project(Vector2(BALLISTA_FEET.x, BALLISTA_FEET.y), impact_height()).y
	return BallistaBolt.plan_flight(muzzle_view(), _view.position.y, impact_y, target_distance, arc_height, projectile_scale)


## Plays the attack. The bolt waits for attack frame 5.
func request_fire() -> void:
	var body := _view.get_node("UnitSprite") as UnitBattleSprite
	if body.is_striking():
		return
	_awaiting_release = true
	_view.play_attack()


## Releases the bolt once the attack is showing frame 5. A second call does nothing.
func poll_release() -> void:
	if not _awaiting_release or _view == null:
		return
	var body := _view.get_node("UnitSprite") as UnitBattleSprite
	if body.animation == &"attack" and body.frame + 1 >= RELEASE_FRAME:
		_awaiting_release = false
		launch_projectile()
		return
	if not body.is_striking():
		_awaiting_release = false


## Stage position of the muzzle on the live sprite.
func muzzle_view() -> Vector2:
	var body := _view.get_node("UnitSprite") as UnitBattleSprite
	var pixel := MUZZLE_PIXEL - FRAME_CENTER
	if body.flip_h:
		pixel.x = -pixel.x
	return _view.position + body.position + pixel * body.scale


## Logical point of the bolt's centre. Its tail sits on the muzzle at the launch angle.
func launch_origin() -> Vector2:
	var pose := _launch_center()
	return Vector2(pose.x, pose.y)


func flight_height() -> float:
	return _launch_center().z


func _launch_center() -> Vector3:
	var plan := _flight_plan()
	var start: Vector2 = plan["start"]
	var delta := start - _view.position
	return Vector3(_ballista.position.x + delta.x, _ballista.position.y, float(plan["start_height"]))


func target_point() -> Vector2:
	return launch_origin() + Vector2(target_distance, 0.0)


func _process(delta: float) -> void:
	poll_release()
	advance_projectile(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if not button.pressed:
				return
			var old_zoom := _camera.zoom.x
			var step := 1.08 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.08
			var new_zoom := clampf(old_zoom * step, 0.45, 2.0)
			var focal := (button.position - get_viewport_rect().size * 0.5) / old_zoom + _camera.position
			_camera.zoom = Vector2(new_zoom, new_zoom)
			_camera.position = focal - (button.position - get_viewport_rect().size * 0.5) / new_zoom
			_view_customized = true
			return
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = button.pressed
			return
	if event is InputEventMouseMotion and _dragging:
		var motion := event as InputEventMouseMotion
		_camera.position -= motion.relative / _camera.zoom.x
		_view_customized = true
		return
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed:
		return
	if key.keycode == KEY_SPACE and not key.echo:
		request_fire()
		return
	if key.keycode == KEY_R and not key.echo:
		reset_preview()
		return
	if key.keycode == KEY_LEFT:
		nudge_speed(-1.0)
	elif key.keycode == KEY_RIGHT:
		nudge_speed(1.0)
	elif key.keycode == KEY_UP:
		nudge_distance(1.0)
	elif key.keycode == KEY_DOWN:
		nudge_distance(-1.0)
	elif _is_plus(key):
		nudge_scale(1.0)
	elif _is_minus(key):
		nudge_scale(-1.0)


func _frame_camera() -> void:
	if _camera == null:
		return
	var from := projection.project(launch_origin(), flight_height())
	var to := projection.project(target_point(), impact_height())
	var feet := projection.project(BALLISTA_FEET)
	_camera.position = (feet + to) * 0.5
	var span := maxf(to.x - feet.x, 1.0)
	_camera.zoom = Vector2.ONE * clampf(1000.0 / span, 0.45, 1.0)
	_mark.queue_redraw()
	_surface.queue_redraw()


func _refresh_status() -> void:
	var label := get_node_or_null("%StatusLabel") as Label
	if label == null or _bolt == null:
		return
	var state := "ready"
	if in_flight():
		state = "in flight"
	elif has_arrived():
		state = "arrived"
	var point := bolt_position()
	label.text = "scale %.1f    speed %.0f px/s    arc %.0f    travelled %.0f    position (%.0f, %.0f)    %s    lodged %d\nSpace launch    R reset    + - scale    left/right speed    up/down distance    wheel zoom    right-drag pan" % [projectile_scale, flight_speed, arc_height, distance_travelled(), point.x, point.y, state, embedded_count()]
	if _mark != null:
		_mark.queue_redraw()
	if _surface != null:
		_surface.queue_redraw()


func _harness() -> UnitData:
	var data := UnitData.new()
	data.id = &"ballista"
	data.display_name = "Ballista"
	data.description = "Presentation harness only. Not a combat unit."
	data.max_health = 1
	data.attack = 0
	data.move_speed = 0.0
	data.attack_range = 0.0
	return data


func _is_plus(key: InputEventKey) -> bool:
	return key.keycode == KEY_EQUAL or key.keycode == KEY_KP_ADD or key.unicode == 43


func _is_minus(key: InputEventKey) -> bool:
	return key.keycode == KEY_MINUS or key.keycode == KEY_KP_SUBTRACT or key.unicode == 45


func _draw_field(canvas: CanvasItem) -> void:
	var arena := BattleSetup.ARENA
	projection.draw_rect(canvas, arena, Color(0.24, 0.32, 0.22), true)
	projection.draw_rect(canvas, arena, Color(0.86, 0.9, 0.78, 0.35), false, 2.0)
	projection.draw_line(canvas, Vector2(arena.position.x, BALLISTA_FEET.y), Vector2(arena.end.x, BALLISTA_FEET.y), Color(0.55, 0.42, 0.28), 3.0)


func _draw_mark(canvas: CanvasItem) -> void:
	var color := Color(0.95, 0.84, 0.45, 0.95)
	var at := target_point()
	var height := impact_height()
	projection.draw_line(canvas, at + Vector2(-14.0, 0.0), at + Vector2(14.0, 0.0), color, 2.0, height)
	projection.draw_line(canvas, at + Vector2(0.0, -14.0), at + Vector2(0.0, 14.0), color, 2.0, height)


class Surface extends Node2D:
	var host

	func _draw() -> void:
		if host != null:
			host._draw_field(self)


class TargetMark extends Node2D:
	var host

	func _draw() -> void:
		if host != null:
			host._draw_mark(self)
