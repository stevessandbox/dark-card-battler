extends Control
## Development field for dodge.
##
## Open scenes/dev/dodge_field.tscn and run the current scene. It is not on
## the menu and it is not a campaign fight. Catalog dodge chances stay as
## authored. Forced dodge only changes the soldiers in this field.


const CROSSBOW_POS := Vector2(340.0, 300.0)
const GOBBER_POS := Vector2(340.0, 520.0)
const MELEE_BOW_POS := Vector2(386.0, 300.0)
const MELEE_GOB_POS := Vector2(386.0, 520.0)
const ARCHER_BOW_POS := Vector2(760.0, 300.0)
const ARCHER_GOB_POS := Vector2(760.0, 520.0)

var _simulation: BattleSimulation
var _forced := true


func _ready() -> void:
	%Restart.pressed.connect(_restart)
	%Force.pressed.connect(_toggle_force)
	_restart()
	(%BattleView as BattleView).enable_development_grid()


func _restart() -> void:
	_simulation = build_simulation(get_node("/root/GameData"))
	_apply_force()
	var view: Node = %BattleView
	view.begin_simulation(_simulation)
	_apply_force()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_F5:
			_restart()
			get_viewport().set_input_as_handled()
		elif key.pressed and not key.echo and key.keycode == KEY_F:
			_toggle_force()
			get_viewport().set_input_as_handled()


func _toggle_force() -> void:
	_forced = not _forced
	_apply_force()


## Raises only this field's defenders to a certain dodge, or puts the catalog chance back.
func _apply_force() -> void:
	if _simulation == null:
		return
	for unit in _simulation.units:
		if unit.data == null:
			continue
		if unit.data.id != &"crossbowman" and unit.data.id != &"business_gobber":
			continue
		unit.dodge_chance = 1.0 if _forced else unit.data.dodge_chance
	var force: Button = %Force
	force.text = "Forced dodge: on" if _forced else "Forced dodge: off"


static func build_simulation(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.apply_terrain(simulation, content, &"dry")
	var strike: AbilityData = content.get_ability(&"strike")
	var shoot: AbilityData = content.get_ability(&"shoot")
	var bolt: AbilityData = content.get_ability(&"crossbow_shot")
	simulation.add_unit(_sturdy(content, &"crossbowman", 500), bolt, BattleUnit.Team.FRIENDLY, CROSSBOW_POS)
	simulation.add_unit(_sturdy(content, &"business_gobber", 500), strike, BattleUnit.Team.FRIENDLY, GOBBER_POS)
	simulation.add_unit(_sturdy(content, &"knight", 800), strike, BattleUnit.Team.ENEMY, MELEE_BOW_POS)
	simulation.add_unit(_sturdy(content, &"knight", 800), strike, BattleUnit.Team.ENEMY, MELEE_GOB_POS)
	simulation.add_unit(_sturdy(content, &"archer", 800), shoot, BattleUnit.Team.ENEMY, ARCHER_BOW_POS)
	simulation.add_unit(_sturdy(content, &"archer", 800), shoot, BattleUnit.Team.ENEMY, ARCHER_GOB_POS)
	for unit in simulation.units:
		unit.move_speed = 0.0
	return simulation


## Extra health for this field only. The catalog resource is left unchanged.
static func _sturdy(content: Object, id: StringName, health: int) -> UnitData:
	var data: UnitData = content.get_unit(id).duplicate(true)
	data.max_health = health
	return data
