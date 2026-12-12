extends Control
## Developer view of a procedural slime ribbon on the real Slimebug.
##
## Open scenes/dev/slimebug_trail_test.tscn and run the current scene. It is
## not on the main menu and it is not a campaign fight. Combat uses this same
## ribbon script. This scene still drives its own copy, and it does not change
## the Slimebug's stats.
##
## Arrows point him. R wanders. X stops him so the head can settle. Space
## pauses the whole view. Restart and F5 put him back at the middle.
##
## An enemy footman and a friendly Slimebug pace across the field. The enemy
## loses 20 percent of his walk while his ground point is on the ribbon.
## The friendly does not. Attack stats are not touched. Restart clears both.


const FIELD := Rect2(160.0, 150.0, 960.0, 430.0)
const START := Vector2(640.0, 360.0)
const _Trail = preload("res://scripts/presentation/slime_trail.gd")

@onready var _trail: _Trail = %Trail
@onready var _pause: Button = %Pause
@onready var _readout: Label = %Readout

var _projection := BattlefieldProjection.new()
var _unit: BattleUnit
var _view: UnitView
var _guests: Array[Dictionary] = []
var _heading := Vector2.RIGHT
var _paused := false
var _stopped := false
var _random := false
var _wander := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 17
	_trail.z_index = 0
	_trail.projection = _projection
	_trail.owner_team = BattleUnit.Team.FRIENDLY
	_pause.pressed.connect(_toggle_pause)
	%Restart.pressed.connect(_restart)
	%Stop.pressed.connect(_stop)
	%Random.pressed.connect(_wander_on)
	%North.pressed.connect(func() -> void: _aim(Vector2.UP))
	%East.pressed.connect(func() -> void: _aim(Vector2.RIGHT))
	%South.pressed.connect(func() -> void: _aim(Vector2.DOWN))
	%West.pressed.connect(func() -> void: _aim(Vector2.LEFT))
	_restart()
	queue_redraw()


func _restart() -> void:
	_paused = false
	_stopped = false
	_random = false
	_wander = 0.0
	_heading = Vector2.RIGHT
	_pause.text = "Pause"
	if _view != null:
		_view.queue_free()
		_view = null
	_free_guests()
	_trail.clear()
	var data := load("res://data/units/slimebug.tres") as UnitData
	_unit = BattleUnit.new(0, data, null, BattleUnit.Team.FRIENDLY, START)
	_view = _add_view(_unit, "Slimebug")
	_spawn_guest(&"footman", BattleUnit.Team.ENEMY, Vector2(780.0, 200.0), Vector2.DOWN)
	_spawn_guest(&"slimebug", BattleUnit.Team.FRIENDLY, Vector2(500.0, 200.0), Vector2.DOWN)
	_refresh()


func _process(delta: float) -> void:
	if _unit == null or _paused:
		_refresh()
		return
	var moving := false
	if _random:
		_wander -= delta
		if _wander <= 0.0:
			_heading = Vector2.from_angle(_rng.randf() * TAU)
			_wander = _rng.randf_range(0.45, 1.15)
	if not _stopped:
		var step := _heading.normalized() * _unit.move_speed * _trail.travel_scale(_unit.team, _unit.position) * delta
		var next := _clamp_field(_unit.position + step)
		moving = next.distance_to(_unit.position) > 0.4
		if moving:
			_unit.facing = next - _unit.position
			_unit.position = next
		else:
			_heading = _inward(_unit.position)
	_trail.follow(_unit.position, delta, moving)
	_step_guests(delta)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F5:
			_restart()
		KEY_SPACE:
			_toggle_pause()
		KEY_R:
			_wander_on()
		KEY_X:
			_stop()
		KEY_LEFT:
			_aim(Vector2.LEFT)
		KEY_RIGHT:
			_aim(Vector2.RIGHT)
		KEY_UP:
			_aim(Vector2.UP)
		KEY_DOWN:
			_aim(Vector2.DOWN)


func _aim(direction: Vector2) -> void:
	_stopped = false
	_random = false
	_paused = false
	_pause.text = "Pause"
	_heading = direction


func _stop() -> void:
	_stopped = true
	_random = false


func _wander_on() -> void:
	_stopped = false
	_random = true
	_paused = false
	_pause.text = "Pause"
	_wander = 0.0


func _toggle_pause() -> void:
	_paused = not _paused
	_pause.text = "Resume" if _paused else "Pause"
	if _view != null:
		_view.set_process(not _paused)
	for guest in _guests:
		var guest_view: UnitView = guest["view"]
		guest_view.set_process(not _paused)


func _clamp_field(point: Vector2) -> Vector2:
	var radius := 18.0
	return Vector2(
		clampf(point.x, FIELD.position.x + radius, FIELD.end.x - radius),
		clampf(point.y, FIELD.position.y + radius, FIELD.end.y - radius)
	)


func _inward(point: Vector2) -> Vector2:
	var centre := FIELD.get_center()
	var toward := centre - point
	if toward.length_squared() < 1.0:
		return Vector2.RIGHT
	return toward.normalized()


func _add_view(unit: BattleUnit, view_name: String) -> UnitView:
	var view := UnitView.new()
	view.name = view_name
	view.z_index = 1
	view.projection = _projection
	add_child(view)
	view.setup(unit, _projection)
	return view


func _spawn_guest(unit_id: StringName, team: BattleUnit.Team, at: Vector2, heading: Vector2) -> void:
	var data := load("res://data/units/%s.tres" % String(unit_id)) as UnitData
	var unit := BattleUnit.new(_guests.size() + 1, data, null, team, at)
	unit.facing = heading
	var view := _add_view(unit, "Guest%d" % _guests.size())
	_guests.append({"unit": unit, "view": view, "heading": heading})


func _free_guests() -> void:
	for guest in _guests:
		var guest_view: UnitView = guest["view"]
		if is_instance_valid(guest_view):
			guest_view.queue_free()
	_guests.clear()


func _step_guests(delta: float) -> void:
	for guest in _guests:
		var unit: BattleUnit = guest["unit"]
		var heading: Vector2 = guest["heading"]
		var scale := _trail.travel_scale(unit.team, unit.position)
		var next := _clamp_field(unit.position + heading * unit.move_speed * scale * delta)
		if next.distance_to(unit.position) <= 0.4:
			heading = -heading
			guest["heading"] = heading
		else:
			unit.facing = next - unit.position
			unit.position = next


func _enemy_scale() -> float:
	for guest in _guests:
		var unit: BattleUnit = guest["unit"]
		if unit.team != _trail.owner_team:
			return _trail.travel_scale(unit.team, unit.position)
	return 1.0


func _refresh() -> void:
	var mode := "paused" if _paused else ("stopped" if _stopped else ("wandering" if _random else "heading"))
	_readout.text = "Slime trail  %s  (%.0f, %.0f)  enemy walk %.0f%%   arrows steer, R wanders, X stops, Space pauses" % [mode, _unit.position.x, _unit.position.y, _enemy_scale() * 100.0]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.24, 0.21, 0.17, 1.0))
	var corners := PackedVector2Array([
		_projection.project(FIELD.position),
		_projection.project(Vector2(FIELD.end.x, FIELD.position.y)),
		_projection.project(FIELD.end),
		_projection.project(Vector2(FIELD.position.x, FIELD.end.y)),
	])
	var fill := PackedColorArray([
		Color(0.50, 0.44, 0.34, 1.0),
		Color(0.48, 0.43, 0.33, 1.0),
		Color(0.46, 0.40, 0.31, 1.0),
		Color(0.49, 0.43, 0.33, 1.0),
	])
	draw_polygon(corners, fill)
