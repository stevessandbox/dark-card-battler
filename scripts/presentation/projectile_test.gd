extends Control
## Projectile laboratory. Not used by the campaign.
##
## 1 direct shot    2 arcing sludge    3 three arcs
## [ ] arc height    - and = flight duration    F five sludge shots
## The target walks toward the thrower while shots are in the air.
## Scale and timing here change an in-memory profile, not the sludge resource.

const GROUND_Y := 420.0
const THROW_X := 280.0
const TARGET_X := 860.0

var _sim: BattleSimulation
var _thrower: BattleUnit
var _target: BattleUnit
var _profile: ProjectileProfile
var _projection := BattlefieldProjection.new()
var _view: UnitView


func _ready() -> void:
	_sim = BattleSimulation.new(Rect2(0.0, 0.0, 1280.0, 720.0))
	var sludge: ProjectileProfile = load("res://data/projectiles/sludge.tres")
	_profile = sludge.duplicate()
	_thrower = _sim.add_unit(_harness(), null, BattleUnit.Team.FRIENDLY, Vector2(THROW_X, GROUND_Y))
	_thrower.move_speed = 0.0
	_thrower.attack = 0
	_target = _sim.add_unit(_dummy(), null, BattleUnit.Team.ENEMY, Vector2(TARGET_X, GROUND_Y))
	_view = UnitView.new()
	add_child(_view)
	_view.setup(_thrower)
	_view.attack_released.connect(func() -> void: _sim.release_armed_throw(_thrower.id))
	if DisplayServer.get_name() == "headless":
		var problem := _lab_problem(sludge)
		if problem.is_empty():
			print("projectile lab: direct and arc")
			get_tree().quit(0)
		else:
			push_error("projectile lab: %s" % problem)
			get_tree().quit(1)


func _process(delta: float) -> void:
	if _sim == null or _sim.result != BattleSimulation.Result.ONGOING:
		return
	_sim.advance(delta)
	_view.position = _projection.project(_thrower.position)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1:
			_launch_direct()
		KEY_2:
			_sim.arm_projectile(_thrower, _target.position, _profile, _target.id)
		KEY_3:
			_launch_spread()
		KEY_F:
			for _shot in 5:
				_sim.launch_projectile(_thrower.position, _target.position + Vector2(0.0, randf_range(-40.0, 40.0)), _thrower.team, _thrower.id, _target.id, _profile)
		KEY_BRACKETLEFT:
			_profile.arc_height = maxf(0.0, _profile.arc_height - 8.0)
		KEY_BRACKETRIGHT:
			_profile.arc_height += 8.0
		KEY_MINUS:
			_profile.travel_duration = maxf(0.2, _profile.travel_duration - 0.1)
		KEY_EQUAL:
			_profile.travel_duration += 0.1


func _launch_direct() -> void:
	var direct := ProjectileProfile.new()
	direct.speed = 420.0
	direct.impact = ProjectileProfile.Impact.UNIT
	_sim.launch_projectile(_thrower.position, _target.position, _thrower.team, _thrower.id, _target.id, direct, 6)


func _launch_spread() -> void:
	for offset in [-70.0, 0.0, 70.0]:
		_sim.launch_projectile(_thrower.position, _target.position + Vector2(0.0, offset), _thrower.team, _thrower.id, -1, _profile)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.45, 0.4, 0.32))
	draw_line(Vector2(0, GROUND_Y), Vector2(1280, GROUND_Y), Color(0.22, 0.16, 0.1), 2.0)
	if _sim == null:
		return
	for shot in _sim.projectiles:
		var ground := _projection.project(shot.position)
		var body := _projection.project(shot.position, shot.visual_elevation())
		draw_circle(ground, 4.0, Color(0, 0, 0, 0.35))
		draw_line(ground, body, Color(0.2, 0.16, 0.1, 0.45), 1.0)
		if shot.active:
			draw_circle(body, 7.0 * shot.visual_scale, Color(0.45, 0.58, 0.16))
	var font := ThemeDB.fallback_font
	var sample := ""
	for shot in _sim.projectiles:
		if shot.active:
			sample = "ground (%.0f, %.0f)  elevation %.0f" % [shot.position.x, shot.position.y, shot.visual_elevation()]
			break
	draw_string(font, Vector2(24, 36), "1 direct   2 sludge   3 spread   F five   [ ] arc %.0f   - = time %.1f" % [_profile.arc_height, _profile.travel_duration], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.92, 0.84))
	draw_string(font, Vector2(24, 64), sample, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.92, 0.84))
	draw_string(font, Vector2(24, 92), "target health %d    shots %d" % [_target.health, _sim.projectiles.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.92, 0.84))


func _harness() -> UnitData:
	var data := UnitData.new()
	data.id = &"scumbucket"
	data.display_name = "Scumbucket"
	data.move_speed = 0.0
	data.attack = 0
	data.max_health = 200
	return data


func _dummy() -> UnitData:
	var data := UnitData.new()
	data.id = &"footman"
	data.display_name = "Target"
	data.move_speed = 40.0
	data.attack = 0
	data.attack_range = 0.0
	data.max_health = 80
	return data


func _lab_problem(sludge: ProjectileProfile) -> String:
	var sim := BattleSimulation.new(Rect2(0.0, 0.0, 1280.0, 720.0))
	var anchor := UnitData.new()
	anchor.id = &"footman"
	anchor.max_health = 500
	anchor.move_speed = 0.0
	anchor.attack = 0
	anchor.attack_range = 0.0
	sim.add_unit(anchor, null, BattleUnit.Team.ENEMY, Vector2(80.0, 80.0))
	var thrower := sim.add_unit(_harness(), null, BattleUnit.Team.FRIENDLY, Vector2(240.0, 400.0))
	var target := sim.add_unit(_dummy(), null, BattleUnit.Team.ENEMY, Vector2(640.0, 400.0))
	target.move_speed = 0.0
	var health := target.health
	var direct := ProjectileProfile.new()
	direct.speed = 300.0
	var shot := sim.launch_projectile(Vector2(200.0, 400.0), Vector2(500.0, 400.0), BattleUnit.Team.FRIENDLY, thrower.id, -1, direct, 0)
	sim.tick()
	if not is_equal_approx(shot.position.x, 200.0 + 300.0 / 60.0) or shot.visual_elevation() != 0.0:
		return "direct flight changed"
	sim.arm_projectile(thrower, target.position, sludge, target.id)
	for _step in 54:
		sim.tick()
	if _arc_count(sim) != 0:
		return "sludge released before frame 11"
	sim.tick()
	if _arc_count(sim) != 1:
		return "frame 11 did not release"
	var lob: Projectile = sim.projectiles[sim.projectiles.size() - 1]
	if lob.visual_elevation() <= 0.0 or not is_equal_approx(lob.position.y, lob.origin.y):
		return "elevation changed the ground position"
	var guard := 0
	while lob.active and guard < 80:
		sim.tick()
		guard += 1
	if not lob.arrived or lob.visual_elevation() != 0.0 or target.health != health - sludge.impact_damage:
		return "impact did not resolve once"
	var landed := target.health
	for _step in 15:
		sim.tick()
	if target.health != landed or sim.effects.is_empty():
		return "damage repeated or the patch was missing"
	return ""


func _arc_count(sim: BattleSimulation) -> int:
	var count := 0
	for shot in sim.projectiles:
		if shot.trajectory == Projectile.Trajectory.ARC:
			count += 1
	return count
