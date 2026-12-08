extends Control
## Production Scumbucket retreat observation.
##
## Open scenes/dev/scumbucket_retreat_test.tscn and run the current scene.
## The battle simulation and the production presentation are the ones used here.
## Stats, AI, and the unit resources are not modified.
##
## Space pauses the simulation. The hop clock, the frame, and the step stop together.
## T moves the threat beyond the hold band so he pursues it.
## R restores the opening retreat.


const BUCKET_START := Vector2(520.0, 400.0)
## Edge gap inside preferred distance minus the hold band, with room for a full cycle.
const RETREAT_EDGE := 24.0
## Edge gap beyond preferred distance plus the hold band.
const PURSUE_EDGE := 220.0
const COOLDOWN_LOCK := 30.0

@onready var _field: Node2D = %Field
@onready var _status: Label = %StatusLabel

var _sim: BattleSimulation
var _bucket: BattleUnit
var _threat: BattleUnit
var _bucket_view: UnitView
var _threat_view: UnitView


func _ready() -> void:
	_sim = BattleSimulation.new(BattleSetup.ARENA)
	var bucket_data: UnitData = GameData.get_unit(&"scumbucket")
	var threat_data: UnitData = GameData.get_unit(&"slimebug")
	_bucket = _sim.add_unit(bucket_data, GameData.get_ability(&"sludge"), BattleUnit.Team.FRIENDLY, BUCKET_START)
	_threat = _sim.add_unit(threat_data, GameData.get_ability(&"strike"), BattleUnit.Team.ENEMY, BUCKET_START)
	_hold_observation()
	_place_threat(RETREAT_EDGE)
	_bucket_view = _attach(_bucket)
	_threat_view = _attach(_threat)
	if DisplayServer.get_name() == "headless":
		var problem := _headless_problem()
		if problem.is_empty():
			print("scumbucket retreat lab: backpedal, pause holds, pursuit resumes")
			get_tree().quit(0)
		else:
			push_error("scumbucket retreat lab: %s" % problem)
			get_tree().quit(1)
		return
	_refresh_status()


func _process(delta: float) -> void:
	if _sim == null or _bucket == null:
		return
	_hold_observation()
	if not _sim.paused:
		_sim.advance(delta)
	_refresh_status()


func _unhandled_input(event: InputEvent) -> void:
	if _sim == null or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_SPACE:
			_sim.paused = not _sim.paused
		KEY_T:
			_place_threat(PURSUE_EDGE)
			_sim.paused = false
		KEY_R:
			_restore()


func _attach(unit: BattleUnit) -> UnitView:
	var view := UnitView.new()
	_field.add_child(view)
	view.setup(unit)
	return view


func _hold_observation() -> void:
	_bucket.cooldown_remaining = COOLDOWN_LOCK
	_threat.move_speed = 0.0
	_threat.attack = 0


func _place_threat(edge: float) -> void:
	var gap := edge + _bucket.radius + _threat.radius
	_threat.position = _bucket.position + Vector2(gap, 0.0)


func _restore() -> void:
	_sim.paused = false
	_bucket.position = BUCKET_START
	_bucket.facing = Vector2.RIGHT
	_bucket.clear_hop()
	_bucket.health = _bucket.max_health
	_bucket.alive = true
	_hold_observation()
	_place_threat(RETREAT_EDGE)


func _edge() -> float:
	return _bucket.position.distance_to(_threat.position) - _bucket.radius - _threat.radius


func _refresh_status() -> void:
	if _status == null or _bucket == null:
		return
	var frame := 0
	if _bucket_view != null:
		var sprite := _bucket_view.get_node_or_null("UnitSprite") as UnitBattleSprite
		if sprite != null:
			frame = sprite.frame + 1
	var motion := "paused" if _sim.paused else "running"
	_status.text = "Retreat test  %s  %s  edge %.0f  facing %s  x %.0f  frame %d\nSpace pause    T send the threat out    R restore" % [
		motion,
		_phase_text(),
		_edge(),
		"right" if _bucket.facing.x >= 0.0 else "left",
		_bucket.position.x,
		frame,
	]


func _phase_text() -> String:
	if not _bucket.hop_active():
		return "settled"
	var elapsed := _bucket.hop_elapsed
	if elapsed >= ScumbucketHop.anim_seconds():
		return "hold"
	if ScumbucketHop.in_air(elapsed):
		return "airborne"
	if elapsed < float(ScumbucketHop.AIR_FIRST) / ScumbucketHop.FPS:
		return "anticipation"
	return "landing"


func _step(count: int) -> void:
	for _tick in count:
		_hold_observation()
		_sim.tick()


func _headless_problem() -> String:
	_hold_observation()
	var origin := _bucket.position.x
	_step(18)
	_bucket_view._process(0.0)
	if _bucket.position.x != origin or _bucket.facing.x <= 0.0 or not _bucket.hop_active():
		return "anticipation moved or looked away"
	if _bucket.hop_elapsed >= float(ScumbucketHop.AIR_FIRST) / ScumbucketHop.FPS:
		return "anticipation left the plant early"
	_step(12)
	_bucket_view._process(0.0)
	if _bucket.position.x >= origin - 4.0 or _bucket.facing.x <= 0.0 or not ScumbucketHop.in_air(_bucket.hop_elapsed):
		return "airborne retreat did not step backward while facing the threat (x %.1f from %.1f facing %.2f hop %.3f edge %.1f)" % [_bucket.position.x, origin, _bucket.facing.x, _bucket.hop_elapsed, _edge()]
	var elapsed := _bucket.hop_elapsed
	var held_x := _bucket.position.x
	var sprite := _bucket_view.get_node("UnitSprite") as UnitBattleSprite
	var frame := sprite.frame
	_sim.paused = true
	_step(30)
	_bucket_view._process(0.5)
	if not is_equal_approx(_bucket.hop_elapsed, elapsed) or sprite.frame != frame or sprite.is_playing() or not is_equal_approx(_bucket.position.x, held_x):
		return "pause moved the hop"
	_sim.paused = false
	_place_threat(PURSUE_EDGE)
	var before := _bucket.position.x
	var resumed := false
	for _step in 180:
		_hold_observation()
		_sim.tick()
		if _bucket.facing.x > 0.0 and _bucket.position.x > before + 4.0:
			resumed = true
			break
	if not resumed:
		return "pursuit did not resume after the threat moved out"
	if _bucket.cooldown_remaining < 1.0:
		return "the attack cooldown was allowed to expire"
	return ""
