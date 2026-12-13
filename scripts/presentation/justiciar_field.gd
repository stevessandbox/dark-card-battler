extends Control
## Development field for Divine Healing and Last Testament.
##
## Open scenes/dev/justiciar_field.tscn and run the current scene. It is not
## on the menu and it is not a campaign fight. Catalog values stay as authored.


const JUSTICIAR_POS := Vector2(360.0, 360.0)
const ENEMY_POS := Vector2(404.0, 360.0)
const FAR_POS := Vector2(820.0, 360.0)

var _simulation: BattleSimulation
var _justiciar: BattleUnit


func _ready() -> void:
	%Restart.pressed.connect(_restart)
	%Testament.pressed.connect(_begin_testament)
	%Slay.pressed.connect(_slay_during_cast)
	_restart()
	(%BattleView as BattleView).enable_development_grid()


func _restart() -> void:
	_simulation = build_simulation(get_node("/root/GameData"))
	for unit in _simulation.units:
		if unit.data != null and unit.data.id == &"justiciar":
			_justiciar = unit
	var view: Node = %BattleView
	view.begin_simulation(_simulation)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_F5:
			_restart()
			get_viewport().set_input_as_handled()
		elif key.pressed and not key.echo and key.keycode == KEY_T:
			_begin_testament()
			get_viewport().set_input_as_handled()
		elif key.pressed and not key.echo and key.keycode == KEY_K:
			_slay_during_cast()
			get_viewport().set_input_as_handled()


## Drops him under 30 percent so the cast can be watched. Catalog stats stay put.
func _begin_testament() -> void:
	if _justiciar == null or not _justiciar.alive:
		return
	_justiciar.health = maxi(1, int(floor(float(_justiciar.max_health) * _justiciar.testament_ratio)) - 1)


## Kills him during the cast so the completion heal can be seen to fail.
func _slay_during_cast() -> void:
	if _simulation == null or _justiciar == null or not _justiciar.testament_casting():
		return
	_simulation.inflict_damage(_justiciar, _justiciar.health, BattleUnit.NO_TARGET)


static func build_simulation(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.apply_terrain(simulation, content, &"dry")
	var strike: AbilityData = content.get_ability(&"strike")
	var justiciar: UnitData = content.get_unit(&"justiciar")
	var foot: UnitData = content.get_unit(&"footman")
	var knight: UnitData = content.get_unit(&"knight")
	simulation.add_unit(justiciar, strike, BattleUnit.Team.FRIENDLY, JUSTICIAR_POS)
	var spots: Array[Vector2] = [
		Vector2(280.0, 300.0),
		Vector2(280.0, 420.0),
		Vector2(440.0, 280.0),
		Vector2(460.0, 440.0),
		Vector2(250.0, 360.0),
		Vector2(500.0, 360.0),
	]
	for spot in spots:
		var ally := simulation.add_unit(foot, strike, BattleUnit.Team.FRIENDLY, spot)
		ally.health = 24
		ally.attack = 0
		ally.move_speed = 0.0
	var healthy := simulation.add_unit(foot, strike, BattleUnit.Team.FRIENDLY, Vector2(360.0, 250.0))
	healthy.attack = 0
	healthy.move_speed = 0.0
	var distant := simulation.add_unit(foot, strike, BattleUnit.Team.FRIENDLY, FAR_POS)
	distant.health = 20
	distant.attack = 0
	distant.move_speed = 0.0
	var foe := simulation.add_unit(knight, strike, BattleUnit.Team.ENEMY, ENEMY_POS)
	foe.attack = 0
	foe.move_speed = 0.0
	for unit in simulation.units:
		if unit.data != null and unit.data.id == &"justiciar":
			unit.move_speed = 0.0
	return simulation
