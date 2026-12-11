extends Control
## Warden charge-mark lab.
##
## Not used by battle or the campaign. Open this scene directly.
## The mark uses the same charge commitment as the old gold symbol.
## An ordinary attack target does not show it. Combat is not ticked.

const ENEMY_HOME := Vector2(700.0, 430.0)
const STEP := Vector2(140.0, 0.0)

@onready var _status: Label = %StatusLabel

var _sim: BattleSimulation
var _warden: BattleUnit
var _enemy: BattleUnit
var _other: BattleUnit
var _views: Array[UnitView] = []
var _indicators: VictimIndicatorView
var _scripted := false
var _paused := false


func _ready() -> void:
	_build()
	_refresh_status()
	if DisplayServer.get_name() == "headless":
		_scripted = true
		var problem := _lab_problem()
		if problem.is_empty():
			problem = _playback_problem()
		if problem.is_empty():
			print("victim indicator lab: charge mark, loop, cleanup")
			get_tree().quit(0)
		else:
			push_error("victim indicator lab: %s" % problem)
			get_tree().quit(1)


func _process(delta: float) -> void:
	if not _scripted and _indicators != null:
		var step := 0.0 if _paused else delta
		_indicators.present(_views, step)
	_refresh_status()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_T:
			aim_ordinary()
		KEY_C:
			commit_charge()
		KEY_G:
			continue_charge()
		KEY_X:
			end_charge()
		KEY_N:
			switch_charge_target()
		KEY_M:
			move_enemy()
		KEY_K:
			kill_current_victim()
		KEY_P:
			_paused = not _paused
		KEY_R:
			restart()


func aim_ordinary() -> void:
	if _warden == null or _enemy == null:
		return
	_end_charge_flags()
	_warden.target_id = _enemy.id
	_sync(0.0)


func commit_charge() -> void:
	if _warden == null or _enemy == null:
		return
	_warden.charge_target = _enemy.id
	_warden.charge_moving = true
	_warden.charge_trot_left = -1.0
	_warden.charge_hold = 0.3
	_warden.charge_closing = false
	_sync(0.0)


func continue_charge() -> void:
	if _warden == null:
		return
	_warden.charge_hold = 0.0
	_warden.charge_moving = true
	_sync(0.0)


func end_charge() -> void:
	_end_charge_flags()
	_sync(0.0)


func switch_charge_target() -> void:
	if _warden == null or _other == null:
		return
	_warden.charge_target = _other.id
	_sync(0.0)


func move_enemy() -> void:
	if _enemy == null:
		return
	_enemy.position += STEP
	if _enemy.position.x > 1100.0:
		_enemy.position = ENEMY_HOME


func kill_current_victim() -> void:
	var victim := _marked_unit()
	if victim == null:
		return
	victim.health = 0
	victim.alive = false
	_sync(0.0)


func restart() -> void:
	_clear_field()
	_build()


func mark_count() -> int:
	if _indicators == null:
		return 0
	return _indicators.mark_count()


func shown_frame() -> int:
	if _indicators == null:
		return -1
	if _enemy != null and _indicators.frame_of(_enemy.id) >= 0:
		return _indicators.frame_of(_enemy.id)
	if _other != null:
		return _indicators.frame_of(_other.id)
	return -1


func _build() -> void:
	_sim = BattleSimulation.new(Rect2(0.0, 0.0, 1280.0, 720.0))
	var warden_data: UnitData = load("res://data/units/warden.tres")
	var knight: UnitData = load("res://data/units/knight.tres")
	var brace: AbilityData = load("res://data/abilities/brace.tres")
	var strike: AbilityData = load("res://data/abilities/strike.tres")
	_warden = _sim.add_unit(warden_data, brace, BattleUnit.Team.FRIENDLY, Vector2(260.0, 430.0))
	_enemy = _sim.add_unit(knight, strike, BattleUnit.Team.ENEMY, ENEMY_HOME)
	_other = _sim.add_unit(knight, strike, BattleUnit.Team.ENEMY, Vector2(980.0, 430.0))
	_indicators = VictimIndicatorView.new()
	_indicators.name = "VictimIndicators"
	add_child(_indicators)
	for unit in _sim.units:
		var view := UnitView.new()
		view.name = "Unit%d" % unit.id
		add_child(view)
		view.setup(unit)
		_views.append(view)


func _clear_field() -> void:
	if _indicators != null:
		_indicators.clear()
		_indicators.free()
		_indicators = null
	for view in _views:
		if is_instance_valid(view):
			view.free()
	_views.clear()
	_sim = null
	_warden = null
	_enemy = null
	_other = null


func _end_charge_flags() -> void:
	if _warden == null:
		return
	_warden.charge_moving = false
	_warden.charge_closing = false
	_warden.charge_hold = 0.0
	_warden.charge_trot_left = -1.0


