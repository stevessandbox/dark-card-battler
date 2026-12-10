extends Control
## Development field for a trot past small and medium bodies, then a charge.
##
## Open scenes/dev/charge_path_field.tscn and run the current scene. It is not
## on the main menu. After a short hold she trots. The bug ahead of her is
## Small and eases aside. The footman beside that stretch is Medium and stays.
## Inside 800px she charges. Bodies on that route, including the Huge queen,
## slide aside over a short reaction. The oversized knight is Colossal and
## stays where he is. Footmen have no hit clip, so a charge shove only slides
## them. A pair just off the line stops against each other. The far knight
## takes the lance on his own.


const CATALOG_SPEED := 56.0
const IDLE_HOLD := 1.2
const LINE_Y := 40.0

var _warden: BattleUnit
var _idle_left := IDLE_HOLD


func _ready() -> void:
	%Restart.pressed.connect(_restart)
	_restart()
	(%BattleView as BattleView).enable_development_grid()


func _restart() -> void:
	_warden = null
	_idle_left = IDLE_HOLD
	var simulation := build_simulation(get_node("/root/GameData"))
	for unit in simulation.units:
		if unit.data != null and unit.data.id == &"warden":
			_warden = unit
			break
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
	var line := Vector2(140.0, LINE_Y)
	var rider := simulation.add_unit(warden, brace, BattleUnit.Team.FRIENDLY, line)
	# She trots until the far knight is inside 800px (about x = 460). These two
	# are met on that trot: the bug eases aside, the footman does not.
	_stand(simulation, content.get_unit(&"slimebug"), strike, BattleUnit.Team.ENEMY, Vector2(300.0, LINE_Y + 30.0))
	_stand(simulation, content.get_unit(&"footman"), strike, BattleUnit.Team.ENEMY, Vector2(400.0, LINE_Y + 36.0))
	# Gallop meets the rest. The bug here is Small and takes the charge shove.
	_stand(simulation, content.get_unit(&"slimebug"), strike, BattleUnit.Team.ENEMY, Vector2(540.0, LINE_Y))
	_stand(simulation, content.get_unit(&"footman"), strike, BattleUnit.Team.FRIENDLY, Vector2(680.0, LINE_Y))
	_stand(simulation, content.get_unit(&"business_gobber"), strike, BattleUnit.Team.ENEMY, Vector2(820.0, LINE_Y))
	_stand(simulation, knight, strike, BattleUnit.Team.FRIENDLY, Vector2(960.0, LINE_Y))
	# Clipped by the corridor, with a neighbour on the open side so the shove
	# cannot pass through the pair.
	_stand(simulation, content.get_unit(&"footman"), strike, BattleUnit.Team.ENEMY, Vector2(740.0, LINE_Y + 32.0))
	_stand(simulation, content.get_unit(&"footman"), strike, BattleUnit.Team.ENEMY, Vector2(740.0, LINE_Y + 70.0))
	# Huge body, barely in the path, so the charge shove and the slide past it
	# are both visible before the lance.
	_stand(simulation, content.get_unit(&"scumqueen"), strike, BattleUnit.Team.ENEMY, Vector2(1100.0, LINE_Y + 70.0))
	# Colossal, also clipped by the corridor. She slides along him and does not
	# start a shove. A copied knight keeps the knight sprite without spawning slaves.
	var colossus := content.get_unit(&"knight").duplicate() as UnitData
	colossus.size_class = UnitData.SizeClass.COLOSSAL
	colossus.body_radius = 52.0
	_stand(simulation, colossus, strike, BattleUnit.Team.ENEMY, Vector2(900.0, LINE_Y + 58.0))
	var mark := _stand(simulation, knight, strike, BattleUnit.Team.ENEMY, Vector2(1260.0, LINE_Y))
	rider.target_id = mark.id
	rider.move_speed = 0.0
	return simulation


static func _stand(simulation: BattleSimulation, data: UnitData, strike: AbilityData, team: BattleUnit.Team, at: Vector2) -> BattleUnit:
	var body := simulation.add_unit(data, strike, team, at)
	body.move_speed = 0.0
	body.attack = 0
	return body


func _process(delta: float) -> void:
	if _warden == null or not _warden.alive:
		return
	if _idle_left > 0.0:
		_idle_left = maxf(0.0, _idle_left - delta)
		_warden.move_speed = 0.0
		return
	_warden.move_speed = CATALOG_SPEED
