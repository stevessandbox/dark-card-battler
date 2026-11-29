extends SceneTree
## Small, self-contained test runner for the battle prototype.
##
## Run from the project folder (exit code is the number of failed checks):
##   godot --headless --path . -s res://tests/run_tests.gd
##
## Covers: data loading, victory, defeat, same-tick double death, determinism,
## damage formula, attack_speed vs move_speed, spacing, balance (casualties on
## both sides), crowd safety, ArmyState (population cap, slots, deployment,
## to_dict / from_dict), battles built from an army, the real game scene
## (restart, result label placement, real-time progress) and the army screen.
## Deliberately not a framework: one file, one _check() helper.

const MAX_TICKS := 60 * 120

var _failures := 0
var _checks := 0
var _content: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_content = root.get_node("GameData")
	_test_data()
	_test_victory_and_events()
	_test_defeat_and_double_death()
	_test_determinism()
	_test_damage_and_speeds()
	_test_spacing_and_balance()
	_test_crowds()
	_test_army_state()
	_test_army_battle()
	await _test_game_scene()
	await _test_army_screen()
	print("\n%d checks, %d failed" % [_checks, _failures])
	quit(_failures)


func _check(label: String, condition: bool, detail: String = "") -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print(("PASS  " if condition else "FAIL  ") + label + ("  [" + detail + "]" if detail != "" else ""))


func _run_to_end(sim: BattleSimulation) -> void:
	while sim.result == BattleSimulation.Result.ONGOING and sim.tick_count < MAX_TICKS:
		sim.tick()


func _fingerprint(sim: BattleSimulation) -> String:
	var parts: Array[String] = [str(sim.tick_count), str(sim.result)]
	for u in sim.units:
		parts.append("%d:%d:%.3f:%.3f" % [u.id, u.health, u.position.x, u.position.y])
	return "|".join(parts)


func _unit(id: StringName) -> UnitData:
	return _content.get_unit(id)


func _strike() -> AbilityData:
	return _content.get_ability(&"strike")


func _test_data() -> void:
	print("--- data ---")
	_check("footman loads", _unit(&"footman") != null)
	_check("goblin_grunt loads", _unit(&"goblin_grunt") != null)
	_check("strike loads", _strike() != null)
	_check("goblin enemy points at goblin_grunt", _content.get_enemy(&"goblin").unit_id == &"goblin_grunt")


func _test_victory_and_events() -> void:
	print("--- victory ---")
	var sim := BattleSetup.create_first_battle(_content)
	_check("3 friendly and 5 enemy units", sim.alive_count(BattleUnit.Team.FRIENDLY) == 3 and sim.alive_count(BattleUnit.Team.ENEMY) == 5)
	var events := {"attacks": 0, "deaths": 0, "ended": 0}
	sim.unit_attacked.connect(func(_a, _t): events.attacks += 1)
	sim.unit_died.connect(func(_u): events.deaths += 1)
	sim.battle_ended.connect(func(_r): events.ended += 1)
	_run_to_end(sim)
	_check("first battle ends in VICTORY", sim.result == BattleSimulation.Result.VICTORY, "ticks=%d" % sim.tick_count)
	_check("battle_ended emitted exactly once", events.ended == 1)
	_check("attacks and deaths were reported", events.attacks > 0 and events.deaths >= 5)
	_check("health is always within 0..max, dead means 0", sim.units.all(func(u): return u.health >= 0 and u.health <= u.max_health and (u.alive or u.health == 0)))
	var frozen_at := sim.tick_count
	sim.tick()
	sim.advance(1.0)
	_check("simulation is frozen after the result", sim.tick_count == frozen_at)


