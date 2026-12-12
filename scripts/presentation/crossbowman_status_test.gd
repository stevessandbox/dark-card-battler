extends Control
## Developer field for Crossbowman Burning and Poisoning rolls.
##
## Open scenes/dev/crossbowman_status_test.tscn and run the current scene.
## It is not on the main menu. Restart rebuilds the field. Pause holds the next
## attack; a bolt already in the air still lands. One shot releases a single attack.
## The readout is rebuilt from the simulation, so a failed roll and a killing blow
## stay distinct.


const CROSSBOW_POS := Vector2(280.0, 400.0)
const DUMMY_POS := Vector2(640.0, 400.0)
const DUMMY_ID := &"status_dummy"
const DUMMY_HEALTH := 2000

var _hold := false
var _step_until := -1


func _ready() -> void:
	%Restart.pressed.connect(_restart)
	%Pause.pressed.connect(_toggle_hold)
	%Step.pressed.connect(_arm_one)
	_restart()
	(%BattleView as BattleView).enable_development_grid()


func _restart() -> void:
	_hold = false
	_step_until = -1
	var view: Node = %BattleView
	view.begin_simulation(build_simulation(get_node("/root/GameData")))
	_refresh_pause()


func _process(_delta: float) -> void:
	var view := %BattleView as BattleView
	var sim := view.get_simulation()
	var label := %Readout as Label
	if sim == null:
		label.text = "Crossbowman status"
		return
	var shooter := _shooter(sim)
	if shooter != null:
		_apply_hold(shooter)
	label.text = readout(sim)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_F5:
			_restart()
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_P:
			_toggle_hold()
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_SPACE:
			_arm_one()
			get_viewport().set_input_as_handled()


func _toggle_hold() -> void:
	_hold = not _hold
	_step_until = -1
	_refresh_pause()


func _arm_one() -> void:
	var view := %BattleView as BattleView
	var sim := view.get_simulation()
	if sim == null:
		return
	var shooter := _shooter(sim)
	if shooter == null:
		return
	_hold = true
	_step_until = shooter.shots_launched + 1
	shooter.cooldown_remaining = 0.0
	_refresh_pause()


func _apply_hold(shooter: BattleUnit) -> void:
	if _step_until >= 0 and shooter.shots_launched >= _step_until:
		_step_until = -1
		_hold = true
	if _hold and _step_until < 0:
		shooter.cooldown_remaining = maxf(shooter.cooldown_remaining, 30.0)
	_refresh_pause()


func _refresh_pause() -> void:
	(%Pause as Button).text = "Resume" if _hold else "Pause"


func _shooter(sim: BattleSimulation) -> BattleUnit:
	for unit in sim.units:
		if unit.data != null and unit.data.id == &"crossbowman":
			return unit
	return null


static func build_simulation(content: Object) -> BattleSimulation:
	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.apply_terrain(simulation, content, &"dry")
	var shot: AbilityData = content.get_ability(&"crossbow_shot")
	var data: UnitData = content.get_unit(&"slimebug").duplicate()
	data.id = DUMMY_ID
	data.display_name = "Dummy"
	data.max_health = DUMMY_HEALTH
	data.attack = 0
	data.defense = 0
	data.move_speed = 0.0
	data.attack_range = 0.0
	data.poison_immune = false
	simulation.add_unit(content.get_unit(&"crossbowman"), shot, BattleUnit.Team.FRIENDLY, CROSSBOW_POS)
	var dummy := simulation.add_unit(data, null, BattleUnit.Team.ENEMY, DUMMY_POS)
	dummy.attack = 0
	dummy.move_speed = 0.0
	dummy.attack_range = 0.0
	return simulation


static func _dummy_unit(sim: BattleSimulation) -> BattleUnit:
	for unit in sim.units:
		if unit.data != null and unit.data.id == DUMMY_ID:
			return unit
	return null


static func _counts(sim: BattleSimulation, shooter_id: int) -> Dictionary:
	var counts := {
		"normal": 0,
		"fire": 0,
		"poison": 0,
		"fire_hits": 0,
		"poison_hits": 0,
		"burn_procs": 0,
		"poison_procs": 0,
	}
	for shot in sim.projectiles:
		if shot.source_id != shooter_id:
			continue
		if shot.ammo_id == &"fire":
			counts["fire"] = int(counts["fire"]) + 1
			if shot.hit:
				counts["fire_hits"] = int(counts["fire_hits"]) + 1
			if shot.status_applied:
				counts["burn_procs"] = int(counts["burn_procs"]) + 1
		elif shot.ammo_id == &"poison":
			counts["poison"] = int(counts["poison"]) + 1
			if shot.hit:
				counts["poison_hits"] = int(counts["poison_hits"]) + 1
			if shot.status_applied:
				counts["poison_procs"] = int(counts["poison_procs"]) + 1
		else:
			counts["normal"] = int(counts["normal"]) + 1
	return counts


static func readout(sim: BattleSimulation) -> String:
	var shooter: BattleUnit = null
	var dummy: BattleUnit = _dummy_unit(sim)
	for unit in sim.units:
		if unit.data != null and unit.data.id == &"crossbowman":
			shooter = unit
		elif dummy == null and unit.team == BattleUnit.Team.ENEMY:
			dummy = unit
	if shooter == null:
		return "Crossbowman status"
	var counts := _counts(sim, shooter.id)
	var active := Vector2i.ZERO
	if dummy != null:
		active = _stack_counts(dummy)
	var current := "none"
	var last := "none"
	for shot in sim.projectiles:
		if shot.source_id != shooter.id:
			continue
		if shot.ammo_id != &"":
			current = String(shot.ammo_id)
		if shot.ammo_id == &"fire" or shot.ammo_id == &"poison":
			last = _verdict(shot)
	return "Launched %d | now %s | normal %d | fire %d | poison %d\nFire hits %d | poison hits %d | Burning procs %d | Poisoning procs %d\nActive Burning %d | active Poisoning %d\nLast special: %s" % [
		shooter.shots_launched,
		current,
		counts["normal"],
		counts["fire"],
		counts["poison"],
		counts["fire_hits"],
		counts["poison_hits"],
		counts["burn_procs"],
		counts["poison_procs"],
		active.x,
		active.y,
		last,
	]


static func _verdict(shot: Projectile) -> String:
	var name := "Fire" if shot.ammo_id == &"fire" else "Poison"
	if shot.active:
		return "%s in flight" % name
	if not shot.hit:
		return "%s: no damaging hit" % name
	if shot.status_applied:
		return "%s hit: proc succeeded" % name
	if shot.status_checked:
		return "%s hit: proc failed" % name
	return "%s hit: no roll (target already dead)" % name


static func _stack_counts(unit: BattleUnit) -> Vector2i:
	var burning := 0
	var poisoning := 0
	for entry in unit.status_stacks:
		var stack := entry as BattleUnit.StatusStack
		if stack == null:
			continue
		if stack.kind == BattleUnit.StatusStack.Kind.BURNING:
			burning += 1
		elif stack.kind == BattleUnit.StatusStack.Kind.POISONING:
			poisoning += 1
	return Vector2i(burning, poisoning)
