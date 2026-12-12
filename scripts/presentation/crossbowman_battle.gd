extends Control
## Development battlefield for the Crossbowman.
##
## Open scenes/dev/crossbowman_battle.tscn and run the current scene. It is not
## on the main menu, and it is not a campaign fight. Restart, or F5, rebuilds
## this same field. The readout names the last special and whether its roll landed.


const CROSSBOW_POS := Vector2(280.0, 460.0)
const ARCHER_POS := Vector2(280.0, 250.0)
const BOLT_LINE: Array[Vector2] = [
	Vector2(920.0, 460.0),
	Vector2(1040.0, 420.0),
	Vector2(1160.0, 500.0),
]
const ARCHER_MARK := Vector2(900.0, 250.0)


func _ready() -> void:
	%Restart.pressed.connect(_restart)
	_restart()
	(%BattleView as BattleView).enable_development_grid()


func _restart() -> void:
	var view: Node = %BattleView
	view.begin_simulation(build_simulation(get_node("/root/GameData")))


func _process(_delta: float) -> void:
	var view := %BattleView as BattleView
	var sim := view.get_simulation()
	var label := %Ammo as Label
	if sim == null:
		label.text = "Crossbowman"
		return
	var shooter: BattleUnit = null
	for unit in sim.units:
		if unit.data != null and unit.data.id == &"crossbowman":
			shooter = unit
			break
	if shooter == null:
		label.text = "Crossbowman"
		return
	var launched := shooter.shots_launched
	var until := 4 if launched % 4 == 0 else 4 - (launched % 4)
	var last := "none"
	var verdict := ""
	for shot in sim.projectiles:
		if shot.source_id != shooter.id:
			continue
		if shot.ammo_id != &"":
			last = String(shot.ammo_id)
		if shot.ammo_id == &"fire" or shot.ammo_id == &"poison":
			verdict = _special_verdict(shot)
	label.text = "Crossbowman launched %d | next special in %d | last %s%s" % [launched, until, last, verdict]


func _special_verdict(shot: Projectile) -> String:
	var name := "Fire" if shot.ammo_id == &"fire" else "Poison"
	if shot.active:
		return " | %s in flight" % name
	if not shot.hit:
		return " | %s: no damaging hit" % name
	if shot.status_applied:
		return " | %s hit: proc succeeded" % name
	if shot.status_checked:
		return " | %s hit: proc failed" % name
	return " | %s hit: no roll (target already dead)" % name


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_F5:
			_restart()
			get_viewport().set_input_as_handled()


static func build_simulation(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.apply_terrain(simulation, content, &"dry")
	var shot: AbilityData = content.get_ability(&"crossbow_shot")
	var shoot: AbilityData = content.get_ability(&"shoot")
	var strike: AbilityData = content.get_ability(&"strike")
	simulation.add_unit(content.get_unit(&"crossbowman"), shot, BattleUnit.Team.FRIENDLY, CROSSBOW_POS)
	simulation.add_unit(content.get_unit(&"archer"), shoot, BattleUnit.Team.FRIENDLY, ARCHER_POS)
	for spot in BOLT_LINE:
		simulation.add_unit(content.get_unit(&"slimebug"), strike, BattleUnit.Team.ENEMY, spot)
	simulation.add_unit(content.get_unit(&"slimebug"), strike, BattleUnit.Team.ENEMY, ARCHER_MARK)
	return simulation