func _test_defeat_and_double_death() -> void:
	print("--- defeat ---")
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.spawn_group(sim, _unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, 3)
	BattleSetup.spawn_group(sim, _unit(&"goblin_grunt"), _strike(), BattleUnit.Team.ENEMY, 5, 6.0)
	_run_to_end(sim)
	_check("overpowered goblins cause DEFEAT", sim.result == BattleSimulation.Result.DEFEAT)

	# Two 1-HP units in range of each other both attack on tick 1 and both die.
	var fragile: UnitData = _unit(&"footman").duplicate()
	fragile.max_health = 1
	var duel := BattleSimulation.new(BattleSetup.ARENA)
	duel.add_unit(fragile, _strike(), BattleUnit.Team.FRIENDLY, Vector2(600.0, 300.0))
	duel.add_unit(fragile, _strike(), BattleUnit.Team.ENEMY, Vector2(630.0, 300.0))
	duel.tick()
	_check("both sides dying on the same tick counts as DEFEAT", duel.alive_count(0) == 0 and duel.alive_count(1) == 0 and duel.result == BattleSimulation.Result.DEFEAT)


func _test_determinism() -> void:
	print("--- determinism ---")
	var a := BattleSetup.create_first_battle(_content)
	var b := BattleSetup.create_first_battle(_content)
	_run_to_end(a)
	_run_to_end(b)
	_check("two runs are identical (ticks, health, positions)", _fingerprint(a) == _fingerprint(b))
	var c := BattleSetup.create_first_battle(_content)
	var frame := 0
	while c.result == BattleSimulation.Result.ONGOING and frame < 100000:
		c.advance(1.0 / 144.0 if frame % 3 else 1.0 / 30.0)
		frame += 1
	_check("uneven frame times give the same battle", _fingerprint(c) == _fingerprint(a), "%d vs %d ticks" % [c.tick_count, a.tick_count])


func _test_damage_and_speeds() -> void:
	print("--- damage formula, attack_speed vs move_speed ---")
	var attacker := BattleUnit.new(0, _unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2.ZERO)
	var target := BattleUnit.new(1, _unit(&"goblin_grunt"), _strike(), BattleUnit.Team.ENEMY, Vector2.ZERO)
	var expected: int = _unit(&"footman").attack + _strike().power - _unit(&"goblin_grunt").defense
	_check("damage = attack + ability power - defense", BattleSimulation.calculate_damage(attacker, target) == expected)
	target.defense = 9999
	_check("damage never drops below MIN_DAMAGE", BattleSimulation.calculate_damage(attacker, target) == BattleSimulation.MIN_DAMAGE)

	var fast: UnitData = _unit(&"footman").duplicate()
	fast.attack_speed = 2.0
	fast.move_speed = 10.0
	var slow: UnitData = _unit(&"footman").duplicate()
	slow.attack_speed = 1.0
	slow.move_speed = 500.0
	var fast_unit := BattleUnit.new(0, fast, _strike(), BattleUnit.Team.FRIENDLY, Vector2.ZERO)
	var slow_unit := BattleUnit.new(1, slow, _strike(), BattleUnit.Team.FRIENDLY, Vector2.ZERO)
	_check("attack_speed 2.0 halves the cooldown", is_equal_approx(fast_unit.attack_cooldown, _strike().cooldown / 2.0))
	_check("move_speed does not change the cooldown", is_equal_approx(slow_unit.attack_cooldown, _strike().cooldown))


func _test_spacing_and_balance() -> void:
	print("--- spacing and balance (first battle) ---")
	var sim := BattleSetup.create_first_battle(_content)
	var overlapping_ticks := 0
	var deaths := {BattleUnit.Team.FRIENDLY: 0, BattleUnit.Team.ENEMY: 0}
	sim.unit_died.connect(func(unit_id): deaths[sim.units[unit_id].team] += 1)
	while sim.result == BattleSimulation.Result.ONGOING and sim.tick_count < MAX_TICKS:
		sim.tick()
		if _has_overlap(sim):
			overlapping_ticks += 1
	_check("soldiers never visibly overlap (bodies never closer than touching)", overlapping_ticks == 0, "overlapping ticks=%d" % overlapping_ticks)
	_check("casualties on both sides", deaths[BattleUnit.Team.FRIENDLY] >= 1 and deaths[BattleUnit.Team.ENEMY] >= 1, "friendly deaths=%d enemy deaths=%d" % [deaths[BattleUnit.Team.FRIENDLY], deaths[BattleUnit.Team.ENEMY]])
	_check("the fight is not a stomp: the winner lost something", sim.units.any(func(u): return u.team == BattleUnit.Team.FRIENDLY and u.health < u.max_health))
	_check("the first battle lasts between 8 and 30 seconds", sim.elapsed >= 8.0 and sim.elapsed <= 30.0, "%.1fs" % sim.elapsed)


