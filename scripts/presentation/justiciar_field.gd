extends Control
## Development battle for Divine Healing and Last Testament.
##
## Open scenes/dev/justiciar_field.tscn and run the current scene. It is not
## on the menu and it is not a campaign fight. Catalog values stay as authored.


var _simulation: BattleSimulation
var _justiciar: BattleUnit
var _note: Label
var _heal_line := ""


func _ready() -> void:
	%Restart.pressed.connect(_restart)
	%Testament.pressed.connect(_begin_testament)
	%Slay.pressed.connect(_break_barrier)
	%Chip.pressed.connect(_chip_barrier)
	_note = Label.new()
	_note.position = Vector2(12.0, 44.0)
	_note.add_theme_color_override("font_color", Color(0.93, 0.9, 0.82))
	add_child(_note)
	_restart()
	(%BattleView as BattleView).enable_development_grid()


func _restart() -> void:
	_simulation = build_simulation(get_node("/root/GameData"))
	for unit in _simulation.units:
		if unit.data != null and unit.data.id == &"justiciar":
			_justiciar = unit
	var view: Node = %BattleView
	view.begin_simulation(_simulation)
	_heal_line = ""
	if not _simulation.unit_healed.is_connected(_on_healed):
		_simulation.unit_healed.connect(_on_healed)


func _on_healed(unit_id: int, amount: int) -> void:
	if _justiciar != null and unit_id == _justiciar.id:
		_heal_line = "Last Testament restored %d" % amount
		return
	_heal_line = "Divine Healing gave %d to ally %d" % [amount, unit_id]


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
			_break_barrier()
			get_viewport().set_input_as_handled()
		elif key.pressed and not key.echo and key.keycode == KEY_J:
			_chip_barrier()
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _note == null or _justiciar == null:
		return
	var line := "Health %d/%d" % [_justiciar.health, _justiciar.max_health]
	if _justiciar.testament_warded():
		line += "   Barrier %d/%d   %.1fs" % [_justiciar.testament_barrier, _justiciar.testament_barrier_max, _justiciar.testament_remaining]
	elif _justiciar.testament_cooldown_left > 0.0:
		line += "   Cooldown %.1fs" % _justiciar.testament_cooldown_left
	else:
		line += "   Last Testament ready"
	if not _justiciar.alive:
		line = "The barrier broke. The Justiciar is dead."
	if _heal_line != "":
		line += "   " + _heal_line
	_note.text = line


## Drops him under 30 percent so the barrier can be watched. Catalog stats stay put.
func _begin_testament() -> void:
	if _justiciar == null or not _justiciar.alive:
		return
	if _justiciar.testament_warded():
		return
	if _justiciar.testament_cooldown_left > 0.0:
		return
	_justiciar.health = maxi(1, int(floor(float(_justiciar.max_health) * _justiciar.testament_ratio)) - 1)


## Spends 40 barrier points. Health stays where it is.
func _chip_barrier() -> void:
	if _simulation == null or _justiciar == null or not _justiciar.testament_warded():
		return
	_simulation.inflict_damage(_justiciar, 40, BattleUnit.NO_TARGET, BattleSimulation.Impact.SIGNIFICANT)


## Empties the barrier. That kills him, and the blow does not leave him wounded.
func _break_barrier() -> void:
	if _simulation == null or _justiciar == null or not _justiciar.testament_warded():
		return
	_simulation.inflict_damage(_justiciar, _justiciar.testament_barrier + 40, BattleUnit.NO_TARGET, BattleSimulation.Impact.SIGNIFICANT)


static func build_simulation(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.apply_terrain(simulation, content, &"dry")
	var strike: AbilityData = content.get_ability(&"strike")
	var justiciar: UnitData = content.get_unit(&"justiciar")
	var foot: UnitData = content.get_unit(&"footman")
	var knight: UnitData = content.get_unit(&"knight")
	var bug: UnitData = content.get_unit(&"slimebug")
	var hob: UnitData = content.get_unit(&"hobgoblin")
	simulation.add_unit(justiciar, strike, BattleUnit.Team.FRIENDLY, Vector2(360.0, 340.0))
	var wounded_foot := simulation.add_unit(foot, strike, BattleUnit.Team.FRIENDLY, Vector2(480.0, 340.0))
	wounded_foot.health = wounded_foot.max_health - 16
	simulation.add_unit(knight, strike, BattleUnit.Team.FRIENDLY, Vector2(360.0, 640.0))
	simulation.add_unit(foot, strike, BattleUnit.Team.FRIENDLY, Vector2(800.0, 340.0))
	simulation.add_unit(foot, strike, BattleUnit.Team.ENEMY, Vector2(900.0, 250.0))
	simulation.add_unit(bug, strike, BattleUnit.Team.ENEMY, Vector2(980.0, 330.0))
	simulation.add_unit(hob, strike, BattleUnit.Team.ENEMY, Vector2(900.0, 430.0))
	simulation.add_unit(knight, strike, BattleUnit.Team.ENEMY, Vector2(1020.0, 500.0))
	return simulation
