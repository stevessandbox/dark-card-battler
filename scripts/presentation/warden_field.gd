extends Control
## Development battlefield for the Solace Warden.
##
## Open scenes/dev/warden_field.tscn and run the current scene. It is not on
## the main menu. She stands, trots at catalog speed, and at 800 pixels starts
## the charge sheet: frames 1–6 once, then frames 7–12 while she closes. The
## separate lance plays at weapon reach. The far knight is her first target so
## the approach is visible; the pack on the other side is the return charge.
## Catalog stats stay as authored.

const CATALOG_SPEED := 56.0
const DUEL_LIMIT := 900.0
const IDLE_HOLD := 1.2

var _warden: BattleUnit
var _duel: BattleUnit
var _held: Array[BattleUnit] = []
var _held_speed: Dictionary = {}
var _pack_released := false
var _idle_left := IDLE_HOLD


func _ready() -> void:
	%Restart.pressed.connect(_restart)
	_restart()
	(%BattleView as BattleView).enable_development_grid()


func _restart() -> void:
	_warden = null
	_duel = null
	_held.clear()
	_held_speed.clear()
	_pack_released = false
	_idle_left = IDLE_HOLD
	var simulation := build_simulation(get_node("/root/GameData"))
	_bind(simulation)
	var view: Node = %BattleView
	view.begin_simulation(simulation)
	view.set_environment(load("res://resources/environments/warden_field.gd").build())


static func build_simulation(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.apply_terrain(simulation, content, &"dry")
	var brace: AbilityData = content.get_ability(&"brace")
	var strike: AbilityData = content.get_ability(&"strike")
	var warden: UnitData = content.get_unit(&"warden")
	var knight: UnitData = content.get_unit(&"knight")
	simulation.add_unit(warden, brace, BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	simulation.add_unit(knight, strike, BattleUnit.Team.ENEMY, Vector2(1280.0, 400.0))
	var spots: Array[Vector2] = [
		Vector2(40.0, 220.0),
		Vector2(80.0, 320.0),
		Vector2(40.0, 400.0),
		Vector2(80.0, 480.0),
		Vector2(40.0, 580.0),
	]
	for spot in spots:
		simulation.add_unit(knight, strike, BattleUnit.Team.ENEMY, spot)
	return simulation


func _bind(simulation: BattleSimulation) -> void:
	for unit in simulation.units:
		if unit.data != null and unit.data.id == &"warden":
			_warden = unit
		elif unit.team == BattleUnit.Team.ENEMY and unit.position.x > DUEL_LIMIT:
			_duel = unit
		elif unit.team == BattleUnit.Team.ENEMY:
			_held.append(unit)
			_held_speed[unit.id] = unit.move_speed
			unit.move_speed = 0.0
	if _warden != null and _duel != null:
		_warden.target_id = _duel.id


func _process(delta: float) -> void:
	if _warden == null or not _warden.alive:
		return
	if _idle_left > 0.0:
		_idle_left = maxf(0.0, _idle_left - delta)
		_warden.move_speed = 0.0
		if _duel != null and _duel.alive:
			_duel.move_speed = 0.0
		return
	_warden.move_speed = CATALOG_SPEED
	if _duel != null and _duel.alive:
		_duel.move_speed = _duel.data.move_speed if _duel.data != null else CATALOG_SPEED
		return
	if _pack_released:
		return
	_pack_released = true
	for unit in _held:
		if _held_speed.has(unit.id):
			unit.move_speed = _held_speed[unit.id]