func _has_overlap(sim: BattleSimulation) -> bool:
	var alive := sim.units.filter(func(u): return u.alive)
	for i in alive.size():
		for j in range(i + 1, alive.size()):
			if alive[i].position.distance_to(alive[j].position) < alive[i].radius + alive[j].radius:
				return true
	return false


func _test_crowds() -> void:
	print("--- crowds (nobody permanently stuck) ---")
	for n in [8, 40]:
		var sim := BattleSimulation.new(BattleSetup.ARENA)
		BattleSetup.spawn_group(sim, _unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, n)
		BattleSetup.spawn_group(sim, _unit(&"goblin_grunt"), _strike(), BattleUnit.Team.ENEMY, n)
		_run_to_end(sim)
		_check("%d v %d finishes inside the arena" % [n, n], sim.result != BattleSimulation.Result.ONGOING and sim.units.all(func(u): return BattleSetup.ARENA.grow(1.0).has_point(u.position)), "ticks=%d" % sim.tick_count)
	var pile := BattleSimulation.new(BattleSetup.ARENA)
	for i in 6:
		pile.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(500.0, 300.0))
		pile.add_unit(_unit(&"goblin_grunt"), _strike(), BattleUnit.Team.ENEMY, Vector2(500.0, 300.0))
	_run_to_end(pile)
	_check("units stacked on one point still resolve", pile.result != BattleSimulation.Result.ONGOING)
	var lonely := BattleSimulation.new(BattleSetup.ARENA)
	lonely.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(300.0, 300.0))
	lonely.tick()
	_check("no enemies at all is an immediate VICTORY", lonely.result == BattleSimulation.Result.VICTORY)


func _test_army_state() -> void:
	print("--- ArmyState ---")
	var army := ArmyState.new()
	_check("starts with 3 slots, nothing owned or deployed", army.slot_count == 3 and army.get_owned(&"footman") == 0 and army.get_deployed_ids().is_empty())
	_check("population is capped at 40", army.set_owned(&"footman", 99) == 40 and army.get_owned(&"footman") == 40)
	_check("population never goes below 0", army.set_owned(&"footman", -5) == 0 and army.get_owned(&"footman") == 0)
	_check("change_owned clamps at both ends", army.change_owned(&"goblin_grunt", 55) == 40 and army.change_owned(&"goblin_grunt", -100) == 0)
	_check("unknown unit types are ignored", army.set_owned(&"knight", 10) == 0 and army.get_owned(&"knight") == 0 and not army.deploy(&"knight"))

	army.set_owned(&"footman", 25)
	_check("cannot deploy a type that owns none", not army.deploy(&"goblin_grunt"))
	_check("deploying a type with soldiers works", army.deploy(&"footman") and army.is_deployed(&"footman"))
	_check("cannot deploy the same type twice", not army.deploy(&"footman") and army.get_deployed_ids().size() == 1)
	_check("deploying brings the entire owned population", army.get_deployed_count(&"footman") == 25 and army.get_total_deployed() == 25)
	_check("one population number: owned stays 25 while deployed", army.get_owned(&"footman") == 25)
	army.undeploy(&"footman")
	_check("undeploying keeps the owned population (now in reserve)", army.get_owned(&"footman") == 25 and army.get_deployed_count(&"footman") == 0 and army.get_reserve_ids() == [&"footman"])
	army.deploy(&"footman")
	army.set_owned(&"footman", 7)
	_check("changing owned while deployed changes how many fight", army.get_deployed_count(&"footman") == 7)
	army.set_owned(&"footman", 0)
	_check("owning zero removes the type from its slot", not army.is_deployed(&"footman") and army.free_slots() == 3)

	var tiny := ArmyState.new(1)
	tiny.set_owned(&"footman", 3)
	tiny.set_owned(&"goblin_grunt", 3)
	_check("slot limit is enforced", tiny.deploy(&"footman") and not tiny.can_deploy(&"goblin_grunt") and not tiny.deploy(&"goblin_grunt") and tiny.free_slots() == 0)

	var original := ArmyState.new()
	original.set_owned(&"footman", 12)
	original.set_owned(&"goblin_grunt", 40)
	original.deploy(&"goblin_grunt")
	var restored := ArmyState.from_dict(original.to_dict())
	_check("to_dict / from_dict round trip", restored.get_owned(&"footman") == 12 and restored.get_owned(&"goblin_grunt") == 40 and restored.get_deployed_ids() == [&"goblin_grunt"] and restored.slot_count == 3)
	var through_json: Variant = JSON.parse_string(JSON.stringify(original.to_dict()))
	var from_json := ArmyState.from_dict(through_json)
	_check("survives a JSON round trip", from_json.get_owned(&"footman") == 12 and from_json.get_owned(&"goblin_grunt") == 40 and from_json.is_deployed(&"goblin_grunt"))
	var hostile := ArmyState.from_dict({"owned": {"footman": 500, "dragon": 5, "goblin_grunt": "lots"}, "deployed": ["footman", "footman", "dragon", "goblin_grunt"], "slot_count": 1})
	_check("from_dict never builds an illegal army", hostile.get_owned(&"footman") == 40 and hostile.get_owned(&"goblin_grunt") == 0 and hostile.get_deployed_ids() == [&"footman"])
	_check("from_dict tolerates empty or garbage input", ArmyState.from_dict({}).slot_count == 3 and ArmyState.from_dict({"owned": 5, "deployed": "x"}).get_total_deployed() == 0)

	var session := GameSession.new()
	_check("a new session starts with 3 Footmen and 5 Goblins, Footmen deployed", session.army.get_owned(&"footman") == 3 and session.army.get_owned(&"goblin_grunt") == 5 and session.army.get_deployed_ids() == [&"footman"])