func _sync(delta: float) -> void:
	if _indicators != null:
		_indicators.present(_views, delta)


func _marked_unit() -> BattleUnit:
	if _indicators == null:
		return null
	if _enemy != null and _indicators.mark_for(_enemy.id) != null:
		return _enemy
	if _other != null and _indicators.mark_for(_other.id) != null:
		return _other
	return null


func _refresh_status() -> void:
	if _status == null or _indicators == null:
		return
	var frame_text := "no charge mark"
	var victim := _marked_unit()
	if victim != null:
		var number := _indicators.frame_of(victim.id) + 1
		var phase := "entrance"
		if _indicators.in_loop(victim.id):
			phase = "loop"
		if _paused:
			phase = "paused " + phase
		frame_text = "%s  frame %d / 25" % [phase, number]
	_status.text = "Warden charge mark    %s    Marks: %d" % [frame_text, _indicators.mark_count()]


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 300), Color(0.62, 0.64, 0.60))
	draw_rect(Rect2(0, 300, 1280, 180), Color(0.55, 0.48, 0.36))
	draw_rect(Rect2(0, 480, 1280, 240), Color(0.43, 0.35, 0.24))
	draw_rect(Rect2(0, 0, 1280, 78), Color(0.93, 0.91, 0.86, 0.82))
	var font := get_theme_default_font()
	var help := "T  ordinary aim     C  commit charge     G  keep charging     X  end     N  switch target     M  move     K  kill     P  pause     R  restart"
	draw_string(font, Vector2(24, 68), help, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.28, 0.24, 0.18))


func _lab_problem() -> String:
	var frames := VictimIndicator.frames()
	if frames.get_frame_count(&"entrance") != VictimIndicator.FRAME_COUNT:
		return "the sheet is not 25 frames"
	if not is_equal_approx(frames.get_animation_speed(&"entrance"), VictimIndicator.PLAYBACK_FPS):
		return "the entrance is not 12 fps"
	if not is_equal_approx(VictimIndicator.DISPLAY_SCALE, 0.266):
		return "the scale is not 0.266"
	if _views.size() != 3 or _indicators == null:
		return "the lab did not spawn"
	return ""


func _playback_problem() -> String:
	aim_ordinary()
	if mark_count() != 0:
		return "an ordinary attack target showed the mark"
	_warden.charge_target = _enemy.id
	_warden.charge_moving = true
	_warden.charge_trot_left = 20.0
	_sync(0.0)
	if mark_count() != 0:
		return "the trot before the lance preparation showed the mark"
	_warden.charge_trot_left = -1.0
	_warden.charge_hold = 0.3
	_sync(0.0)
	if mark_count() != 1 or _indicators.frame_of(_enemy.id) != 0:
		return "the lance preparation did not start on frame 1"
	var mark := _indicators.mark_for(_enemy.id)
	if not is_equal_approx(mark.scale.x, VictimIndicator.DISPLAY_SCALE * VictimIndicator.PULSE_START):
		return "the pulse did not start at 75 percent"
	var crown := _views[_enemy.id].body_crown()
	if mark.position.distance_to(VictimIndicator.local_position(crown)) > 0.01:
		return "the mark is not on the charge-symbol anchor"
	var step := 1.0 / VictimIndicator.PLAYBACK_FPS
	continue_charge()
	_sync(step)
	if mark_count() != 1 or _indicators.frame_of(_enemy.id) != 1:
		return "the running charge dropped the mark or skipped the loop"
	_sync(step * 23.0)
	if _indicators.frame_of(_enemy.id) != VictimIndicator.FRAME_COUNT - 1:
		return "the loop did not reach frame 25"
	_sync(step)
	if _indicators.frame_of(_enemy.id) != 1:
		return "frame 25 did not return to frame 2"
	if not is_equal_approx(mark.scale.x, VictimIndicator.DISPLAY_SCALE):
		return "the pulse did not settle at normal size"
	var frozen := _indicators.frame_of(_enemy.id)
	_sync(0.0)
	if _indicators.frame_of(_enemy.id) != frozen:
		return "a pause advanced the loop"
	var before := mark.global_position
	move_enemy()
	_views[_enemy.id]._process(0.0)
	var followed := mark.global_position - before
	var expected := _views[_enemy.id].projection.project(_enemy.position) - _views[_enemy.id].projection.project(_enemy.position - STEP)
	if not is_equal_approx(followed.x, expected.x) or not is_equal_approx(followed.y, expected.y):
		return "the mark did not follow the charge target"
	switch_charge_target()
	if mark_count() != 0:
		return "switching the charge target left the mark up"
	end_charge()
	_sync(0.0)
	commit_charge()
	if mark_count() != 1 or _indicators.frame_of(_enemy.id) != 0:
		return "a new commitment did not start on frame 1"
	kill_current_victim()
	if mark_count() != 0:
		return "the mark stayed on a dead charge target"
	return ""