func _count_team_units(sim: BattleSimulation, team: BattleUnit.Team, unit_id: StringName) -> int:
	return sim.units.filter(func(u): return u.team == team and u.data.id == unit_id).size()


func _test_army_battle() -> void:
	print("--- battles built from an army ---")
	var army := ArmyState.new()
	army.set_owned(&"footman", 3)
	army.set_owned(&"goblin_grunt", 5)
	army.deploy(&"footman")
	var sim := BattleSetup.create_battle(_content, army)
	_check("deployed Footmen fight, reserve Goblins do not", _count_team_units(sim, BattleUnit.Team.FRIENDLY, &"footman") == 3 and _count_team_units(sim, BattleUnit.Team.FRIENDLY, &"goblin_grunt") == 0)
	_check("the enemy side is still 5 Goblins", sim.alive_count(BattleUnit.Team.ENEMY) == 5)
	var first := BattleSetup.create_first_battle(_content)
	var a := BattleSetup.create_battle(_content, army)
	_run_to_end(a)
	var b := BattleSetup.create_first_battle(_content)
	_run_to_end(b)
	_check("3 deployed Footmen play out exactly like the original first battle", _fingerprint(a) == _fingerprint(b) and first.units.size() == 8)

	army.deploy(&"goblin_grunt")
	var mixed := BattleSetup.create_battle(_content, army)
	_check("a second deployed type joins the friendly side", _count_team_units(mixed, BattleUnit.Team.FRIENDLY, &"footman") == 3 and _count_team_units(mixed, BattleUnit.Team.FRIENDLY, &"goblin_grunt") == 5)
	var positions := {}
	for u in mixed.units:
		positions[u.position] = true
	_check("every soldier starts on its own spot", positions.size() == mixed.units.size())
	var before := army.to_dict()
	_run_to_end(mixed)
	_check("fighting a battle never changes the army", army.to_dict() == before)

	army.set_owned(&"footman", 40)
	army.set_owned(&"goblin_grunt", 40)
	var big := BattleSetup.create_battle(_content, army)
	_check("a 40-soldier type deploys all 40", _count_team_units(big, BattleUnit.Team.FRIENDLY, &"footman") == 40 and big.alive_count(BattleUnit.Team.FRIENDLY) == 80)
	_run_to_end(big)
	_check("a battle with 80 deployed soldiers finishes", big.result != BattleSimulation.Result.ONGOING, "ticks=%d" % big.tick_count)

	var empty := BattleSetup.create_battle(_content, ArmyState.new())
	_check("an empty army builds a battle with no friendly soldiers", empty.alive_count(BattleUnit.Team.FRIENDLY) == 0 and empty.alive_count(BattleUnit.Team.ENEMY) == 5)


func _play_out(sim: BattleSimulation) -> void:
	var guard := 0
	while sim.result == BattleSimulation.Result.ONGOING and guard < 5000:
		sim.advance(0.05)
		await process_frame
		guard += 1


func _test_game_scene() -> void:
	print("--- game scene: HUD, restart, result label, real time ---")
	change_scene_to_file("res://scenes/game/game.tscn")
	for i in 3:
		await process_frame
	var game := current_scene
	_check("game scene loads", game != null and game.name == "Game")
	var view = game.get_node("%BattleView")
	var units_node: Node = view.get_node("%Units")
	_check("one view per soldier (8)", units_node.get_child_count() == 8, str(units_node.get_child_count()))
	_check("status label shows counts", game.get_node("%StatusLabel").text == "Your army: 3    Enemies: 5", game.get_node("%StatusLabel").text)
	_check("result label hidden at the start", not game.get_node("%ResultLabel").visible)

	# Real time: no manual advance() calls. After ~2.5 s of wall-clock time the
	# battle must have started (after its short pre-fight pause) and made progress.
	var sim_real = view.get_simulation()
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 2500:
		await process_frame
	_check("battle runs by itself in real time", sim_real.tick_count > 30 and sim_real.elapsed < 2.5, "sim time=%.2fs after 2.5s real" % sim_real.elapsed)

	var sim_a = view.get_simulation()
	await _play_out(sim_a)
	await process_frame
	var label: Label = game.get_node("%ResultLabel")
	_check("result label shows VICTORY", label.visible and label.text == "VICTORY", label.text)
	var label_rect := label.get_global_rect()
	_check("result label sits outside the arena (covers no soldiers)", not label_rect.intersects(BattleSetup.ARENA), "label=%s arena=%s" % [label_rect, BattleSetup.ARENA])

	game.get_node("%RestartButton").pressed.emit()
	await process_frame
	await process_frame
	var sim_b = view.get_simulation()
	_check("restart creates a fresh simulation", sim_b != sim_a and sim_b.tick_count <= 2 and sim_b.result == BattleSimulation.Result.ONGOING)
	_check("restart hides the result label", not game.get_node("%ResultLabel").visible)
	await process_frame
	_check("restart leaves exactly 8 views", units_node.get_child_count() == 8, str(units_node.get_child_count()))
	_check("restarted soldiers are at full health", sim_b.units.all(func(u): return u.health == u.max_health))

	for i in 150:
		await process_frame
	game.get_node("%RestartButton").pressed.emit()
	await process_frame
	await process_frame
	_check("mid-battle restart works", view.get_simulation().tick_count <= 2)
	var sim_c = view.get_simulation()
	await _play_out(sim_c)
	_check("replay after restart matches the original", sim_c.result == sim_a.result and sim_c.tick_count == sim_a.tick_count, "%d vs %d ticks" % [sim_c.tick_count, sim_a.tick_count])

	game.get_node("%BackButton").pressed.emit()
	for i in 3:
		await process_frame
	_check("Main Menu button returns to the menu", current_scene.name == "MainMenu")
	current_scene.get_node("%NewGameButton").pressed.emit()
	for i in 3:
		await process_frame
	_check("New Game opens the army screen", current_scene.name == "ArmyScreen")


func _button(screen: Node, button_name: String) -> Button:
	return screen.find_child(button_name, true, false) as Button


## Autoloads can't be referenced by name from a script run with -s, so fetch the
## GameManager from the scene tree (as _content does for GameData).
func _gm() -> Node:
	return root.get_node("GameManager")


func _test_army_screen() -> void:
	print("--- army screen ---")
	await process_frame
	var screen := current_scene
	var session: GameSession = _gm().session
	_check("a new run starts on the army screen with the starting army", screen.name == "ArmyScreen" and session != null and session.army.get_owned(&"footman") == 3 and session.army.get_owned(&"goblin_grunt") == 5)
	var footman_button := _button(screen, "DeployButton_footman")
	var goblin_button := _button(screen, "DeployButton_goblin_grunt")
	_check("Footmen show as deployed and Goblins as reserve", footman_button.text == "Undeploy" and goblin_button.text == "Deploy" and not goblin_button.disabled)

	goblin_button.pressed.emit()
	_check("deploying Goblins on the screen updates the army", session.army.is_deployed(&"goblin_grunt") and goblin_button.text == "Undeploy")
	goblin_button.pressed.emit()
	_check("undeploying keeps the 5 Goblins owned", not session.army.is_deployed(&"goblin_grunt") and session.army.get_owned(&"goblin_grunt") == 5)
	goblin_button.pressed.emit()

	for i in 5:
		_button(screen, "DebugUp10_goblin_grunt").pressed.emit()
	_check("debug controls stop at the cap of 40", session.army.get_owned(&"goblin_grunt") == 40)
	_check("the debug panel is clearly labelled as development only", screen.find_child("DebugTitle", true, false).text.begins_with("DEVELOPMENT / TESTING ONLY"))
	for i in 2:
		_button(screen, "DebugDown1_footman").pressed.emit()
	_button(screen, "DebugDown1_footman").pressed.emit()
	_check("owning zero Footmen frees their slot and disables Deploy", session.army.get_owned(&"footman") == 0 and not session.army.is_deployed(&"footman") and footman_button.disabled)
	_button(screen, "DebugUp10_footman").pressed.emit()
	footman_button.pressed.emit()
	_check("Footmen can be re-deployed once owned again", session.army.get_owned(&"footman") == 10 and session.army.is_deployed(&"footman"))

	var army_before := session.army.to_dict()
	screen.get_node("%StartBattleButton").pressed.emit()
	for i in 3:
		await process_frame
	var game := current_scene
	_check("Start Battle opens the battle", game.name == "Game" and _gm().state == _gm().State.IN_GAME)
	var view = game.get_node("%BattleView")
	var sim_first = view.get_simulation()
	_check("the battle fields the deployed army (10 Footmen + 40 Goblins) vs 5 enemies", sim_first.alive_count(BattleUnit.Team.FRIENDLY) == 50 and sim_first.alive_count(BattleUnit.Team.ENEMY) == 5)
	_check("the HUD does not assume Footmen", game.get_node("%StatusLabel").text == "Your army: 50    Enemies: 5", game.get_node("%StatusLabel").text)
	_check("friendly and enemy Goblins are both on the field", _count_team_units(sim_first, BattleUnit.Team.FRIENDLY, &"goblin_grunt") == 40 and _count_team_units(sim_first, BattleUnit.Team.ENEMY, &"goblin_grunt") == 5)

	game.get_node("%RestartButton").pressed.emit()
	for i in 3:
		await process_frame
	_check("Restart rebuilds from the same army and never changes it", view.get_simulation() != sim_first and view.get_simulation().alive_count(BattleUnit.Team.FRIENDLY) == 50 and session.army.to_dict() == army_before)

	game.get_node("%ArmyButton").pressed.emit()
	for i in 3:
		await process_frame
	_check("the Army button returns to the army screen with the army intact", current_scene.name == "ArmyScreen" and _gm().session == session and session.army.to_dict() == army_before)

	current_scene.get_node("%MainMenuButton").pressed.emit()
	for i in 3:
		await process_frame
	_check("Main Menu from the army screen works", current_scene.name == "MainMenu" and _gm().session == null)
	current_scene.get_node("%NewGameButton").pressed.emit()
	for i in 3:
		await process_frame
	_check("a new run gets a fresh starting army", _gm().session != null and _gm().session.army.get_owned(&"footman") == 3 and _gm().session.army.get_owned(&"goblin_grunt") == 5)
