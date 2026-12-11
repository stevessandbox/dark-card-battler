extends SceneTree
## Small, self-contained test runner for the battle prototype.
##
## Run from the project folder (exit code is the number of failed checks):
##   godot --headless --path . -s res://tests/run_tests.gd
##
## Covers: data loading, victory, defeat, same-tick double death, determinism,
## damage formula, attack_speed vs move_speed, spacing, balance, crowd safety,
## ArmyState (population cap, slots, deployment,
## to_dict / from_dict), battles built from an army, the real game scene
## (restart, result label placement, real-time progress), the army screen, the
## campaign map and, for recruitment, vendor data, trades, the camp screen and
## the Black Reliquary (reel rolls, payouts, cost and the population cap).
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
	_test_defined_trials()
	_test_unit_families()
	_test_unit_classifications()
	_test_body_and_standoff()
	_test_formation_layouts()
	_test_prepared_formations()
	_test_formation_combat()
	_test_line_engagement()
	_test_engagement_doctrine()
	_test_formation_engagement()
	_test_disciplined_adjustment()
	_test_strategic_movement()
	_test_flexible_regroup_threshold()
	_test_coordinated_support()
	_test_target_reassessment()
	_test_target_search_cadence()
	_test_target_reacquisition()
	_test_hit_feedback()
	_test_hit_severity()
	_test_impact_class()
	_test_hit_reaction_field()
	_test_impact_sync()
	_test_melee_contact()
	_test_melee_approach()
	_test_melee_lunge()
	_test_charm()
	_test_charm_edges()
	_test_gobber_charm()
	_test_charm_victory()
	await _test_charm_indicator()
	_test_bribery()
	_test_formation_identity()
	_test_enemy_formations()
	_test_enemy_waves()
	_test_enemy_counters()
	_test_battle_objectives()
	_test_protect_objective()
	_test_army_casualties()
	_test_battle_release()
	_test_objective_targeting()
	_test_terrain_and_fire()
	_test_environment_hazards()
	_test_evasion_recovery()
	_test_victory_and_events()
	_test_defeat_and_double_death()
	_test_determinism()
	_test_damage_and_speeds()
	_test_knockback()
	_test_charge_path()
	_test_spacing_and_balance()
	_test_crowds()
	_test_army_state()
	_test_unit_evolution()
	_test_army_battle()
	_test_battle_roster()
	_test_region_validation()
	_test_region_geography()
	_test_campaign_state()
	_test_campaign_balance()
	await _test_game_scene()
	await _test_army_screen()
	await _test_army_layout()
	await _test_evolution_screen()
	await _test_campaign_flow()
	await _test_battle_preparation()
	_test_vendor_and_trades()
	_test_reliquary()
	await _test_vendor_screen()
	await _test_reliquary_screen()
	_test_rewards()
	await _test_reward_flow()
	await _test_display()
	await _test_battlefield_projection()
	_test_battlefield_measure()
	_test_battlefield_grid()
	_test_battlefield_range()
	await _test_knight_presentation()
	_test_ballista_presentation()
	_test_ballista_resources()
	_test_ballista_splash()
	_test_bolt_knockback()
	_test_missed_aim_splash_knockback()
	_test_ballista_release()
	await _test_ballista_combat_bolt()
	_test_ballista_battle()
	_test_ballista_impact_field()
	_test_ballista_projectile_field()
	await _test_warden_presentation()
	_test_scumbucket_presentation()
	_test_slave_presentation()
	_test_scumqueen_presentation()
	_test_scumqueen_combat()
	_test_scumqueen_slaves()
	_test_scumqueen_escort()
	_test_scumqueen_leash()
	_test_friendly_routing()
	_test_scumqueen_linked_death()
	await _test_poison()
	await _test_toxic_pool()
	_test_projectiles()
	_test_scumbucket_combat()
	_test_scumbucket_hop()
	_test_hobgoblin()
	_test_business_gobber()
	_test_blood_rain()
	_test_slimebug_flee()
	await _test_battlefield_presentation()
	await _test_battlefield_layout()
	await _test_environment_presentation()
	await _test_battlefield_framing()
	await _test_environment_composition()
	await _test_development_trials()
	await _test_defined_trial_session()
	await _test_ranged_combat()
	_test_ranged_weapon_choice()
	_test_ranged_attack_hold()
	_test_battlefield_bounds()
	_test_strategic_turn()
	_test_persistent_pursuit()
	_test_slot_recovery_pursuit()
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
	_check("slimebug loads", _unit(&"slimebug") != null)
	_check("strike loads", _strike() != null)
	var archer := _unit(&"archer")
	var shoot: AbilityData = _content.get_ability(&"shoot")
	_check("archer loads as a ranged family", archer != null and archer.display_name == "Archer" and archer.max_health == 35 and archer.attack == 8 and archer.defense == 0 and is_equal_approx(archer.attack_range, 250.0) and is_equal_approx(archer.preferred_distance, 180.0) and archer.ability_ids == [&"shoot"])
	_check("shoot is a ranged ability", shoot != null and shoot.kind == AbilityData.Kind.RANGED and is_equal_approx(shoot.cooldown, 1.8) and shoot.power == 0 and is_equal_approx(shoot.projectile_speed, 420.0))
	var fresh := GameSession.new(1)
	var vendor: VendorData = _content.get_vendor(&"camp_basic")
	var sells_archer := false
	if vendor != null:
		for offer in vendor.offers:
			if offer != null and offer.unit_id == &"archer":
				sells_archer = true
	_check("a new session does not own, unlock or get sold an archer", fresh.army.get_owned(&"archer") == 0 and not fresh.army.is_available(&"archer") and fresh.army.get_owned(&"footman") == 3 and not sells_archer)
	_check("goblin enemy points at slimebug", _content.get_enemy(&"goblin").unit_id == &"slimebug")


func _formation(id: StringName) -> FormationData:
	return _content.get_formation(id)


func _test_formation_layouts() -> void:
	print("--- formation layouts ---")
	var ids: Array[StringName] = [&"line", &"phalanx", &"wedge", &"column", &"loose"]
	var loaded := true
	for id in ids:
		var formation := _formation(id)
		if formation == null or formation.id != id:
			loaded = false
	_check("the five formations load", loaded and _content.get_all(_content.CATEGORY_FORMATIONS).size() == 5)

	var counts: Array[int] = [1, 3, 12, 40]
	var centre := Vector2(250.0, 410.0)
	var friendly := Vector2.RIGHT
	var enemy := Vector2.LEFT
	for id in ids:
		var formation := _formation(id)
		for count in counts:
			var first := FormationLayout.positions(formation, count, friendly, centre)
			var second := FormationLayout.positions(formation, count, friendly, centre)
			_check("%s x%d is deterministic" % [id, count], first.size() == count and _same_positions(first, second))
			_check("%s x%d sits on the requested centre" % [id, count], _centroid_is(first, centre))
			var mirrored := FormationLayout.positions(formation, count, enemy, centre)
			_check("%s x%d faces both ways" % [id, count], _is_facing_mirror(first, mirrored, centre))

	var single_ok := true
	for id in ids:
		var alone := FormationLayout.positions(_formation(id), 1, friendly, centre)
		if alone.size() != 1 or alone[0] != centre:
			single_ok = false
	_check("every formation places its one soldier on the centre", single_ok)

	for count in [3, 12, 40]:
		var line := FormationLayout.positions(_formation(&"line"), count, friendly, centre)
		var column := FormationLayout.positions(_formation(&"column"), count, friendly, centre)
		_check("line is wider than column at %d" % count, _across_extent(line, friendly) > _across_extent(column, friendly) + 1.0)

	var legal := BattleUnit.DEFAULT_RADIUS * 2.0 + BattleSimulation.PERSONAL_SPACE
	var phalanx_ok := true
	var phalanx_gap := INF
	for count in counts:
		var points := FormationLayout.positions(_formation(&"phalanx"), count, friendly, centre)
		var gap := _min_separation(points)
		phalanx_gap = minf(phalanx_gap, gap)
		if count > 1 and gap + 0.001 < legal:
			phalanx_ok = false
	_check("phalanx keeps legal spacing", phalanx_ok, "min gap %.1f legal %.1f" % [phalanx_gap, legal])

	var loose_ok := true
	for count in [3, 12, 40]:
		var loose_gap := _min_separation(FormationLayout.positions(_formation(&"loose"), count, friendly, centre))
		var line_gap := _min_separation(FormationLayout.positions(_formation(&"line"), count, friendly, centre))
		if loose_gap <= line_gap:
			loose_ok = false
	_check("loose spacing is wider than line spacing", loose_ok)

	var wedge_ok := true
	for count in counts:
		if not _wedge_is_progressive(_formation(&"wedge"), count, friendly, centre):
			wedge_ok = false
		if not _wedge_is_progressive(_formation(&"wedge"), count, enemy, centre):
			wedge_ok = false
	_check("a wedge has one tip and wider ranks behind it", wedge_ok)

	var diagonal := Vector2(1, 1)
	var tipped := FormationLayout.positions(_formation(&"wedge"), 12, diagonal, centre)
	_check("the wedge tip is the foremost soldier along any facing", _is_foremost(tipped[0], tipped, diagonal.normalized()))

	var default_three := BattleSetup.formation_positions(3, BattleSetup.ARENA, BattleUnit.Team.FRIENDLY)
	var expected_three := PackedVector2Array([Vector2(400, 337), Vector2(400, 385), Vector2(400, 433)])
	var default_forty := BattleSetup.formation_positions(40, BattleSetup.ARENA, BattleUnit.Team.FRIENDLY)
	var distinct_x: Dictionary = {}
	for point in default_forty:
		distinct_x[point.x] = true
	_check("the default formation block keeps its columns around the same centre", _same_positions(default_three, expected_three) and default_forty.size() == 40 and distinct_x.size() == 3 and default_forty[0] == Vector2(400, 25) and default_forty[39].x == 304.0)


func _test_prepared_formations() -> void:
	print("--- formation selection layouts ---")
	var army := ArmyState.new()
	army.set_owned(&"footman", 3)
	army.set_owned(&"slimebug", 5)
	var before := army.to_dict()
	var foot_centre := Vector2(300.0, 400.0)
	var goblin_centre := Vector2(180.0, 480.0)
	var line := _formation(&"line")
	var wedge := _formation(&"wedge")
	var column := _formation(&"column")
	_check("three soldiers in a line match the default block", _same_positions(BattleSetup.positions_around(3, foot_centre), FormationLayout.positions(line, 3, Vector2.RIGHT, foot_centre)))
	var plain_centers := {&"footman": foot_centre}
	var plain := BattleSetup.create_prepared_battle(_content, army, plain_centers)
	var plain_friendly := _team_positions(plain, BattleUnit.Team.FRIENDLY, &"footman")
	_check("a prepared battle with no formation keeps the default block", _same_positions(plain_friendly, BattleSetup.positions_around(3, foot_centre)) and army.to_dict() == before)

	var chosen := {&"footman": wedge, &"slimebug": column}
	var centers := {&"footman": foot_centre, &"slimebug": goblin_centre}
	var shaped := BattleSetup.create_prepared_battle(_content, army, centers, &"goblin", 5, 1.0, chosen)
	var foot_spawn := _team_positions(shaped, BattleUnit.Team.FRIENDLY, &"footman")
	var goblin_spawn := _team_positions(shaped, BattleUnit.Team.FRIENDLY, &"slimebug")
	_check("each type spawns in its own formation", _same_positions(foot_spawn, FormationLayout.positions(wedge, 3, Vector2.RIGHT, foot_centre)) and _same_positions(goblin_spawn, FormationLayout.positions(column, 5, Vector2.RIGHT, goblin_centre)))
	_check("choosing a formation does not change the army", army.to_dict() == before)

	var edge := {&"footman": Vector2(-50.0, 400.0)}
	_check("a line can stand near the friendly edge", BattleSetup.layout_fits(army, edge, {&"footman": line}))
	_check("a column that would leave the friendly half is rejected", not BattleSetup.layout_fits(army, edge, {&"footman": column}))
	var rejected: Dictionary = BattleSetup.try_place_center(army, edge, &"footman", edge[&"footman"], {&"footman": column})
	_check("a rejected shape leaves the centre untouched", rejected[&"footman"] == edge[&"footman"] and army.to_dict() == before)

	var held := BattleSimulation.new(BattleSetup.ARENA)
	var strike: AbilityData = _content.get_ability(&"strike")
	var occupied := Vector2(220.0, 360.0)
	held.add_unit(_unit(&"footman"), strike, BattleUnit.Team.FRIENDLY, occupied)
	var added := BattleSetup.add_reinforcements(held, _content, army, &"slimebug", wedge)
	var edge_points := BattleSetup.reinforcement_positions_for(wedge, 5)
	var arrived := added == 5 and held.units[0].position == occupied and held.units[0].target_id == BattleUnit.NO_TARGET
	for index in edge_points.size():
		if held.units[index + 1].position != edge_points[index]:
			arrived = false
	_check("reinforcements use the selected formation and leave the field alone", arrived and army.to_dict() == before)
	var unshaped := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.add_reinforcements(unshaped, _content, army, &"slimebug")
	_check("reinforcements with no formation keep the default block", _same_positions(_all_positions(unshaped), BattleSetup.reinforcement_positions(5)))


func _test_formation_combat() -> void:
	print("--- formation combat ---")
	var made := _form_battle(&"line", 6, Vector2(450.0, 400.0))
	var sim: BattleSimulation = made["sim"]
	var group: FormationGroup = made["group"]
	_check("a formation group records its members", group != null and group.member_ids.size() == 6 and sim.groups.size() == 1 and sim.units[0].group_id == group.id)
	var slots_match := true
	var ranks_in_order := true
	var previous_rank := 0
	for member_id in group.member_ids:
		var member: BattleUnit = sim.units[member_id]
		if member.position.distance_to(group.slot_position(member.home_offset)) > 0.1:
			slots_match = false
		if member.rank < previous_rank:
			ranks_in_order = false
		previous_rank = member.rank
	_check("members keep the slot and rank they were spawned with", slots_match and ranks_in_order and sim.units[0].rank == 0)
	var loner := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0))
	_check("a unit added on its own stays ungrouped", loner.group_id == BattleUnit.NO_GROUP)

	var hold := _form_battle(&"column", 6, Vector2(420.0, 400.0))
	_add_enemy(hold["sim"], Vector2(1100.0, 400.0))
	for member_id in hold["group"].member_ids:
		var member: BattleUnit = hold["sim"].units[member_id]
		if member.rank > 0:
			member.position += Vector2(0.0, 20.0)
	_tick_for(hold["sim"], 1.6)
	var returned := true
	for member_id in hold["group"].member_ids:
		var member: BattleUnit = hold["sim"].units[member_id]
		if member.rank > 0 and member.position.distance_to(hold["group"].slot_position(member.home_offset)) > 12.0:
			returned = false
	_check("soldiers drift back toward their home slots", returned)

	var line_march := _form_battle(&"line", 4, Vector2(280.0, 400.0))
	var phalanx_march := _form_battle(&"phalanx", 4, Vector2(280.0, 400.0))
	var loose_march := _form_battle(&"loose", 4, Vector2(280.0, 400.0))
	_add_enemy(line_march["sim"], Vector2(1100.0, 400.0))
	_add_enemy(phalanx_march["sim"], Vector2(1100.0, 400.0))
	_add_enemy(loose_march["sim"], Vector2(1100.0, 400.0))
	var line_anchor: float = line_march["group"].anchor.x
	var phalanx_anchor: float = phalanx_march["group"].anchor.x
	var loose_spacing := _min_member_gap(loose_march["sim"], loose_march["group"])
	var line_spacing := _min_member_gap(line_march["sim"], line_march["group"])
	_tick_for(line_march["sim"], 2.0)
	_tick_for(phalanx_march["sim"], 2.0)
	_tick_for(loose_march["sim"], 2.0)
	var line_gain: float = line_march["group"].anchor.x - line_anchor
	var phalanx_gain: float = phalanx_march["group"].anchor.x - phalanx_anchor
	var line_error := _mean_slot_error(line_march["sim"], line_march["group"])
	var loose_error := _mean_slot_error(loose_march["sim"], loose_march["group"])
	_check("a phalanx advances more slowly than a line", phalanx_gain > 20.0 and phalanx_gain < line_gain * 0.75, "phalanx %.1f line %.1f" % [phalanx_gain, line_gain])
	_check("a loose formation keeps wider gaps and a weaker hold on its slots", loose_spacing > line_spacing + 10.0 and loose_error > line_error + 15.0, "gap %.1f/%.1f error %.1f/%.1f" % [loose_spacing, line_spacing, loose_error, line_error])

	var line_fight := _form_battle(&"line", 6, Vector2(450.0, 400.0))
	var column_fight := _form_battle(&"column", 6, Vector2(450.0, 400.0))
	_add_statue_rank(line_fight["sim"], 6, Vector2(580.0, 400.0), 48.0)
	_add_statue_rank(column_fight["sim"], 6, Vector2(620.0, 400.0), 48.0)
	_tick_for(line_fight["sim"], 3.0)
	_tick_for(column_fight["sim"], 3.0)
	var line_contact := _friendlies_in_contact(line_fight["sim"])
	var column_contact := _friendlies_in_contact(column_fight["sim"])
	var column_rear_holds := _rear_is_behind(column_fight["sim"], column_fight["group"])
	_check("a line engages more soldiers at once than a column", line_contact >= 4 and column_contact <= 4 and line_contact > column_contact, "line %d column %d" % [line_contact, column_contact])
	_check("column rear ranks stay behind the front rank", column_rear_holds)

	var wedge_fight := _form_battle(&"wedge", 6, Vector2(420.0, 400.0))
	var wedge_group: FormationGroup = wedge_fight["group"]
	var tip := _member_of_rank(wedge_fight["sim"], wedge_group, 0)
	var quarry: BattleUnit = _add_statue(wedge_fight["sim"], tip.position + Vector2(130.0, 0.0))
	_tick_for(wedge_fight["sim"], 0.6)
	var tip_leads := _nearest_friendly_distance(wedge_fight["sim"], quarry.id) + 4.0 < _nearest_rank_distance(wedge_fight["sim"], wedge_group, 2)
	_tick_for(wedge_fight["sim"], 2.4)
	var support_joins := _nearest_rank_distance(wedge_fight["sim"], wedge_group, 1) + 8.0 < _nearest_rank_distance(wedge_fight["sim"], wedge_group, 2)
	var tip_reached := _nearest_rank_distance(wedge_fight["sim"], wedge_group, 0) < 50.0
	_check("a wedge tip reaches the enemy first and the rank behind joins it", tip_leads and tip_reached and support_joins)

	var column_guard := _form_battle(&"column", 6, Vector2(500.0, 400.0))
	var guard_group: FormationGroup = column_guard["group"]
	var rear: BattleUnit = _member_of_rank(column_guard["sim"], guard_group, 2)
	for member_id in guard_group.member_ids:
		var member: BattleUnit = column_guard["sim"].units[member_id]
		if member.rank == 2 and member.position.y > rear.position.y:
			rear = member
	var flank: BattleUnit = _add_statue(column_guard["sim"], rear.position + Vector2(0.0, 65.0))
	var front := _member_of_rank(column_guard["sim"], guard_group, 0)
	_add_statue(column_guard["sim"], front.position + Vector2(70.0, 0.0))
	var other_rear := _other_member_of_rank(column_guard["sim"], guard_group, 2, rear.id)
	var flank_before: float = rear.position.distance_to(flank.position)
	var other_home: Vector2 = other_rear.home_offset
	_tick_for(column_guard["sim"], 1.5)
	_check("a rear soldier defends against a nearby enemy while the rank holds", rear.target_id == flank.id and rear.position.distance_to(flank.position) < flank_before and other_rear.target_id != flank.id and other_rear.home_offset == other_home and other_rear.position.distance_to(guard_group.slot_position(other_rear.home_offset)) < 80.0)

	var gap_battle := _form_battle(&"line", 6, Vector2(400.0, 400.0))
	var gap_group: FormationGroup = gap_battle["group"]
	var removed: BattleUnit = gap_battle["sim"].units[2]
	var home_before := {}
	var rank_before := {}
	for member_id in gap_group.member_ids:
		var member: BattleUnit = gap_battle["sim"].units[member_id]
		home_before[member_id] = member.home_offset
		rank_before[member_id] = member.rank
	var gap_before: float = gap_battle["sim"].units[1].position.distance_to(gap_battle["sim"].units[3].position)
	removed.health = 0
	removed.alive = false
	_add_enemy(gap_battle["sim"], Vector2(1000.0, 400.0))
	_tick_for(gap_battle["sim"], 2.0)
	var homes_kept := true
	for member_id in gap_group.member_ids:
		if gap_battle["sim"].units[member_id].home_offset != home_before[member_id]:
			homes_kept = false
		if gap_battle["sim"].units[member_id].rank != rank_before[member_id]:
			homes_kept = false
	var gap_after: float = gap_battle["sim"].units[1].position.distance_to(gap_battle["sim"].units[3].position)
	_check("a death leaves the gap and the other slots where they were", homes_kept and not removed.alive and gap_after > gap_before * 0.75 and gap_after > 80.0, "gap %.1f -> %.1f" % [gap_before, gap_after])

	var held := _form_battle(&"line", 3, Vector2(360.0, 420.0))
	var held_sim: BattleSimulation = held["sim"]
	var foe: BattleUnit = _add_enemy(held_sim, Vector2(520.0, 420.0))
	for member_id in held["group"].member_ids:
		held_sim.units[member_id].target_id = foe.id
	var old_positions := _all_positions(held_sim)
	var old_targets: Array[int] = []
	for member_id in held["group"].member_ids:
		old_targets.append(held_sim.units[member_id].target_id)
	var old_anchor: Vector2 = held["group"].anchor
	var army := ArmyState.new()
	army.set_owned(&"slimebug", 5)
	var owned_before: Dictionary = army.to_dict()
	var added := BattleSetup.add_reinforcements(held_sim, _content, army, &"slimebug", _formation(&"wedge"))
	var positions_kept := _same_positions(_all_positions(held_sim).slice(0, old_positions.size()), old_positions)
	var targets_kept := true
	for index in old_targets.size():
		if held_sim.units[held["group"].member_ids[index]].target_id != old_targets[index]:
			targets_kept = false
	var newcomers_grouped := added == 5 and held_sim.groups.size() == 2 and held_sim.groups[1].formation.id == &"wedge" and held_sim.groups[1].member_ids.size() == 5
	var originals_untouched: bool = held["group"].member_ids.size() == 3 and held["group"].anchor == old_anchor
	_check("reinforcements form their own group and leave the one already there", newcomers_grouped and originals_untouched and positions_kept and targets_kept and army.to_dict() == owned_before)
	_tick_for(held_sim, 0.25)
	var aligned_keeps := false
	var targets_survive := true
	for member_id in held["group"].member_ids:
		var member: BattleUnit = held_sim.units[member_id]
		if member.target_id >= 0 and (member.target_id >= held_sim.units.size() or held_sim.units[member.target_id].team == member.team):
			targets_survive = false
		if absf(member.home_offset.y) < 1.0:
			aligned_keeps = member.target_id == foe.id
		elif member.target_id == foe.id:
			targets_survive = false
	_check("reinforcements leave the aligned soldier on that enemy", targets_survive and aligned_keeps and held["group"].id != held_sim.groups[1].id)

	var repeat_a := _form_battle(&"wedge", 6, Vector2(400.0, 380.0))
	var repeat_b := _form_battle(&"wedge", 6, Vector2(400.0, 380.0))
	_add_enemy_rank(repeat_a["sim"], 4, Vector2(700.0, 380.0), 48.0)
	_add_enemy_rank(repeat_b["sim"], 4, Vector2(700.0, 380.0), 48.0)
	_tick_for(repeat_a["sim"], 4.0)
	_tick_for(repeat_b["sim"], 4.0)
	_check("a formed battle is deterministic", _fingerprint(repeat_a["sim"]) == _fingerprint(repeat_b["sim"]))


func _test_line_engagement() -> void:
	print("--- line engagement ---")
	var line := _formation(&"line")
	_check("line keeps a wide lane and the other formations keep their modes", line.engage == FormationData.EngageMode.LANE and line.lane_width == 30.0 and _formation(&"phalanx").engage == FormationData.EngageMode.FRONT and _formation(&"wedge").engage == FormationData.EngageMode.FRONT and _formation(&"wedge").engage_ranks == 2 and _formation(&"column").engage == FormationData.EngageMode.FRONT and _formation(&"column").engage_ranks == 1 and _formation(&"loose").engage == FormationData.EngageMode.LOCAL)

	var crowd := _form_battle(&"line", 5, Vector2(420.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var crowd_sim: BattleSimulation = crowd["sim"]
	var crowd_group: FormationGroup = crowd["group"]
	var wings: Array[BattleUnit] = []
	var wing_span := 0.0
	for member_id in crowd_group.member_ids:
		var member: BattleUnit = crowd_sim.units[member_id]
		wing_span = maxf(wing_span, absf(member.position.y - crowd_group.anchor.y))
		if absf(member.position.y - crowd_group.anchor.y) > 70.0:
			wings.append(member)
	var lone := _add_statue(crowd_sim, crowd_group.anchor + Vector2(48.0, 0.0))
	var homes := {}
	var ranks := {}
	var anchor_before: Vector2 = crowd_group.anchor
	for member_id in crowd_group.member_ids:
		var member: BattleUnit = crowd_sim.units[member_id]
		homes[member_id] = member.home_offset
		ranks[member_id] = member.rank
	var wing_before := {}
	for wing in wings:
		wing_before[wing.id] = wing.position.distance_to(lone.position)
	_tick_for(crowd_sim, 2.5)
	var all_join := true
	var wings_closed := wings.size() >= 2
	for member_id in crowd_group.member_ids:
		var member: BattleUnit = crowd_sim.units[member_id]
		if member.target_id != lone.id:
			all_join = false
		if member.home_offset != homes[member_id] or member.rank != ranks[member_id]:
			all_join = false
	for wing in wings:
		if wing.position.distance_to(lone.position) > wing_before[wing.id] - 30.0:
			wings_closed = false
	_check("five line soldiers all join one enemy off the outer lanes", all_join and wings_closed and wing_span > 70.0 and absf(crowd_group.anchor.y - anchor_before.y) < 20.0, "wings %d span %.0f" % [wings.size(), wing_span])

	var joined := _form_battle(&"line", 3, Vector2(400.0, 380.0), EngagementDoctrine.Kind.FLEXIBLE)
	var joined_group: FormationGroup = joined["group"]
	var flanker: BattleUnit = joined["sim"].units[joined_group.member_ids[0]]
	var neighbour: BattleUnit = joined["sim"].units[joined_group.member_ids[1]]
	var aside := _add_statue(joined["sim"], flanker.position + Vector2(36.0, 0.0))
	var neighbour_slot: Vector2 = neighbour.position
	_tick_for(joined["sim"], 2.0)
	_check("an idle line soldier leaves their slot to join a nearby fight", neighbour.target_id == aside.id and neighbour.position.distance_to(neighbour_slot) > 16.0 and flanker.target_id == aside.id)

	var split := _form_battle(&"line", 4, Vector2(450.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var split_group: FormationGroup = split["group"]
	var upper := _add_statue(split["sim"], Vector2(560.0, 360.0))
	var lower := _add_statue(split["sim"], Vector2(560.0, 440.0))
	_tick_for(split["sim"], 2.0)
	var first_targets: Array[int] = []
	var on_upper := 0
	var on_lower := 0
	for member_id in split_group.member_ids:
		var chosen: int = split["sim"].units[member_id].target_id
		first_targets.append(chosen)
		if chosen == upper.id:
			on_upper += 1
		elif chosen == lower.id:
			on_lower += 1
	_tick_for(split["sim"], 1.5)
	var held_targets := true
	for index in first_targets.size():
		if split["sim"].units[split_group.member_ids[index]].target_id != first_targets[index]:
			held_targets = false
	_check("line soldiers spread across nearby enemies and then keep those targets", on_upper > 0 and on_lower > 0 and on_upper < 4 and held_targets, "%d/%d" % [on_upper, on_lower])

	var back := _form_battle(&"line", 5, Vector2(420.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var back_group: FormationGroup = back["group"]
	var marked := _add_statue(back["sim"], back_group.anchor + Vector2(70.0, 0.0))
	_tick_for(back["sim"], 2.0)
	var engaged_error := _mean_slot_error(back["sim"], back_group)
	marked.alive = false
	marked.health = 0
	_tick_for(back["sim"], 2.0)
	var home_error := _mean_slot_error(back["sim"], back_group)
	var shape_kept := true
	for member_id in back_group.member_ids:
		var member: BattleUnit = back["sim"].units[member_id]
		if member.target_id == marked.id:
			shape_kept = false
	_check("line soldiers walk back to their slots after the target dies", engaged_error > 18.0 and home_error < engaged_error * 0.6 and shape_kept, "out %.1f back %.1f" % [engaged_error, home_error])

	var disciplined := _form_battle(&"phalanx", 5, Vector2(420.0, 400.0))
	var disciplined_group: FormationGroup = disciplined["group"]
	var off_lane := _add_statue(disciplined["sim"], disciplined_group.anchor + Vector2(48.0, 0.0))
	var far_phalanx: BattleUnit = disciplined["sim"].units[disciplined_group.member_ids[0]]
	for member_id in disciplined_group.member_ids:
		var member: BattleUnit = disciplined["sim"].units[member_id]
		if absf(member.position.y - disciplined_group.anchor.y) > absf(far_phalanx.position.y - disciplined_group.anchor.y):
			far_phalanx = member
	var far_before: float = far_phalanx.position.distance_to(off_lane.position)
	_tick_for(disciplined["sim"], 2.5)
	var wing_allowance: float = far_phalanx.radius + far_phalanx.attack_range + disciplined_group.formation.front_spacing
	_check("a phalanx wing makes a short adjustment and stays on the front", far_phalanx.position.distance_to(off_lane.position) < far_before - 20.0 and far_phalanx.position.distance_to(disciplined_group.slot_position(far_phalanx.home_offset)) <= wing_allowance + 6.0 and far_phalanx.rank == 0 and disciplined_group.formation.move_speed_scale == 0.55)

	var hostile := BattleSimulation.new(BattleSetup.ARENA)
	var enemy_line := _formation(&"line")
	var enemy_points := FormationLayout.positions(enemy_line, 5, Vector2.LEFT, Vector2(860.0, 400.0))
	var enemy_ids: Array[int] = []
	for point in enemy_points:
		enemy_ids.append(hostile.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, point).id)
	var enemy_group := hostile.add_group(enemy_line, Vector2.LEFT, enemy_ids, EngagementDoctrine.Kind.FLEXIBLE)
	var bait_data: UnitData = _unit(&"footman").duplicate()
	bait_data.move_speed = 0.0
	bait_data.max_health = 5000
	var bait := hostile.add_unit(bait_data, _strike(), BattleUnit.Team.FRIENDLY, enemy_group.anchor + Vector2(-48.0, 0.0))
	var enemy_wings: Array[BattleUnit] = []
	var enemy_before := {}
	for member_id in enemy_group.member_ids:
		var member: BattleUnit = hostile.units[member_id]
		if absf(member.position.y - enemy_group.anchor.y) > 70.0:
			enemy_wings.append(member)
			enemy_before[member.id] = member.position.distance_to(bait.position)
	_tick_for(hostile, 2.5)
	var enemy_joins := enemy_wings.size() >= 2
	for wing in enemy_wings:
		if wing.target_id != bait.id or wing.position.distance_to(bait.position) > enemy_before[wing.id] - 30.0:
			enemy_joins = false
	_check("an enemy line uses flexible engagement when that doctrine is set", enemy_joins)

	var restricted := BattleSimulation.new(BattleSetup.ARENA)
	var restricted_points := FormationLayout.positions(enemy_line, 5, Vector2.LEFT, Vector2(860.0, 400.0))
	var restricted_ids: Array[int] = []
	for point in restricted_points:
		restricted_ids.append(restricted.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, point).id)
	var restricted_group := restricted.add_group(enemy_line, Vector2.LEFT, restricted_ids)
	var held_bait := restricted.add_unit(bait_data, _strike(), BattleUnit.Team.FRIENDLY, restricted_group.anchor + Vector2(-48.0, 0.0))
	var held_before := {}
	var held_wings: Array[BattleUnit] = []
	for member_id in restricted_group.member_ids:
		var member: BattleUnit = restricted.units[member_id]
		if absf(member.position.y - restricted_group.anchor.y) > 70.0:
			held_wings.append(member)
			held_before[member.id] = member.position.distance_to(held_bait.position)
	_tick_for(restricted, 2.5)
	var wings_hold := held_wings.size() >= 2 and restricted_group.doctrine == EngagementDoctrine.Kind.DISCIPLINED
	for wing in held_wings:
		if wing.position.distance_to(held_bait.position) < held_before[wing.id] - 30.0:
			wings_hold = false
	_check("an enemy line with no doctrine stays inside its lanes", wings_hold)


func _test_engagement_doctrine() -> void:
	print("--- engagement doctrine ---")
	var fresh := ArmyState.new()
	_check("new player unit types default to Flexible", fresh.get_doctrine(&"footman") == EngagementDoctrine.Kind.FLEXIBLE and fresh.get_doctrine(&"slimebug") == EngagementDoctrine.Kind.FLEXIBLE)
	var legacy := ArmyState.from_dict({"slot_count": 3, "owned": {"footman": 4, "slimebug": 2}, "deployed": ["footman"]})
	_check("army data without a doctrine defaults to Flexible and ignores a legacy deployment list", legacy.get_doctrine(&"footman") == EngagementDoctrine.Kind.FLEXIBLE and legacy.get_doctrine(&"slimebug") == EngagementDoctrine.Kind.FLEXIBLE and legacy.get_owned(&"footman") == 4 and legacy.get_owned(&"slimebug") == 2)
	fresh.set_owned(&"footman", 4)
	fresh.set_owned(&"slimebug", 2)
	_check("switching doctrine leaves ownership alone", fresh.set_doctrine(&"footman", EngagementDoctrine.Kind.DISCIPLINED) and fresh.get_owned(&"footman") == 4 and fresh.get_owned(&"slimebug") == 2 and not fresh.set_doctrine(&"knight", EngagementDoctrine.Kind.FLEXIBLE))
	fresh.set_doctrine(&"slimebug", EngagementDoctrine.Kind.FLEXIBLE)
	_check("a type keeps its doctrine after the population is unchanged", fresh.get_doctrine(&"footman") == EngagementDoctrine.Kind.DISCIPLINED and fresh.get_owned(&"footman") == 4)
	var saved := ArmyState.from_dict(JSON.parse_string(JSON.stringify(fresh.to_dict())))
	_check("doctrine survives serialization", saved.get_doctrine(&"footman") == EngagementDoctrine.Kind.DISCIPLINED and saved.get_doctrine(&"slimebug") == EngagementDoctrine.Kind.FLEXIBLE and saved.get_owned(&"footman") == 4 and saved.get_owned(&"slimebug") == 2 and not saved.to_dict().has("deployed") and not saved.to_dict().has("slot_count"))

	var held := _form_battle(&"line", 5, Vector2(420.0, 400.0))
	var held_group: FormationGroup = held["group"]
	var held_statue := _add_statue(held["sim"], held_group.anchor + Vector2(48.0, 0.0))
	var held_wings: Array[BattleUnit] = []
	var held_distances := {}
	for member_id in held_group.member_ids:
		var member: BattleUnit = held["sim"].units[member_id]
		if absf(member.position.y - held_group.anchor.y) > 70.0:
			held_wings.append(member)
			held_distances[member.id] = member.position.distance_to(held_statue.position)
	_tick_for(held["sim"], 2.5)
	var lane_held := held_wings.size() >= 2 and held_group.doctrine == EngagementDoctrine.Kind.DISCIPLINED
	for wing in held_wings:
		if wing.position.distance_to(held_statue.position) < held_distances[wing.id] - 30.0 or wing.position.distance_to(held_group.slot_position(wing.home_offset)) > 45.0:
			lane_held = false
	_check("disciplined line soldiers stay in their lanes", lane_held)

	var flex_phalanx := _form_battle(&"phalanx", 9, Vector2(400.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var flex_phalanx_group: FormationGroup = flex_phalanx["group"]
	var phalanx_front := _member_of_rank(flex_phalanx["sim"], flex_phalanx_group, 0)
	var phalanx_rear := _member_of_rank(flex_phalanx["sim"], flex_phalanx_group, 1)
	var phalanx_home: Vector2 = phalanx_front.home_offset
	var phalanx_rear_home: Vector2 = phalanx_rear.home_offset
	var phalanx_target := _add_statue(flex_phalanx["sim"], flex_phalanx_group.anchor + Vector2(48.0, 0.0))
	var phalanx_before: float = phalanx_front.position.distance_to(phalanx_target.position)
	_tick_for(flex_phalanx["sim"], 2.0)
	_check("a flexible phalanx rear rank assists without losing the phalanx", phalanx_front.target_id == phalanx_target.id and phalanx_rear.target_id == phalanx_target.id and phalanx_rear.rank == 1 and phalanx_front.position.distance_to(phalanx_target.position) < phalanx_before - 20.0 and phalanx_front.home_offset == phalanx_home and phalanx_rear.home_offset == phalanx_rear_home and flex_phalanx_group.formation.move_speed_scale == 0.55 and flex_phalanx_group.formation.engage_ranks == 1)

	var flex_wedge := _form_battle(&"wedge", 6, Vector2(400.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var disc_wedge := _form_battle(&"wedge", 6, Vector2(400.0, 400.0))
	var flex_tip := _member_of_rank(flex_wedge["sim"], flex_wedge["group"], 0)
	var flex_back := _member_of_rank(flex_wedge["sim"], flex_wedge["group"], 2)
	var disc_tip := _member_of_rank(disc_wedge["sim"], disc_wedge["group"], 0)
	var disc_second := _member_of_rank(disc_wedge["sim"], disc_wedge["group"], 1)
	var disc_back := _member_of_rank(disc_wedge["sim"], disc_wedge["group"], 2)
	var wedge_side := _add_statue(flex_wedge["sim"], flex_wedge["group"].anchor + Vector2(130.0, 0.0))
	var wedge_back_home: Vector2 = flex_back.home_offset
	var wedge_ahead := _add_statue(disc_wedge["sim"], disc_tip.position + Vector2(90.0, 0.0))
	var tip_before: float = flex_tip.position.distance_to(wedge_side.position)
	_tick_for(flex_wedge["sim"], 2.0)
	_tick_for(disc_wedge["sim"], 1.5)
	_check("a flexible wedge commits every rank, then still has its wedge slots", flex_tip.target_id == wedge_side.id and flex_back.target_id == wedge_side.id and flex_back.rank == 2 and flex_tip.position.distance_to(wedge_side.position) < tip_before - 24.0 and flex_back.home_offset == wedge_back_home and flex_wedge["group"].formation.engage_ranks == 2)
	_check("disciplined wedge still engages with two ranks and holds the rank behind them", disc_tip.target_id == wedge_ahead.id and disc_second.target_id == wedge_ahead.id and disc_back.target_id != wedge_ahead.id and disc_wedge["group"].doctrine == EngagementDoctrine.Kind.DISCIPLINED)

	var flex_column := _form_battle(&"column", 4, Vector2(400.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var disc_column := _form_battle(&"column", 4, Vector2(400.0, 400.0))
	var flex_file := _member_of_rank(flex_column["sim"], flex_column["group"], 0)
	var column_home: Vector2 = flex_file.home_offset
	var flex_anchor: Vector2 = flex_column["group"].anchor
	var disc_anchor: Vector2 = disc_column["group"].anchor
	var flex_ahead := _add_statue(flex_column["sim"], flex_anchor + Vector2(120.0, 0.0))
	var flex_lateral := _add_statue(flex_column["sim"], flex_anchor + Vector2(0.0, 120.0))
	var disc_ahead := _add_statue(disc_column["sim"], disc_anchor + Vector2(120.0, 0.0))
	var disc_lateral := _add_statue(disc_column["sim"], disc_anchor + Vector2(0.0, 120.0))
	_tick_for(flex_column["sim"], 2.2)
	_tick_for(disc_column["sim"], 2.2)
	var flanker_joined := false
	var front_held := false
	var rear_assists := false
	var flex_near := INF
	for member_id in flex_column["group"].member_ids:
		var member: BattleUnit = flex_column["sim"].units[member_id]
		flex_near = minf(flex_near, member.position.distance_to(flex_lateral.position))
		if member.target_id == flex_lateral.id:
			flanker_joined = true
		elif member.target_id == flex_ahead.id:
			front_held = true
		if member.rank > 0 and (member.target_id == flex_lateral.id or member.target_id == flex_ahead.id):
			rear_assists = true
	var disc_holds := false
	var disc_ignores_flank := true
	var disc_near := INF
	for member_id in disc_column["group"].member_ids:
		var member: BattleUnit = disc_column["sim"].units[member_id]
		disc_near = minf(disc_near, member.position.distance_to(disc_lateral.position))
		if member.target_id == disc_ahead.id:
			disc_holds = true
		if member.target_id == disc_lateral.id:
			disc_ignores_flank = false
	_check("a flexible column can reach a flank that a disciplined column will not", flanker_joined and front_held and rear_assists and disc_holds and disc_ignores_flank and flex_near < disc_near - 30.0 and flex_file.home_offset == column_home and flex_column["group"].formation.rank_width == 2, "flank %.1f / %.1f" % [flex_near, disc_near])

	var flex_loose := _form_battle(&"loose", 3, Vector2(300.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var disc_loose := _form_battle(&"loose", 3, Vector2(300.0, 400.0))
	var flex_skirmisher: BattleUnit = flex_loose["sim"].units[flex_loose["group"].member_ids[0]]
	var disc_skirmisher: BattleUnit = disc_loose["sim"].units[disc_loose["group"].member_ids[0]]
	var skirmish_at: Vector2 = flex_skirmisher.position + Vector2(150.0, 0.0)
	var flex_quarry := _add_statue(flex_loose["sim"], skirmish_at)
	var disc_quarry := _add_statue(disc_loose["sim"], skirmish_at)
	_tick_for(flex_loose["sim"], 0.45)
	_tick_for(disc_loose["sim"], 0.45)
	_check("flexible loose steps toward a nearby enemy while disciplined loose keeps its slot", flex_skirmisher.target_id == flex_quarry.id and flex_skirmisher.position.distance_to(flex_loose["group"].slot_position(flex_skirmisher.home_offset)) > 18.0 and disc_skirmisher.target_id != disc_quarry.id and disc_skirmisher.position.distance_to(disc_loose["group"].slot_position(disc_skirmisher.home_offset)) < 12.0 and flex_loose["group"].formation.cohesion == 0.35)

	var reform := _form_battle(&"line", 5, Vector2(400.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var reform_group: FormationGroup = reform["group"]
	var reform_homes := {}
	var reform_ranks := {}
	for member_id in reform_group.member_ids:
		var member: BattleUnit = reform["sim"].units[member_id]
		reform_homes[member_id] = member.home_offset
		reform_ranks[member_id] = member.rank
	var nearby := _add_statue(reform["sim"], reform_group.anchor + Vector2(64.0, 0.0))
	_add_statue(reform["sim"], Vector2(1100.0, 400.0))
	var anchor_before: float = reform_group.anchor.x
	_tick_for(reform["sim"], 1.6)
	var anchor_during: float = reform_group.anchor.x
	var fighting_error := _mean_slot_error(reform["sim"], reform_group)
	nearby.alive = false
	nearby.health = 0
	_tick_for(reform["sim"], 2.0)
	var home_error := _mean_slot_error(reform["sim"], reform_group)
	var shape_kept := true
	for member_id in reform_group.member_ids:
		var member: BattleUnit = reform["sim"].units[member_id]
		if member.home_offset != reform_homes[member_id] or member.rank != reform_ranks[member_id] or member.target_id == nearby.id:
			shape_kept = false
	var anchor_home: float = reform_group.anchor.x
	_tick_for(reform["sim"], 2.0)
	_check("flexible soldiers return home while a distant enemy is still alive", fighting_error > 16.0 and home_error < fighting_error * 0.6 and shape_kept and anchor_during < anchor_before + 140.0, "out %.1f home %.1f anchor %.1f" % [fighting_error, home_error, anchor_during])
	_check("the formation advances again once it has regrouped", reform_group.anchor.x > anchor_home + 40.0 and _mean_slot_error(reform["sim"], reform_group) < 30.0, "anchor %.1f to %.1f" % [anchor_home, reform_group.anchor.x])

	var enemy_wedge := _formation(&"wedge")
	var enemy_sim := BattleSimulation.new(BattleSetup.ARENA)
	var enemy_points := FormationLayout.positions(enemy_wedge, 6, Vector2.LEFT, Vector2(860.0, 400.0))
	var enemy_ids: Array[int] = []
	for point in enemy_points:
		enemy_ids.append(enemy_sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, point).id)
	var enemy_body := enemy_sim.add_group(enemy_wedge, Vector2.LEFT, enemy_ids, EngagementDoctrine.Kind.FLEXIBLE)
	var enemy_homes := {}
	for member_id in enemy_body.member_ids:
		enemy_homes[member_id] = enemy_sim.units[member_id].home_offset
	var bait_data: UnitData = _unit(&"footman").duplicate()
	bait_data.move_speed = 0.0
	bait_data.max_health = 5000
	var enemy_bait := enemy_sim.add_unit(bait_data, _strike(), BattleUnit.Team.FRIENDLY, enemy_body.anchor + Vector2(-56.0, 0.0))
	_tick_for(enemy_sim, 2.0)
	var enemy_ranks_join := true
	for rank in [0, 1, 2]:
		var ranked := _member_of_rank(enemy_sim, enemy_body, rank)
		if ranked == null or ranked.target_id != enemy_bait.id or ranked.home_offset != enemy_homes[ranked.id]:
			enemy_ranks_join = false
	_check("an enemy flexible wedge commits every rank and keeps its slots", enemy_ranks_join)

	var plain_node := MapNodeData.new()
	plain_node.enemy_count = 3
	var plain_fight := BattleSetup.create_encounter_battle(_content, ArmyState.new(), plain_node, _none())
	var ordered_node := MapNodeData.new()
	ordered_node.enemy_count = 1
	ordered_node.enemy_doctrine = "flexible"
	ordered_node.enemy_formation_id = &"line"
	ordered_node.counter_response_delay = 0.05
	var inherited := ReinforcementWaveData.new()
	inherited.arrival_time = 0.05
	inherited.formation_id = &"line"
	var inherited_stack := ReinforcementStack.new()
	inherited_stack.count = 3
	inherited.stacks = [inherited_stack]
	var explicit_wave := ReinforcementWaveData.new()
	explicit_wave.arrival_time = 0.05
	explicit_wave.formation_id = &"column"
	explicit_wave.doctrine = "disciplined"
	var explicit_stack := ReinforcementStack.new()
	explicit_stack.count = 2
	explicit_wave.stacks = [explicit_stack]
	var reserve := ReinforcementStack.new()
	reserve.count = 2
	ordered_node.reinforcement_waves = [inherited, explicit_wave]
	ordered_node.reserve_stacks = [reserve]
	var player := ArmyState.new()
	player.set_owned(&"footman", 3)
	var ordered := BattleSetup.create_prepared_battle(_content, player, {&"footman": Vector2(300.0, 400.0)}, ordered_node.enemy_id, ordered_node.enemy_count, 1.0, {&"footman": _formation(&"line")}, ordered_node.enemy_formation_id, ordered_node.reinforcement_waves, ordered_node.reserve_stacks, ordered_node.counter_response_delay, null, &"", ordered_node.enemy_doctrine)
	_tick_for(ordered, 0.3)
	var opening_flexible := false
	var wave_flexible := false
	var wave_disciplined := false
	var reserve_flexible := false
	for group in ordered.groups:
		if group.member_ids.is_empty():
			continue
		var sample: BattleUnit = ordered.units[group.member_ids[0]]
		if sample.team != BattleUnit.Team.ENEMY:
			continue
		if group.formation.id == &"line" and group.member_ids.size() == 1:
			opening_flexible = group.doctrine == EngagementDoctrine.Kind.FLEXIBLE
		elif group.formation.id == &"line" and group.member_ids.size() == 3:
			wave_flexible = group.doctrine == EngagementDoctrine.Kind.FLEXIBLE
		elif group.formation.id == &"column":
			wave_disciplined = group.doctrine == EngagementDoctrine.Kind.DISCIPLINED
		elif group.formation.id == &"wedge":
			reserve_flexible = group.doctrine == EngagementDoctrine.Kind.FLEXIBLE
	_check("encounters default to Disciplined and an explicit doctrine is kept", plain_fight.groups.size() == 1 and plain_fight.groups[0].doctrine == EngagementDoctrine.Kind.DISCIPLINED and opening_flexible)
	_check("reinforcements inherit the encounter doctrine unless a wave sets its own", wave_flexible and wave_disciplined)
	_check("counter-reserves use the encounter doctrine", reserve_flexible)


func _test_formation_engagement() -> void:
	print("--- formation engagement ---")
	var wedge := _form_battle(&"wedge", 10, Vector2(360.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var wedge_group: FormationGroup = wedge["group"]
	var wedge_back := _member_of_rank(wedge["sim"], wedge_group, 3)
	var wedge_enemy_at := wedge_group.anchor + Vector2(170.0, 0.0)
	var wedge_slot: Vector2 = wedge_group.slot_position(wedge_back.home_offset)
	var wedge_enemy := _add_statue(wedge["sim"], wedge_enemy_at)
	wedge_enemy.attack = 0
	var wedge_homes := {}
	for member_id in wedge_group.member_ids:
		wedge_homes[member_id] = wedge["sim"].units[member_id].home_offset
	_check("the wedge rear slot is outside the old per-soldier radius while the group anchor is inside it", wedge_group.anchor.distance_to(wedge_enemy_at) < EngagementDoctrine.ENGAGE_RADIUS and wedge_slot.distance_to(wedge_enemy_at) > EngagementDoctrine.ENGAGE_RADIUS)
	_tick_for(wedge["sim"], 1.2)
	var ranks_join := true
	var front_fighting := false
	for rank in [0, 1, 2, 3]:
		var ranked := _member_of_rank(wedge["sim"], wedge_group, rank)
		if ranked == null or ranked.target_id != wedge_enemy.id or ranked.home_offset != wedge_homes[ranked.id]:
			ranks_join = false
		if rank == 0 and ranked != null and ranked.position.distance_to(wedge_enemy.position) - ranked.radius - wedge_enemy.radius <= ranked.attack_range + 1.0:
			front_fighting = true
	_check("every rank of a flexible wedge joins a fight near the group", ranks_join and front_fighting and wedge_back.flexible_commit)
	var deep := _form_battle(&"column", 12, Vector2(340.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var deep_group: FormationGroup = deep["group"]
	var deep_rear := _member_of_rank(deep["sim"], deep_group, 5)
	var deep_enemy := _add_statue(deep["sim"], deep_group.anchor + Vector2(160.0, 0.0))
	deep_enemy.attack = 0
	var deep_slot: Vector2 = deep_group.slot_position(deep_rear.home_offset)
	var deep_before: float = deep_rear.position.distance_to(deep_enemy.position)
	_tick_for(deep["sim"], 4.4)
	_check("a rear soldier travels past the old home-slot radius to reach that fight", deep_slot.distance_to(deep_enemy.position) > EngagementDoctrine.ENGAGE_RADIUS + 46.0 and deep_rear.target_id == deep_enemy.id and deep_rear.position.distance_to(deep_slot) > EngagementDoctrine.ENGAGE_RADIUS and deep_rear.position.distance_to(deep_enemy.position) < deep_before - 80.0)

	var far := _form_battle(&"line", 4, Vector2(280.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var far_group: FormationGroup = far["group"]
	var distant := _add_statue(far["sim"], far_group.anchor + Vector2(460.0, 0.0))
	distant.attack = 0
	var far_anchor: float = far_group.anchor.x
	_tick_for(far["sim"], 1.6)
	_check("a distant enemy does not pull flexible soldiers out of the group", far_group.anchor.distance_to(distant.position) > EngagementDoctrine.ENGAGE_RADIUS and _mean_slot_error(far["sim"], far_group) < 36.0 and far_group.anchor.x > far_anchor)

	var chase := _form_battle(&"column", 6, Vector2(340.0, 420.0), EngagementDoctrine.Kind.FLEXIBLE)
	var chase_group: FormationGroup = chase["group"]
	var quarry := _add_statue(chase["sim"], chase_group.anchor + Vector2(120.0, 0.0))
	quarry.attack = 0
	_tick_for(chase["sim"], 0.6)
	var chased := true
	for member_id in chase_group.member_ids:
		if chase["sim"].units[member_id].target_id != quarry.id:
			chased = false
	quarry.position = chase_group.anchor + Vector2(420.0, 40.0)
	var jumped: float = chase["sim"].units[chase_group.member_ids[chase_group.member_ids.size() - 1]].position.distance_to(quarry.position)
	_tick_for(chase["sim"], 1.4)
	var still_on_it := true
	var closed := false
	for member_id in chase_group.member_ids:
		var member: BattleUnit = chase["sim"].units[member_id]
		if member.target_id != quarry.id or not member.flexible_commit:
			still_on_it = false
		if member.position.distance_to(quarry.position) < jumped - 30.0:
			closed = true
	_check("flexible soldiers finish a fight after it leaves the anchor radius", chased and still_on_it and closed and chase_group.anchor.distance_to(quarry.position) > EngagementDoctrine.ENGAGE_RADIUS)

	var spread := _form_battle(&"wedge", 6, Vector2(400.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var spread_group: FormationGroup = spread["group"]
	var upper := _add_statue(spread["sim"], spread_group.anchor + Vector2(90.0, -50.0))
	var lower := _add_statue(spread["sim"], spread_group.anchor + Vector2(90.0, 50.0))
	upper.attack = 0
	lower.attack = 0
	_tick_for(spread["sim"], 1.5)
	var on_upper := 0
	var on_lower := 0
	var spread_targets: Array[int] = []
	for member_id in spread_group.member_ids:
		var chosen: int = spread["sim"].units[member_id].target_id
		spread_targets.append(chosen)
		if chosen == upper.id:
			on_upper += 1
		elif chosen == lower.id:
			on_lower += 1
	_tick_for(spread["sim"], 1.0)
	var spread_held := true
	for index in spread_targets.size():
		if spread["sim"].units[spread_group.member_ids[index]].target_id != spread_targets[index]:
			spread_held = false
	_check("a flexible formation spreads across nearby enemies and keeps those targets", on_upper > 0 and on_lower > 0 and spread_held)

	var reform := _form_battle(&"line", 5, Vector2(320.0, 360.0), EngagementDoctrine.Kind.FLEXIBLE)
	var reform_group: FormationGroup = reform["group"]
	var reform_homes := {}
	var reform_ranks := {}
	for member_id in reform_group.member_ids:
		var member: BattleUnit = reform["sim"].units[member_id]
		reform_homes[member_id] = member.home_offset
		reform_ranks[member_id] = member.rank
	var local := _add_statue(reform["sim"], reform_group.anchor + Vector2(80.0, 0.0))
	local.attack = 0
	var beyond := _add_statue(reform["sim"], Vector2(1080.0, 360.0))
	beyond.attack = 0
	_tick_for(reform["sim"], 1.2)
	var anchor_during: float = reform_group.anchor.x
	var fighting_error := _mean_slot_error(reform["sim"], reform_group)
	local.alive = false
	local.health = 0
	_tick_for(reform["sim"], 2.2)
	var home_error := _mean_slot_error(reform["sim"], reform_group)
	var shape_kept := true
	for member_id in reform_group.member_ids:
		var member: BattleUnit = reform["sim"].units[member_id]
		if member.home_offset != reform_homes[member_id] or member.rank != reform_ranks[member_id] or member.flexible_commit or member.target_id == local.id:
			shape_kept = false
	var anchor_home: float = reform_group.anchor.x
	_tick_for(reform["sim"], 1.6)
	_check("flexible soldiers return to their home slots after the local fight", fighting_error > 16.0 and home_error < fighting_error * 0.55 and shape_kept and anchor_during < reform_group.anchor.x + 1.0)
	_check("the group advances again after it regroups, without chasing forever first", reform_group.anchor.x > anchor_home + 30.0 and _mean_slot_error(reform["sim"], reform_group) < 40.0 and beyond.alive)

	var disc := _form_battle(&"wedge", 6, Vector2(400.0, 300.0))
	var disc_group: FormationGroup = disc["group"]
	var disc_tip := _member_of_rank(disc["sim"], disc_group, 0)
	var disc_second := _member_of_rank(disc["sim"], disc_group, 1)
	var disc_back := _member_of_rank(disc["sim"], disc_group, 2)
	var disc_enemy := _add_statue(disc["sim"], disc_tip.position + Vector2(80.0, 0.0))
	disc_enemy.attack = 0
	_tick_for(disc["sim"], 1.4)
	_check("a disciplined wedge still uses two ranks", disc_group.doctrine == EngagementDoctrine.Kind.DISCIPLINED and disc_group.formation.engage_ranks == 2 and disc_tip.target_id == disc_enemy.id and disc_second.target_id == disc_enemy.id and disc_back.target_id != disc_enemy.id and not disc_back.flexible_commit)

	var phalanx := _form_battle(&"phalanx", 9, Vector2(380.0, 460.0), EngagementDoctrine.Kind.FLEXIBLE)
	var phalanx_group: FormationGroup = phalanx["group"]
	var phalanx_rear := _member_of_rank(phalanx["sim"], phalanx_group, 1)
	var phalanx_enemy := _add_statue(phalanx["sim"], phalanx_group.anchor + Vector2(70.0, 0.0))
	phalanx_enemy.attack = 0
	_tick_for(phalanx["sim"], 1.0)
	_check("a flexible phalanx keeps its slow advance and still sends the rear rank", phalanx_rear.target_id == phalanx_enemy.id and phalanx_rear.rank > 0 and phalanx_group.formation.move_speed_scale == 0.55 and phalanx_group.formation.engage_ranks == 1)

	var column := _form_battle(&"column", 8, Vector2(300.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var column_group: FormationGroup = column["group"]
	var column_rear := _member_of_rank(column["sim"], column_group, 3)
	var column_slot: Vector2 = column_group.slot_position(column_rear.home_offset)
	var column_enemy := _add_statue(column["sim"], column_group.anchor + Vector2(150.0, 0.0))
	column_enemy.attack = 0
	var column_gap: float = column_slot.distance_to(column_enemy.position)
	_tick_for(column["sim"], 0.8)
	_check("a flexible column keeps its narrow file and the rear joins the file's fight", column_group.formation.rank_width == 2 and column_rear.rank == 3 and column_gap > EngagementDoctrine.ENGAGE_RADIUS and column_rear.target_id == column_enemy.id and column_rear.position.distance_to(column_enemy.position) < column_gap - 15.0)

	var loose := _form_battle(&"loose", 4, Vector2(300.0, 520.0), EngagementDoctrine.Kind.FLEXIBLE)
	var loose_group: FormationGroup = loose["group"]
	var skirmisher: BattleUnit = loose["sim"].units[loose_group.member_ids[0]]
	var loose_enemy := _add_statue(loose["sim"], loose_group.anchor + Vector2(140.0, 0.0))
	loose_enemy.attack = 0
	_tick_for(loose["sim"], 0.5)
	_check("flexible loose keeps its wide spacing and still steps off its slot", loose_group.formation.cohesion == 0.35 and loose_group.formation.engage == FormationData.EngageMode.LOCAL and skirmisher.target_id == loose_enemy.id and skirmisher.position.distance_to(loose_group.slot_position(skirmisher.home_offset)) > 12.0)

	var line := _form_battle(&"line", 6, Vector2(420.0, 240.0), EngagementDoctrine.Kind.FLEXIBLE)
	var line_group: FormationGroup = line["group"]
	var line_enemy := _add_statue(line["sim"], line_group.anchor + Vector2(60.0, 0.0))
	line_enemy.attack = 0
	_tick_for(line["sim"], 0.8)
	var line_joins := true
	for member_id in line_group.member_ids:
		if line["sim"].units[member_id].target_id != line_enemy.id:
			line_joins = false
	_check("a flexible line keeps its lanes and still commits the whole rank", line_group.formation.lane_width == 30.0 and line_group.formation.engage == FormationData.EngageMode.LANE and line_joins)

	var enemy_sim := BattleSimulation.new(BattleSetup.ARENA)
	var enemy_formation := _formation(&"column")
	var enemy_points := FormationLayout.positions(enemy_formation, 8, Vector2.LEFT, Vector2(980.0, 400.0))
	var enemy_ids: Array[int] = []
	for point in enemy_points:
		enemy_ids.append(enemy_sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, point).id)
	var enemy_group := enemy_sim.add_group(enemy_formation, Vector2.LEFT, enemy_ids, EngagementDoctrine.Kind.FLEXIBLE)
	var enemy_rear := _member_of_rank(enemy_sim, enemy_group, 3)
	var bait_data: UnitData = _unit(&"footman").duplicate()
	bait_data.move_speed = 0.0
	bait_data.max_health = 5000
	bait_data.attack = 0
	var bait := enemy_sim.add_unit(bait_data, _strike(), BattleUnit.Team.FRIENDLY, enemy_group.anchor + Vector2(-150.0, 0.0))
	var enemy_gap: float = enemy_group.slot_position(enemy_rear.home_offset).distance_to(bait.position)
	_tick_for(enemy_sim, 0.8)
	_check("an enemy flexible formation sends its rear rank into the same nearby fight", enemy_rear.team == BattleUnit.Team.ENEMY and enemy_gap > EngagementDoctrine.ENGAGE_RADIUS and enemy_rear.target_id == bait.id and enemy_rear.flexible_commit)

	var hazard := _form_battle(&"wedge", 6, Vector2(520.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var hazard_group: FormationGroup = hazard["group"]
	hazard["sim"].terrain.data = _content.get_terrain(&"snow")
	var hazard_enemy := _add_statue(hazard["sim"], hazard_group.anchor + Vector2(100.0, 0.0))
	hazard_enemy.attack = 0
	_tick_for(hazard["sim"], 0.4)
	var hazard_back := _member_of_rank(hazard["sim"], hazard_group, 2)
	var bomb_at := hazard_group.anchor + Vector2(0.0, -30.0)
	hazard["sim"].launch_fire_bomb(bomb_at + Vector2(-40.0, 0.0), bomb_at, _warning_bomb())
	var saw_evade := false
	while hazard["sim"].bombs[0].telegraphed() and hazard["sim"].tick_count < 200:
		hazard["sim"].tick()
		if hazard_back.evading:
			saw_evade = true
	_check("a flexible soldier still evades a bomb and then returns to the fight", saw_evade and not hazard_back.evading and hazard_back.evade_bomb_id == -1 and hazard_back.target_id == hazard_enemy.id)
	var second_at := hazard_back.position
	hazard["sim"].launch_fire_bomb(second_at + Vector2(-30.0, 0.0), second_at, _warning_bomb())
	var second_evade := false
	while hazard["sim"].bombs[1].telegraphed() and hazard["sim"].tick_count < 400:
		hazard["sim"].tick()
		if hazard_back.evading:
			second_evade = true
	_check("a second bomb is evaded while the formation is still in that fight", second_evade and not hazard["sim"].bombs[1].telegraphed() and not hazard_back.evading and hazard_back.target_id == hazard_enemy.id and hazard_enemy.alive)


func _outer_member(sim: BattleSimulation, group: FormationGroup) -> BattleUnit:
	var outer: BattleUnit = sim.units[group.member_ids[0]]
	for member_id in group.member_ids:
		var member: BattleUnit = sim.units[member_id]
		if absf(member.home_offset.y) > absf(outer.home_offset.y):
			outer = member
	return outer


func _test_disciplined_adjustment() -> void:
	print("--- disciplined adjustment ---")
	var phalanx := _form_battle(&"phalanx", 6, Vector2(420.0, 400.0))
	var phalanx_group: FormationGroup = phalanx["group"]
	var outer := _outer_member(phalanx["sim"], phalanx_group)
	var outer_home: Vector2 = outer.home_offset
	var outer_rank: int = outer.rank
	var anchor_before := phalanx_group.anchor
	var foe := _add_statue(phalanx["sim"], phalanx_group.anchor + Vector2(50.0, 0.0))
	foe.attack = 0
	var distant := _add_statue(phalanx["sim"], phalanx_group.anchor + Vector2(520.0, 0.0))
	distant.attack = 0
	var slot: Vector2 = phalanx_group.slot_position(outer.home_offset)
	var leash: float = outer.radius + outer.attack_range
	var reach: float = outer.radius + foe.radius + outer.attack_range
	_check("the outer phalanx slot is just past the old leash", slot.distance_to(foe.position) - reach > leash and slot.distance_to(foe.position) - reach <= leash + phalanx_group.formation.front_spacing)
	var reversals := 0
	var previous := outer.position
	var previous_delta := Vector2.ZERO
	var toward_slot := 0
	_tick_for(phalanx["sim"], 0.4)
	for _step in 320:
		phalanx["sim"].tick()
		var delta := outer.position - previous
		if previous_delta.length_squared() > 0.25 and delta.length_squared() > 0.25 and previous_delta.dot(delta) < 0.0:
			reversals += 1
		if delta.length_squared() > 4.0 and delta.dot(slot - outer.position) > 0.0 and foe.alive:
			toward_slot += 1
		previous_delta = delta
		previous = outer.position
	var edge: float = outer.position.distance_to(foe.position) - outer.radius - foe.radius
	_check("an outer disciplined phalanx soldier reaches an enemy just beyond the slot leash", outer.target_id == foe.id and edge <= outer.attack_range + 0.5 and outer.position.distance_to(slot) > leash and outer.home_offset == outer_home and outer.rank == outer_rank and phalanx_group.anchor.distance_to(anchor_before) < 45.0 and phalanx_group.formation.move_speed_scale == 0.55)
	_check("the adjustment does not oscillate back to the home slot", reversals <= 3 and toward_slot == 0 and outer.position.distance_to(slot) <= leash + phalanx_group.formation.front_spacing + 6.0)
	var spread := 0.0
	for member_id in phalanx_group.member_ids:
		var member: BattleUnit = phalanx["sim"].units[member_id]
		spread = maxf(spread, absf(member.home_offset.y))
	foe.alive = false
	foe.health = 0
	var out_during: float = outer.position.distance_to(phalanx_group.slot_position(outer.home_offset))
	var anchor_contact := phalanx_group.anchor
	_tick_for(phalanx["sim"], 2.4)
	_check("the phalanx soldier returns to the original slot and the anchor then advances", outer.position.distance_to(phalanx_group.slot_position(outer.home_offset)) < out_during * 0.45 and outer.home_offset == outer_home and spread == 100.0 and phalanx_group.anchor.x > anchor_contact.x + 20.0 and distant.alive)

	var deep := _form_battle(&"phalanx", 9, Vector2(400.0, 240.0))
	var deep_group: FormationGroup = deep["group"]
	var rear := _member_of_rank(deep["sim"], deep_group, 1)
	var ahead := _add_statue(deep["sim"], deep_group.anchor + Vector2(90.0, 0.0))
	ahead.attack = 0
	_tick_for(deep["sim"], 1.6)
	_check("a disciplined phalanx rear rank does not chase", rear.rank >= deep_group.formation.engage_ranks and rear.target_id != ahead.id and rear.position.distance_to(deep_group.slot_position(rear.home_offset)) < 20.0 and deep_group.formation.engage_ranks == 1)

	var wedge := _form_battle(&"wedge", 6, Vector2(400.0, 300.0))
	var wedge_group: FormationGroup = wedge["group"]
	var wedge_back := _member_of_rank(wedge["sim"], wedge_group, 2)
	var wedge_tip := _member_of_rank(wedge["sim"], wedge_group, 0)
	var wedge_second := _member_of_rank(wedge["sim"], wedge_group, 1)
	var wedge_foe := _add_statue(wedge["sim"], wedge_tip.position + Vector2(70.0, 0.0))
	wedge_foe.attack = 0
	_tick_for(wedge["sim"], 1.2)
	_check("a disciplined wedge still engages with only two ranks", wedge_group.formation.engage_ranks == 2 and wedge_tip.target_id == wedge_foe.id and wedge_second.target_id == wedge_foe.id and wedge_back.target_id != wedge_foe.id and wedge_back.position.distance_to(wedge_group.slot_position(wedge_back.home_offset)) < 20.0)

	var line := _form_battle(&"line", 5, Vector2(360.0, 400.0))
	var line_group: FormationGroup = line["group"]
	var wing := _outer_member(line["sim"], line_group)
	var off_lane := _add_statue(line["sim"], line_group.anchor + Vector2(60.0, 0.0))
	off_lane.attack = 0
	_tick_for(line["sim"], 1.4)
	_check("a disciplined line wing stays in its lane", line_group.formation.lane_width == 30.0 and line_group.formation.engage == FormationData.EngageMode.LANE and wing.target_id != off_lane.id and wing.position.distance_to(line_group.slot_position(wing.home_offset)) < 20.0)

	var column := _form_battle(&"column", 6, Vector2(340.0, 460.0))
	var column_group: FormationGroup = column["group"]
	var column_rear := _member_of_rank(column["sim"], column_group, 2)
	var column_front := _member_of_rank(column["sim"], column_group, 0)
	var flank := _add_statue(column["sim"], column_front.position + Vector2(30.0, 160.0))
	flank.attack = 0
	_tick_for(column["sim"], 1.2)
	_check("a disciplined column keeps its narrow file", column_group.formation.rank_width == 2 and column_group.formation.engage_ranks == 1 and column_rear.target_id != flank.id and column_front.position.distance_to(column_group.slot_position(column_front.home_offset)) <= column_front.radius + column_front.attack_range + column_group.formation.front_spacing + 6.0)

	var loose := _form_battle(&"loose", 3, Vector2(300.0, 520.0))
	var loose_group: FormationGroup = loose["group"]
	var skirmisher: BattleUnit = loose["sim"].units[loose_group.member_ids[0]]
	var loose_foe := _add_statue(loose["sim"], skirmisher.position + Vector2(150.0, 0.0))
	loose_foe.attack = 0
	_tick_for(loose["sim"], 0.6)
	_check("disciplined loose still answers only its own threat radius", loose_group.formation.cohesion == 0.35 and loose_group.formation.engage == FormationData.EngageMode.LOCAL and loose_group.formation.threat_radius == 120.0 and skirmisher.target_id != loose_foe.id and skirmisher.position.distance_to(loose_group.slot_position(skirmisher.home_offset)) < 12.0)

	var flex := _form_battle(&"wedge", 6, Vector2(400.0, 180.0), EngagementDoctrine.Kind.FLEXIBLE)
	var flex_group: FormationGroup = flex["group"]
	var flex_back := _member_of_rank(flex["sim"], flex_group, 2)
	var flex_foe := _add_statue(flex["sim"], flex_group.anchor + Vector2(130.0, 0.0))
	flex_foe.attack = 0
	var flex_before: float = flex_back.position.distance_to(flex_foe.position)
	_tick_for(flex["sim"], 1.5)
	_check("flexible soldiers still leave the formation for a nearby fight", flex_back.flexible_commit and flex_back.target_id == flex_foe.id and flex_back.position.distance_to(flex_foe.position) < flex_before - 20.0)

	var enemy_sim := BattleSimulation.new(BattleSetup.ARENA)
	var enemy_formation := _formation(&"phalanx")
	var enemy_points := FormationLayout.positions(enemy_formation, 6, Vector2.LEFT, Vector2(900.0, 400.0))
	var enemy_ids: Array[int] = []
	for point in enemy_points:
		enemy_ids.append(enemy_sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, point).id)
	var enemy_group := enemy_sim.add_group(enemy_formation, Vector2.LEFT, enemy_ids)
	var enemy_outer := _outer_member(enemy_sim, enemy_group)
	var bait_data: UnitData = _unit(&"footman").duplicate()
	bait_data.move_speed = 0.0
	bait_data.max_health = 5000
	bait_data.attack = 0
	var bait := enemy_sim.add_unit(bait_data, _strike(), BattleUnit.Team.FRIENDLY, enemy_group.anchor + Vector2(-50.0, 0.0))
	var enemy_slot: Vector2 = enemy_group.slot_position(enemy_outer.home_offset)
	var enemy_leash: float = enemy_outer.radius + enemy_outer.attack_range
	var enemy_reach: float = enemy_outer.radius + bait.radius + enemy_outer.attack_range
	var enemy_before: float = enemy_outer.position.distance_to(bait.position)
	_tick_for(enemy_sim, 4.8)
	var enemy_edge: float = enemy_outer.position.distance_to(bait.position) - enemy_outer.radius - bait.radius
	_check("an enemy phalanx wing uses the same short adjustment", enemy_group.doctrine == EngagementDoctrine.Kind.DISCIPLINED and enemy_slot.distance_to(bait.position) - enemy_reach > enemy_leash and enemy_outer.target_id == bait.id and enemy_outer.position.distance_to(bait.position) < enemy_before - 20.0 and enemy_outer.home_offset.y != 0.0, "edge %.1f" % enemy_edge)


func _test_strategic_movement() -> void:
	print("--- strategic movement ---")
	var march := _form_battle(&"line", 4, Vector2(280.0, 400.0))
	var march_group: FormationGroup = march["group"]
	var march_enemy := _enemy_body(march["sim"], &"line", 4, Vector2(860.0, 400.0))
	var march_start: float = march_group.anchor.x
	_tick_for(march["sim"], 1.2)
	_check("a formation advances toward the enemy formation it selected", march_group.strategic_group_id == march_enemy.id and march_group.anchor.x > march_start + 30.0 and march_group.strategic_point.distance_to(march_enemy.anchor) < 80.0)

	var nearer := _form_battle(&"column", 4, Vector2(300.0, 360.0))
	var near_group: FormationGroup = nearer["group"]
	var kept := _enemy_body(nearer["sim"], &"line", 3, Vector2(780.0, 360.0))
	var other := _enemy_body(nearer["sim"], &"wedge", 3, Vector2(980.0, 560.0))
	nearer["sim"].tick()
	var locked: int = near_group.strategic_group_id
	var passerby := _add_statue(nearer["sim"], near_group.anchor + Vector2(40.0, 0.0))
	_tick_for(nearer["sim"], 1.0)
	_check("a nearer soldier does not replace the chosen enemy formation", locked == kept.id and locked != other.id and near_group.strategic_group_id == locked and near_group.strategic_unit_id != passerby.id)

	var at := Vector2(1000.0, 400.0)
	var objective_sim := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(objective_sim, _objective_data(400, at))
	var objective_group := _friendly_body(objective_sim, &"line", 4, Vector2(340.0, 400.0))
	var blocker := _enemy_body(objective_sim, &"column", 3, Vector2(520.0, 400.0))
	var objective_start: float = objective_group.anchor.x
	_tick_for(objective_sim, 1.0)
	_check("an explicit objective stays the destination while enemies are closer", objective_group.strategic_objective and objective_group.strategic_point == at and objective_group.strategic_group_id != blocker.id and objective_group.anchor.x > objective_start + 20.0 and objective_group.facing.dot(Vector2.RIGHT) > 0.95)

	var resume := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(resume, _objective_data(400, Vector2(980.0, 380.0)))
	var resume_soldier := resume.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 380.0))
	var resume_group := resume.add_group(_content.get_formation(&"line"), Vector2.RIGHT, [resume_soldier.id])
	var threat := _add_statue(resume, Vector2(450.0, 380.0))
	threat.attack = 0
	resume.tick()
	var held_objective: bool = resume_group.strategic_objective and resume_soldier.target_id == threat.id
	threat.health = 1
	while threat.alive and resume.result == BattleSimulation.Result.ONGOING and resume.tick_count < 300:
		resume.tick()
	while resume_soldier.attack_motion_remaining > 0.0 and resume.tick_count < 400:
		resume.tick()
	resume.tick()
	_check("soldiers resume the objective after the tactical threat dies", held_objective and not threat.alive and resume_soldier.target_id == BattleUnit.OBJECTIVE_TARGET and resume_group.strategic_objective and resume_group.strategic_point == resume.objective.position)

	var guard_at := Vector2(240.0, 385.0)
	var guard := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(guard, _protect_data(200, guard_at, 30.0))
	var escort := _friendly_body(guard, &"line", 4, Vector2(420.0, 385.0))
	var escort_start: float = escort.anchor.x
	var raider := _enemy_body(guard, &"line", 4, Vector2(980.0, 385.0))
	var decoy := guard.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(980.0, 180.0))
	var raider_start: float = raider.anchor.x
	_tick_for(guard, 1.2)
	_check("a protecting formation keeps its ground and the enemy still marches on the objective", escort.strategic_defend and escort.strategic_point == guard_at and absf(escort.anchor.x - escort_start) < 12.0 and raider.strategic_objective and raider.strategic_point == guard_at and raider.strategic_unit_id != decoy.id and raider.anchor.x < raider_start - 20.0 and raider.facing.dot(Vector2.LEFT) > 0.95)

	var flex := _form_battle(&"line", 5, Vector2(320.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var flex_group: FormationGroup = flex["group"]
	var local := _add_statue(flex["sim"], flex_group.anchor + Vector2(70.0, 0.0))
	local.attack = 0
	var beyond := _add_statue(flex["sim"], Vector2(1100.0, 400.0))
	beyond.attack = 0
	var flex_start: float = flex_group.anchor.x
	_tick_for(flex["sim"], 1.0)
	var flex_during: float = flex_group.anchor.x
	var fighting_error := _mean_slot_error(flex["sim"], flex_group)
	local.alive = false
	local.health = 0
	_tick_for(flex["sim"], 2.2)
	var home_error := _mean_slot_error(flex["sim"], flex_group)
	var flex_home: float = flex_group.anchor.x
	_tick_for(flex["sim"], 1.4)
	_check("flexible soldiers leave their slots for a nearby fight and then regroup", fighting_error > 16.0 and home_error < fighting_error * 0.6 and flex_during < flex_start + 40.0)
	_check("the group resumes its march once it has regrouped", flex_group.anchor.x > flex_home + 25.0 and flex_group.strategic_unit_id == beyond.id and beyond.alive and _mean_slot_error(flex["sim"], flex_group) < 40.0)

	var wedge := _form_battle(&"wedge", 6, Vector2(300.0, 300.0))
	var wedge_group: FormationGroup = wedge["group"]
	var wedge_back := _member_of_rank(wedge["sim"], wedge_group, 2)
	var wedge_far := _add_statue(wedge["sim"], wedge_group.anchor + Vector2(360.0, 0.0))
	wedge_far.attack = 0
	var wedge_start: float = wedge_group.anchor.x
	_tick_for(wedge["sim"], 1.0)
	_check("a disciplined wedge keeps its rear rank home while the formation advances", wedge_group.formation.engage_ranks == 2 and wedge_group.anchor.x > wedge_start + 20.0 and wedge_back.rank == 2 and wedge_back.target_id != wedge_far.id and wedge_back.position.distance_to(wedge_group.slot_position(wedge_back.home_offset)) < 20.0)

	var steady := _form_battle(&"line", 5, Vector2(400.0, 420.0))
	var steady_group: FormationGroup = steady["group"]
	var steady_facing := steady_group.facing
	var ahead := _add_statue(steady["sim"], steady_group.anchor + Vector2(46.0, 0.0))
	ahead.attack = 0
	var flank := _add_statue(steady["sim"], steady_group.anchor + Vector2(0.0, 80.0))
	flank.attack = 0
	_tick_for(steady["sim"], 2.0)
	_check("a tactical target does not wheel the formation", steady_group.facing.dot(steady_facing) > 0.98 and flank.alive and ahead.alive)

	var loose := _form_battle(&"loose", 8, Vector2(640.0, 400.0))
	var loose_group: FormationGroup = loose["group"]
	var loose_outer := _outer_member(loose["sim"], loose_group)
	var loose_home: Vector2 = loose_outer.home_offset
	var loose_core: BattleUnit = loose["sim"].units[loose_group.member_ids[0]]
	for member_id in loose_group.member_ids:
		var member: BattleUnit = loose["sim"].units[member_id]
		if absf(member.home_offset.y) < absf(loose_core.home_offset.y):
			loose_core = member
	var loose_facing := loose_group.facing
	var loose_slot: Vector2 = loose_group.slot_position(loose_outer.home_offset)
	var loose_melee := _add_statue(loose["sim"], loose_core.position + Vector2(0.0, 36.0))
	loose_melee.attack = 0
	_tick_for(loose["sim"], 2.5)
	var loose_slot_now: Vector2 = loose_group.slot_position(loose_outer.home_offset)
	_check("a nearby melee does not swing a loose formation off its wings", loose_core.target_id == loose_melee.id and loose_group.facing.dot(loose_facing) > 0.98 and loose_slot.distance_to(loose_slot_now) < 36.0 and loose_outer.home_offset == loose_home)

	var wheel := _form_battle(&"loose", 6, Vector2(400.0, 385.0))
	var wheel_group: FormationGroup = wheel["group"]
	var wheel_outer := _outer_member(wheel["sim"], wheel_group)
	var wheel_facing := wheel_group.facing
	var wheel_far := _add_statue(wheel["sim"], Vector2(1050.0, 620.0))
	wheel_far.attack = 0
	_tick_for(wheel["sim"], 5.0)
	_check("a loose formation can turn toward its destination without leaving its wings behind", wheel_group.facing.dot(wheel_facing) < 0.99 and wheel_outer.position.distance_to(wheel_group.slot_position(wheel_outer.home_offset)) < 48.0 and wheel_outer.home_offset.y != 0.0)

	var homecoming := _form_battle(&"phalanx", 6, Vector2(360.0, 460.0))
	var home_group: FormationGroup = homecoming["group"]
	var home_soldier: BattleUnit = homecoming["sim"].units[home_group.member_ids[0]]
	var home_offset: Vector2 = home_soldier.home_offset
	var home_fight := _add_statue(homecoming["sim"], home_group.anchor + Vector2(48.0, 0.0))
	home_fight.attack = 0
	var home_far := _add_statue(homecoming["sim"], Vector2(1080.0, 460.0))
	home_far.attack = 0
	_tick_for(homecoming["sim"], 1.2)
	var pulled: float = home_soldier.position.distance_to(home_group.slot_position(home_soldier.home_offset))
	home_fight.alive = false
	home_fight.health = 0
	_tick_for(homecoming["sim"], 2.0)
	_check("soldiers return to stable home slots while a distant enemy remains", home_soldier.home_offset == home_offset and home_soldier.position.distance_to(home_group.slot_position(home_offset)) < 24.0 and pulled >= 0.0 and home_far.alive and home_group.strategic_unit_id == home_far.id)

	var wave_sim := BattleSimulation.new(BattleSetup.ARENA)
	var wave_player := _friendly_body(wave_sim, &"line", 4, Vector2(280.0, 420.0))
	var wave := BattleSimulation.PendingEnemyWave.new()
	wave.arrival_time = 0.0
	wave.formation = _formation(&"column")
	wave.doctrine = EngagementDoctrine.Kind.DISCIPLINED
	for point in FormationLayout.positions(wave.formation, 4, Vector2.LEFT, Vector2(1040.0, 420.0)):
		wave.positions.append(point)
		wave.unit_data.append(_unit(&"slimebug"))
		wave.abilities.append(_strike())
		wave.multipliers.append(1.0)
	wave_sim.add_enemy_wave(wave)
	wave_sim.tick()
	var arrived: FormationGroup = wave_sim.groups[wave_sim.groups.size() - 1]
	var arrived_start: Vector2 = arrived.anchor
	_tick_for(wave_sim, 1.0)
	_check("a reinforcement group is given the friendly formation as its destination", arrived.strategic_group_id == wave_player.id and arrived.anchor.distance_to(wave_player.anchor) < arrived_start.distance_to(wave_player.anchor) - 20.0)

	var counter_sim := _counter_encounter(1, [_reserve_stack(3)], 0.0)
	var marked := _player_group(counter_sim, &"line", 4, Vector2(300.0, 520.0))
	_player_group(counter_sim, &"line", 2, Vector2(300.0, 220.0))
	counter_sim.elapsed = 0.0
	counter_sim.release_counter_reinforcement()
	var answer: FormationGroup = counter_sim.groups[counter_sim.groups.size() - 1]
	var answer_gap: float = answer.anchor.distance_to(marked.anchor)
	_tick_for(counter_sim, 0.8)
	_check("a counter reserve keeps its assigned formation and advances on it", answer.objective_group_id == marked.id and answer.strategic_group_id == marked.id and answer.anchor.distance_to(marked.anchor) < answer_gap - 15.0)

	var hazard := _form_battle(&"line", 4, Vector2(360.0, 300.0))
	var hazard_group: FormationGroup = hazard["group"]
	var hazard_enemy := _add_statue(hazard["sim"], Vector2(980.0, 300.0))
	hazard_enemy.attack = 0
	_tick_for(hazard["sim"], 0.4)
	var hazard_destination: int = hazard_group.strategic_unit_id
	var bomb_at: Vector2 = hazard_group.anchor
	hazard["sim"].launch_fire_bomb(bomb_at + Vector2(-30.0, 0.0), bomb_at, _warning_bomb())
	var saw_evade := false
	var anchor_at_warning: float = hazard_group.anchor.x
	while hazard["sim"].bombs[0].telegraphed() and hazard["sim"].result == BattleSimulation.Result.ONGOING and hazard["sim"].tick_count < 400:
		hazard["sim"].tick()
		if hazard["sim"].units[hazard_group.member_ids[0]].evading:
			saw_evade = true
	var anchor_after_warning: float = hazard_group.anchor.x
	_tick_for(hazard["sim"], 0.8)
	_check("a bomb pauses the march without replacing its destination", saw_evade and hazard_group.strategic_unit_id == hazard_destination and hazard_destination == hazard_enemy.id and anchor_after_warning < anchor_at_warning + 12.0 and hazard_group.anchor.x > anchor_after_warning + 15.0)


func _test_flexible_regroup_threshold() -> void:
	print("--- flexible regroup threshold ---")
	var held := _form_battle(&"line", 4, Vector2(400.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var held_group: FormationGroup = held["group"]
	var held_far := _add_statue(held["sim"], Vector2(1100.0, 400.0))
	held_far.attack = 0
	var held_soldier: BattleUnit = held["sim"].units[held_group.member_ids[0]]
	var held_leash := held_soldier.radius + held_soldier.attack_range
	var held_slack := held_soldier.radius * 2.0
	held_soldier.position = held_group.slot_position(held_soldier.home_offset) - held_group.facing * (held_leash + held_slack + 100.0)
	var held_gap_before := held_soldier.position.distance_to(held_group.slot_position(held_soldier.home_offset))
	var held_anchor: float = held_group.anchor.x
	_tick_for(held["sim"], 1.0)
	var held_gap_after := held_soldier.position.distance_to(held_group.slot_position(held_soldier.home_offset))
	var held_advanced: float = held_group.anchor.x - held_anchor
	_check(
		"a soldier substantially past the slot leash catches up while the formation keeps its target",
		held_group.strategic_unit_id == held_far.id and held_group.strategic_active and held_advanced > 10.0 and held_advanced < 55.0 and held_gap_after < held_gap_before - 20.0 and held_gap_after > held_leash + held_slack,
		"anchor %.1f gap %.1f to %.1f slack %.1f" % [held_advanced, held_gap_before, held_gap_after, held_slack]
	)

	var slight := _form_battle(&"line", 4, Vector2(400.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var slight_group: FormationGroup = slight["group"]
	var slight_far := _add_statue(slight["sim"], Vector2(1100.0, 400.0))
	slight_far.attack = 0
	slight["sim"].tick()
	var slight_soldier: BattleUnit = slight["sim"].units[slight_group.member_ids[0]]
	var slight_leash := slight_soldier.radius + slight_soldier.attack_range + float(slight_soldier.rank) * slight_group.formation.depth_spacing
	var slight_slack := slight_soldier.radius * 2.0
	slight_soldier.position = slight_group.slot_position(slight_soldier.home_offset) + slight_group.facing * (slight_leash + 8.0)
	var slight_excess := slight_soldier.position.distance_to(slight_group.slot_position(slight_soldier.home_offset)) - slight_leash
	var slight_anchor: float = slight_group.anchor.x
	_tick_for(slight["sim"], 1.5)
	_check(
		"a soldier only slightly beyond the slot leash does not hold the formation",
		slight_excess > 4.0 and slight_excess < slight_slack and slight_group.strategic_unit_id == slight_far.id and slight_group.anchor.x > slight_anchor + 50.0,
		"excess %.1f slack %.1f advance %.1f" % [slight_excess, slight_slack, slight_group.anchor.x - slight_anchor]
	)

	var crowd := _form_battle(&"column", 6, Vector2(420.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var crowd_group: FormationGroup = crowd["group"]
	var crowd_far := _add_statue(crowd["sim"], Vector2(1100.0, 400.0))
	crowd_far.attack = 0
	crowd["sim"].tick()
	var crowd_leader: BattleUnit = crowd["sim"].units[crowd_group.member_ids[0]]
	var crowd_leash := crowd_leader.radius + crowd_leader.attack_range + float(crowd_leader.rank) * crowd_group.formation.depth_spacing
	var crowd_slack := crowd_leader.radius * 2.0
	for member_id in crowd_group.member_ids:
		var member: BattleUnit = crowd["sim"].units[member_id]
		var member_leash := member.radius + member.attack_range + float(member.rank) * crowd_group.formation.depth_spacing
		member.position = crowd_group.slot_position(member.home_offset) + crowd_group.facing * member_leash
	var crowd_anchor: float = crowd_group.anchor.x
	var minor_ticks := 0
	var worst_excess := 0.0
	var steps := int(round(2.5 / BattleSimulation.TICK_SECONDS))
	for _step in steps:
		crowd_leader.position = crowd_group.slot_position(crowd_leader.home_offset) + crowd_group.facing * (crowd_leash + 10.0)
		crowd["sim"].tick()
		var excess := crowd_leader.position.distance_to(crowd_group.slot_position(crowd_leader.home_offset)) - crowd_leash
		worst_excess = maxf(worst_excess, excess)
		if excess > 4.0 and excess <= crowd_slack:
			minor_ticks += 1
	_check(
		"neighbouring soldiers cannot stall a flexible march with a minor shove",
		crowd_group.strategic_unit_id == crowd_far.id and crowd_group.anchor.x > crowd_anchor + 80.0 and minor_ticks > steps / 2 and worst_excess <= crowd_slack,
		"advance %.1f minor %d/%d worst %.1f slack %.1f" % [crowd_group.anchor.x - crowd_anchor, minor_ticks, steps, worst_excess, crowd_slack]
	)


func _enemy_body(sim: BattleSimulation, formation_id: StringName, count: int, centre: Vector2) -> FormationGroup:
	var formation := _formation(formation_id)
	var ids: Array[int] = []
	for point in FormationLayout.positions(formation, count, Vector2.LEFT, centre):
		ids.append(sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, point).id)
	return sim.add_group(formation, Vector2.LEFT, ids)


func _friendly_body(sim: BattleSimulation, formation_id: StringName, count: int, centre: Vector2) -> FormationGroup:
	var formation := _formation(formation_id)
	var ids: Array[int] = []
	for point in FormationLayout.positions(formation, count, Vector2.RIGHT, centre):
		ids.append(sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, point).id)
	return sim.add_group(formation, Vector2.RIGHT, ids)


func _test_coordinated_support() -> void:
	print("--- coordinated support ---")
	var loose := _form_battle(&"loose", 8, Vector2(640.0, 400.0))
	var loose_sim: BattleSimulation = loose["sim"]
	var loose_group: FormationGroup = loose["group"]
	var centre: BattleUnit = loose_sim.units[loose_group.member_ids[0]]
	var north: BattleUnit = centre
	var south: BattleUnit = centre
	for member_id in loose_group.member_ids:
		var member: BattleUnit = loose_sim.units[member_id]
		if absf(member.home_offset.y) < absf(centre.home_offset.y):
			centre = member
		if member.home_offset.y > north.home_offset.y:
			north = member
		if member.home_offset.y < south.home_offset.y:
			south = member
	var north_home: Vector2 = north.home_offset
	var south_home: Vector2 = south.home_offset
	var melee := _add_statue(loose_sim, centre.position + Vector2(36.0, 0.0))
	melee.attack = 0
	var reach := loose_group.formation.threat_radius + loose_group.formation.front_spacing
	var north_dir := (north.position - centre.position).normalized()
	var north_side := Vector2(-north_dir.y, north_dir.x)
	var north_foe := _add_statue(loose_sim, centre.position + north_dir * 136.0 + north_side * 102.0)
	north_foe.attack = 0
	var south_dir := (south.position - centre.position).normalized()
	var south_side := Vector2(-south_dir.y, south_dir.x)
	var south_foe := _add_statue(loose_sim, centre.position + south_dir * 136.0 + south_side * 102.0)
	south_foe.attack = 0
	var far := _add_statue(loose_sim, Vector2(200.0, 160.0))
	far.attack = 0
	var north_gap: float = north.position.distance_to(north_foe.position)
	var south_gap: float = south.position.distance_to(south_foe.position)
	var anchor_at_start := loose_group.anchor
	var destination_at_start := -2
	loose_sim.tick()
	destination_at_start = loose_group.strategic_unit_id
	_tick_for(loose_sim, 3.5)
	_check("the loose wings start outside their own threat radius", north_gap > loose_group.formation.threat_radius and south_gap > loose_group.formation.threat_radius and centre.position.distance_to(north_foe.position) <= reach and centre.position.distance_to(south_foe.position) <= reach and loose_group.formation.threat_radius == 120.0)
	var wing_limit: float = north.radius + north.attack_range + loose_group.formation.front_spacing + 6.0
	_check("disciplined loose wings take a share of the existing fight without leaving the leash", north.target_id != far.id and south.target_id != far.id and north.target_id != BattleUnit.NO_TARGET and south.target_id != BattleUnit.NO_TARGET and not north.flexible_commit and north.position.distance_to(loose_group.slot_position(north.home_offset)) <= wing_limit and south.position.distance_to(loose_group.slot_position(south.home_offset)) <= wing_limit and loose_group.anchor.distance_to(anchor_at_start) < 20.0 and loose_group.strategic_unit_id == destination_at_start)
	var north_out: float = north.position.distance_to(loose_group.slot_position(north.home_offset))
	var south_out: float = south.position.distance_to(loose_group.slot_position(south.home_offset))
	melee.alive = false
	melee.health = 0
	north_foe.alive = false
	north_foe.health = 0
	south_foe.alive = false
	south_foe.health = 0
	var anchor_contact := loose_group.anchor
	# A wide rank turns in place while it is still facing away, so the march
	# starts only after that turn. The old window ended during the turn.
	_tick_for(loose_sim, 26.0)
	var north_back: float = north.position.distance_to(loose_group.slot_position(north.home_offset))
	var south_back: float = south.position.distance_to(loose_group.slot_position(south.home_offset))
	_check("loose wings return toward their slots and the march can resume", north.home_offset == north_home and south.home_offset == south_home and north_back < north_out - 12.0 and south_back < south_out - 12.0 and far.alive and loose_group.strategic_unit_id == far.id and loose_group.anchor.distance_to(anchor_contact) > 8.0)

	var idle := _form_battle(&"loose", 6, Vector2(320.0, 400.0))
	var idle_group: FormationGroup = idle["group"]
	var idle_outer := _outer_member(idle["sim"], idle_group)
	var idle_far := _add_statue(idle["sim"], idle_outer.position + Vector2(260.0, 0.0))
	idle_far.attack = 0
	_tick_for(idle["sim"], 1.2)
	_check("a disciplined loose soldier does not chase an enemy outside the fight", idle_outer.target_id != idle_far.id and idle_outer.position.distance_to(idle_group.slot_position(idle_outer.home_offset)) < 24.0)

	var phalanx := _form_battle(&"phalanx", 9, Vector2(380.0, 260.0))
	var phalanx_group: FormationGroup = phalanx["group"]
	var phalanx_rear := _member_of_rank(phalanx["sim"], phalanx_group, 1)
	var phalanx_front := _member_of_rank(phalanx["sim"], phalanx_group, 0)
	var phalanx_foe := _add_statue(phalanx["sim"], phalanx_front.position + Vector2(36.0, 0.0))
	phalanx_foe.attack = 0
	_tick_for(phalanx["sim"], 1.0)
	_check("a phalanx rear rank does not join the front's fight", phalanx_rear.rank >= phalanx_group.formation.engage_ranks and phalanx_front.target_id == phalanx_foe.id and phalanx_rear.target_id != phalanx_foe.id and phalanx_rear.position.distance_to(phalanx_group.slot_position(phalanx_rear.home_offset)) < 20.0)

	var wedge := _form_battle(&"wedge", 6, Vector2(360.0, 480.0))
	var wedge_group: FormationGroup = wedge["group"]
	var wedge_back := _member_of_rank(wedge["sim"], wedge_group, 2)
	var wedge_tip := _member_of_rank(wedge["sim"], wedge_group, 0)
	var wedge_foe := _add_statue(wedge["sim"], wedge_tip.position + Vector2(36.0, 0.0))
	wedge_foe.attack = 0
	_tick_for(wedge["sim"], 1.0)
	_check("a wedge rank behind the two fighting ranks stays out of the fight", wedge_group.formation.engage_ranks == 2 and wedge_back.rank == 2 and wedge_back.target_id != wedge_foe.id and wedge_back.position.distance_to(wedge_group.slot_position(wedge_back.home_offset)) < 20.0)

	var column := _form_battle(&"column", 6, Vector2(340.0, 400.0))
	var column_group: FormationGroup = column["group"]
	var column_front := _member_of_rank(column["sim"], column_group, 0)
	var column_rear := _member_of_rank(column["sim"], column_group, 2)
	var column_melee := _add_statue(column["sim"], column_front.position + Vector2(36.0, 0.0))
	column_melee.attack = 0
	var column_flank := _add_statue(column["sim"], column_front.position + Vector2(0.0, 90.0))
	column_flank.attack = 0
	_tick_for(column["sim"], 1.0)
	_check("a column's rear rank does not spread onto a flank of the front's fight", column_group.formation.rank_width == 2 and column_rear.target_id != column_flank.id and column_rear.target_id != column_melee.id and column_rear.position.distance_to(column_group.slot_position(column_rear.home_offset)) < 20.0)

	var split := _form_battle(&"loose", 4, Vector2(520.0, 400.0))
	var split_group: FormationGroup = split["group"]
	var split_centre: BattleUnit = split["sim"].units[split_group.member_ids[0]]
	for member_id in split_group.member_ids:
		var member: BattleUnit = split["sim"].units[member_id]
		if absf(member.home_offset.y) < absf(split_centre.home_offset.y):
			split_centre = member
	var split_melee := _add_statue(split["sim"], split_centre.position + Vector2(36.0, 0.0))
	split_melee.attack = 0
	var upper := _add_statue(split["sim"], split_centre.position + Vector2(80.0, -70.0))
	var lower := _add_statue(split["sim"], split_centre.position + Vector2(80.0, 70.0))
	upper.attack = 0
	lower.attack = 0
	_tick_for(split["sim"], 1.0)
	var on_upper := 0
	var on_lower := 0
	var held_targets: Array[int] = []
	for member_id in split_group.member_ids:
		var chosen: int = split["sim"].units[member_id].target_id
		held_targets.append(chosen)
		if chosen == upper.id:
			on_upper += 1
		elif chosen == lower.id:
			on_lower += 1
	_tick_for(split["sim"], 1.0)
	var held := true
	for index in held_targets.size():
		if split["sim"].units[split_group.member_ids[index]].target_id != held_targets[index]:
			held = false
	var distinct := {}
	for chosen in held_targets:
		distinct[chosen] = true
	_check("supporting soldiers spread across the nearby fight and keep those targets", distinct.size() >= 2 and held and on_upper + on_lower < held_targets.size(), "%d/%d held %s" % [on_upper, on_lower, held])

	var enemy_sim := BattleSimulation.new(BattleSetup.ARENA)
	var enemy_formation := _formation(&"loose")
	var enemy_ids: Array[int] = []
	for point in FormationLayout.positions(enemy_formation, 8, Vector2.LEFT, Vector2(700.0, 400.0)):
		enemy_ids.append(enemy_sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, point).id)
	var enemy_group := enemy_sim.add_group(enemy_formation, Vector2.LEFT, enemy_ids)
	var enemy_centre: BattleUnit = enemy_sim.units[enemy_group.member_ids[0]]
	var enemy_outer: BattleUnit = enemy_centre
	for member_id in enemy_group.member_ids:
		var member: BattleUnit = enemy_sim.units[member_id]
		if absf(member.home_offset.y) < absf(enemy_centre.home_offset.y):
			enemy_centre = member
		if absf(member.home_offset.y) > absf(enemy_outer.home_offset.y):
			enemy_outer = member
	var bait_data: UnitData = _unit(&"footman").duplicate()
	bait_data.move_speed = 0.0
	bait_data.max_health = 5000
	bait_data.attack = 0
	var enemy_melee := enemy_sim.add_unit(bait_data, _strike(), BattleUnit.Team.FRIENDLY, enemy_centre.position + Vector2(-36.0, 0.0))
	var enemy_dir := (enemy_outer.position - enemy_centre.position).normalized()
	var enemy_side := Vector2(-enemy_dir.y, enemy_dir.x)
	var enemy_wing := enemy_sim.add_unit(bait_data, _strike(), BattleUnit.Team.FRIENDLY, enemy_centre.position + enemy_dir * 136.0 + enemy_side * 102.0)
	var enemy_gap: float = enemy_outer.position.distance_to(enemy_wing.position)
	_tick_for(enemy_sim, 2.5)
	_check("an enemy loose wing uses the same support", enemy_group.doctrine == EngagementDoctrine.Kind.DISCIPLINED and enemy_gap > enemy_formation.threat_radius and (enemy_outer.target_id == enemy_wing.id or enemy_outer.target_id == enemy_melee.id))

	var hazard := _form_battle(&"loose", 4, Vector2(480.0, 300.0))
	var hazard_group: FormationGroup = hazard["group"]
	var hazard_centre: BattleUnit = hazard["sim"].units[hazard_group.member_ids[0]]
	for member_id in hazard_group.member_ids:
		var member: BattleUnit = hazard["sim"].units[member_id]
		if absf(member.home_offset.y) < absf(hazard_centre.home_offset.y):
			hazard_centre = member
	var hazard_foe := _add_statue(hazard["sim"], hazard_centre.position + Vector2(36.0, 0.0))
	hazard_foe.attack = 0
	_tick_for(hazard["sim"], 0.4)
	var bomb_at := hazard_centre.position
	hazard["sim"].launch_fire_bomb(bomb_at + Vector2(-40.0, 0.0), bomb_at, _warning_bomb())
	var saw_evade := false
	while hazard["sim"].bombs[0].telegraphed() and hazard["sim"].result == BattleSimulation.Result.ONGOING and hazard["sim"].tick_count < 300:
		hazard["sim"].tick()
		if hazard_centre.evading:
			saw_evade = true
	_check("evasion still interrupts a supported fight and then ends", saw_evade and not hazard_centre.evading and hazard_centre.evade_bomb_id == -1 and hazard_foe.alive and hazard_centre.target_id == hazard_foe.id)


func _test_target_reassessment() -> void:
	print("--- target reassessment ---")
	var line := _form_battle(&"line", 1, Vector2(420.0, 400.0))
	var line_sim: BattleSimulation = line["sim"]
	var soldier: BattleUnit = line_sim.units[line["group"].member_ids[0]]
	var far := _add_statue(line_sim, soldier.position + Vector2(220.0, 0.0))
	far.attack = 0
	far.health = 5000
	_tick_for(line_sim, 0.4)
	var near := _add_statue(line_sim, soldier.position + Vector2(48.0, 0.0))
	near.attack = 0
	near.health = 4000
	_tick_for(line_sim, 0.5)
	_check("a disciplined line soldier switches to a closer enemy in its lane", soldier.target_id == near.id and far.alive and far.health == 5000 and near.alive)
	near.health = 0
	near.alive = false
	line_sim.tick()
	_check("a line soldier reassesses on the tick its target dies", soldier.target_id == far.id and not near.alive and far.health == 5000)

	var phalanx := _form_battle(&"phalanx", 3, Vector2(400.0, 280.0))
	var phalanx_sim: BattleSimulation = phalanx["sim"]
	var phalanx_group: FormationGroup = phalanx["group"]
	var front := _member_of_rank(phalanx_sim, phalanx_group, 0)
	var distant := _add_statue(phalanx_sim, front.position + Vector2(280.0, 0.0))
	distant.attack = 0
	distant.health = 5000
	_tick_for(phalanx_sim, 0.4)
	var threat := _add_statue(phalanx_sim, front.position + Vector2(36.0, 0.0))
	threat.attack = 0
	threat.health = 5000
	var crossed := false
	for _step in 60:
		phalanx_sim.tick()
		if front.position.x > threat.position.x - threat.radius:
			crossed = true
	_check("a phalanx front soldier takes the enemy in its threat radius and does not walk through it", front.target_id == threat.id and distant.alive and distant.health == 5000 and not crossed and front.position.distance_to(threat.position) < front.position.distance_to(distant.position))

	var column := _form_battle(&"column", 4, Vector2(380.0, 560.0))
	var column_sim: BattleSimulation = column["sim"]
	var column_front := _member_of_rank(column_sim, column["group"], 0)
	var column_far := _add_statue(column_sim, column_front.position + Vector2(260.0, 0.0))
	column_far.attack = 0
	column_far.health = 5000
	_tick_for(column_sim, 0.4)
	var column_near := _add_statue(column_sim, column_front.position + Vector2(34.0, 0.0))
	column_near.attack = 0
	column_near.health = 5000
	_tick_for(column_sim, 0.6)
	_check("a column front soldier prioritises an immediate threat over a distant target", column_front.target_id == column_near.id and column_far.alive and column_far.health == 5000 and column_front.position.x < column_near.position.x)

	var deep := _form_battle(&"phalanx", 9, Vector2(440.0, 400.0))
	var deep_sim: BattleSimulation = deep["sim"]
	var deep_group: FormationGroup = deep["group"]
	var rear := _member_of_rank(deep_sim, deep_group, 1)
	var deep_front := _member_of_rank(deep_sim, deep_group, 0)
	var melee := _add_statue(deep_sim, deep_front.position + Vector2(36.0, 0.0))
	melee.attack = 0
	melee.health = 5000
	var beyond := _add_statue(deep_sim, deep_front.position + Vector2(180.0, 0.0))
	beyond.attack = 0
	beyond.health = 5000
	_tick_for(deep_sim, 1.2)
	var rear_leash: float = rear.radius + rear.attack_range + float(rear.rank) * deep_group.formation.depth_spacing
	_check("a disciplined phalanx rear rank stays on its leash while the front fights", rear.rank >= deep_group.formation.engage_ranks and deep_front.target_id == melee.id and rear.target_id != melee.id and rear.target_id != beyond.id and rear.position.distance_to(deep_group.slot_position(rear.home_offset)) <= rear_leash and rear.position.x < deep_front.position.x)

	var flex := _form_battle(&"wedge", 4, Vector2(500.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE)
	var flex_sim: BattleSimulation = flex["sim"]
	var flex_group: FormationGroup = flex["group"]
	var upper := _add_statue(flex_sim, flex_group.anchor + Vector2(100.0, -40.0))
	var lower := _add_statue(flex_sim, flex_group.anchor + Vector2(100.0, 40.0))
	upper.attack = 0
	upper.health = 5000
	lower.attack = 0
	lower.health = 5000
	_tick_for(flex_sim, 1.0)
	var on_upper := 0
	var on_lower := 0
	var held_targets: Array[int] = []
	for member_id in flex_group.member_ids:
		var chosen: int = flex_sim.units[member_id].target_id
		held_targets.append(chosen)
		if chosen == upper.id:
			on_upper += 1
		elif chosen == lower.id:
			on_lower += 1
	_tick_for(flex_sim, 1.5)
	var held := true
	for index in held_targets.size():
		if flex_sim.units[flex_group.member_ids[index]].target_id != held_targets[index]:
			held = false
	_check("a flexible group splits two equal fights and then keeps those targets", on_upper > 0 and on_lower > 0 and on_upper < flex_group.member_ids.size() and on_lower < flex_group.member_ids.size() and held, "%d/%d" % [on_upper, on_lower])

	var steady := _form_battle(&"phalanx", 1, Vector2(360.0, 180.0), EngagementDoctrine.Kind.FLEXIBLE)
	var steady_sim: BattleSimulation = steady["sim"]
	var steady_soldier: BattleUnit = steady_sim.units[steady["group"].member_ids[0]]
	var kept := _add_statue(steady_sim, steady_soldier.position + Vector2(140.0, 0.0))
	kept.attack = 0
	kept.health = 5000
	_tick_for(steady_sim, 0.3)
	var aside := _add_statue(steady_sim, steady_soldier.position + Vector2(130.0, 56.0))
	aside.attack = 0
	aside.health = 5000
	_tick_for(steady_sim, 1.0)
	_check("a flexible soldier keeps a fight when the alternative is only beside it", steady_soldier.target_id == kept.id and aside.alive and kept.health > 0 and steady_soldier.flexible_commit)

	var loose := _form_battle(&"loose", 8, Vector2(640.0, 220.0))
	var loose_sim: BattleSimulation = loose["sim"]
	var loose_group: FormationGroup = loose["group"]
	var centre: BattleUnit = loose_sim.units[loose_group.member_ids[0]]
	var wing: BattleUnit = centre
	for member_id in loose_group.member_ids:
		var member: BattleUnit = loose_sim.units[member_id]
		if absf(member.home_offset.y) < absf(centre.home_offset.y):
			centre = member
		if absf(member.home_offset.y) > absf(wing.home_offset.y):
			wing = member
	var contact := _add_statue(loose_sim, centre.position + Vector2(36.0, 0.0))
	contact.attack = 0
	contact.health = 5000
	var wing_foe := _add_statue(loose_sim, wing.position + Vector2(40.0, 150.0))
	wing_foe.attack = 0
	wing_foe.health = 5000
	_tick_for(loose_sim, 2.0)
	var wing_leash: float = wing.radius + wing.attack_range + float(wing.rank) * loose_group.formation.depth_spacing
	var wing_limit: float = wing_leash + loose_group.formation.front_spacing + 6.0
	_check("support does not let a loose wing cross its own formation", centre.target_id == contact.id and wing.position.distance_to(loose_group.slot_position(wing.home_offset)) <= wing_limit and wing.position.distance_to(contact.position) > wing.radius + contact.radius + wing.attack_range)

	var archers := BattleSimulation.new(BattleSetup.ARENA)
	var shoot: AbilityData = _content.get_ability(&"shoot")
	var archer_ids: Array[int] = []
	for point in FormationLayout.positions(_formation(&"line"), 3, Vector2.RIGHT, Vector2(520.0, 640.0)):
		archer_ids.append(archers.add_unit(_unit(&"archer"), shoot, BattleUnit.Team.FRIENDLY, point).id)
	var archer_group := archers.add_group(_formation(&"line"), Vector2.RIGHT, archer_ids)
	var pressed := _add_statue(archers, archer_group.anchor + Vector2(46.0, 0.0))
	pressed.attack = 0
	pressed.health = 5000
	var opening := INF
	for archer_id in archer_ids:
		var archer: BattleUnit = archers.units[archer_id]
		opening = minf(opening, archer.position.distance_to(pressed.position) - archer.radius - pressed.radius)
	_tick_for(archers, 1.6)
	var archers_held := true
	var closest := INF
	for archer_id in archer_ids:
		var archer: BattleUnit = archers.units[archer_id]
		var leash: float = archers._slot_leash(archer, archer_group)
		if archer.position.distance_to(archer_group.slot_position(archer.home_offset)) > leash + 4.0:
			archers_held = false
		if not is_equal_approx(archer.preferred_distance, 180.0) or not is_equal_approx(archer.attack_range, 250.0):
			archers_held = false
		closest = minf(closest, archer.position.distance_to(pressed.position) - archer.radius - pressed.radius)
	_check("archers keep their distance and stay on the formation leash", archers_held and closest > opening + 12.0 and closest > 18.0, "opened %.1f now %.1f" % [opening, closest])


## Steps until the soldier's next tick is not a whole-army reassessment slot.
func _advance_off_reassess(sim: BattleSimulation, unit: BattleUnit) -> void:
	var guard := 0
	while posmod(sim.tick_count + 1, BattleSimulation.TARGET_REASSESS_TICKS) == posmod(unit.id, BattleSimulation.TARGET_REASSESS_TICKS) and guard < BattleSimulation.TARGET_REASSESS_TICKS:
		sim.tick()
		guard += 1


func _test_target_search_cadence() -> void:
	print("--- target search cadence ---")
	var period := BattleSimulation.TARGET_REASSESS_TICKS
	var line := _form_battle(&"line", 1, Vector2(420.0, 400.0))
	var line_sim: BattleSimulation = line["sim"]
	var soldier: BattleUnit = line_sim.units[line["group"].member_ids[0]]
	var far := _add_statue(line_sim, soldier.position + Vector2(220.0, 0.0))
	far.attack = 0
	far.health = 5000
	_tick_for(line_sim, 0.4)
	_advance_off_reassess(line_sim, soldier)
	var kept_far := soldier.target_id
	var nearer := _add_statue(line_sim, soldier.position + Vector2(100.0, 0.0))
	nearer.attack = 0
	nearer.health = 5000
	line_sim.tick()
	var held_off_slot := soldier.target_id == kept_far and posmod(line_sim.tick_count, period) != posmod(soldier.id, period)
	var switched_on_slot := false
	var switched_early := false
	for _step in period:
		line_sim.tick()
		var due := posmod(line_sim.tick_count, period) == posmod(soldier.id, period)
		if soldier.target_id == nearer.id:
			if due:
				switched_on_slot = true
			else:
				switched_early = true
			break
	_check("a legal target is kept until that soldier's reassessment tick", held_off_slot and switched_on_slot and not switched_early and nearer.position.distance_to(soldier.position) > 70.0)

	var fresh := _form_battle(&"line", 1, Vector2(380.0, 240.0))
	var fresh_sim: BattleSimulation = fresh["sim"]
	var fresh_soldier: BattleUnit = fresh_sim.units[fresh["group"].member_ids[0]]
	var quarry := _add_statue(fresh_sim, fresh_soldier.position + Vector2(180.0, 0.0))
	quarry.attack = 0
	fresh_sim.tick()
	_check("a soldier with no target acquires one without waiting for reassessment", fresh_soldier.target_id == quarry.id and posmod(fresh_sim.tick_count, period) != posmod(fresh_soldier.id, period))

	var threat_battle := _form_battle(&"line", 1, Vector2(400.0, 520.0))
	var threat_sim: BattleSimulation = threat_battle["sim"]
	var threatened: BattleUnit = threat_sim.units[threat_battle["group"].member_ids[0]]
	var distant := _add_statue(threat_sim, threatened.position + Vector2(220.0, 0.0))
	distant.attack = 0
	distant.health = 5000
	_tick_for(threat_sim, 0.35)
	_advance_off_reassess(threat_sim, threatened)
	var close := _add_statue(threat_sim, threatened.position + Vector2(36.0, 0.0))
	close.attack = 0
	close.health = 5000
	threat_sim.tick()
	_check("a nearer enemy inside the threat radius is taken on a non-reassessment tick", threatened.target_id == close.id and posmod(threat_sim.tick_count, period) != posmod(threatened.id, period) and distant.alive)

	var dying := _form_battle(&"column", 1, Vector2(360.0, 640.0))
	var dying_sim: BattleSimulation = dying["sim"]
	var mourner: BattleUnit = dying_sim.units[dying["group"].member_ids[0]]
	var corpse := _add_statue(dying_sim, mourner.position + Vector2(48.0, 0.0))
	var spare := _add_statue(dying_sim, mourner.position + Vector2(200.0, 0.0))
	corpse.attack = 0
	spare.attack = 0
	corpse.health = 5000
	spare.health = 5000
	_tick_for(dying_sim, 0.3)
	_advance_off_reassess(dying_sim, mourner)
	corpse.health = 0
	corpse.alive = false
	dying_sim.tick()
	_check("a dead target is dropped on the tick it dies", mourner.target_id != corpse.id and mourner.target_id == spare.id and posmod(dying_sim.tick_count, period) != posmod(mourner.id, period))

	var phalanx := _form_battle(&"phalanx", 9, Vector2(440.0, 300.0))
	var phalanx_sim: BattleSimulation = phalanx["sim"]
	var phalanx_group: FormationGroup = phalanx["group"]
	var front := _member_of_rank(phalanx_sim, phalanx_group, 0)
	var rear := _member_of_rank(phalanx_sim, phalanx_group, 1)
	var melee := _add_statue(phalanx_sim, front.position + Vector2(36.0, 0.0))
	var flank := _add_statue(phalanx_sim, rear.position + Vector2(30.0, 160.0))
	melee.attack = 0
	flank.attack = 0
	melee.health = 5000
	flank.health = 5000
	_tick_for(phalanx_sim, 0.8)
	var rear_slot := phalanx_group.slot_position(rear.home_offset)
	_check("support still keeps a rear rank on its slot while the front fights", front.target_id == melee.id and rear.target_id != flank.id and rear.position.distance_to(rear_slot) < 24.0 and phalanx_group.formation.engage_ranks == 1)

	var counts := BattleSimulation.new(BattleSetup.ARENA)
	var strike := _strike()
	var foot := _unit(&"footman")
	var friends: Array[BattleUnit] = []
	for index in 4:
		friends.append(counts.add_unit(foot, strike, BattleUnit.Team.FRIENDLY, Vector2(240.0, 280.0 + float(index) * 36.0)))
	var first := counts.add_unit(_unit(&"slimebug"), strike, BattleUnit.Team.ENEMY, Vector2(520.0, 320.0))
	var second := counts.add_unit(_unit(&"slimebug"), strike, BattleUnit.Team.ENEMY, Vector2(520.0, 420.0))
	friends[0].target_id = first.id
	friends[1].target_id = first.id
	friends[2].target_id = second.id
	friends[3].target_id = first.id
	var on_first := counts._flexible_attackers(BattleUnit.Team.FRIENDLY, first.id, BattleUnit.NO_TARGET)
	var on_first_except := counts._flexible_attackers(BattleUnit.Team.FRIENDLY, first.id, friends[0].id)
	var on_second := counts._flexible_attackers(BattleUnit.Team.FRIENDLY, second.id, BattleUnit.NO_TARGET)
	counts._retarget(friends[0], second.id)
	var moved_first := counts._flexible_attackers(BattleUnit.Team.FRIENDLY, first.id, BattleUnit.NO_TARGET)
	var moved_second := counts._flexible_attackers(BattleUnit.Team.FRIENDLY, second.id, BattleUnit.NO_TARGET)
	counts._attacker_cache_tick = -1
	var rebuilt_first := counts._flexible_attackers(BattleUnit.Team.FRIENDLY, first.id, BattleUnit.NO_TARGET)
	var rebuilt_second := counts._flexible_attackers(BattleUnit.Team.FRIENDLY, second.id, BattleUnit.NO_TARGET)
	counts._release_attacker(friends[1])
	friends[1].alive = false
	var after_death := counts._flexible_attackers(BattleUnit.Team.FRIENDLY, first.id, BattleUnit.NO_TARGET)
	_check("flexible attacker counts match the soldiers' current targets", on_first == 3 and on_first_except == 2 and on_second == 1 and moved_first == 2 and moved_second == 2 and rebuilt_first == 2 and rebuilt_second == 2 and after_death == 1)

	var archers := _one_soldier(&"archer", _content.get_ability(&"shoot"), Vector2(460.0, 180.0))
	var archer_sim: BattleSimulation = archers["sim"]
	var archer: BattleUnit = archers["unit"]
	var marked := _add_statue(archer_sim, archer.position + Vector2(200.0, 0.0))
	marked.attack = 0
	marked.health = 5000
	_tick_for(archer_sim, 0.2)
	var settled := false
	for _step in 40:
		if archer.target_id == marked.id and archer.attack_motion_remaining <= 0.0 and posmod(archer_sim.tick_count + 1, period) != posmod(archer.id, period):
			settled = true
			break
		archer_sim.tick()
	var pressed := _add_statue(archer_sim, archer.position + Vector2(28.0, 0.0))
	pressed.attack = 0
	pressed.health = 5000
	var edge_before := archer.position.distance_to(pressed.position)
	archer_sim.tick()
	var responded := archer.target_id == pressed.id or archer.position.distance_to(pressed.position) > edge_before
	_check("a ranged soldier answers a contact threat without waiting to reassess", settled and responded and posmod(archer_sim.tick_count, period) != posmod(archer.id, period) and pressed.position.x > archer.position.x)


func _one_soldier(unit_id: StringName, ability: AbilityData, centre: Vector2) -> Dictionary:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var formation := _formation(&"line")
	var unit := sim.add_unit(_unit(unit_id), ability, BattleUnit.Team.FRIENDLY, centre)
	var group := sim.add_group(formation, Vector2.RIGHT, [unit.id])
	return {"sim": sim, "unit": unit, "group": group}


func _test_target_reacquisition() -> void:
	print("--- target reacquisition ---")
	var during := _one_soldier(&"hobgoblin", _strike(), Vector2(420.0, 400.0))
	var during_sim: BattleSimulation = during["sim"]
	var hob: BattleUnit = during["unit"]
	var front := _add_statue(during_sim, hob.position + Vector2(40.0, 0.0))
	front.attack = 0
	during_sim.tick()
	while front.health == 5000 and hob.attack_motion_remaining > 0.0 and during_sim.tick_count < 90:
		during_sim.tick()
	var planted: Vector2 = hob.position
	var swing_damage: int = front.health
	var upper := _add_statue(during_sim, hob.position + Vector2(8.0, 34.0))
	var lower := _add_statue(during_sim, hob.position + Vector2(8.0, -36.0))
	upper.attack = 0
	lower.attack = 0
	front.health = 0
	front.alive = false
	during_sim.tick()
	_check(
		"a committed melee swing drops a dead target and stays planted",
		hob.target_id == BattleUnit.NO_TARGET and hob.attack_motion_remaining > 0.0 and hob.position.distance_to(planted) < 0.5 and swing_damage == 5000 - 16 and is_equal_approx(hob.attack_cooldown, 1.5 / 1.1) and not front.alive,
		"target %d hold %.3f hp %d" % [hob.target_id, hob.attack_motion_remaining, swing_damage]
	)
	while hob.attack_motion_remaining > 0.0 and during_sim.tick_count < 200:
		during_sim.tick()
	_check(
		"the Hobgoblin acquires a diagonal enemy once the swing finishes",
		(hob.target_id == upper.id or hob.target_id == lower.id) and hob.target_id != front.id and upper.alive and lower.alive and hob.attack == 6
	)

	var after := _one_soldier(&"knight", _strike(), Vector2(480.0, 360.0))
	var after_sim: BattleSimulation = after["sim"]
	var knight: BattleUnit = after["unit"]
	var marked := _add_statue(after_sim, knight.position + Vector2(40.0, 0.0))
	marked.attack = 0
	after_sim.tick()
	var knight_at: Vector2 = knight.position
	while marked.health == 5000 and knight.attack_motion_remaining > 0.0 and after_sim.tick_count < 90:
		after_sim.tick()
	var stayed_planted := knight.position.distance_to(knight_at) < 0.5 and knight.attack_motion_remaining > 0.0
	var one_hit: int = marked.health
	while knight.attack_motion_remaining > 0.0 and after_sim.tick_count < 200:
		after_sim.tick()
	var beside := _add_statue(after_sim, knight.position + Vector2(8.0, 34.0))
	var other_side := _add_statue(after_sim, knight.position + Vector2(8.0, -36.0))
	beside.attack = 0
	other_side.attack = 0
	marked.health = 0
	marked.alive = false
	after_sim.tick()
	_check(
		"a Knight whose target dies just after the swing takes the next enemy",
		stayed_planted and one_hit == 5000 - 17 and knight.attack_motion_remaining == 0.0 and (knight.target_id == beside.id or knight.target_id == other_side.id) and knight.target_id != marked.id and is_equal_approx(knight.attack_cooldown, 1.5 / 1.35) and is_equal_approx(knight.attack_range, 18.0),
		"target %d hp %d" % [knight.target_id, one_hit]
	)

	var idle := _one_soldier(&"hobgoblin", _strike(), Vector2(360.0, 520.0))
	var idle_sim: BattleSimulation = idle["sim"]
	var idle_unit: BattleUnit = idle["unit"]
	var idle_group: FormationGroup = idle["group"]
	var only := _add_statue(idle_sim, idle_unit.position + Vector2(40.0, 0.0))
	only.attack = 0
	idle_sim.tick()
	only.health = 0
	only.alive = false
	while idle_unit.attack_motion_remaining > 0.0 and idle_sim.tick_count < 200:
		idle_sim.tick()
	var slot: Vector2 = idle_group.slot_position(idle_unit.home_offset)
	_check(
		"with nobody left the soldier returns to formation idle",
		idle_unit.target_id == BattleUnit.NO_TARGET and idle_unit.target_id != only.id and idle_unit.facing.dot(Vector2.RIGHT) > 0.99 and idle_unit.position.distance_to(slot) < 12.0
	)

	var ranged := _one_soldier(&"archer", _content.get_ability(&"shoot"), Vector2(300.0, 300.0))
	var ranged_sim: BattleSimulation = ranged["sim"]
	var archer: BattleUnit = ranged["unit"]
	var near_shot := _add_statue(ranged_sim, archer.position + Vector2(200.0, 0.0))
	var far_shot := _add_statue(ranged_sim, archer.position + Vector2(340.0, 0.0))
	near_shot.attack = 0
	far_shot.attack = 0
	ranged_sim.tick()
	var aim: Vector2 = archer.position
	near_shot.health = 0
	near_shot.alive = false
	ranged_sim.tick()
	var held_shot := archer.attack_motion_remaining > 0.0 and archer.target_id == BattleUnit.NO_TARGET and archer.position.distance_to(aim) < 0.5
	while archer.attack_motion_remaining > 0.0 and ranged_sim.tick_count < 80:
		ranged_sim.tick()
	_check(
		"a ranged soldier finishes the shot, then acquires the next target in lane",
		held_shot and archer.target_id == far_shot.id and archer.target_id != near_shot.id and not near_shot.alive and is_equal_approx(archer.attack_range, 250.0) and is_equal_approx(archer.preferred_distance, 180.0),
		"target %d hold %s" % [archer.target_id, held_shot]
	)

	var spears := _one_soldier(&"warden", _content.get_ability(&"brace"), Vector2(640.0, 240.0))
	var spear_sim: BattleSimulation = spears["sim"]
	var warden: BattleUnit = spears["unit"]
	var spear_near := _add_statue(spear_sim, warden.position + Vector2(80.0, 0.0))
	var spear_far := _add_statue(spear_sim, warden.position + Vector2(200.0, 0.0))
	var spear_flank := _add_statue(spear_sim, warden.position + Vector2(0.0, 140.0))
	spear_near.attack = 0
	spear_far.attack = 0
	spear_flank.attack = 0
	_tick_for(spear_sim, 0.25)
	var warden_keeps := warden.target_id == spear_near.id and warden.target_id != spear_far.id and warden.target_id != spear_flank.id
	spear_near.health = 0
	spear_near.alive = false
	spear_sim.tick()
	var swords := _one_soldier(&"footman", _strike(), Vector2(640.0, 480.0))
	var sword_sim: BattleSimulation = swords["sim"]
	var footman: BattleUnit = swords["unit"]
	var sword_lane := _add_statue(sword_sim, footman.position + Vector2(50.0, 0.0))
	var sword_flank := _add_statue(sword_sim, footman.position + Vector2(0.0, 80.0))
	sword_lane.attack = 0
	sword_flank.attack = 0
	_tick_for(sword_sim, 0.2)
	_check(
		"Warden target priority stays on the nearer lane enemy",
		warden_keeps and warden.target_id == spear_far.id and warden.target_id != spear_flank.id and is_equal_approx(warden.attack_range, 36.0) and warden.attack == 9 and warden.defense == 8 and footman.target_id == sword_lane.id and footman.target_id != sword_flank.id and is_equal_approx(footman.attack_range, 18.0),
		"warden %d footman %d" % [warden.target_id, footman.target_id]
	)


func _test_hit_feedback() -> void:
	print("--- hit feedback ---")
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var hob := sim.add_unit(_unit(&"hobgoblin"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(300.0, 300.0))
	var archer := sim.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(280.0, 460.0))
	var first := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(460.0, 300.0))
	var second := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(520.0, 460.0))
	var melee_damage := BattleSimulation.calculate_damage(hob, first)
	var ranged_damage := BattleSimulation.calculate_damage(archer, second)
	var first_view := UnitView.new()
	var second_view := UnitView.new()
	var plain_view := UnitView.new()
	root.add_child(first_view)
	root.add_child(second_view)
	root.add_child(plain_view)
	first_view.setup(first)
	second_view.setup(second)
	var plain := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(180.0, 180.0))
	plain_view.setup(plain)
	var views := {}
	views[first.id] = first_view
	views[second.id] = second_view
	sim.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, _impact: int) -> void:
		var shown: UnitView = views[unit_id]
		shown.play_hit(amount, false, _impact)
	)
	var first_health := first.health
	var second_health := second.health
	var first_at: Vector2 = first.position
	var hob_speed := hob.move_speed
	var hob_cooldown := hob.attack_cooldown
	sim.inflict_damage(first, melee_damage)
	sim.inflict_damage(second, ranged_damage)
	var first_floater := first_view.get_node("DamageFloater") as DamageFloater
	var second_floater := second_view.get_node("DamageFloater") as DamageFloater
	_check(
		"damage numbers show the amount actually applied, one per soldier",
		melee_damage == 13 and ranged_damage == 6 and first.health == first_health - 13 and second.health == second_health - 6 and first_view.shown_damage() == PackedStringArray(["13"]) and second_view.shown_damage() == PackedStringArray(["6"]) and first_floater.critical_flags().size() == 1 and not true in first_floater.critical_flags() and not true in second_floater.critical_flags() and first.position == first_at and is_equal_approx(hob.move_speed, hob_speed) and is_equal_approx(hob.attack_cooldown, hob_cooldown) and first_floater.global_position.y < first_view.global_position.y - 8.0 and second_floater.global_position.distance_to(first_floater.global_position) > 40.0 and first_floater.position.y < 0.0 and DamageFloater.FONT_SIZE <= 18 and DamageFloater.RISE <= 28.0 and DamageFloater.CRITICAL_FONT_SIZE > DamageFloater.FONT_SIZE and DamageFloater.CRITICAL_RISE > DamageFloater.RISE and absf(DamageFloater.NUMBER_COLOR.r - DamageFloater.NUMBER_COLOR.g) < 0.05 and DamageFloater.CRITICAL_COLOR.r > 0.95 and DamageFloater.CRITICAL_COLOR.g > 0.7 and DamageFloater.CRITICAL_COLOR.b < 0.4,
		"melee %d ranged %d" % [melee_damage, ranged_damage]
	)
	var knight_sprite := first_view.get_node("UnitSprite") as UnitBattleSprite
	var family_colour := knight_sprite.material == null and knight_sprite.modulate == Color(1, 1, 1, 1)
	var family_views: Array[UnitView] = []
	for family_id in [&"slimebug", &"scumbucket", &"hobgoblin"]:
		var family_unit := sim.add_unit(_unit(family_id), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0))
		var family_view := UnitView.new()
		root.add_child(family_view)
		family_view.setup(family_unit)
		family_views.append(family_view)
		var family_sprite := family_view.get_node("UnitSprite") as UnitBattleSprite
		family_colour = family_colour and family_sprite.material == null and family_sprite.modulate == Color(1, 1, 1, 1)
	var struck_view := family_views[2]
	var struck_sprite := struck_view.get_node("UnitSprite") as UnitBattleSprite
	var shadow := struck_view.get_node("Shadow") as Polygon2D
	var shadow_at := shadow.position
	var planted_y := struck_sprite.position.y
	var idle_frame := struck_sprite.frame
	struck_view.set_recoil_direction(Vector2.RIGHT)
	struck_view.play_hit(2)
	var idle_jolt := struck_sprite.animation == &"idle" and struck_sprite.frame == idle_frame and is_equal_approx(struck_sprite.position.x, UnitView.JOLT_DISTANCE) and is_equal_approx(struck_sprite.position.y, planted_y) and shadow.position == shadow_at and struck_sprite.material == null and struck_sprite.modulate == Color(1, 1, 1, 1)
	struck_view.play_hit(3)
	var no_stack := struck_sprite.position.x <= UnitView.JOLT_DISTANCE + 0.01 and struck_sprite.position.x > 3.0
	struck_view._process(0.12)
	var settled := is_equal_approx(struck_sprite.position.x, 0.0) and is_equal_approx(struck_sprite.position.y, planted_y) and shadow.position == shadow_at and struck_view.jolt_offset() == Vector2.ZERO and struck_sprite.animation == &"idle"
	var hob_body: BattleUnit = sim.units[sim.units.size() - 1]
	hob_body.position += Vector2(8.0, 0.0)
	struck_sprite.sync(hob_body, 0.1)
	var walk_frame := struck_sprite.frame
	struck_view.set_recoil_direction(Vector2.LEFT)
	struck_view.play_hit(1)
	var walking := struck_sprite.animation == &"walk" and struck_sprite.frame == walk_frame and struck_sprite.position.x < -3.0 and shadow.position == shadow_at and hob_body.position.x > 200.0
	struck_view.play_attack()
	struck_sprite.frame = 4
	struck_view.set_recoil_direction(Vector2.RIGHT)
	struck_view.play_hit(2)
	var attacking := struck_sprite.animation == &"attack" and struck_sprite.frame == 4 and struck_sprite.position.x > 3.0 and shadow.position == shadow_at
	struck_view._process(0.15)
	var home_again := is_equal_approx(struck_sprite.position.x, 0.0) and struck_sprite.animation == &"attack" and shadow.position == shadow_at
	struck_view.play_hit(9, true)
	var struck_floater := struck_view.get_node("DamageFloater") as DamageFloater
	var critical := home_again and is_equal_approx(struck_sprite.position.x, UnitView.JOLT_DISTANCE) and true in struck_floater.critical_flags() and "9" in struck_view.shown_damage() and "2" in struck_view.shown_damage() and struck_sprite.animation == &"attack" and struck_sprite.modulate == Color(1, 1, 1, 1) and first.alive
	_check(
		"a hit jolts the sprite without darkening it or leaving it displaced",
		family_colour and idle_jolt and no_stack and settled and walking and attacking and critical and is_equal_approx(UnitView.JOLT_DISTANCE, 4.0) and is_equal_approx(UnitView.JOLT_DURATION, 0.12) and shadow.position == shadow_at and hob_body.health == hob_body.max_health
	)
	plain_view.set_recoil_direction(Vector2.RIGHT)
	plain_view.play_hit(4)
	var plain_on := is_equal_approx(plain_view.jolt_offset().x, UnitView.JOLT_DISTANCE) and plain_view.get_node_or_null("UnitSprite") == null and plain_view.shown_damage() == PackedStringArray(["4"]) and plain.position == Vector2(180.0, 180.0)
	plain_view._process(0.15)
	var plain_settled := plain_view.jolt_offset() == Vector2.ZERO
	plain_view.play_hit(4)
	plain_view.play_hit(8)
	_check(
		"a placeholder soldier jolts and stacks its own numbers",
		plain_on and plain_settled and is_equal_approx(plain_view.jolt_offset().x, UnitView.JOLT_DISTANCE) and "4" in plain_view.shown_damage() and "8" in plain_view.shown_damage() and plain.health == plain.max_health and plain.position == Vector2(180.0, 180.0)
	)
	first_floater._process(1.0)
	_check("finished damage numbers are released", first_view.shown_damage().is_empty())
	first_view.queue_free()
	second_view.queue_free()
	plain_view.queue_free()
	for family_view in family_views:
		family_view.queue_free()


func _knock_jump(target: UnitData) -> float:
	var charge := BattleSimulation.new(BattleSetup.ARENA)
	charge.add_unit(_unit(&"warden"), _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var struck := charge.add_unit(target, _strike(), BattleUnit.Team.ENEMY, Vector2(720.0, 400.0))
	struck.attack = 0
	struck.move_speed = 0.0
	struck.health = 200
	for knock_charge_step in 900:
		var knock_at := struck.position
		charge.tick()
		if struck.health < 200:
			return struck.position.x - knock_at.x
	return -1.0


func _test_knockback() -> void:
	print("--- knockback ---")
	var brace: AbilityData = _content.get_ability(&"brace")
	var strike: AbilityData = _strike()
	var shipped := {
		&"footman": [UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.ARMOURED],
		&"archer": [UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.ARMOURED],
		&"knight": [UnitData.SizeClass.LARGE, UnitData.ArmourClass.ARMOURED],
		&"ravager": [UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED],
		&"warden": [UnitData.SizeClass.LARGE, UnitData.ArmourClass.ARMOURED],
		&"slimebug": [UnitData.SizeClass.SMALL, UnitData.ArmourClass.UNARMOURED],
		&"scumbucket": [UnitData.SizeClass.SMALL, UnitData.ArmourClass.UNARMOURED],
		&"hobgoblin": [UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED],
		&"chieftain": [UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED],
		&"business_gobber": [UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED],
		&"slave": [UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED],
		&"scumqueen": [UnitData.SizeClass.HUGE, UnitData.ArmourClass.UNARMOURED],
	}
	var classes_match := true
	for shipped_name in shipped:
		var shipped_unit := _unit(shipped_name)
		var shipped_row: Array = shipped[shipped_name]
		if shipped_unit == null or shipped_unit.size_class != shipped_row[0] or shipped_unit.armour_class != shipped_row[1]:
			classes_match = false
	var small := _unit(&"knight").duplicate() as UnitData
	small.size_class = UnitData.SizeClass.SMALL
	small.armour_class = UnitData.ArmourClass.UNARMOURED
	var medium := _unit(&"knight").duplicate() as UnitData
	medium.size_class = UnitData.SizeClass.MEDIUM
	medium.armour_class = UnitData.ArmourClass.UNARMOURED
	var large := _unit(&"knight").duplicate() as UnitData
	large.size_class = UnitData.SizeClass.LARGE
	large.armour_class = UnitData.ArmourClass.UNARMOURED
	var huge := _unit(&"knight").duplicate() as UnitData
	huge.size_class = UnitData.SizeClass.HUGE
	huge.armour_class = UnitData.ArmourClass.UNARMOURED
	var colossal := _unit(&"knight").duplicate() as UnitData
	colossal.size_class = UnitData.SizeClass.COLOSSAL
	colossal.armour_class = UnitData.ArmourClass.UNARMOURED
	var plated := _unit(&"knight").duplicate() as UnitData
	plated.size_class = UnitData.SizeClass.MEDIUM
	plated.armour_class = UnitData.ArmourClass.ARMOURED
	var plated_small := _unit(&"knight").duplicate() as UnitData
	plated_small.size_class = UnitData.SizeClass.SMALL
	plated_small.armour_class = UnitData.ArmourClass.ARMOURED
	var sample := BattleSimulation.new(BattleSetup.ARENA)
	var small_body := sample.add_unit(small, strike, BattleUnit.Team.ENEMY, Vector2(200.0, 200.0))
	var medium_body := sample.add_unit(medium, strike, BattleUnit.Team.ENEMY, Vector2(200.0, 260.0))
	var large_body := sample.add_unit(large, strike, BattleUnit.Team.ENEMY, Vector2(200.0, 320.0))
	var huge_body := sample.add_unit(huge, strike, BattleUnit.Team.ENEMY, Vector2(200.0, 380.0))
	var colossal_body := sample.add_unit(colossal, strike, BattleUnit.Team.ENEMY, Vector2(200.0, 440.0))
	var plated_body := sample.add_unit(plated, strike, BattleUnit.Team.ENEMY, Vector2(200.0, 500.0))
	var plated_small_body := sample.add_unit(plated_small, strike, BattleUnit.Team.ENEMY, Vector2(200.0, 560.0))
	var small_distance := Knockback.distance(40.0, small_body)
	var medium_distance := Knockback.distance(40.0, medium_body)
	var large_distance := Knockback.distance(40.0, large_body)
	var huge_distance := Knockback.distance(40.0, huge_body)
	var colossal_distance := Knockback.distance(40.0, colossal_body)
	var plated_distance := Knockback.distance(40.0, plated_body)
	var plated_small_distance := Knockback.distance(40.0, plated_small_body)
	_check(
		"shipped units keep their size and armour, and those classes scale a knockback",
		classes_match and _unit(&"knight").size_class == UnitData.SizeClass.LARGE and _unit(&"knight").armour_class == UnitData.ArmourClass.ARMOURED and is_equal_approx(small_distance, 50.0) and is_equal_approx(medium_distance, 40.0) and is_equal_approx(large_distance, 30.0) and is_equal_approx(huge_distance, 20.0) and is_equal_approx(colossal_distance, 10.0) and small_distance > medium_distance and medium_distance > large_distance and large_distance > huge_distance and huge_distance > colossal_distance and is_equal_approx(plated_distance, 30.0) and plated_distance < medium_distance and is_equal_approx(plated_small_distance, 37.5) and plated_small_distance < small_distance and Knockback.distance(0.0, medium_body) == 0.0 and Knockback.distance(40.0, null) == 0.0 and is_equal_approx(Knockback.distance(35.0, medium_body), 35.0) and is_equal_approx(Knockback.distance(35.0, sample.add_unit(_unit(&"knight"), strike, BattleUnit.Team.ENEMY, Vector2(80.0, 80.0))), 19.6875) and brace.charge_knockback == 35.0 and strike.charge_knockback == 0.0,
		"small %.1f plate %.1f" % [small_distance, plated_distance]
	)
	var small_jump := _knock_jump(small)
	var plated_jump := _knock_jump(plated)
	var blocked := BattleSimulation.new(BattleSetup.ARENA)
	var blocked_mover := blocked.add_unit(_unit(&"knight"), strike, BattleUnit.Team.ENEMY, Vector2(700.0, 300.0))
	var blocked_stop := blocked.add_unit(_unit(&"knight"), strike, BattleUnit.Team.ENEMY, Vector2(733.0, 300.0))
	blocked_mover.move_speed = 0.0
	blocked_stop.move_speed = 0.0
	var blocked_slide := blocked.displace_unit(blocked_mover, Vector2.RIGHT, 100.0)
	var blocked_clear := blocked_mover.position.distance_to(blocked_stop.position) >= blocked_mover.radius + blocked_stop.radius - 0.2 and blocked_mover.position.x <= blocked_stop.position.x
	var walled := BattleSimulation.new(BattleSetup.ARENA)
	var walled_knight := walled.add_unit(_unit(&"knight"), strike, BattleUnit.Team.ENEMY, Vector2(1338.0, 500.0))
	walled_knight.move_speed = 0.0
	var walled_slide := walled.displace_unit(walled_knight, Vector2.RIGHT, 100.0)
	var dead := BattleSimulation.new(BattleSetup.ARENA)
	var dead_knight := dead.add_unit(_unit(&"knight"), strike, BattleUnit.Team.ENEMY, Vector2(400.0, 400.0))
	dead_knight.alive = false
	var dead_slide := dead.displace_unit(dead_knight, Vector2.RIGHT, 40.0)
	var melee := BattleSimulation.new(BattleSetup.ARENA)
	var foot := melee.add_unit(_unit(&"footman"), strike, BattleUnit.Team.FRIENDLY, Vector2(400.0, 200.0))
	var foe := melee.add_unit(_unit(&"knight"), strike, BattleUnit.Team.ENEMY, Vector2(440.0, 200.0))
	foot.move_speed = 0.0
	foe.attack = 0
	foe.move_speed = 0.0
	foe.health = 200
	var plain_shift := -1.0
	for plain_knock_step in 400:
		var plain_at := foe.position
		var plain_health := foe.health
		melee.tick()
		if foe.health < plain_health:
			plain_shift = foe.position.distance_to(plain_at)
			break
	_check(
		"a charge uses the scaled shove, and a thrust or a blocked slide does not pass a body",
		small_jump > 42.0 and small_jump < 46.0 and plated_jump > 25.0 and plated_jump < 28.0 and blocked_slide > 4.0 and blocked_slide < 8.0 and blocked_clear and walled_slide > 0.0 and walled_slide <= 8.2 and walled_knight.position.x <= 1346.05 and dead_slide == 0.0 and plain_shift >= 0.0 and plain_shift < 1.0,
		"small %.1f plate %.1f block %.1f wall %.1f thrust %.2f" % [small_jump, plated_jump, blocked_slide, walled_slide, plain_shift]
	)


func _test_charge_path() -> void:
	print("--- charge path ---")
	var enemy_run := _path_run([&"footman"], [BattleUnit.Team.ENEMY], [Vector2(520.0, 400.0)])
	var enemy_body: Dictionary = enemy_run["bodies"][0]
	_check(
		"an enemy in the charge path is shoved aside once, and takes no damage",
		enemy_body["health"] == 400 and absf(float(enemy_body["big"]) - 26.25) < 0.6 and int(enemy_body["steps"]) >= 8 and float(enemy_body["peak"]) < 12.0 and float(enemy_body["later"]) <= 3.6 and int(enemy_run["hits"]) == 1 and enemy_run["worst"] > -1.0,
		"big %.2f steps %d peak %.2f later %.2f hp %d worst %.2f" % [enemy_body["big"], enemy_body["steps"], enemy_body["peak"], enemy_body["later"], enemy_body["health"], enemy_run["worst"]]
	)
	var friendly_run := _path_run([&"footman"], [BattleUnit.Team.FRIENDLY], [Vector2(520.0, 400.0)])
	var friendly_body: Dictionary = friendly_run["bodies"][0]
	_check(
		"a friendly in the charge path is shoved aside once, and takes no damage",
		friendly_body["health"] == 400 and absf(float(friendly_body["big"]) - 26.25) < 0.6 and int(friendly_body["steps"]) >= 8 and float(friendly_body["peak"]) < 12.0 and float(friendly_body["later"]) <= 3.6 and friendly_run["worst"] > -1.0,
		"big %.2f steps %d peak %.2f later %.2f hp %d worst %.2f" % [friendly_body["big"], friendly_body["steps"], friendly_body["peak"], friendly_body["later"], friendly_body["health"], friendly_run["worst"]]
	)
	var small := _unit(&"footman").duplicate() as UnitData
	small.size_class = UnitData.SizeClass.SMALL
	small.armour_class = UnitData.ArmourClass.UNARMOURED
	var plated := _unit(&"footman").duplicate() as UnitData
	plated.size_class = UnitData.SizeClass.MEDIUM
	plated.armour_class = UnitData.ArmourClass.ARMOURED
	var heavy := _unit(&"footman").duplicate() as UnitData
	heavy.size_class = UnitData.SizeClass.LARGE
	heavy.armour_class = UnitData.ArmourClass.ARMOURED
	var mixed := _path_run_data([small, plated, heavy], [BattleUnit.Team.ENEMY, BattleUnit.Team.FRIENDLY, BattleUnit.Team.ENEMY], [Vector2(460.0, 400.0), Vector2(680.0, 400.0), Vector2(900.0, 400.0)])
	var small_body: Dictionary = mixed["bodies"][0]
	var plated_body: Dictionary = mixed["bodies"][1]
	var heavy_body: Dictionary = mixed["bodies"][2]
	_check(
		"bodies along the charge take one shove scaled by size and armour",
		absf(float(small_body["big"]) - 43.75) < 0.6 and absf(float(plated_body["big"]) - 26.25) < 0.6 and absf(float(heavy_body["big"]) - 19.6875) < 0.6 and float(small_body["big"]) > float(plated_body["big"]) and float(plated_body["big"]) > float(heavy_body["big"]) and int(small_body["steps"]) >= 8 and int(plated_body["steps"]) >= 8 and int(heavy_body["steps"]) >= 8 and float(small_body["later"]) <= 3.6 and float(plated_body["later"]) <= 3.6 and float(heavy_body["later"]) <= 3.6 and int(small_body["health"]) == 400 and int(plated_body["health"]) == 400 and int(heavy_body["health"]) == 400 and mixed["worst"] > -1.0,
		"small %.2f plate %.2f heavy %.2f later %.2f %.2f %.2f" % [small_body["big"], plated_body["big"], heavy_body["big"], small_body["later"], plated_body["later"], heavy_body["later"]]
	)
	var crowd := BattleSimulation.new(BattleSetup.ARENA)
	var crowd_rider := crowd.add_unit(_unit(&"warden"), _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(160.0, 400.0))
	var crowd_mark := crowd.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1100.0, 400.0))
	var crowd_middle := crowd.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(560.0, 400.0))
	var crowd_high := crowd.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(560.0, 360.0))
	var crowd_low := crowd.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(560.0, 440.0))
	for crowd_body in [crowd_mark, crowd_middle, crowd_high, crowd_low]:
		crowd_body.attack = 0
		crowd_body.move_speed = 0.0
		crowd_body.health = 400
	crowd_rider.target_id = crowd_mark.id
	var crowd_start := crowd_middle.position
	var crowd_big := 0.0
	var crowd_worst := INF
	var crowd_seen := false
	var crowd_after := 0
	for crowd_step in 700:
		var crowd_at := crowd_middle.position
		crowd.tick()
		var crowd_delta := crowd_middle.position.distance_to(crowd_at)
		crowd_big = maxf(crowd_big, crowd_delta)
		crowd_worst = minf(crowd_worst, _path_gap(crowd))
		if crowd_seen:
			crowd_after += 1
			if crowd_after > 40:
				break
		elif crowd_delta > 4.0:
			crowd_seen = true
	_check(
		"a crowded path shove stops on the neighbouring bodies",
		crowd_middle.shove_moved > 8.0 and crowd_middle.shove_moved < 16.0 and crowd_big < 8.0 and crowd_middle.health == 400 and crowd_middle.position.distance_to(crowd_high.position) >= 27.5 and crowd_middle.position.distance_to(crowd_low.position) >= 27.5 and crowd_worst > -1.0 and crowd_middle.position.distance_to(crowd_start) < 30.0,
		"shove %.2f peak %.2f moved %.2f worst %.2f" % [crowd_middle.shove_moved, crowd_big, crowd_middle.position.distance_to(crowd_start), crowd_worst]
	)
	var walled := _path_run([&"footman"], [BattleUnit.Team.ENEMY], [Vector2(520.0, 30.0)], Vector2(160.0, 30.0), Vector2(1100.0, 30.0))
	var walled_body: Dictionary = walled["bodies"][0]
	var walled_unit: BattleUnit = walled_body["unit"]
	_check(
		"a path shove near the battlefield edge uses the open side",
		walled_unit.position.y > 30.0 and walled_unit.position.y >= BattleSetup.ARENA.position.y + walled_unit.radius - 0.05 and absf(float(walled_body["big"]) - 26.25) < 0.6 and int(walled_body["steps"]) >= 8 and int(walled_body["health"]) == 400 and walled["worst"] > -1.0,
		"big %.2f y %.1f worst %.2f" % [walled_body["big"], walled_unit.position.y, walled["worst"]]
	)
	var struck := _path_run([&"footman"], [BattleUnit.Team.ENEMY], [Vector2(520.0, 400.0)])
	var struck_body: Dictionary = struck["bodies"][0]
	_check(
		"the lance target keeps its own hit and knockback",
		int(struck["primary_damage"]) == 31 and float(struck["primary_jump"]) > 18.0 and float(struck["primary_jump"]) < 22.0 and int(struck_body["health"]) == 400 and absf(float(struck_body["big"]) - 26.25) < 0.6 and int(struck_body["steps"]) >= 8,
		"damage %d jump %.2f path %.2f" % [struck["primary_damage"], struck["primary_jump"], struck_body["big"]]
	)
	var thrust := BattleSimulation.new(BattleSetup.ARENA)
	var thrust_rider := thrust.add_unit(_unit(&"warden"), _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	var thrust_mark := thrust.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(270.0, 400.0))
	var thrust_bystander := thrust.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(460.0, 400.0))
	thrust_mark.attack = 0
	thrust_mark.move_speed = 0.0
	thrust_mark.health = 400
	thrust_bystander.attack = 0
	thrust_bystander.move_speed = 0.0
	thrust_bystander.health = 400
	thrust_rider.target_id = thrust_mark.id
	var thrust_at := thrust_bystander.position
	for thrust_step in 180:
		thrust.tick()
	_check(
		"an ordinary thrust does not shove units off the charge path",
		thrust_bystander.position.distance_to(thrust_at) < 1.5 and thrust_bystander.health == 400 and thrust_rider.charge_path_ids.is_empty() and thrust_mark.health < 400,
		"moved %.2f hp %d path %d" % [thrust_bystander.position.distance_to(thrust_at), thrust_bystander.health, thrust_rider.charge_path_ids.size()]
	)
	_test_displacement_motion()
	_test_mounted_passage()


func _plant(sim: BattleSimulation, id: StringName, team: BattleUnit.Team, at: Vector2) -> BattleUnit:
	var body := sim.add_unit(_unit(id), _strike(), team, at)
	body.attack = 0
	body.move_speed = 0.0
	body.health = 400
	return body


func _test_displacement_motion() -> void:
	var slide := BattleSimulation.new(BattleSetup.ARENA)
	var mover := slide.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 400.0))
	_plant(slide, &"footman", BattleUnit.Team.FRIENDLY, Vector2(1200.0, 700.0))
	mover.attack = 0
	mover.move_speed = 0.0
	mover.health = 400
	var hurt_box := {"n": 0}
	slide.unit_damaged.connect(func(_unit_id: int, _amount: int, _attacker_id: int, _impact: int) -> void:
		hurt_box["n"] = int(hurt_box["n"]) + 1
	)
	var started := slide.begin_displacement(mover, Vector2.DOWN, 35.0)
	var refused := slide.begin_displacement(mover, Vector2.UP, 80.0)
	var slices: Array[float] = []
	var inside := true
	for _slide_tick in 40:
		var before := mover.shove_moved
		slide.tick()
		slices.append(mover.shove_moved - before)
		if mover.position.y < BattleSetup.ARENA.position.y + mover.radius - 0.05 or mover.position.y > BattleSetup.ARENA.end.y - mover.radius + 0.05:
			inside = false
		if not mover.shove_active:
			break
	var opening := float(slices[0]) if slices.size() > 0 else 0.0
	var closing := float(slices[slices.size() - 1]) if slices.size() > 0 else 0.0
	var peak := 0.0
	for slice in slices:
		peak = maxf(peak, float(slice))
	_check(
		"a displacement slides across several ticks and eases out to its distance",
		started and not refused and not mover.shove_active and slices.size() >= 10 and slices.size() <= 20 and opening > closing and opening > 2.0 and peak < 14.0 and absf(mover.shove_moved - 35.0) < 0.15 and mover.health == 400 and int(hurt_box["n"]) == 0 and inside and mover.shove_direction.y > 0.0,
		"steps %d open %.2f close %.2f moved %.2f" % [slices.size(), opening, closing, mover.shove_moved]
	)
	var wall := BattleSimulation.new(BattleSetup.ARENA)
	var boxed := wall.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 30.0))
	_plant(wall, &"footman", BattleUnit.Team.FRIENDLY, Vector2(1200.0, 700.0))
	boxed.attack = 0
	boxed.move_speed = 0.0
	boxed.health = 400
	var wall_room := 30.0 - (BattleSetup.ARENA.position.y + boxed.radius)
	wall.begin_displacement(boxed, Vector2.UP, 80.0)
	var wall_inside := true
	var wall_ticks := 0
	for _wall_tick in 40:
		wall.tick()
		wall_ticks += 1
		if boxed.position.y < BattleSetup.ARENA.position.y + boxed.radius - 0.05:
			wall_inside = false
		if not boxed.shove_active:
			break
	_check(
		"a displacement stops at the battlefield edge while it is still moving",
		wall_inside and wall_ticks >= 2 and wall_ticks < 10 and is_equal_approx(boxed.shove_moved, wall_room) and boxed.position.y >= BattleSetup.ARENA.position.y + boxed.radius - 0.05 and boxed.health == 400,
		"ticks %d moved %.2f room %.2f y %.2f" % [wall_ticks, boxed.shove_moved, wall_room, boxed.position.y]
	)
	var crowd_slide := BattleSimulation.new(BattleSetup.ARENA)
	_plant(crowd_slide, &"footman", BattleUnit.Team.FRIENDLY, Vector2(1200.0, 700.0))
	var pushed := crowd_slide.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 400.0))
	var neighbour := crowd_slide.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 360.0))
	pushed.attack = 0
	pushed.move_speed = 0.0
	pushed.health = 400
	neighbour.attack = 0
	neighbour.move_speed = 0.0
	neighbour.health = 400
	neighbour.attack_motion_remaining = 10.0
	var neighbour_room := 40.0 - pushed.radius - neighbour.radius
	crowd_slide.begin_displacement(pushed, Vector2.UP, 40.0)
	var crowd_gap := INF
	for _crowd_tick in 40:
		crowd_slide.tick()
		crowd_gap = minf(crowd_gap, pushed.position.distance_to(neighbour.position) - pushed.radius - neighbour.radius)
		if not pushed.shove_active:
			break
	_check(
		"a displacement stops against another body instead of passing through it",
		pushed.shove_moved > 8.0 and pushed.shove_moved < 20.0 and crowd_gap > -0.5 and pushed.health == 400 and neighbour.health == 400 and not neighbour.shove_active and not pushed.shove_active,
		"moved %.2f room %.2f gap %.2f" % [pushed.shove_moved, neighbour_room, crowd_gap]
	)
	var resume := BattleSimulation.new(BattleSetup.ARENA)
	var walker := resume.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	var mark := resume.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(900.0, 400.0))
	walker.attack = 0
	walker.move_speed = 48.0
	walker.health = 400
	mark.attack = 0
	mark.move_speed = 0.0
	mark.health = 400
	walker.target_id = mark.id
	resume.begin_displacement(walker, Vector2.DOWN, 24.0)
	var held_x := true
	for _hold_tick in 40:
		var x_at := walker.position.x
		resume.tick()
		if absf(walker.position.x - x_at) > 0.5:
			held_x = false
		if not walker.shove_active:
			break
	var rested := walker.position
	for _walk_tick in 20:
		resume.tick()
	_check(
		"a unit holds still along its walk, then moves again after the displacement",
		held_x and absf(walker.shove_moved - 24.0) < 0.15 and not walker.shove_active and walker.position.x > rested.x + 5.0 and walker.health == 400,
		"held %s shove %.2f walked %.2f" % [held_x, walker.shove_moved, walker.position.x - rested.x]
	)
	var view := UnitView.new()
	root.add_child(view)
	view.setup(mover)
	view.play_shove_reaction(Vector2.DOWN)
	var sprite := view.get_node_or_null("UnitSprite") as UnitBattleSprite
	_check(
		"a shove reaction adds no damage number, and a unit without a hit clip does not invent one",
		sprite == null and view.shown_damage().is_empty()
	)
	var knight_view := UnitView.new()
	root.add_child(knight_view)
	knight_view.setup(mark)
	knight_view.play_shove_reaction(Vector2.LEFT)
	var knight_sprite := knight_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"a shove reaction plays the knight hit clip without a damage number",
		knight_sprite.animation == &"hit" and knight_sprite.frame == 0 and knight_sprite.is_hit_reacting() and knight_view.shown_damage().is_empty() and mark.health == 400
	)
	var impact := BattleSimulation.new(BattleSetup.ARENA)
	var impact_rider := impact.add_unit(_unit(&"warden"), _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(160.0, 400.0))
	var impact_mark := impact.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1100.0, 400.0))
	var gobber := impact.add_unit(_unit(&"business_gobber"), _strike(), BattleUnit.Team.ENEMY, Vector2(520.0, 400.0))
	impact_mark.attack = 0
	impact_mark.move_speed = 0.0
	impact_mark.health = 400
	gobber.attack = 0
	gobber.move_speed = 0.0
	gobber.health = 400
	impact_rider.target_id = impact_mark.id
	var gobber_view := UnitView.new()
	root.add_child(gobber_view)
	gobber_view.setup(gobber)
	var gobber_sprite := gobber_view.get_node("UnitSprite") as UnitBattleSprite
	gobber_sprite.play_strike(&"attack")
	var seen := {"n": 0, "moved": -1.0, "frame": -1}
	impact.unit_shoved.connect(func(unit_id: int, direction: Vector2) -> void:
		if unit_id != gobber.id:
			return
		seen["n"] = int(seen["n"]) + 1
		seen["moved"] = gobber.shove_moved
		gobber_view.play_shove_reaction(direction)
		seen["frame"] = gobber_sprite.frame
	)
	for _impact_tick in 900:
		impact.tick()
		if int(seen["n"]) > 0:
			break
	var slid := gobber.shove_moved
	gobber.position += Vector2(12.0, 0.0)
	gobber_sprite.sync(gobber, BattleSimulation.TICK_SECONDS)
	var held_frame := gobber_sprite.frame
	for _again in 8:
		impact.tick()
	_check(
		"the shove starts her impact drawing before she slides, and the hit clip is not restarted",
		int(seen["n"]) == 1 and is_zero_approx(float(seen["moved"])) and int(seen["frame"]) == 3 and slid > 0.0 and gobber_sprite.animation == &"hit" and gobber_sprite.is_hit_reacting() and gobber_sprite.frame == held_frame and gobber_view.shown_damage().is_empty() and gobber.health == 400,
		"n %d at %.2f frame %d slid %.2f anim %s" % [seen["n"], seen["moved"], seen["frame"], slid, gobber_sprite.animation]
	)


func _path_run(ids: Array, teams: Array, points: Array, origin: Vector2 = Vector2(160.0, 400.0), mark_at: Vector2 = Vector2(1100.0, 400.0)) -> Dictionary:
	var datas: Array[UnitData] = []
	for id in ids:
		datas.append(_unit(id))
	return _path_run_data(datas, teams, points, origin, mark_at)


func _path_run_data(datas: Array, teams: Array, points: Array, origin: Vector2 = Vector2(160.0, 400.0), mark_at: Vector2 = Vector2(1100.0, 400.0)) -> Dictionary:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var rider := sim.add_unit(_unit(&"warden"), _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, origin)
	var mark := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, mark_at)
	mark.attack = 0
	mark.move_speed = 0.0
	mark.health = 400
	var bodies: Array = []
	for index in datas.size():
		var body := sim.add_unit(datas[index], _strike(), teams[index], points[index])
		body.attack = 0
		body.move_speed = 0.0
		body.health = 400
		bodies.append({"unit": body, "big": 0.0, "later": 0.0, "steps": 0, "peak": 0.0, "shoving": false, "health": 400})
	rider.target_id = mark.id
	var worst := INF
	var primary_damage := 0
	var primary_jump := -1.0
	var mark_health := mark.health
	for _step in 900:
		var mark_at_tick := mark.position
		var places: Array[Vector2] = []
		for entry in bodies:
			places.append((entry["unit"] as BattleUnit).position)
		sim.tick()
		worst = minf(worst, _path_gap(sim))
		if primary_jump < 0.0 and mark.health < mark_health:
			primary_damage = mark_health - mark.health
			primary_jump = mark.position.x - mark_at_tick.x
		for index in bodies.size():
			var entry: Dictionary = bodies[index]
			var body: BattleUnit = entry["unit"]
			var delta := body.position.distance_to(places[index])
			entry["big"] = body.shove_moved
			if body.shove_active:
				entry["shoving"] = true
				entry["steps"] = int(entry["steps"]) + 1
				entry["peak"] = maxf(float(entry["peak"]), delta)
			elif bool(entry["shoving"]):
				entry["later"] = maxf(float(entry["later"]), delta)
			entry["health"] = body.health
	if worst == INF:
		worst = -1.0
	return {"bodies": bodies, "worst": worst, "hits": 1 if primary_damage == 31 else 0, "primary_damage": primary_damage, "primary_jump": primary_jump}


func _test_mounted_passage() -> void:
	print("--- mounted passage ---")
	var trot: UnitClip = UnitBattleSprite.presentation_for(&"warden").clip(&"walk")
	var trot_ref := 79.6 * 15.0 / 12.0
	_check(
		"the Warden trots at 56 px/s on the same 12-frame stride",
		is_equal_approx(_unit(&"warden").move_speed, 56.0) and is_equal_approx(_unit(&"footman").move_speed, 70.0) and is_equal_approx(_unit(&"knight").move_speed, 68.0) and is_equal_approx(_unit(&"slimebug").move_speed, 85.0) and is_equal_approx(_unit(&"chieftain").move_speed, 56.0) and trot.last_frame == 12 and is_equal_approx(trot.fps, 15.0) and is_equal_approx(trot.stride_length, 79.6) and is_equal_approx(56.0 / trot_ref, 56.0 / (trot.stride_length * trot.fps / float(trot.last_frame))),
		"warden %.1f footman %.1f" % [_unit(&"warden").move_speed, _unit(&"footman").move_speed]
	)
	var small := _trot_past(UnitData.SizeClass.SMALL)
	_check(
		"a trotting Warden eases a Small body aside without a shove or a hit",
		float(small["moved"]) > 12.0 and absf(float(small["lateral"])) > 8.0 and int(small["shoves"]) == 0 and is_zero_approx(float(small["shove_moved"])) and int(small["health"]) == 400 and float(small["gap"]) > -0.5 and bool(small["inside"]),
		"moved %.2f lateral %.2f shoves %d gap %.2f" % [small["moved"], small["lateral"], small["shoves"], small["gap"]]
	)
	var medium := _trot_past(UnitData.SizeClass.MEDIUM)
	var large := _trot_past(UnitData.SizeClass.LARGE)
	var huge := _trot_past(UnitData.SizeClass.HUGE)
	var colossal := _trot_past(UnitData.SizeClass.COLOSSAL)
	_check(
		"a trot does not forcibly move a Medium body",
		float(medium["moved"]) < 1.5 and int(medium["shoves"]) == 0 and int(medium["health"]) == 400 and float(medium["gap"]) > -0.5,
		"moved %.2f gap %.2f shoves %d" % [medium["moved"], medium["gap"], medium["shoves"]]
	)
	_check(
		"a trot does not forcibly move a Large, Huge, or Colossal body",
		float(large["moved"]) < 1.5 and float(huge["moved"]) < 1.5 and float(colossal["moved"]) < 1.5 and int(large["shoves"]) == 0 and int(huge["shoves"]) == 0 and int(colossal["shoves"]) == 0 and int(large["health"]) == 400 and int(huge["health"]) == 400 and int(colossal["health"]) == 400 and float(large["gap"]) > -0.5 and float(huge["gap"]) > -0.5 and float(colossal["gap"]) > -0.5,
		"large %.2f huge %.2f colossal %.2f" % [large["moved"], huge["moved"], colossal["moved"]]
	)
	var brushed := _trot_past(UnitData.SizeClass.MEDIUM, false)
	_check(
		"another soldier still separates through a Medium body and does not gain her trot",
		float(brushed["moved"]) > 4.0 and int(brushed["shoves"]) == 0 and is_equal_approx(_unit(&"footman").move_speed, 70.0) and is_equal_approx(float(brushed["speed"]), 70.0),
		"moved %.2f speed %.1f" % [brushed["moved"], brushed["speed"]]
	)
	var edged := _trot_past(UnitData.SizeClass.SMALL, true, Vector2(320.0, BattleSetup.ARENA.end.y - 14.0 - 1.0))
	var edge_unit: BattleUnit = edged["unit"]
	_check(
		"a trot nudge stays inside the battlefield",
		bool(edged["inside"]) and edge_unit.position.y <= BattleSetup.ARENA.end.y - edge_unit.radius + 0.05 and edge_unit.position.y < float(edged["start_y"]) - 4.0 and int(edged["health"]) == 400 and int(edged["shoves"]) == 0,
		"y %.2f from %.2f moved %.2f" % [edge_unit.position.y, edged["start_y"], edged["moved"]]
	)
	var open_huge := _unit(&"footman").duplicate() as UnitData
	open_huge.size_class = UnitData.SizeClass.HUGE
	open_huge.armour_class = UnitData.ArmourClass.UNARMOURED
	var plated_huge := _unit(&"footman").duplicate() as UnitData
	plated_huge.size_class = UnitData.SizeClass.HUGE
	plated_huge.armour_class = UnitData.ArmourClass.ARMOURED
	var giant := _unit(&"footman").duplicate() as UnitData
	giant.size_class = UnitData.SizeClass.COLOSSAL
	giant.armour_class = UnitData.ArmourClass.UNARMOURED
	var charged := _path_run_data([open_huge, plated_huge, giant], [BattleUnit.Team.ENEMY, BattleUnit.Team.FRIENDLY, BattleUnit.Team.ENEMY], [Vector2(480.0, 400.0), Vector2(700.0, 400.0), Vector2(900.0, 400.0)])
	var open_body: Dictionary = charged["bodies"][0]
	var plated_body: Dictionary = charged["bodies"][1]
	var giant_body: Dictionary = charged["bodies"][2]
	var giant_unit: BattleUnit = giant_body["unit"]
	_check(
		"a charge shoves Huge bodies and armour shortens that shove",
		absf(float(open_body["big"]) - 17.5) < 0.6 and absf(float(plated_body["big"]) - 13.125) < 0.6 and float(open_body["big"]) > float(plated_body["big"]) and int(open_body["steps"]) >= 8 and int(plated_body["steps"]) >= 8 and int(open_body["health"]) == 400 and int(plated_body["health"]) == 400 and charged["worst"] > -1.0,
		"open %.2f plate %.2f" % [open_body["big"], plated_body["big"]]
	)
	_check(
		"a Colossal body is not charge-shoved and is not passed through",
		is_zero_approx(float(giant_body["big"])) and int(giant_body["steps"]) == 0 and giant_unit.position.distance_to(Vector2(900.0, 400.0)) < 1.5 and int(giant_body["health"]) == 400 and int(charged["primary_damage"]) == 31 and charged["worst"] > -1.0,
		"shove %.2f moved %.2f damage %d worst %.2f" % [giant_body["big"], giant_unit.position.distance_to(Vector2(900.0, 400.0)), charged["primary_damage"], charged["worst"]]
	)


## Walks a soldier at a planted body. The Warden is on charge cooldown, so this
## is only her trot. A footman is the control for every other unit.
func _trot_past(size: UnitData.SizeClass, mount: bool = true, at: Vector2 = Vector2(320.0, 400.0)) -> Dictionary:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var data := _unit(&"footman").duplicate() as UnitData
	data.size_class = size
	data.armour_class = UnitData.ArmourClass.UNARMOURED
	var rider: BattleUnit
	if mount:
		rider = sim.add_unit(_unit(&"warden"), _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(180.0, at.y))
		rider.charge_cooldown_remaining = 1000.0
	else:
		rider = sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(180.0, at.y))
	rider.cooldown_remaining = 1000.0
	var body := sim.add_unit(data, _strike(), BattleUnit.Team.ENEMY, at)
	body.attack = 0
	body.move_speed = 0.0
	body.health = 400
	var mark := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(at.x + 900.0, at.y))
	mark.attack = 0
	mark.move_speed = 0.0
	mark.health = 400
	rider.target_id = mark.id
	var shoves := {"n": 0}
	sim.unit_shoved.connect(func(unit_id: int, _direction: Vector2) -> void:
		if unit_id == body.id:
			shoves["n"] = int(shoves["n"]) + 1
	)
	var start := body.position
	var gap := INF
	var inside := true
	for _step in 180:
		sim.tick()
		gap = minf(gap, rider.position.distance_to(body.position) - rider.radius - body.radius)
		if body.position.x < BattleSetup.ARENA.position.x + body.radius - 0.05 or body.position.x > BattleSetup.ARENA.end.x - body.radius + 0.05 or body.position.y < BattleSetup.ARENA.position.y + body.radius - 0.05 or body.position.y > BattleSetup.ARENA.end.y - body.radius + 0.05:
			inside = false
	return {
		"unit": body,
		"moved": body.position.distance_to(start),
		"lateral": body.position.y - start.y,
		"shoves": int(shoves["n"]),
		"shove_moved": body.shove_moved,
		"health": body.health,
		"gap": gap,
		"inside": inside,
		"speed": rider.move_speed,
		"start_y": start.y,
	}


func _path_gap(sim: BattleSimulation) -> float:
	var worst := INF
	for left in sim.units:
		if not left.alive:
			continue
		for right in sim.units:
			if right == left or not right.alive or right.id <= left.id:
				continue
			worst = minf(worst, left.position.distance_to(right.position) - left.radius - right.radius)
	return 0.0 if worst == INF else worst


func _test_hit_severity() -> void:
	print("--- hit severity ---")
	var slime_sheet := UnitBattleSprite.presentation_for(&"slimebug")
	var bucket_sheet := UnitBattleSprite.presentation_for(&"scumbucket")
	var hob_sheet := UnitBattleSprite.presentation_for(&"hobgoblin")
	var knight_sheet := UnitBattleSprite.presentation_for(&"knight")
	var chief_sheet := UnitBattleSprite.presentation_for(&"chieftain")
	_check(
		"stored hit thresholds remain as unused presentation data",
		slime_sheet != null and slime_sheet.hit_animation_threshold == 8 and bucket_sheet != null and bucket_sheet.hit_animation_threshold == 8 and hob_sheet != null and hob_sheet.hit_animation_threshold == 10 and knight_sheet != null and knight_sheet.hit_animation_threshold == 10 and chief_sheet != null and chief_sheet.hit_animation_threshold == 12
	)
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var swordsman := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 300.0))
	var shooter := sim.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 460.0))
	var thrower := sim.add_unit(_unit(&"scumbucket"), _content.get_ability(&"sludge"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 560.0))
	var poked := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(760.0, 300.0))
	var shot_victim := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(760.0, 460.0))
	var armoured := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(760.0, 560.0))
	var melee_amount := BattleSimulation.calculate_damage(swordsman, poked)
	var shot_amount := BattleSimulation.calculate_damage(shooter, shot_victim)
	var sludge_amount := BattleSimulation.calculate_damage(thrower, armoured)
	var routed := {}
	for soldier in [poked, shot_victim, armoured]:
		var routed_view := UnitView.new()
		root.add_child(routed_view)
		routed_view.setup(soldier)
		routed_view.set_process(false)
		routed_view.set_recoil_direction(Vector2.RIGHT)
		routed[soldier.id] = routed_view
	var impacts: Array[int] = []
	sim.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, impact: int) -> void:
		impacts.append(impact)
		var shown: UnitView = routed[unit_id]
		shown.play_hit(amount, false, impact)
	)
	sim.inflict_damage(poked, melee_amount, swordsman.id)
	sim.inflict_damage(shot_victim, shot_amount, shooter.id)
	sim.inflict_damage(armoured, sludge_amount, thrower.id)
	var poked_view: UnitView = routed[poked.id]
	var shot_view: UnitView = routed[shot_victim.id]
	var armoured_view: UnitView = routed[armoured.id]
	var poked_sprite := poked_view.get_node("UnitSprite") as UnitBattleSprite
	var shot_sprite := shot_view.get_node("UnitSprite") as UnitBattleSprite
	var armoured_sprite := armoured_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"melee, projectile, and sludge damage stay ordinary and jolt",
		melee_amount == 17 and shot_amount == 8 and sludge_amount == 3 and impacts == [BattleSimulation.Impact.ORDINARY, BattleSimulation.Impact.ORDINARY, BattleSimulation.Impact.ORDINARY] and poked_sprite.animation != &"hit" and is_equal_approx(poked_view.jolt_offset().x, UnitView.JOLT_DISTANCE) and shot_sprite.animation != &"hit" and is_equal_approx(shot_view.jolt_offset().x, UnitView.JOLT_DISTANCE) and armoured_sprite.animation != &"hit" and is_equal_approx(armoured_view.jolt_offset().x, UnitView.JOLT_DISTANCE),
		"melee %d shot %d sludge %d" % [melee_amount, shot_amount, sludge_amount]
	)
	var rules_ok := true
	var rule_detail := ""
	var families: Array[StringName] = [&"slimebug", &"scumbucket", &"hobgoblin", &"knight", &"chieftain"]
	var lines: Array[int] = [8, 8, 10, 10, 12]
	var rule_views: Array[UnitView] = []
	for index in families.size():
		var family_id: StringName = families[index]
		var line := lines[index]
		var body := sim.add_unit(_unit(family_id), _strike(), BattleUnit.Team.FRIENDLY, Vector2(320.0, 240.0 + float(index) * 70.0))
		var view := UnitView.new()
		root.add_child(view)
		view.setup(body)
		view.set_process(false)
		view.set_recoil_direction(Vector2.RIGHT)
		rule_views.append(view)
		var sprite := view.get_node("UnitSprite") as UnitBattleSprite
		view.play_hit(line - 1)
		var light: bool = sprite.animation != &"hit" and is_equal_approx(view.jolt_offset().x, UnitView.JOLT_DISTANCE)
		view.play_attack()
		var attack_frame := sprite.frame
		view.play_hit(line)
		var swing_survives: bool = sprite.animation == &"attack" and sprite.is_striking() and sprite.frame == attack_frame
		view.play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
		var heavy: bool = sprite.animation == &"hit" and not sprite.is_striking() and view.jolt_offset() == Vector2.ZERO
		sprite.frame = 3
		view.play_hit(line + 5)
		view.play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
		var held: bool = sprite.animation == &"hit" and sprite.frame == 3 and view.jolt_offset() == Vector2.ZERO and sprite.is_hit_reacting()
		view.play_death()
		var replaced: bool = sprite.animation == &"death" and not sprite.is_hit_reacting()
		if not (light and swing_survives and heavy and held and replaced):
			rules_ok = false
			rule_detail = "%s light %s swing %s heavy %s held %s death %s" % [family_id, light, swing_survives, heavy, held, replaced]
	_check(
		"ordinary hits jolt at the old threshold, a significant hit plays the clip, and attack, repeat, and death keep priority",
		rules_ok,
		rule_detail
	)
	var chief := sim.add_unit(_unit(&"chieftain"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(420.0, 420.0))
	var chief_view := UnitView.new()
	root.add_child(chief_view)
	chief_view.setup(chief)
	chief_view.set_process(false)
	chief_view.set_recoil_direction(Vector2.RIGHT)
	chief_view.play_invocation()
	var cast := chief_view.get_node("UnitSprite") as UnitBattleSprite
	chief_view.play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
	var cast_held: bool = cast.animation == &"invocation" and chief_view.jolt_offset() == Vector2.ZERO and not cast.is_hit_reacting()
	chief_view.play_hit(4)
	var cast_jolt: bool = cast.animation == &"invocation" and is_equal_approx(chief_view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	_check(
		"an invocation keeps the Chieftain cast, and a minor hit during it only jolts",
		cast_held and cast_jolt
	)
	var foot := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(180.0, 180.0))
	var foot_view := UnitView.new()
	root.add_child(foot_view)
	foot_view.setup(foot)
	foot_view.set_process(false)
	foot_view.set_recoil_direction(Vector2.RIGHT)
	foot_view.play_hit(50)
	var ordinary_jolt := is_equal_approx(foot_view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	foot_view.play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
	_check(
		"a unit without a hit clip jolts for ordinary and significant damage",
		foot_view.get_node_or_null("UnitSprite") == null and ordinary_jolt and is_equal_approx(foot_view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	)
	for routed_id in routed:
		(routed[routed_id] as UnitView).queue_free()
	for rule_view in rule_views:
		rule_view.queue_free()
	chief_view.queue_free()
	foot_view.queue_free()


func _test_impact_class() -> void:
	print("--- impact class ---")
	_check("the shared jolt stays 4 pixels over 0.12 seconds", is_equal_approx(UnitView.JOLT_DISTANCE, 4.0) and is_equal_approx(UnitView.JOLT_DURATION, 0.12))

	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var knight := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0))
	var bug := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 200.0))
	bug.attack = 0
	bug.move_speed = 0.0
	var bug_view := _still_view(bug)
	var events: Array = []
	sim.unit_damaged.connect(func(unit_id: int, amount: int, attacker_id: int, impact: int) -> void:
		events.append({"id": unit_id, "amount": amount, "attacker": attacker_id, "impact": impact})
		if unit_id == bug.id:
			bug_view.play_hit(amount, false, impact)
	)
	var bug_health := bug.health
	sim.inflict_damage(bug, 30, knight.id)
	var bug_sprite := bug_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"an ordinary hit jolts even when damage exceeds the old threshold",
		bug.health == bug_health - 30 and int(events[0]["impact"]) == BattleSimulation.Impact.ORDINARY and int(events[0]["amount"]) == 30 and bug_sprite.animation != &"hit" and is_equal_approx(bug_view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	)

	var low := sim.add_unit(_unit(&"hobgoblin"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 300.0))
	low.attack = 0
	low.move_speed = 0.0
	var low_view := _still_view(low)
	sim.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, impact: int) -> void:
		if unit_id == low.id:
			low_view.play_hit(amount, false, impact)
	)
	var low_health := low.health
	sim.inflict_damage(low, 1, BattleUnit.NO_TARGET, BattleSimulation.Impact.SIGNIFICANT)
	var low_sprite := low_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"a low-damage significant hit plays the dedicated clip",
		low.health == low_health - 1 and low_sprite.animation == &"hit" and low_view.jolt_offset() == Vector2.ZERO and low_view.shown_damage() == PackedStringArray(["1"])
	)

	var plain := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 400.0))
	plain.attack = 0
	var plain_view := _still_view(plain)
	sim.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, impact: int) -> void:
		if unit_id == plain.id:
			plain_view.play_hit(amount, false, impact)
	)
	var plain_health := plain.health
	sim.inflict_damage(plain, 1, BattleUnit.NO_TARGET, BattleSimulation.Impact.SIGNIFICANT)
	_check(
		"a significant hit still jolts a unit without a hit clip",
		plain.health == plain_health - 1 and plain_view.get_node_or_null("UnitSprite") == null and is_equal_approx(plain_view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	)

	var doomed := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 500.0))
	var doomed_view := _still_view(doomed)
	sim.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, impact: int) -> void:
		if unit_id == doomed.id:
			doomed_view.play_hit(amount, false, impact)
	)
	sim.unit_died.connect(func(unit_id: int) -> void:
		if unit_id == doomed.id:
			doomed_view.play_death()
	)
	var killing_blow := doomed.health
	sim.inflict_damage(doomed, killing_blow, knight.id, BattleSimulation.Impact.SIGNIFICANT)
	var doomed_sprite := doomed_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"lethal damage plays death rather than the hit clip",
		not doomed.alive and doomed.health == 0 and doomed_sprite.animation == &"death" and not doomed_sprite.is_hit_reacting() and doomed_view.jolt_offset() == Vector2.ZERO and doomed_view.shown_damage() == PackedStringArray([str(killing_blow)])
	)

	var giant_data := (_unit(&"knight") as UnitData).duplicate() as UnitData
	var colossal_tags: Array[StringName] = [&"colossal"]
	giant_data.classification_ids = colossal_tags
	var clash := BattleSimulation.new(BattleSetup.ARENA)
	var giant := clash.add_unit(giant_data, _strike(), BattleUnit.Team.FRIENDLY, Vector2(300.0, 300.0))
	var normal := clash.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0))
	var crushed := clash.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(338.0, 300.0))
	crushed.attack = 0
	crushed.move_speed = 0.0
	var same_damage := BattleSimulation.calculate_damage(giant, crushed) == BattleSimulation.calculate_damage(normal, crushed)
	var crush_view := _still_view(crushed)
	var crush_hits: Array[int] = []
	clash.unit_damaged.connect(func(unit_id: int, amount: int, attacker_id: int, impact: int) -> void:
		if unit_id != crushed.id:
			return
		crush_hits.append(impact)
		crush_view.play_hit(amount, false, impact)
		_check(
			"a Colossal attack keeps its damage and is significant",
			same_damage and amount == BattleSimulation.calculate_damage(giant, crushed) and attacker_id == giant.id and impact == BattleSimulation.Impact.SIGNIFICANT
		)
	)
	var crush_health := crushed.health
	while crushed.health == crush_health and clash.tick_count < 120:
		clash.tick()
	var crush_sprite := crush_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"a Colossal melee attack plays the hit clip",
		crush_hits == [BattleSimulation.Impact.SIGNIFICANT] and crushed.health == crush_health - BattleSimulation.calculate_damage(giant, crushed) and crush_sprite.animation == &"hit" and crush_view.jolt_offset() == Vector2.ZERO
	)
	var tapped := clash.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(900.0, 300.0))
	tapped.attack = 0
	tapped.move_speed = 0.0
	var tap_view := _still_view(tapped)
	var tap_health := tapped.health
	clash.unit_damaged.connect(func(unit_id: int, amount: int, attacker_id: int, impact: int) -> void:
		if unit_id == tapped.id:
			tap_view.play_hit(amount, false, impact)
	)
	clash.inflict_damage(tapped, 1, giant.id)
	var tap_sprite := tap_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"a one-point Colossal hit is not downgraded",
		tapped.health == tap_health - 1 and tap_sprite.animation == &"hit" and tap_view.jolt_offset() == Vector2.ZERO
	)

	var status := BattleSimulation.new(BattleSetup.ARENA)
	var bucket := status.add_unit(_unit(&"scumbucket"), _content.get_ability(&"sludge"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0))
	var poisoned := status.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(500.0, 200.0))
	poisoned.attack = 0
	poisoned.move_speed = 0.0
	var sludge_target := status.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(500.0, 320.0))
	sludge_target.attack = 0
	sludge_target.move_speed = 0.0
	var cloud_target := status.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(500.0, 440.0))
	cloud_target.attack = 0
	cloud_target.move_speed = 0.0
	var poison_view := _still_view(poisoned)
	var sludge_view := _still_view(sludge_target)
	var cloud_view := _still_view(cloud_target)
	var status_impacts := {}
	status.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, impact: int) -> void:
		status_impacts[unit_id] = impact
		if unit_id == poisoned.id:
			poison_view.play_hit(amount, false, impact)
		elif unit_id == sludge_target.id:
			sludge_view.play_hit(amount, false, impact)
		elif unit_id == cloud_target.id:
			cloud_view.play_hit(amount, false, impact)
	)
	var poison_health := poisoned.health
	status.apply_poison(poisoned, 9, 2.0, BattleSimulation.TICK_SECONDS)
	status.tick()
	var poison_sprite := poison_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"a poison pulse stays ordinary above the old threshold",
		poisoned.health == poison_health - 9 and int(status_impacts[poisoned.id]) == BattleSimulation.Impact.ORDINARY and poison_sprite.animation != &"hit" and is_equal_approx(poison_view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	)
	var sludge_health := sludge_target.health
	status.inflict_damage(sludge_target, 20, bucket.id)
	var sludge_sprite := sludge_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"sludge damage stays ordinary above the old threshold",
		sludge_target.health == sludge_health - 20 and int(status_impacts[sludge_target.id]) == BattleSimulation.Impact.ORDINARY and sludge_sprite.animation != &"hit" and is_equal_approx(sludge_view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	)
	var cloud_health := cloud_target.health
	status.add_poison_cloud(cloud_target.position, 48.0, 1.0, 20, BattleSimulation.TICK_SECONDS)
	status.tick()
	var cloud_sprite := cloud_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"a poison cloud stays ordinary above the old threshold",
		cloud_target.health == cloud_health - 20 and int(status_impacts[cloud_target.id]) == BattleSimulation.Impact.ORDINARY and cloud_sprite.animation != &"hit" and is_equal_approx(cloud_view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	)

	var blast := BattleSimulation.new(BattleSetup.ARENA)
	var burned := blast.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 400.0))
	burned.attack = 0
	burned.move_speed = 0.0
	var spotter := blast.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(100.0, 100.0))
	spotter.attack = 0
	spotter.move_speed = 0.0
	var burn_view := _still_view(burned)
	var burn_events: Array[int] = []
	var burn_amounts: Array[int] = []
	blast.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, impact: int) -> void:
		if unit_id != burned.id:
			return
		burn_events.append(impact)
		burn_amounts.append(amount)
		burn_view.play_hit(amount, false, impact)
	)
	var bomb := _timed_bomb()
	bomb.travel_speed = 100000.0
	bomb.roll_distance = 0.0
	bomb.roll_speed = 100000.0
	bomb.explosion_damage = 1
	bomb.explosion_radius = 48.0
	bomb.burn_damage = 2
	bomb.burn_duration = 0.2
	bomb.burn_radius = 48.0
	bomb.evade_margin = 0.0
	var burn_health := burned.health
	blast.launch_fire_bomb(burned.position, burned.position, bomb)
	blast.tick()
	blast.tick()
	var burst_sprite := burn_view.get_node("UnitSprite") as UnitBattleSprite
	var burst := burn_events == [BattleSimulation.Impact.SIGNIFICANT] and burn_amounts == [1] and burned.health == burn_health - 1 and burst_sprite.animation == &"hit"
	blast.tick()
	_check(
		"a fire-bomb explosion is significant and its burning ground stays ordinary",
		burst and burn_events == [BattleSimulation.Impact.SIGNIFICANT, BattleSimulation.Impact.ORDINARY] and burn_amounts == [1, 2] and burned.health == burn_health - 3 and burst_sprite.animation == &"hit"
	)

	var spill := BattleSimulation.new(BattleSetup.ARENA)
	var queen := spill.add_unit(_unit(&"scumqueen"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var bystander := spill.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, queen.position)
	bystander.attack = 0
	bystander.move_speed = 0.0
	var keeper := spill.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, queen.position + Vector2(0.0, 300.0))
	keeper.attack = 0
	keeper.move_speed = 0.0
	var pool_impacts: Array[int] = []
	spill.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, impact: int) -> void:
		if unit_id == bystander.id:
			pool_impacts.append(impact)
	)
	var pool_health := bystander.health
	spill.inflict_damage(queen, queen.health)
	for _step in 65:
		spill.tick()
	_check(
		"toxic pool damage stays ordinary",
		pool_impacts == [BattleSimulation.Impact.ORDINARY] and bystander.health == pool_health - BattleSimulation.TOXIC_POOL_DAMAGE
	)

	var duel := BattleSimulation.new(BattleSetup.ARENA)
	var swordsman := duel.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(300.0, 300.0))
	var dummy := duel.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(338.0, 300.0))
	dummy.attack = 0
	dummy.move_speed = 0.0
	var landed := {"amount": 0, "impact": -1}
	duel.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, impact: int) -> void:
		if unit_id == dummy.id:
			landed["amount"] = amount
			landed["impact"] = impact
	)
	var dummy_health := dummy.health
	var expected := BattleSimulation.calculate_damage(swordsman, dummy)
	while dummy.health == dummy_health and duel.tick_count < 120:
		duel.tick()
	_check(
		"an ordinary melee attack deals the same damage and stays ordinary",
		int(landed["amount"]) == expected and int(landed["impact"]) == BattleSimulation.Impact.ORDINARY and dummy.health == dummy_health - expected
	)
	bug_view.queue_free()
	low_view.queue_free()
	plain_view.queue_free()
	doomed_view.queue_free()
	crush_view.queue_free()
	tap_view.queue_free()
	poison_view.queue_free()
	sludge_view.queue_free()
	cloud_view.queue_free()
	burn_view.queue_free()


func _still_view(unit: BattleUnit) -> UnitView:
	var view := UnitView.new()
	root.add_child(view)
	view.setup(unit)
	view.set_process(false)
	view.set_recoil_direction(Vector2.RIGHT)
	return view


func _test_hit_reaction_field() -> void:
	print("--- hit reaction field ---")
	var catalog: FireBombProfile = _content.get_ability(&"fire_bomb").fire_bomb
	var catalog_travel := catalog.travel_speed
	var catalog_roll := catalog.roll_speed
	var catalog_damage := catalog.explosion_damage
	var catalog_burn := catalog.burn_damage
	var catalog_radius := catalog.explosion_radius
	var catalog_margin := catalog.evade_margin
	var simulation := HitReactionField.build_simulation(_content)
	var melee_knight: BattleUnit = simulation.units[0]
	var hob: BattleUnit = simulation.units[1]
	var archer: BattleUnit = simulation.units[2]
	var ranged_knight: BattleUnit = simulation.units[3]
	var footman: BattleUnit = simulation.units[4]
	var slime: BattleUnit = simulation.units[5]
	var bomb: FireBomb = simulation.bombs[0]
	var flight_time := HitReactionField.APPROACH / bomb.profile.travel_speed + bomb.profile.roll_distance / bomb.profile.roll_speed
	var catalog_time := HitReactionField.APPROACH / catalog_travel + bomb.profile.roll_distance / catalog_roll
	var reach := melee_knight.radius + hob.radius + melee_knight.attack_range
	_check("the field places the melee pair, the archer, and the bomb pair", melee_knight.data.id == &"knight" and hob.data.id == &"hobgoblin" and archer.data.id == &"archer" and ranged_knight.data.id == &"knight" and footman.data.id == &"footman" and slime.data.id == &"slimebug" and melee_knight.team != hob.team and archer.team != ranged_knight.team and footman.team == slime.team and melee_knight.position.distance_to(hob.position) <= reach and archer.position.distance_to(ranged_knight.position) <= archer.attack_range and footman.position.distance_to(HitReactionField.BOMB_IMPACT) < catalog_radius and slime.position.distance_to(HitReactionField.BOMB_IMPACT) < catalog_radius)
	_check("the test bomb keeps catalog damage and the 94px danger radius, on a shorter flight", bomb.profile != catalog and bomb.profile.explosion_damage == 12 and bomb.profile.burn_damage == 2 and is_equal_approx(bomb.profile.explosion_radius + bomb.profile.evade_margin, 94.0) and is_equal_approx(bomb.profile.explosion_radius, catalog_radius) and is_equal_approx(bomb.profile.burn_radius, catalog.burn_radius) and flight_time < catalog_time and bomb.profile.travel_speed == HitReactionField.FLIGHT_SPEED)
	_check("building the field does not change the Fire Bomb resource", is_equal_approx(catalog.travel_speed, catalog_travel) and is_equal_approx(catalog.roll_speed, catalog_roll) and catalog.explosion_damage == catalog_damage and catalog.burn_damage == catalog_burn and is_equal_approx(catalog.explosion_radius, catalog_radius) and is_equal_approx(catalog.evade_margin, catalog_margin) and catalog.travel_speed == 240.0 and catalog.roll_speed == 120.0)
	var hits: Array = []
	simulation.unit_damaged.connect(func(unit_id: int, amount: int, attacker_id: int, impact: int) -> void:
		hits.append({"unit": unit_id, "amount": amount, "attacker": attacker_id, "impact": impact})
	)
	for _step in 180:
		if simulation.result != BattleSimulation.Result.ONGOING:
			break
		simulation.tick()
	var knight_hit := false
	var hob_hit := false
	var shot_ordinary := false
	var blasted := {}
	var burned := {}
	for hit in hits:
		var unit_id: int = hit["unit"]
		var amount: int = hit["amount"]
		var attacker_id: int = hit["attacker"]
		var impact: int = hit["impact"]
		if unit_id == hob.id and attacker_id == melee_knight.id and impact == BattleSimulation.Impact.ORDINARY:
			knight_hit = true
		if unit_id == melee_knight.id and attacker_id == hob.id and impact == BattleSimulation.Impact.ORDINARY:
			hob_hit = true
		if unit_id == ranged_knight.id and attacker_id == archer.id and impact == BattleSimulation.Impact.ORDINARY:
			shot_ordinary = true
		if (unit_id == footman.id or unit_id == slime.id) and attacker_id == BattleUnit.NO_TARGET and amount == catalog_damage and impact == BattleSimulation.Impact.SIGNIFICANT:
			blasted[unit_id] = true
		elif blasted.has(unit_id) and (unit_id == footman.id or unit_id == slime.id) and attacker_id == BattleUnit.NO_TARGET and amount == catalog_burn and impact == BattleSimulation.Impact.ORDINARY:
			burned[unit_id] = true
	_check("melee and the shot stay ordinary, and the blast is significant before ordinary burn", knight_hit and hob_hit and shot_ordinary and blasted.has(footman.id) and blasted.has(slime.id) and burned.has(footman.id) and burned.has(slime.id))
	var scene: PackedScene = load("res://scenes/dev/hit_reaction_field.tscn")
	var field := scene.instantiate()
	var restart := field.get_node("UI/Panel/Rows/Restart")
	_check("the development scene labels the three reactions and can restart", field.get_node("UI/Panel/Rows/Melee") is Label and field.get_node("UI/Panel/Rows/Ranged") is Label and field.get_node("UI/Panel/Rows/Bomb") is Label and restart is Button and restart.text == "Restart Battle")
	field.free()


func _test_impact_sync() -> void:
	print("--- impact sync ---")
	var fight := _one_soldier(&"hobgoblin", _strike(), Vector2(420.0, 400.0))
	var sim: BattleSimulation = fight["sim"]
	var hob: BattleUnit = fight["unit"]
	var statue := _add_statue(sim, hob.position + Vector2(40.0, 0.0))
	statue.attack = 0
	var other := _add_statue(sim, hob.position + Vector2(40.0, 80.0))
	other.attack = 0
	var field = load("res://scenes/battle/battle_view.tscn").instantiate()
	root.add_child(field)
	var hob_view := UnitView.new()
	var statue_view := UnitView.new()
	var other_view := UnitView.new()
	root.add_child(hob_view)
	root.add_child(statue_view)
	root.add_child(other_view)
	hob_view.setup(hob)
	statue_view.setup(statue)
	other_view.setup(other)
	var views: Array[UnitView] = []
	views.resize(sim.units.size())
	views[hob.id] = hob_view
	views[statue.id] = statue_view
	views[other.id] = other_view
	field._views = views
	field._simulation = sim
	sim.unit_attacked.connect(field._on_unit_attacked)
	sim.unit_damaged.connect(field._on_unit_damaged)
	var planted: Vector2 = hob.position
	sim.tick()
	var hob_sprite := hob_view.get_node("UnitSprite") as UnitBattleSprite
	var statue_sprite := statue_view.get_node("UnitSprite") as UnitBattleSprite
	var shadow := statue_view.get_node("Shadow") as Node2D
	var shadow_at := shadow.position
	var clip := UnitBattleSprite.attack_clip_seconds(&"hobgoblin")
	var windup := statue.health == 5000 and statue_view.shown_damage().is_empty() and hob_sprite.animation == &"attack" and hob_sprite.is_striking() and hob_sprite.frame == 0 and is_equal_approx(hob.attack_motion_remaining, clip) and hob.position.distance_to(planted) < 0.5 and hob.target_id == statue.id and is_equal_approx(hob.attack_cooldown, 1.5 / 1.1)
	_tick_for(sim, UnitBattleSprite.attack_contact_seconds(&"hobgoblin"))
	var during_swing := windup and statue.health == 5000 - 16 and statue_view.shown_damage() == PackedStringArray(["16"]) and is_equal_approx(statue_view.jolt_offset().x, UnitView.JOLT_DISTANCE) and statue_sprite.animation != &"hit" and hob_sprite.is_striking() and hob.attack_motion_remaining > 0.2 and hob.position.distance_to(planted) < 0.5 and shadow.rotation == 0.0 and shadow.position == shadow_at
	_check(
		"an ordinary blow jolts on the damage tick, during the swing",
		during_swing,
		"hp %d hold %.3f frame %d anim %s numbers %s jolt %s target %d" % [statue.health, hob.attack_motion_remaining, hob_sprite.frame, str(hob_sprite.animation), str(statue_view.shown_damage()), str(statue_view.jolt_offset()), hob.target_id]
	)
	var victim_pose := statue_sprite.animation
	var victim_frame := statue_sprite.frame
	hob_sprite._on_animation_finished()
	var after_clip := not hob_sprite.is_striking() and statue_view.shown_damage() == PackedStringArray(["16"]) and statue_sprite.animation == victim_pose and statue_sprite.frame == victim_frame
	sim.inflict_damage(statue, 4, hob.id)
	sim.inflict_damage(other, 7, hob.id)
	var statue_jolt := statue_view.jolt_offset()
	var repeated := after_clip and "16" in statue_view.shown_damage() and "4" in statue_view.shown_damage() and other_view.shown_damage() == PackedStringArray(["7"]) and is_equal_approx(statue_jolt.x, UnitView.JOLT_DISTANCE) and statue_sprite.animation != &"hit" and other_view.jolt_offset().length() > 3.0 and other_view.jolt_offset().x < 3.0 and statue_sprite.animation == victim_pose and statue_sprite.frame == victim_frame and shadow.position == shadow_at and shadow.rotation == 0.0 and not hob_sprite.is_striking() and hob.position.distance_to(planted) < 0.5 and hob.target_id == statue.id
	_check(
		"later hits stay tied to damage after the attack clip has finished",
		repeated,
		"numbers %s other %s striking %s" % [str(statue_view.shown_damage()), str(other_view.shown_damage()), str(hob_sprite.is_striking())]
	)
	hob_view.queue_free()
	statue_view.queue_free()
	other_view.queue_free()
	field.queue_free()


func _test_melee_contact() -> void:
	print("--- melee contact ---")
	var contact := UnitBattleSprite.attack_contact_seconds(&"hobgoblin")
	var knight_contact := UnitBattleSprite.attack_contact_seconds(&"knight")
	var bug_contact := UnitBattleSprite.attack_contact_seconds(&"slimebug")
	var clip := UnitBattleSprite.attack_clip_seconds(&"hobgoblin")
	_check(
		"melee contact frames sit inside the attack clips",
		contact > BattleSimulation.TICK_SECONDS and contact < clip and is_equal_approx(contact, 7.0 / 13.0) and is_equal_approx(knight_contact, 4.0 / 11.0) and is_equal_approx(bug_contact, 4.0 / 11.0) and UnitBattleSprite.attack_contact_seconds(&"footman") < 0.0 and UnitBattleSprite.attack_contact_seconds(&"scumbucket") < 0.0
	)

	var late := BattleSimulation.new(BattleSetup.ARENA)
	var attacker := late.add_unit(_unit(&"hobgoblin"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(300.0, 300.0))
	var victim := late.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(330.0, 300.0))
	victim.attack = 0
	victim.move_speed = 0.0
	var health_before := victim.health
	late.tick()
	var committed := victim.health == health_before and attacker.attack_motion_remaining > clip - 0.02 and attacker.cooldown_remaining > 0.0 and attacker.position.distance_to(Vector2(300.0, 300.0)) < 0.5
	while victim.health == health_before and attacker.attack_motion_remaining > 0.0 and late.tick_count < 90:
		late.tick()
	var once := victim.health == health_before - 13 and attacker.attack_motion_remaining > 0.15
	var landed := victim.health
	while attacker.attack_motion_remaining > 0.0 and late.tick_count < 160:
		late.tick()
	_check(
		"damage waits for the contact frame and lands once",
		committed and once and victim.health == landed and attacker.attack_motion_remaining == 0.0 and is_equal_approx(attacker.attack_cooldown, 1.5 / 1.1),
		"hp %d hold %.3f ticks %d" % [victim.health, attacker.attack_motion_remaining, late.tick_count]
	)

	var missed := BattleSimulation.new(BattleSetup.ARENA)
	var swinger := missed.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var runner := missed.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(430.0, 400.0))
	runner.attack = 0
	runner.move_speed = 0.0
	missed.tick()
	runner.position = Vector2(700.0, 400.0)
	var runner_health := runner.health
	_tick_for(missed, knight_contact + 0.05)
	_check(
		"a target that leaves reach before contact takes no damage",
		runner.health == runner_health and swinger.attack_motion_remaining > 0.0 and swinger.position.distance_to(Vector2(400.0, 400.0)) < 0.5
	)

	var doomed := BattleSimulation.new(BattleSetup.ARENA)
	var killer := doomed.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0))
	var corpse := doomed.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(230.0, 200.0))
	var bystander := doomed.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(280.0, 200.0))
	corpse.attack = 0
	corpse.move_speed = 0.0
	bystander.attack = 0
	bystander.move_speed = 0.0
	doomed.tick()
	var bystander_health := bystander.health
	doomed.inflict_damage(corpse, corpse.health)
	_tick_for(doomed, bug_contact + 0.05)
	_check(
		"a target that dies before contact is not hit, and a bystander is not hit either",
		not corpse.alive and bystander.health == bystander_health and killer.attack_motion_remaining > 0.0
	)

	var plain := BattleSimulation.new(BattleSetup.ARENA)
	var foot := plain.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(500.0, 300.0))
	var dummy := plain.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(528.0, 300.0))
	dummy.attack = 0
	dummy.move_speed = 0.0
	var dummy_health := dummy.health
	plain.tick()
	var placeholder_wait := plain.tick_count == 1 and dummy.health == dummy_health and is_equal_approx(foot.attack_motion_remaining, UnitView.LUNGE_DURATION)
	_tick_for(plain, UnitView.LUNGE_DURATION * BattleSimulation.PLACEHOLDER_CONTACT_RATIO)
	_check(
		"a unit without an attack clip connects partway through the placeholder plant",
		placeholder_wait and dummy.health < dummy_health and foot.attack_motion_remaining > 0.0 and is_equal_approx(BattleSimulation.PLACEHOLDER_CONTACT_RATIO, 0.5)
	)

	var bows := BattleSimulation.new(BattleSetup.ARENA)
	var bow := bows.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(240.0, 360.0))
	var mark := bows.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(420.0, 360.0))
	mark.attack = 0
	mark.move_speed = 0.0
	var mark_health := mark.health
	bows.tick()
	var arrow_waiting := mark.health == mark_health and bows.projectiles.size() == 1
	while mark.health == mark_health and bows.tick_count < 80:
		bows.tick()
	var throws := BattleSimulation.new(BattleSetup.ARENA)
	var bucket := throws.add_unit(_unit(&"scumbucket"), _content.get_ability(&"sludge"), BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	var puddle := throws.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(460.0, 400.0))
	puddle.attack = 0
	puddle.move_speed = 0.0
	throws.tick()
	_check(
		"arrows and sludge still wait for their own impact, not a melee contact frame",
		arrow_waiting and mark.health < mark_health and throws.projectiles.is_empty() and puddle.health == puddle.max_health and bucket.attack_motion_remaining > 0.0 and is_equal_approx(bow.projectile_speed, 420.0)
	)


func _test_melee_approach() -> void:
	print("--- melee approach ---")
	var vertical := BattleSimulation.new(BattleSetup.ARENA)
	var climber := vertical.add_unit(_unit(&"hobgoblin"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var above := vertical.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 500.0))
	above.attack = 0
	above.move_speed = 0.0
	var drift := 0.0
	while above.health == above.max_health and vertical.tick_count < 400:
		vertical.tick()
		drift = maxf(drift, absf(climber.position.x - 400.0))
	_check(
		"a vertical melee approach stays on its line and still attacks",
		drift < 2.0 and climber.position.y > 430.0 and above.health < above.max_health and is_equal_approx(climber.attack_range, 18.0),
		"drift %.2f y %.1f hp %d" % [drift, climber.position.y, above.health]
	)

	var level := BattleSimulation.new(BattleSetup.ARENA)
	var walker := level.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(240.0, 400.0))
	var ahead := level.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(560.0, 400.0))
	ahead.attack = 0
	ahead.move_speed = 0.0
	_tick_for(level, 0.8)
	_check(
		"a horizontal melee approach stays on its line",
		walker.position.x > 270.0 and absf(walker.position.y - 400.0) < 2.0 and ahead.health == ahead.max_health
	)

	var formed := _one_soldier(&"hobgoblin", _strike(), Vector2(360.0, 400.0))
	var formed_sim: BattleSimulation = formed["sim"]
	var soldier: BattleUnit = formed["unit"]
	var front := _add_statue(formed_sim, soldier.position + Vector2(180.0, 0.0))
	front.attack = 0
	_tick_for(formed_sim, 0.6)
	_check(
		"a formation closing straight ahead does not peel off vertically",
		soldier.position.x > 380.0 and absf(soldier.position.y - 400.0) < 6.0 and soldier.target_id == front.id
	)


func _test_melee_lunge() -> void:
	print("--- melee lunge ---")
	var sheet := UnitBattleSprite.presentation_for(&"hobgoblin")
	var knight_sheet := UnitBattleSprite.presentation_for(&"knight")
	var bucket_sheet := UnitBattleSprite.presentation_for(&"scumbucket")
	var contact := UnitBattleSprite.attack_contact_seconds(&"hobgoblin")
	var flat := BattlefieldProjection.new()
	flat.y_scale = 1.0
	flat.shear = 0.0
	var reach := MeleeLunge.displacement(Vector2(400.0, 400.0), Vector2(600.0, 400.0), 14.0, 14.0, 16.0, flat)
	var down := MeleeLunge.displacement(Vector2(400.0, 400.0), Vector2(400.0, 600.0), 14.0, 14.0, 16.0, flat)
	var slant := MeleeLunge.displacement(Vector2(400.0, 400.0), Vector2(560.0, 560.0), 14.0, 14.0, 16.0, flat)
	var crowded := MeleeLunge.displacement(Vector2(400.0, 400.0), Vector2(430.0, 400.0), 14.0, 14.0, 16.0, flat)
	var peak := MeleeLunge.sample(contact, contact, 0.12, 0.18, reach, MeleeLunge.Ease.SMOOTH)
	var home := MeleeLunge.sample(contact + 0.18, contact, 0.12, 0.18, reach, MeleeLunge.Ease.SMOOTH)
	var windup := MeleeLunge.sample(contact - 0.12 + 0.03, contact, 0.12, 0.18, reach, MeleeLunge.Ease.SMOOTH)
	_check(
		"MeleeLunge peaks at the contact frame and returns, and the Hobgoblin lunge is unchanged",
		sheet != null and is_equal_approx(sheet.melee_lunge_distance, 16.0) and is_equal_approx(sheet.melee_lunge_extend, 0.12) and is_equal_approx(sheet.melee_lunge_recover, 0.18) and sheet.melee_lunge_ease == MeleeLunge.Ease.SMOOTH and knight_sheet != null and is_equal_approx(knight_sheet.melee_lunge_distance, 12.0) and is_equal_approx(knight_sheet.melee_lunge_extend, 0.18) and is_equal_approx(knight_sheet.melee_lunge_recover, 0.24) and knight_sheet.melee_lunge_ease == MeleeLunge.Ease.SMOOTH and bucket_sheet.melee_lunge_distance == 0.0 and is_equal_approx(contact, 7.0 / 13.0) and peak.distance_to(reach) < 0.01 and home.length() < 0.01 and windup.length() < reach.length() * 0.2 and windup.length() > 1.0 and down.y > 15.0 and absf(down.x) < 0.01 and absf(slant.x) > 8.0 and slant.y > 8.0 and crowded.length() > 0.5 and crowded.length() < 2.5
	)

	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var hob := sim.add_unit(_unit(&"hobgoblin"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(360.0, 420.0))
	var foe := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(460.0, 420.0))
	foe.attack = 0
	foe.move_speed = 0.0
	var view := UnitView.new()
	root.add_child(view)
	view.setup(hob)
	var sprite := view.get_node("UnitSprite") as UnitBattleSprite
	var shadow := view.get_node("Shadow") as Node2D
	var shadow_at := shadow.position
	var world: Vector2 = hob.position
	var anchor: Vector2 = view.position
	view.begin_melee_lunge(foe.position, foe.radius)
	var at_contact: Vector2 = sprite.sample_melee_lunge(contact)
	var feet := Vector2(0.0, -sprite.presentation.ground_offset * sprite.scale.y)
	var extended := at_contact.length() > 15.0 and sprite.position.distance_to(feet + at_contact) < 0.05 and hob.position == world and view.position == anchor and shadow.position == shadow_at and absf(sprite.rotation) < 0.001 and is_equal_approx(sprite.scale.x, sprite.scale.y)
	sprite.sample_melee_lunge(contact + sheet.melee_lunge_recover)
	var returned := sprite.position.distance_to(feet) < 0.05 and shadow.position == shadow_at
	view.begin_melee_lunge(foe.position, foe.radius)
	var restarted: Vector2 = sprite.sample_melee_lunge(0.0)
	var again: Vector2 = sprite.sample_melee_lunge(contact)
	_check(
		"the Hobgoblin lunge stays visual, peaks once, and does not accumulate",
		extended and returned and restarted.length() < 0.05 and again.length() < 16.5 and again.length() > 15.0 and hob.position == world,
		"peak %.2f again %.2f" % [at_contact.length(), again.length()]
	)
	view.queue_free()

	var plain := UnitView.new()
	root.add_child(plain)
	var bucket := sim.add_unit(_unit(&"scumbucket"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0))
	plain.setup(bucket)
	var bucket_sprite := plain.get_node("UnitSprite") as UnitBattleSprite
	var bucket_feet := bucket_sprite.position
	plain.begin_melee_lunge(foe.position, foe.radius)
	bucket_sprite.sample_melee_lunge(0.4)
	_check("a unit without MeleeLunge stays on its planted sprite position", bucket_sprite.position.distance_to(bucket_feet) < 0.05 and bucket_sprite.melee_lunge_offset().length() < 0.01)
	plain.queue_free()
	var knight_view := UnitView.new()
	root.add_child(knight_view)
	var knight := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0))
	knight_view.setup(knight)
	var knight_sprite := knight_view.get_node("UnitSprite") as UnitBattleSprite
	var knight_shadow := knight_view.get_node("Shadow") as Node2D
	var knight_shadow_at := knight_shadow.position
	var knight_world: Vector2 = knight.position
	var knight_anchor: Vector2 = knight_view.position
	var knight_contact := UnitBattleSprite.attack_contact_seconds(&"knight")
	knight_view.begin_melee_lunge(foe.position, foe.radius)
	var knight_peak: Vector2 = knight_sprite.sample_melee_lunge(knight_contact)
	var knight_feet := Vector2(0.0, -knight_sprite.presentation.ground_offset * knight_sprite.scale.y)
	knight_view.play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
	_check(
		"the Knight lunge is visual, peaks at contact frame 5, and a significant hit clears it without a jolt",
		is_equal_approx(knight_contact, 4.0 / 11.0) and knight_peak.length() > 10.0 and knight_peak.length() <= 12.0 and knight.position == knight_world and knight_view.position == knight_anchor and knight_shadow.position == knight_shadow_at and knight_view.jolt_offset() == Vector2.ZERO and knight_sprite.animation == &"hit" and knight_sprite.melee_lunge_offset().length() < 0.01 and knight_sprite.position.distance_to(knight_feet) < 0.05
	)
	knight_view.queue_free()

	var gobber_sheet := UnitBattleSprite.presentation_for(&"business_gobber")
	var frame_time := 1.0 / 13.0
	var damage_contact := UnitBattleSprite.attack_contact_seconds(&"business_gobber")
	var lunge_contact := damage_contact - 2.0 * frame_time
	var gobber_view := UnitView.new()
	root.add_child(gobber_view)
	var gobber := sim.add_unit(_unit(&"business_gobber"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 300.0))
	var gobber_world: Vector2 = gobber.position
	gobber_view.setup(gobber)
	var gobber_sprite := gobber_view.get_node("UnitSprite") as UnitBattleSprite
	gobber_view.begin_melee_lunge(foe.position, foe.radius)
	var stepping: Vector2 = gobber_sprite.sample_melee_lunge(lunge_contact - frame_time * 0.5)
	var arrived: Vector2 = gobber_sprite.sample_melee_lunge(lunge_contact)
	var held_out: Vector2 = gobber_sprite.sample_melee_lunge(lunge_contact + frame_time)
	var pulling_back: Vector2 = gobber_sprite.sample_melee_lunge(lunge_contact + 3.5 * frame_time)
	var hob_early_return: Vector2 = MeleeLunge.sample(contact + frame_time, contact, 0.12, 0.18, reach, MeleeLunge.Ease.SMOOTH)
	_check(
		"Business Gobber steps with the suitcase and Hobgoblin still returns on the contact frame",
		gobber_sheet.melee_lunge_lead_frames == 2 and gobber_sheet.melee_lunge_hold_frames == 2 and is_equal_approx(damage_contact, 13.0 / 13.0) and is_equal_approx(lunge_contact, 11.0 / 13.0) and stepping.length() > 1.0 and stepping.length() < arrived.length() and arrived.length() > 15.0 and held_out.distance_to(arrived) < 0.01 and pulling_back.length() < arrived.length() * 0.85 and pulling_back.length() > 1.0 and hob_early_return.length() < reach.length() * 0.85 and sheet.melee_lunge_lead_frames == 0 and sheet.melee_lunge_hold_frames == 0 and gobber.position == gobber_world,
		"step %.2f peak %.2f hold %.2f back %.2f hob %.2f" % [stepping.length(), arrived.length(), held_out.length(), pulling_back.length(), hob_early_return.length()]
	)
	gobber_view.queue_free()


func _test_charm() -> void:
	print("--- charm ---")
	var strike := _strike()
	var footman := _unit(&"footman")
	var open := BattleSimulation.new(BattleSetup.ARENA)
	var friendly := open.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0))
	var turned := open.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1180.0, 80.0))
	var other := open.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1180.0, 640.0))
	friendly.move_speed = 0.0
	turned.move_speed = 0.0
	other.move_speed = 0.0
	var health_before := turned.health
	var attack_before := turned.attack
	turned.health = 41
	var applied := open.apply_charm(turned.id, BattleUnit.Team.FRIENDLY)
	_check(
		"the first Charm switches allegiance, keeps stats, and moves one living count",
		applied and turned.team == BattleUnit.Team.FRIENDLY and turned.home_team == BattleUnit.Team.ENEMY and turned.health == 41 and turned.attack == attack_before and turned.max_health == health_before and is_equal_approx(turned.charm_remaining, BattleSimulation.CHARM_DURATION) and open.alive_count(BattleUnit.Team.FRIENDLY) == 2 and open.alive_count(BattleUnit.Team.ENEMY) == 1 and open.result == BattleSimulation.Result.ONGOING
	)
	_tick_for(open, 1.0)
	var refreshed := open.apply_charm(turned.id, BattleUnit.Team.FRIENDLY, 10.0)
	_check(
		"reapplying Charm refreshes the duration and does not stack a second timer",
		refreshed and turned.team == BattleUnit.Team.FRIENDLY and turned.charm_remaining > 9.0 and is_equal_approx(turned.charm_remaining, 10.0) and open.alive_count(BattleUnit.Team.FRIENDLY) == 2
	)
	var reversed := open.apply_charm(turned.id, BattleUnit.Team.ENEMY, 0.25)
	_tick_for(open, 0.25)
	_check(
		"the original side can charm them back, and expiry still restores home_team",
		reversed and turned.home_team == BattleUnit.Team.ENEMY and turned.team == BattleUnit.Team.ENEMY and turned.charm_remaining == 0.0 and open.alive_count(BattleUnit.Team.FRIENDLY) == 1 and open.alive_count(BattleUnit.Team.ENEMY) == 2 and open.result == BattleSimulation.Result.ONGOING
	)

	var pair := BattleSimulation.new(BattleSetup.ARENA)
	var anchor := pair.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 200.0))
	var first := pair.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1000.0, 200.0))
	var second := pair.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1100.0, 200.0))
	var keeper := pair.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1200.0, 200.0))
	anchor.move_speed = 0.0
	first.move_speed = 0.0
	second.move_speed = 0.0
	keeper.move_speed = 0.0
	pair.apply_charm(first.id, BattleUnit.Team.FRIENDLY, 0.25)
	pair.apply_charm(second.id, BattleUnit.Team.FRIENDLY, 1.0)
	_tick_for(pair, 0.25)
	_check(
		"two Charm timers run independently",
		first.team == BattleUnit.Team.ENEMY and first.charm_remaining == 0.0 and second.team == BattleUnit.Team.FRIENDLY and second.charm_remaining > 0.5 and pair.alive_count(BattleUnit.Team.FRIENDLY) == 2 and pair.alive_count(BattleUnit.Team.ENEMY) == 2
	)

	var doomed := BattleSimulation.new(BattleSetup.ARENA)
	var player := doomed.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 300.0))
	var borrowed := doomed.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1000.0, 300.0))
	var holdout := doomed.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1200.0, 300.0))
	player.move_speed = 0.0
	borrowed.move_speed = 0.0
	holdout.move_speed = 0.0
	doomed.apply_charm(borrowed.id, BattleUnit.Team.FRIENDLY, 0.25)
	doomed.inflict_damage(borrowed, borrowed.health, player.id)
	_check(
		"death during Charm clears it and decrements only the current side",
		not borrowed.alive and borrowed.charm_remaining == 0.0 and borrowed.team == BattleUnit.Team.FRIENDLY and doomed.alive_count(BattleUnit.Team.FRIENDLY) == 1 and doomed.alive_count(BattleUnit.Team.ENEMY) == 1 and not doomed.apply_charm(borrowed.id, BattleUnit.Team.ENEMY, 10.0) and doomed.result == BattleSimulation.Result.ONGOING
	)
	doomed.inflict_damage(player, player.health)
	doomed.tick()
	_check("a second death does not decrement the charmed soldier again", doomed.alive_count(BattleUnit.Team.FRIENDLY) == 0 and doomed.alive_count(BattleUnit.Team.ENEMY) == 1 and doomed.result == BattleSimulation.Result.DEFEAT)

	var last := BattleSimulation.new(BattleSetup.ARENA)
	last.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 400.0))
	var final_enemy := last.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1000.0, 400.0))
	last.apply_charm(final_enemy.id, BattleUnit.Team.FRIENDLY)
	_check(
		"charming the last enemy wins with the updated living counts",
		last.result == BattleSimulation.Result.VICTORY and last.alive_count(BattleUnit.Team.FRIENDLY) == 2 and last.alive_count(BattleUnit.Team.ENEMY) == 0 and final_enemy.team == BattleUnit.Team.FRIENDLY
	)

	var fading := BattleSimulation.new(BattleSetup.ARENA)
	var survivor := fading.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 480.0))
	var temporary := fading.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1000.0, 480.0))
	var rival := fading.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1200.0, 480.0))
	survivor.move_speed = 0.0
	temporary.move_speed = 0.0
	rival.move_speed = 0.0
	fading.apply_charm(temporary.id, BattleUnit.Team.FRIENDLY, 0.25)
	fading.inflict_damage(survivor, survivor.health)
	_tick_for(fading, 0.25)
	_check(
		"Charm expiry can defeat the player once the converted soldier returns",
		temporary.team == BattleUnit.Team.ENEMY and temporary.home_team == BattleUnit.Team.ENEMY and fading.alive_count(BattleUnit.Team.FRIENDLY) == 0 and fading.alive_count(BattleUnit.Team.ENEMY) == 2 and fading.result == BattleSimulation.Result.DEFEAT
	)

	var immune := BattleSimulation.new(BattleSetup.ARENA)
	var slave := immune.add_unit(_unit(&"slave"), strike, BattleUnit.Team.ENEMY, Vector2(400.0, 400.0))
	var corpse := immune.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(500.0, 400.0))
	immune.inflict_damage(corpse, corpse.health)
	_check(
		"a Human Slave and a dead soldier cannot be charmed",
		slave.charm_immune and not footman.charm_immune and not immune.apply_charm(slave.id, BattleUnit.Team.FRIENDLY) and slave.team == BattleUnit.Team.ENEMY and slave.charm_remaining == 0.0 and not immune.apply_charm(corpse.id, BattleUnit.Team.FRIENDLY) and immune.alive_count(BattleUnit.Team.ENEMY) == 1
	)

	var guarded := BattleSimulation.new(BattleSetup.ARENA)
	var guarded_friend := guarded.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 520.0))
	var guarded_enemy := guarded.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(400.0, 520.0))
	guarded.protect_enemies_from_charm()
	var later_enemy := guarded.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(460.0, 520.0))
	_check(
		"boss protection immunises current and later enemies only",
		guarded_enemy.charm_immune and later_enemy.charm_immune and not guarded_friend.charm_immune and not guarded.apply_charm(guarded_enemy.id, BattleUnit.Team.FRIENDLY) and guarded_enemy.team == BattleUnit.Team.ENEMY
	)
	var session := GameSession.new()
	var region: RegionData = _content.get_region(&"region_1")
	var boss_sim := BattleSetup.create_encounter_battle(_content, session.army, region.find_node(&"boss"), _field(session.army, [&"footman"]))
	var plain_sim := BattleSetup.create_encounter_battle(_content, session.army, region.find_node(&"start"), _field(session.army, [&"footman"]))
	var boss_enemy: BattleUnit = boss_sim.units.filter(func(unit): return unit.team == BattleUnit.Team.ENEMY)[0]
	var plain_enemy: BattleUnit = plain_sim.units.filter(func(unit): return unit.team == BattleUnit.Team.ENEMY)[0]
	var boss_friend: BattleUnit = boss_sim.units.filter(func(unit): return unit.team == BattleUnit.Team.FRIENDLY)[0]
	_check(
		"a boss encounter immunises its enemies and an ordinary battle does not",
		boss_enemy.charm_immune and not boss_friend.charm_immune and not plain_enemy.charm_immune and not boss_sim.apply_charm(boss_enemy.id, BattleUnit.Team.FRIENDLY)
	)

	var minds := BattleSimulation.new(BattleSetup.ARENA)
	var ally := minds.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(200.0, 300.0))
	var convert := minds.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(230.0, 300.0))
	var distant := minds.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1100.0, 300.0))
	ally.move_speed = 0.0
	convert.move_speed = 0.0
	distant.move_speed = 0.0
	ally.target_id = convert.id
	convert.target_id = ally.id
	minds.apply_charm(convert.id, BattleUnit.Team.FRIENDLY, 10.0)
	minds.tick()
	_check(
		"both sides drop the newly friendly target and the convert can fight its old side",
		ally.target_id != convert.id and convert.target_id != ally.id and convert.target_id == distant.id and ally.target_id == distant.id and convert.team == BattleUnit.Team.FRIENDLY
	)

	var swing := BattleSimulation.new(BattleSetup.ARENA)
	var attacker := swing.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var victim := swing.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(418.0, 400.0))
	var witness := swing.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1100.0, 400.0))
	attacker.move_speed = 0.0
	victim.move_speed = 0.0
	witness.move_speed = 0.0
	swing.tick()
	var victim_health := victim.health
	var attacker_health := attacker.health
	swing.apply_charm(victim.id, BattleUnit.Team.FRIENDLY, 10.0)
	_tick_for(swing, 2.0)
	_check(
		"a queued melee strike does not land once the target is an ally",
		victim.health == victim_health and attacker.health == attacker_health and victim.team == BattleUnit.Team.FRIENDLY and swing.result == BattleSimulation.Result.ONGOING
	)

	var volley := BattleSimulation.new(BattleSetup.ARENA)
	var shooter := volley.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(100.0, 500.0))
	var mark := volley.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(760.0, 500.0))
	var spare := volley.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(200.0, 640.0))
	shooter.move_speed = 0.0
	mark.move_speed = 0.0
	spare.move_speed = 0.0
	var shot := volley.launch_projectile(shooter.position, mark.position, shooter.team, shooter.id, mark.id, null, 8)
	var launched_team := shot.team
	volley.apply_charm(shooter.id, BattleUnit.Team.FRIENDLY, 10.0)
	_tick_for(volley, 2.0)
	_check(
		"a projectile keeps the allegiance it was launched with after its source is charmed",
		shot.team == launched_team and shot.team == BattleUnit.Team.ENEMY and shooter.team == BattleUnit.Team.FRIENDLY and mark.health < mark.max_health and volley.result == BattleSimulation.Result.ONGOING
	)

	var block := BattleSimulation.new(BattleSetup.ARENA)
	var spotter := block.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0))
	var member := block.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(900.0, 80.0))
	var partner := block.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(940.0, 80.0))
	spotter.move_speed = 0.0
	var formed := block.add_group(_content.get_formation(&"line"), Vector2.LEFT, [member.id, partner.id])
	block.apply_charm(member.id, BattleUnit.Team.FRIENDLY, 10.0)
	_check(
		"Charm removes the soldier from a formation they would otherwise keep marching with",
		formed != null and member.group_id == BattleUnit.NO_GROUP and not formed.member_ids.has(member.id) and partner.group_id == formed.id and formed.member_ids.has(partner.id)
	)


func _test_charm_edges() -> void:
	print("--- charm edges ---")
	var strike := _strike()
	var footman := _unit(&"footman")
	var alternating := BattleSimulation.new(BattleSetup.ARENA)
	var ally := alternating.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0))
	var subject := alternating.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(160.0, 80.0))
	var keeper := alternating.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1180.0, 640.0))
	ally.move_speed = 0.0
	subject.move_speed = 0.0
	keeper.move_speed = 0.0
	var to_enemy := alternating.apply_charm(subject.id, BattleUnit.Team.ENEMY, 10.0)
	_check(
		"the first switch of an alternating Charm moves one living count",
		to_enemy and subject.team == BattleUnit.Team.ENEMY and subject.home_team == BattleUnit.Team.FRIENDLY and is_equal_approx(subject.charm_remaining, 10.0) and alternating.alive_count(BattleUnit.Team.FRIENDLY) == 1 and alternating.alive_count(BattleUnit.Team.ENEMY) == 2
	)
	_tick_for(alternating, 0.5)
	_check(
		"time passing does not switch the charmed unit again",
		subject.team == BattleUnit.Team.ENEMY and subject.home_team == BattleUnit.Team.FRIENDLY and subject.charm_remaining > 9.4 and subject.charm_remaining < 9.6 and alternating.alive_count(BattleUnit.Team.FRIENDLY) == 1 and alternating.alive_count(BattleUnit.Team.ENEMY) == 2
	)
	var back_home := alternating.apply_charm(subject.id, BattleUnit.Team.FRIENDLY, 10.0)
	_check(
		"charming the unit back restores its original side and one living count",
		back_home and subject.team == BattleUnit.Team.FRIENDLY and subject.home_team == BattleUnit.Team.FRIENDLY and is_equal_approx(subject.charm_remaining, 10.0) and alternating.alive_count(BattleUnit.Team.FRIENDLY) == 2 and alternating.alive_count(BattleUnit.Team.ENEMY) == 1
	)
	_tick_for(alternating, 0.5)
	var away_again := alternating.apply_charm(subject.id, BattleUnit.Team.ENEMY, 0.25)
	_check(
		"a second switch away from home moves exactly one living count",
		away_again and subject.team == BattleUnit.Team.ENEMY and subject.home_team == BattleUnit.Team.FRIENDLY and is_equal_approx(subject.charm_remaining, 0.25) and alternating.alive_count(BattleUnit.Team.FRIENDLY) == 1 and alternating.alive_count(BattleUnit.Team.ENEMY) == 2
	)
	_tick_for(alternating, 0.25)
	_check(
		"the final Charm expires back to home_team once",
		subject.team == BattleUnit.Team.FRIENDLY and subject.home_team == BattleUnit.Team.FRIENDLY and subject.charm_remaining == 0.0 and alternating.alive_count(BattleUnit.Team.FRIENDLY) == 2 and alternating.alive_count(BattleUnit.Team.ENEMY) == 1 and alternating.result == BattleSimulation.Result.ONGOING
	)

	var refreshed := BattleSimulation.new(BattleSetup.ARENA)
	var partner := refreshed.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 200.0))
	var returned := refreshed.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(160.0, 200.0))
	var watcher := refreshed.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1180.0, 200.0))
	partner.move_speed = 0.0
	returned.move_speed = 0.0
	watcher.move_speed = 0.0
	refreshed.apply_charm(returned.id, BattleUnit.Team.ENEMY, 10.0)
	refreshed.apply_charm(returned.id, BattleUnit.Team.FRIENDLY, 10.0)
	_tick_for(refreshed, 1.0)
	var friendly_before := refreshed.alive_count(BattleUnit.Team.FRIENDLY)
	var enemy_before := refreshed.alive_count(BattleUnit.Team.ENEMY)
	var renewed := refreshed.apply_charm(returned.id, BattleUnit.Team.FRIENDLY, 0.25)
	_check(
		"refreshing Charm on the original side replaces the timer without moving living counts",
		renewed and returned.team == BattleUnit.Team.FRIENDLY and returned.home_team == BattleUnit.Team.FRIENDLY and is_equal_approx(returned.charm_remaining, 0.25) and refreshed.alive_count(BattleUnit.Team.FRIENDLY) == friendly_before and refreshed.alive_count(BattleUnit.Team.ENEMY) == enemy_before and friendly_before == 2 and enemy_before == 1
	)
	_tick_for(refreshed, 0.25)
	_check(
		"expiry after that refresh leaves the unit at home without another transfer",
		returned.team == BattleUnit.Team.FRIENDLY and returned.home_team == BattleUnit.Team.FRIENDLY and returned.charm_remaining == 0.0 and refreshed.alive_count(BattleUnit.Team.FRIENDLY) == 2 and refreshed.alive_count(BattleUnit.Team.ENEMY) == 1 and refreshed.result == BattleSimulation.Result.ONGOING
	)

	var protected := _counter_encounter(1, [_reserve_stack(2)], 0.5, [_enemy_wave(0.5, &"line", 2, Vector2.ZERO)])
	protected.protect_enemies_from_charm()
	var opening: BattleUnit = protected.units[0]
	var players := _player_group(protected, &"line", 2, Vector2(280.0, 400.0))
	for unit in protected.units:
		unit.move_speed = 0.0
		unit.attack = 0
	var before_spawn := protected.units.size()
	_tick_for(protected, 0.5)
	var spawned_immune := protected.units.size() == before_spawn + 4
	var saw_wave := false
	var saw_reserve := false
	for group in protected.groups:
		if group.member_ids.is_empty() or group.member_ids[0] < before_spawn:
			continue
		if group.formation.id == &"line" and group.member_ids.size() == 2:
			saw_wave = true
		if group.formation.id == &"wedge" and group.member_ids.size() == 2:
			saw_reserve = true
		for member_id in group.member_ids:
			var spawned: BattleUnit = protected.units[member_id]
			if spawned.team != BattleUnit.Team.ENEMY or not spawned.charm_immune:
				spawned_immune = false
	var recruit: BattleUnit = protected.units[players.member_ids[0]]
	var charmed_recruit := protected.apply_charm(recruit.id, BattleUnit.Team.ENEMY, 10.0)
	_check(
		"a scheduled wave and reserve inherit boss Charm protection, and friendlies stay charmable",
		opening.team == BattleUnit.Team.ENEMY and opening.charm_immune and not protected.apply_charm(opening.id, BattleUnit.Team.FRIENDLY) and spawned_immune and saw_wave and saw_reserve and not recruit.charm_immune and charmed_recruit and recruit.team == BattleUnit.Team.ENEMY and recruit.home_team == BattleUnit.Team.FRIENDLY and protected.result == BattleSimulation.Result.ONGOING
	)


func _gobber_bribe_sim(pad: int) -> Dictionary:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var strike := _strike()
	for extra in pad:
		var filler := sim.add_unit(_unit(&"footman"), strike, BattleUnit.Team.FRIENDLY, Vector2(40.0, 40.0))
		filler.move_speed = 0.0
		filler.attack = 0
		filler.attack_range = 0.0
	var gobber := sim.add_unit(_unit(&"business_gobber"), strike, BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var target := sim.add_unit(_unit(&"footman"), strike, BattleUnit.Team.ENEMY, Vector2(418.0, 400.0))
	var keeper := sim.add_unit(_unit(&"footman"), strike, BattleUnit.Team.ENEMY, Vector2(1100.0, 400.0))
	gobber.move_speed = 0.0
	target.move_speed = 0.0
	target.attack = 0
	target.max_health = 400
	target.health = 400
	keeper.move_speed = 0.0
	keeper.attack = 0
	return {"sim": sim, "gobber": gobber, "target": target, "keeper": keeper}


func _await_gobber_hit(sim: BattleSimulation, target: BattleUnit, limit: int) -> int:
	var before := target.health
	var steps := 0
	while target.health == before and target.alive and sim.result == BattleSimulation.Result.ONGOING and steps < limit:
		sim.tick()
		steps += 1
	return before - target.health


func _test_gobber_charm() -> void:
	print("--- business gobber charm ---")
	var data := _unit(&"business_gobber")
	var copied := _gobber_bribe_sim(0)
	var copied_gobber: BattleUnit = copied["gobber"]
	var repeated := BattleSimulation.charm_proc(12, 3, 7, 0.2) == BattleSimulation.charm_proc(12, 3, 7, 0.2)
	var charm_hits := 0
	var charm_misses := 0
	var separated := false
	for sample in 80:
		if BattleSimulation.charm_proc(sample, 1, 2, 0.2):
			charm_hits += 1
		else:
			charm_misses += 1
		if BattleSimulation.charm_proc(sample, 1, 2, 0.5) != BattleSimulation.poison_proc(sample, 1, 2, 0.5):
			separated = true
	var poison_before := BattleSimulation.poison_proc(12, 3, 7, 0.5)
	BattleSimulation.charm_proc(12, 3, 7, 0.2)
	_check(
		"Business Gobber is configured for a 30 percent Charm of 6 seconds, on her own roll",
		is_equal_approx(data.charm_chance, 0.3) and is_equal_approx(data.charm_duration, 6.0) and is_equal_approx(_unit(&"footman").charm_chance, 0.0) and is_equal_approx(copied_gobber.charm_chance, 0.3) and is_equal_approx(copied_gobber.charm_duration, 6.0) and repeated and not BattleSimulation.charm_proc(4, 1, 2, 0.0) and BattleSimulation.charm_proc(4, 1, 2, 1.0) and charm_hits > 0 and charm_misses > 0 and separated and poison_before == BattleSimulation.poison_proc(12, 3, 7, 0.5) and not BattleSimulation.poison_proc(4, 1, 2, 0.0) and BattleSimulation.poison_proc(4, 1, 2, 1.0)
	)

	var proc_pad := -1
	var miss_pad := -1
	var proc_drop := 0
	var miss_drop := 0
	for pad in 48:
		var trial := _gobber_bribe_sim(pad)
		var trial_target: BattleUnit = trial["target"]
		var drop := _await_gobber_hit(trial["sim"], trial_target, 90)
		if drop <= 0:
			continue
		if trial_target.team == BattleUnit.Team.FRIENDLY:
			if proc_pad < 0:
				proc_pad = pad
				proc_drop = drop
		elif miss_pad < 0:
			miss_pad = pad
			miss_drop = drop
		if proc_pad >= 0 and miss_pad >= 0:
			break
	var proc_again := _gobber_bribe_sim(proc_pad)
	var proc_target: BattleUnit = proc_again["target"]
	var proc_again_drop := _await_gobber_hit(proc_again["sim"], proc_target, 90)
	var miss_again := _gobber_bribe_sim(miss_pad)
	var miss_target: BattleUnit = miss_again["target"]
	var miss_again_drop := _await_gobber_hit(miss_again["sim"], miss_target, 90)
	_check(
		"a successful suitcase hit Charms when the 30 percent roll succeeds, and the same setup repeats",
		proc_pad >= 0 and proc_target.team == BattleUnit.Team.FRIENDLY and proc_target.home_team == BattleUnit.Team.ENEMY and is_equal_approx(proc_target.charm_remaining, 6.0) and proc_drop > 0 and proc_again_drop == proc_drop and proc_again["sim"].alive_count(BattleUnit.Team.FRIENDLY) == proc_pad + 2 and proc_again["sim"].alive_count(BattleUnit.Team.ENEMY) == 1
	)
	_check(
		"a successful suitcase hit still deals its damage when the Charm roll fails",
		miss_pad >= 0 and miss_target.team == BattleUnit.Team.ENEMY and miss_target.charm_remaining == 0.0 and miss_drop > 0 and miss_again_drop == miss_drop and miss_drop == proc_drop
	)

	var immune := _gobber_bribe_sim(0)
	var immune_gobber: BattleUnit = immune["gobber"]
	var immune_target: BattleUnit = immune["target"]
	immune_gobber.charm_chance = 1.0
	immune_target.charm_immune = true
	var immune_drop := _await_gobber_hit(immune["sim"], immune_target, 90)
	_check(
		"an immune target still takes the suitcase hit and is not Charmed",
		immune_drop > 0 and immune_target.charm_immune and immune_target.team == BattleUnit.Team.ENEMY and immune_target.charm_remaining == 0.0
	)

	var boss := _gobber_bribe_sim(0)
	var boss_gobber: BattleUnit = boss["gobber"]
	var boss_target: BattleUnit = boss["target"]
	boss["sim"].protect_enemies_from_charm()
	boss_gobber.charm_chance = 1.0
	var boss_drop := _await_gobber_hit(boss["sim"], boss_target, 90)
	_check(
		"a boss-protected enemy still takes the suitcase hit and is not Charmed",
		boss_drop > 0 and boss_target.charm_immune and boss["keeper"].charm_immune and not boss_gobber.charm_immune and boss_target.team == BattleUnit.Team.ENEMY and boss_target.charm_remaining == 0.0
	)

	var refresh := _gobber_bribe_sim(proc_pad)
	var refresh_gobber: BattleUnit = refresh["gobber"]
	var refresh_target: BattleUnit = refresh["target"]
	_await_gobber_hit(refresh["sim"], refresh_target, 90)
	refresh_gobber.attack = 0
	_tick_for(refresh["sim"], 1.0)
	var worn := refresh_target.charm_remaining
	var refresh_sim: BattleSimulation = refresh["sim"]
	var refresh_friendly := refresh_sim.alive_count(BattleUnit.Team.FRIENDLY)
	var refresh_enemy := refresh_sim.alive_count(BattleUnit.Team.ENEMY)
	var refreshed := refresh_sim.apply_charm(refresh_target.id, refresh_gobber.team, refresh_gobber.charm_duration)
	_check(
		"Charm already on Business Gobber's side refreshes to her configured duration without moving living counts",
		refreshed and worn < 5.5 and worn > 4.5 and refresh_target.team == BattleUnit.Team.FRIENDLY and refresh_target.home_team == BattleUnit.Team.ENEMY and is_equal_approx(refresh_target.charm_remaining, 6.0) and refresh_sim.alive_count(BattleUnit.Team.FRIENDLY) == refresh_friendly and refresh_sim.alive_count(BattleUnit.Team.ENEMY) == refresh_enemy
	)

	var reversal := _gobber_bribe_sim(proc_pad)
	var reversal_sim: BattleSimulation = reversal["sim"]
	var reversal_gobber: BattleUnit = reversal["gobber"]
	var reversal_target: BattleUnit = reversal["target"]
	_await_gobber_hit(reversal_sim, reversal_target, 90)
	var turned_back := reversal_sim.apply_charm(reversal_target.id, BattleUnit.Team.ENEMY, 10.0)
	reversal_gobber.charm_chance = 1.0
	var second_drop := _await_gobber_hit(reversal_sim, reversal_target, 180)
	_check(
		"a later suitcase hit can Charm the target back onto Business Gobber's side",
		turned_back and second_drop > 0 and reversal_target.team == BattleUnit.Team.FRIENDLY and reversal_target.home_team == BattleUnit.Team.ENEMY and is_equal_approx(reversal_target.charm_remaining, 6.0) and reversal_sim.result == BattleSimulation.Result.ONGOING
	)

	var evaded := _gobber_bribe_sim(0)
	var evaded_gobber: BattleUnit = evaded["gobber"]
	var evaded_target: BattleUnit = evaded["target"]
	evaded_gobber.charm_chance = 1.0
	evaded_target.evasion = 1.0
	var evaded_health := evaded_target.health
	_tick_for(evaded["sim"], 1.5)
	_check(
		"an evaded suitcase attack does not Charm",
		evaded_target.health == evaded_health and evaded_target.team == BattleUnit.Team.ENEMY and evaded_target.charm_remaining == 0.0
	)

	var cancelled := _gobber_bribe_sim(0)
	var cancelled_sim: BattleSimulation = cancelled["sim"]
	var cancelled_target: BattleUnit = cancelled["target"]
	var cancelled_health := cancelled_target.health
	cancelled_sim.tick()
	cancelled_sim.apply_charm(cancelled_target.id, BattleUnit.Team.FRIENDLY, 10.0)
	cancelled_target.charm_remaining = 2.0
	_tick_for(cancelled_sim, 1.2)
	_check(
		"a queued suitcase strike cancelled by allegiance does not Charm or refresh",
		cancelled_target.health == cancelled_health and cancelled_target.team == BattleUnit.Team.FRIENDLY and cancelled_target.charm_remaining > 0.0 and cancelled_target.charm_remaining < 2.0
	)

	var lethal := _gobber_bribe_sim(proc_pad)
	var lethal_target: BattleUnit = lethal["target"]
	lethal_target.health = 1
	_await_gobber_hit(lethal["sim"], lethal_target, 90)
	_check(
		"a killing suitcase hit deals its damage and does not Charm the corpse",
		not lethal_target.alive and lethal_target.team == BattleUnit.Team.ENEMY and lethal_target.charm_remaining == 0.0 and lethal["sim"].alive_count(BattleUnit.Team.ENEMY) == 1
	)

	var closed := BattleSimulation.new(BattleSetup.ARENA)
	closed.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0))
	var last := closed.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 80.0))
	var finished := closed.apply_charm(last.id, BattleUnit.Team.FRIENDLY)
	var closed_friendly := closed.alive_count(BattleUnit.Team.FRIENDLY)
	var closed_enemy := closed.alive_count(BattleUnit.Team.ENEMY)
	var after := closed.apply_charm(last.id, BattleUnit.Team.ENEMY, 10.0)
	_check(
		"Charm does not change allegiance after the battle has already ended",
		finished and closed.result == BattleSimulation.Result.VICTORY and not after and last.team == BattleUnit.Team.FRIENDLY and last.charm_remaining > 0.0 and closed.alive_count(BattleUnit.Team.FRIENDLY) == closed_friendly and closed.alive_count(BattleUnit.Team.ENEMY) == closed_enemy
	)


func _test_charm_victory() -> void:
	print("--- charm victory ---")
	var strike := _strike()
	var footman := _unit(&"footman")
	var clear := BattleSimulation.new(BattleSetup.ARENA)
	var winner := clear.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0))
	var survivor := clear.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(400.0, 80.0))
	var survivor_health := survivor.health
	var charmed := clear.apply_charm(survivor.id, BattleUnit.Team.FRIENDLY)
	var blocked := clear.apply_charm(survivor.id, BattleUnit.Team.ENEMY, 10.0)
	_check(
		"charming the last enemy wins, and the survivor stays alive on the friendly side",
		charmed and survivor.alive and survivor.health == survivor_health and survivor.team == BattleUnit.Team.FRIENDLY and survivor.home_team == BattleUnit.Team.ENEMY and survivor.charm_remaining > 0.0 and clear.result == BattleSimulation.Result.VICTORY and clear.alive_count(BattleUnit.Team.FRIENDLY) == 2 and clear.alive_count(BattleUnit.Team.ENEMY) == 0 and clear.units.size() == 2 and not blocked and winner.alive
	)

	var waved := _waved_battle(1, [_enemy_wave(30.0, &"line", 2, Vector2.ZERO)])
	var waved_enemy: BattleUnit = waved.units[0]
	waved.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 200.0))
	var before_wave := waved.units.size()
	waved.apply_charm(waved_enemy.id, BattleUnit.Team.FRIENDLY)
	_check(
		"charming the last enemy does not win while a reinforcement wave is pending",
		waved_enemy.alive and waved_enemy.team == BattleUnit.Team.FRIENDLY and waved.alive_count(BattleUnit.Team.ENEMY) == 0 and waved.units.size() == before_wave and waved.result == BattleSimulation.Result.ONGOING
	)

	var reserved := _counter_encounter(1, [_reserve_stack(2)], 30.0)
	var reserved_enemy: BattleUnit = reserved.units[0]
	_player_group(reserved, &"line", 2, Vector2(280.0, 400.0))
	var before_reserve := reserved.units.size()
	reserved.apply_charm(reserved_enemy.id, BattleUnit.Team.FRIENDLY)
	_check(
		"charming the last enemy does not win while a counter reserve is pending",
		reserved_enemy.alive and reserved_enemy.team == BattleUnit.Team.FRIENDLY and reserved.alive_count(BattleUnit.Team.ENEMY) == 0 and reserved.units.size() == before_reserve and reserved.result == BattleSimulation.Result.ONGOING
	)

	var killed := BattleSimulation.new(BattleSetup.ARENA)
	var killer := killed.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 320.0))
	var victim := killed.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1100.0, 320.0))
	killer.move_speed = 0.0
	killer.attack = 0
	victim.move_speed = 0.0
	killed.inflict_damage(victim, victim.health, killer.id)
	killed.tick()
	_check(
		"killing the last enemy still wins when nothing is pending",
		not victim.alive and killed.alive_count(BattleUnit.Team.ENEMY) == 0 and killed.result == BattleSimulation.Result.VICTORY
	)

	var reserved_kill := _counter_encounter(1, [_reserve_stack(2)], 30.0)
	var reserved_victim: BattleUnit = reserved_kill.units[0]
	var reserved_killer := _player_group(reserved_kill, &"line", 2, Vector2(280.0, 480.0))
	for member_id in reserved_killer.member_ids:
		reserved_kill.units[member_id].move_speed = 0.0
		reserved_kill.units[member_id].attack = 0
	reserved_victim.move_speed = 0.0
	reserved_victim.attack = 0
	reserved_kill.inflict_damage(reserved_victim, reserved_victim.health)
	reserved_kill.tick()
	_check(
		"killing the last enemy still wins while a counter reserve is pending",
		not reserved_victim.alive and reserved_kill.result == BattleSimulation.Result.VICTORY
	)

	var lost := BattleSimulation.new(BattleSetup.ARENA)
	var fallen := lost.add_unit(footman, strike, BattleUnit.Team.FRIENDLY, Vector2(80.0, 480.0))
	var standing := lost.add_unit(footman, strike, BattleUnit.Team.ENEMY, Vector2(1100.0, 480.0))
	fallen.move_speed = 0.0
	standing.move_speed = 0.0
	standing.attack = 0
	lost.inflict_damage(fallen, fallen.health)
	lost.tick()
	_check(
		"the last friendly dying is still a defeat",
		not fallen.alive and standing.alive and lost.alive_count(BattleUnit.Team.FRIENDLY) == 0 and lost.result == BattleSimulation.Result.DEFEAT
	)


func _test_charm_indicator() -> void:
	print("--- charm indicator ---")
	var scene: PackedScene = load("res://scenes/battle/unit_view.tscn")
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var friendly := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(300.0, 300.0))
	var enemy := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(900.0, 300.0))
	var friendly_view: UnitView = scene.instantiate()
	var enemy_view: UnitView = scene.instantiate()
	root.add_child(friendly_view)
	root.add_child(enemy_view)
	friendly_view.setup(friendly)
	enemy_view.setup(enemy)
	friendly_view.set_process(false)
	enemy_view.set_process(false)
	await _paint_unit(friendly_view)
	var plain_floater := friendly_view.get_node("DamageFloater") as DamageFloater
	var plain_y := plain_floater.position.y
	var bare := not friendly_view.shows_charm() and friendly_view.charm_caption().is_empty() and friendly_view.observed_charm_paints() == 0
	friendly.charm_remaining = 10.0
	enemy.charm_remaining = 10.0
	await _paint_unit(friendly_view)
	await _paint_unit(enemy_view)
	var shown := friendly_view.shows_charm() and friendly_view.charm_caption() == "♥ 10.0s" and enemy_view.shows_charm() and enemy_view.charm_caption() == "♥ 10.0s"
	var raised := plain_floater.position.y
	friendly.charm_remaining = 9.84
	var paints_before := friendly_view.observed_charm_paints()
	await _paint_unit(friendly_view)
	var counted := friendly_view.charm_caption() == "♥ 9.8s" and friendly_view.observed_charm_paints() == paints_before + 1
	friendly.charm_remaining = 9.81
	await _paint_unit(friendly_view)
	var held := friendly_view.charm_caption() == "♥ 9.8s" and friendly_view.observed_charm_paints() == paints_before + 1
	friendly.charm_remaining = 10.0
	await _paint_unit(friendly_view)
	var refreshed := friendly_view.charm_caption() == "♥ 10.0s" and friendly_view.shows_charm()
	friendly.charm_remaining = 0.0
	await _paint_unit(friendly_view)
	var expired := not friendly_view.shows_charm() and friendly_view.charm_caption().is_empty() and is_equal_approx(plain_floater.position.y, plain_y)
	enemy.charm_remaining = 4.2
	await _paint_unit(enemy_view)
	sim.inflict_damage(enemy, enemy.health)
	await _paint_unit(enemy_view)
	var dead := not enemy.alive and enemy.charm_remaining == 0.0 and not enemy_view.shows_charm() and enemy_view.charm_caption().is_empty()
	_check(
		"the Charm countdown sits above the health bar and the damage number steps up with it",
		bare and shown and counted and held and refreshed and expired and dead and is_equal_approx(raised, plain_y - UnitView.CHARM_LINE)
	)
	friendly_view.queue_free()
	enemy_view.queue_free()


func _bribe_watch(chance: float) -> Dictionary:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var strike := _strike()
	var gobber := sim.add_unit(_unit(&"business_gobber"), strike, BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var target := sim.add_unit(_unit(&"knight"), strike, BattleUnit.Team.ENEMY, Vector2(418.0, 400.0))
	var keeper := sim.add_unit(_unit(&"knight"), strike, BattleUnit.Team.ENEMY, Vector2(1100.0, 400.0))
	gobber.move_speed = 0.0
	gobber.charm_chance = chance
	target.move_speed = 0.0
	target.attack = 0
	target.health = 400
	target.max_health = 400
	keeper.move_speed = 0.0
	keeper.attack = 0
	var bribes: Array[int] = []
	sim.unit_damaged.connect(func(unit_id: int, amount: int, attacker_id: int, _impact: int) -> void:
		if BriberyEffect.plays_for(sim.get_unit(attacker_id), amount):
			bribes.append(unit_id)
	)
	return {"sim": sim, "gobber": gobber, "target": target, "bribes": bribes}


func _test_bribery() -> void:
	print("--- bribery money ---")
	var art := BriberyEffect.money_texture() as AtlasTexture
	var plain := _bribe_watch(0.0)
	var plain_target: BattleUnit = plain["target"]
	var plain_drop := _await_gobber_hit(plain["sim"], plain_target, 90)
	var plain_bribes: Array = plain["bribes"]
	_check(
		"a suitcase hit plays money even when Charm does not proc",
		art != null and art.region == Rect2(0, 0, BriberyEffect.CELL, BriberyEffect.CELL) and art.atlas.get_width() == 1280 and art.filter_clip and is_equal_approx(BriberyEffect.DURATION, 0.45) and is_equal_approx(BriberyEffect.GROWTH, 1.3) and plain_drop > 0 and plain_target.team == BattleUnit.Team.ENEMY and plain_target.charm_remaining == 0.0 and plain_bribes.size() == 1 and int(plain_bribes[0]) == plain_target.id
	)

	var charmed := _bribe_watch(1.0)
	var charmed_target: BattleUnit = charmed["target"]
	_await_gobber_hit(charmed["sim"], charmed_target, 90)
	var charmed_bribes: Array = charmed["bribes"]
	_check(
		"a Charming suitcase hit still plays money",
		charmed_target.team == BattleUnit.Team.FRIENDLY and charmed_bribes.size() == 1
	)

	var immune := _bribe_watch(1.0)
	var immune_target: BattleUnit = immune["target"]
	immune_target.charm_immune = true
	var immune_drop := _await_gobber_hit(immune["sim"], immune_target, 90)
	var immune_bribes: Array = immune["bribes"]
	var boss := _bribe_watch(1.0)
	var boss_sim: BattleSimulation = boss["sim"]
	var boss_target: BattleUnit = boss["target"]
	boss_sim.protect_enemies_from_charm()
	var boss_drop := _await_gobber_hit(boss_sim, boss_target, 90)
	var boss_bribes: Array = boss["bribes"]
	_check(
		"immune and boss-protected targets still get the money effect",
		immune_drop > 0 and immune_target.team == BattleUnit.Team.ENEMY and immune_bribes.size() == 1 and boss_drop > 0 and boss_target.charm_immune and boss_target.team == BattleUnit.Team.ENEMY and boss_bribes.size() == 1
	)

	var evaded := _bribe_watch(1.0)
	var evaded_target: BattleUnit = evaded["target"]
	evaded_target.evasion = 1.0
	var evaded_health := evaded_target.health
	_tick_for(evaded["sim"], 1.5)
	var missed := _bribe_watch(1.0)
	var missed_sim: BattleSimulation = missed["sim"]
	var missed_target: BattleUnit = missed["target"]
	var missed_health := missed_target.health
	missed_sim.tick()
	missed_sim.apply_charm(missed_target.id, BattleUnit.Team.FRIENDLY, 10.0)
	_tick_for(missed_sim, 1.2)
	var other := BattleSimulation.new(BattleSetup.ARENA)
	var soldier := other.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0))
	var other_bribes: Array[int] = []
	other.unit_damaged.connect(func(unit_id: int, amount: int, attacker_id: int, _impact: int) -> void:
		if BriberyEffect.plays_for(other.get_unit(attacker_id), amount):
			other_bribes.append(unit_id)
	)
	other.inflict_damage(other.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(900.0, 200.0)), 4, soldier.id)
	var evaded_bribes: Array = evaded["bribes"]
	var missed_bribes: Array = missed["bribes"]
	_check(
		"evades, cancelled strikes, and other attackers do not play money",
		evaded_target.health == evaded_health and evaded_bribes.is_empty() and missed_target.health == missed_health and missed_bribes.is_empty() and other_bribes.is_empty() and not BriberyEffect.plays_for(soldier, 4) and not BriberyEffect.plays_for(null, 4) and not BriberyEffect.plays_for(plain["gobber"], 0)
	)

	var scene: PackedScene = load("res://scenes/battle/unit_view.tscn")
	var shown := BattleSimulation.new(BattleSetup.ARENA)
	var first := shown.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(300.0, 300.0))
	var second := shown.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(500.0, 300.0))
	var first_view: UnitView = scene.instantiate()
	var second_view: UnitView = scene.instantiate()
	root.add_child(first_view)
	root.add_child(second_view)
	first_view.setup(first)
	second_view.setup(second)
	first_view.set_process(false)
	second_view.set_process(false)
	first_view.play_bribery()
	var sprite := first_view.get_node("UnitSprite") as UnitBattleSprite
	var effect := sprite.get_node("Bribery") as BriberyEffect
	effect._process(0.2)
	var opened := effect.scale.x > BriberyEffect.START_SCALE and effect.scale.x < BriberyEffect.START_SCALE * BriberyEffect.GROWTH and effect.modulate.a < BriberyEffect.OPACITY and effect.modulate.a > 0.0
	first_view.play_bribery()
	second_view.play_bribery()
	var second_effect := second_view.get_node("UnitSprite").get_node("Bribery") as BriberyEffect
	var money_nodes := 0
	for child in sprite.get_children():
		if child.name == "Bribery":
			money_nodes += 1
	var restarted := money_nodes == 1 and effect.age() == 0.0 and is_equal_approx(effect.scale.x, BriberyEffect.START_SCALE) and effect != second_effect and is_equal_approx(effect.modulate.a, BriberyEffect.OPACITY)
	var status := first_view.get_node("Status") as Node2D
	var floater := first_view.get_node("DamageFloater") as Node2D
	var layered := effect.get_parent() == sprite and effect.z_index == 0 and status.z_index == 1 and floater.z_index == 3 and effect.texture == BriberyEffect.money_texture()
	effect._process(BriberyEffect.DURATION)
	_check(
		"money restarts on the same target, runs beside another target, and then clears",
		opened and restarted and layered and effect.is_queued_for_deletion() and is_instance_valid(second_effect) and not second_effect.is_queued_for_deletion()
	)
	first_view.queue_free()
	second_view.queue_free()


func _test_formation_identity() -> void:
	print("--- formation identity ---")
	var plain := _hit_damage(&"", &"slimebug")
	var phalanx := _hit_damage(&"phalanx", &"slimebug")
	var full := BattleSimulation.calculate_damage(_unit_of(&"footman"), _unit_of(&"slimebug"))
	_check("a phalanx takes 15 percent less damage", plain == full and phalanx == roundi(float(full) * BattleSimulation.PHALANX_INCOMING_SCALE), "plain %d phalanx %d" % [plain, phalanx])
	var others_full := true
	for formation_id in [&"line", &"wedge", &"column", &"loose"]:
		if _hit_damage(formation_id, &"slimebug") != plain:
			others_full = false
	_check("other formations and ungrouped units take full damage", _hit_damage(&"", &"slimebug") == plain and others_full)
	var foot_plain := _hit_damage(&"", &"footman")
	var foot_phalanx := _hit_damage(&"phalanx", &"footman")
	_check("phalanx reduction applies to every unit family", foot_phalanx == roundi(float(foot_plain) * BattleSimulation.PHALANX_INCOMING_SCALE) and foot_phalanx < foot_plain)
	_check("a phalanx does not reduce the damage it deals", _outgoing_damage() == full)
	_check("phalanx reduction never goes below minimum damage", _hit_damage(&"phalanx", &"slimebug", 9999) == BattleSimulation.MIN_DAMAGE and _hit_damage(&"", &"slimebug", 9999) == BattleSimulation.MIN_DAMAGE)
	_check("phalanx still moves at 55 percent speed and wedge still engages two ranks", is_equal_approx(_formation(&"phalanx").move_speed_scale, 0.55) and _formation(&"wedge").engage_ranks == 2 and is_equal_approx(_formation(&"loose").cohesion, 0.35))

	var wedge := _formation(&"wedge")
	var brought := BattleSetup.reinforcement_positions_for(wedge, 5)
	var centre := Vector2(BattleSetup.ARENA.get_center().x, BattleSetup.ARENA.get_center().y)
	var normal := FormationLayout.positions(wedge, 5, Vector2.RIGHT, centre)
	var shift := brought[0] - normal[0]
	var same_shape := is_zero_approx(shift.y)
	var min_x := brought[0].x
	var max_x := brought[0].x
	for index in brought.size():
		if brought[index] != normal[index] + shift:
			same_shape = false
		min_x = minf(min_x, brought[index].x)
		max_x = maxf(max_x, brought[index].x)
	var edge_x := BattleSetup.ARENA.position.x + BattleUnit.DEFAULT_RADIUS
	var tip_leads := brought[0].x == max_x and brought[0].x > brought[4].x
	var centred := _centroid_is(brought, Vector2(shift.x + centre.x, centre.y))
	_check("a reinforcing wedge keeps its shape, faces the enemy, and enters from the edge", same_shape and is_equal_approx(min_x, edge_x) and tip_leads and centred and is_equal_approx(brought[1].distance_to(brought[2]), wedge.front_spacing))

	var held := _form_battle(&"line", 3, Vector2(360.0, 420.0))
	var foe := _add_enemy(held["sim"], Vector2(900.0, 420.0))
	for member_id in held["group"].member_ids:
		held["sim"].units[member_id].target_id = foe.id
	var old_positions: PackedVector2Array = _all_positions(held["sim"])
	var old_anchor: Vector2 = held["group"].anchor
	var army := ArmyState.new()
	army.set_owned(&"slimebug", 5)
	BattleSetup.add_reinforcements(held["sim"], _content, army, &"slimebug", wedge)
	var kept: bool = held["sim"].groups[0].anchor == old_anchor and held["sim"].groups[0].member_ids.size() == 3
	for member_id in held["group"].member_ids:
		if held["sim"].units[member_id].position != old_positions[member_id] or held["sim"].units[member_id].target_id != foe.id:
			kept = false
	if held["sim"].units[foe.id].position != old_positions[foe.id]:
		kept = false
	var newcomers: FormationGroup = held["sim"].groups[1]
	_check("a reinforcing wedge is its own group and leaves the fight in place", kept and newcomers.formation.id == &"wedge" and newcomers.facing == Vector2.RIGHT and newcomers.member_ids.size() == 5)


func _test_enemy_formations() -> void:
	print("--- enemy formations ---")
	var line := _formation(&"line")
	var line_slots := true
	for count in [1, 5, 12]:
		var formed := BattleSetup.enemy_formation_positions(line, count)
		var legacy := BattleSetup.formation_positions(count, BattleSetup.ARENA, BattleUnit.Team.ENEMY)
		if not _same_point_set(formed, legacy):
			line_slots = false
	var unspecified := MapNodeData.new()
	unspecified.enemy_id = &"goblin"
	unspecified.enemy_count = 5
	var default_sim := BattleSetup.create_encounter_battle(_content, ArmyState.new(), unspecified, _none())
	var default_group: FormationGroup = default_sim.groups[0]
	_check("an encounter with no formation deploys an enemy line on the old slots", line_slots and default_sim.groups.size() == 1 and default_group.formation.id == &"line" and default_group.facing == Vector2.LEFT and _same_point_set(_team_positions(default_sim, BattleUnit.Team.ENEMY, &"slimebug"), BattleSetup.formation_positions(5, BattleSetup.ARENA, BattleUnit.Team.ENEMY)))

	var shapes_ok := true
	var facing_ok := true
	for formation_id in [&"line", &"phalanx", &"wedge", &"column", &"loose"]:
		var node := MapNodeData.new()
		node.enemy_id = &"goblin"
		node.enemy_count = 6
		node.enemy_formation_id = formation_id
		var sim := BattleSetup.create_encounter_battle(_content, ArmyState.new(), node, _none())
		var expected := BattleSetup.enemy_formation_positions(_formation(formation_id), 6)
		var group: FormationGroup = sim.groups[0]
		if sim.groups.size() != 1 or group.formation.id != formation_id or group.facing != Vector2.LEFT or not _same_positions(_team_positions(sim, BattleUnit.Team.ENEMY, &"slimebug"), expected):
			shapes_ok = false
		if group.facing.dot(Vector2.LEFT) < 0.99:
			facing_ok = false
		for member_id in group.member_ids:
			var member: BattleUnit = sim.units[member_id]
			if member.team != BattleUnit.Team.ENEMY or member.position.distance_to(group.slot_position(member.home_offset)) > 0.1 or not _in_enemy_half(member.position):
				shapes_ok = false
		if formation_id == &"wedge":
			var tip := _member_of_rank(sim, group, 0)
			var rear := _member_of_rank(sim, group, 2)
			if tip == null or rear == null or tip.position.x >= rear.position.x:
				facing_ok = false
	_check("each enemy formation uses its layout inside the enemy half", shapes_ok)
	_check("enemy formations face the player", facing_ok)

	var line_gain := _enemy_advance(&"line")
	var phalanx_gain := _enemy_advance(&"phalanx")
	_check("an enemy phalanx advances more slowly than an enemy line", phalanx_gain > 10.0 and phalanx_gain < line_gain * 0.75, "phalanx %.1f line %.1f" % [phalanx_gain, line_gain])
	var enemy_plain := _enemy_hit(&"")
	var enemy_phalanx := _enemy_hit(&"phalanx")
	var enemy_line := _enemy_hit(&"line")
	_check("phalanx damage reduction applies to enemy soldiers", enemy_phalanx == roundi(float(enemy_plain) * BattleSimulation.PHALANX_INCOMING_SCALE) and enemy_line == enemy_plain and enemy_phalanx < enemy_plain)

	var army := ArmyState.new()
	army.set_owned(&"footman", 3)
	var centre := Vector2(300.0, 400.0)
	var wedge := _formation(&"wedge")
	var player := BattleSetup.create_prepared_battle(_content, army, {&"footman": centre}, &"goblin", 5, 1.0, {&"footman": wedge})
	var player_group: FormationGroup = player.groups[0]
	var enemy_group: FormationGroup = player.groups[1]
	_check("player formations are unchanged by enemy formations", player_group.formation.id == &"wedge" and player_group.facing == Vector2.RIGHT and _same_positions(_team_positions(player, BattleUnit.Team.FRIENDLY, &"footman"), FormationLayout.positions(wedge, 3, Vector2.RIGHT, centre)) and enemy_group.formation.id == &"line" and enemy_group.facing == Vector2.LEFT)
	var ungrouped := BattleSetup.create_battle(_content, army, _none())
	var still_loose := true
	for unit in ungrouped.units:
		if unit.group_id != BattleUnit.NO_GROUP:
			still_loose = false
	var first := BattleSetup.create_first_battle(_content)
	for unit in first.units:
		if unit.group_id != BattleUnit.NO_GROUP:
			still_loose = false
	_check("ungrouped battles and the first battle stay ungrouped", still_loose and first.groups.is_empty() and ungrouped.groups.is_empty())


func _test_enemy_waves() -> void:
	print("--- enemy reinforcement waves ---")
	var region: RegionData = _content.get_region(&"region_1")
	var start: MapNodeData = region.find_node(&"start")
	var army := GameSession.new().army
	var encounter := BattleSetup.create_encounter_battle(_content, army, start, _field(army, [&"footman"]))
	var plain := BattleSetup.create_battle(_content, army, _field(army, [&"footman"]), start.enemy_id, start.enemy_count, start.enemy_stat_multiplier, BattleSetup.resolve_enemy_formation(_content, start.enemy_formation_id))
	_tick_for(encounter, 2.0)
	_tick_for(plain, 2.0)
	_check("an encounter without waves matches a battle with no waves", start.reinforcement_waves.is_empty() and _fingerprint(encounter) == _fingerprint(plain))

	var mixed := _enemy_wave(1.0, &"wedge", 2, Vector2.ZERO)
	var extra := ReinforcementStack.new()
	extra.enemy_id = &"goblin"
	extra.count = 2
	mixed.stacks.append(extra)
	var held := _waved_battle(1, [mixed])
	var before_ids: Array[int] = []
	var before_positions: PackedVector2Array = _all_positions(held)
	var before_targets: Array[int] = []
	var before_health: Array[int] = []
	var before_cooldowns: Array[float] = []
	for unit in held.units:
		before_ids.append(unit.id)
		before_targets.append(unit.target_id)
		before_health.append(unit.health)
		before_cooldowns.append(unit.cooldown_remaining)
	var before_anchor: Vector2 = held.groups[0].anchor
	var before_members: int = held.groups[0].member_ids.size()
	held.elapsed = 1.0
	var added: int = held.release_due_waves()
	var untouched: bool = added == 4 and held.groups.size() == 2 and held.groups[0].anchor == before_anchor and held.groups[0].member_ids.size() == before_members
	for index in before_ids.size():
		var unit: BattleUnit = held.units[index]
		if unit.position != before_positions[index] or unit.target_id != before_targets[index] or unit.health != before_health[index] or unit.cooldown_remaining != before_cooldowns[index]:
			untouched = false
	var wave_group: FormationGroup = held.groups[1]
	var expected := BattleSetup.enemy_entry_positions(_formation(&"wedge"), 4, Vector2.ZERO)
	var geometry: bool = wave_group.facing == Vector2.LEFT and wave_group.member_ids.size() == 4 and wave_group.formation.id == &"wedge"
	for member_id in wave_group.member_ids:
		var member: BattleUnit = held.units[member_id]
		if member.data.id != &"slimebug" or member.position.distance_to(expected[member_id - before_ids.size()]) > 0.1:
			geometry = false
	var tip := _member_of_rank(held, wave_group, 0)
	var rear := _member_of_rank(held, wave_group, 2)
	_check("a wave spawns its soldiers without touching the soldiers already there", untouched)
	_check("a reinforcement wave keeps the formation, facing the player", geometry and tip != null and rear != null and tip.position.x < rear.position.x)
	_check("releasing the same wave again adds nothing", held.release_due_waves() == 0 and held.units.size() == before_ids.size() + 4)

	var ordered := _waved_battle(2, [_enemy_wave(1.0, &"column", 2, Vector2.ZERO), _enemy_wave(1.0, &"line", 3, Vector2(0, 160)), _enemy_wave(2.0, &"phalanx", 1, Vector2.ZERO)])
	_keep_alive(ordered)
	var early: int = ordered.units.size()
	_tick_for(ordered, 0.5)
	var at_half: int = ordered.units.size()
	_tick_for(ordered, 0.5)
	var first_two: bool = ordered.groups.size() == 3 and ordered.groups[1].formation.id == &"column" and ordered.groups[1].member_ids.size() == 2 and ordered.groups[2].formation.id == &"line" and ordered.groups[2].member_ids.size() == 3
	var shifted: float = ordered.groups[2].anchor.y - ordered.groups[1].anchor.y
	var after_pair: int = ordered.units.size()
	_tick_for(ordered, 1.0)
	var compositions: bool = true
	for index in range(early, ordered.units.size()):
		if ordered.units[index].data.id != &"slimebug" or ordered.units[index].team != BattleUnit.Team.ENEMY:
			compositions = false
	_check("waves wait for their time, then arrive once and in order", at_half == early and first_two and after_pair == early + 5 and ordered.units.size() == early + 6 and ordered.groups[3].formation.id == &"phalanx" and ordered.groups[3].member_ids.size() == 1 and compositions and shifted > 40.0)

	var fighter := _waved_battle(1, [_enemy_wave(0.0, &"line", 1, Vector2.ZERO)])
	var entry := BattleSetup.enemy_entry_positions(_formation(&"line"), 1, Vector2.ZERO)[0]
	var bruiser_data: UnitData = _unit(&"footman").duplicate()
	bruiser_data.attack = 0
	bruiser_data.max_health = 400
	var bruiser := fighter.add_unit(bruiser_data, _strike(), BattleUnit.Team.FRIENDLY, entry + Vector2(-40.0, 0.0))
	var views: Array[UnitView] = []
	var fielded: Array[BattleUnit] = fighter.units
	fighter.enemy_wave_arrived.connect(func(start_index: int) -> void:
		for index in range(start_index, fielded.size()):
			var view := UnitView.new()
			view.name = "WaveView_%d" % index
			root.add_child(view)
			view.setup(fielded[index])
			views.append(view)
	)
	fighter.tick()
	var landed := 0
	while bruiser.health == bruiser.max_health and fighter.result == BattleSimulation.Result.ONGOING and landed < 40:
		fighter.tick()
		landed += 1
	var newcomer: BattleUnit = fighter.units[fighter.units.size() - 1]
	var view_ok: bool = views.size() == 1 and views[0].position.distance_to(views[0].projection.project(newcomer.position)) <= 0.01
	_check("a wave joins the fight on its arrival tick and gets a unit view", newcomer.group_id != BattleUnit.NO_GROUP and newcomer.target_id == bruiser.id and bruiser.health < bruiser.max_health and view_ok)
	for view in views:
		view.queue_free()

	var holding := _waved_battle(1, [_enemy_wave(1.0, &"line", 1, Vector2.ZERO)])
	var opener: BattleUnit = holding.units[0]
	var killer_data: UnitData = _unit(&"footman").duplicate()
	killer_data.attack = 500
	killer_data.max_health = 500
	holding.add_unit(killer_data, _strike(), BattleUnit.Team.FRIENDLY, opener.position + Vector2(-40.0, 0.0))
	holding.tick()
	var opener_hits := 0
	while opener.alive and holding.result == BattleSimulation.Result.ONGOING and opener_hits < 20:
		holding.tick()
		opener_hits += 1
	_check("the battle does not end while a wave is still scheduled", holding.result == BattleSimulation.Result.ONGOING and not opener.alive and holding.units.size() == 2)
	_tick_for(holding, 1.0)
	_check("the scheduled wave still arrives", holding.units.size() == 3 and holding.alive_count(BattleUnit.Team.ENEMY) == 1 and holding.result == BattleSimulation.Result.ONGOING)
	_run_to_end(holding)
	_check("victory comes after every wave has arrived and every enemy is dead", holding.result == BattleSimulation.Result.VICTORY and holding.alive_count(BattleUnit.Team.ENEMY) == 0)

	var doomed := _waved_battle(1, [_enemy_wave(3.0, &"line", 4, Vector2.ZERO)])
	var sacrifice := doomed.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, doomed.units[0].position + Vector2(-40.0, 0.0))
	sacrifice.health = 1
	var size_at_end: int = doomed.units.size()
	doomed.tick()
	for _i in 120:
		doomed.tick()
	_check("a finished battle does not spawn later waves", doomed.result == BattleSimulation.Result.DEFEAT and doomed.units.size() == size_at_end and doomed.release_due_waves() == 0)

	var left := _waved_battle(2, [_enemy_wave(0.75, &"wedge", 3, Vector2.ZERO), _enemy_wave(1.5, &"column", 2, Vector2(0, -60))])
	var right := _waved_battle(2, [_enemy_wave(0.75, &"wedge", 3, Vector2.ZERO), _enemy_wave(1.5, &"column", 2, Vector2(0, -60))])
	_keep_alive(left)
	_keep_alive(right)
	_tick_for(left, 3.0)
	_tick_for(right, 3.0)
	_check("two battles with the same waves stay identical", _fingerprint(left) == _fingerprint(right))


func _test_enemy_counters() -> void:
	print("--- enemy counter reserves ---")
	var army := GameSession.new().army
	var quiet := MapNodeData.new()
	quiet.enemy_id = &"goblin"
	quiet.enemy_count = 2
	quiet.counter_response_delay = 1.0
	var with_delay := BattleSetup.create_encounter_battle(_content, army, quiet, _field(army, [&"footman"]))
	var without := BattleSetup.create_battle(_content, army, _field(army, [&"footman"]), &"goblin", 2, 1.0, BattleSetup.resolve_enemy_formation(_content, &""))
	_tick_for(with_delay, 1.5)
	_tick_for(without, 1.5)
	_check("an encounter without reserves matches a battle with none", quiet.reserve_stacks.is_empty() and _fingerprint(with_delay) == _fingerprint(without))

	var table_ok := true
	var expected_counters := {
		&"phalanx": &"loose",
		&"wedge": &"line",
		&"column": &"line",
		&"line": &"wedge",
		&"loose": &"phalanx",
	}
	for formation_id in expected_counters:
		if FormationMatchups.counter_for(formation_id) != expected_counters[formation_id]:
			table_ok = false
		var trial := _counter_encounter(1, [_reserve_stack(1)], 0.0)
		_player_group(trial, formation_id, 2, Vector2(320.0, 400.0))
		trial.elapsed = 0.0
		var spawned: int = trial.release_counter_reinforcement()
		var counter: FormationGroup = trial.groups[trial.groups.size() - 1]
		if spawned != 1 or counter.formation.id != expected_counters[formation_id] or counter.facing != Vector2.LEFT or counter.objective_group_id < 0:
			table_ok = false
		if trial.release_counter_reinforcement() != 0:
			table_ok = false
	_check("each player formation draws its counter once", table_ok)

	var largest := _counter_encounter(1, [_reserve_stack(2)], 1.0)
	var small := _player_group(largest, &"line", 2, Vector2(280.0, 300.0))
	var big := _player_group(largest, &"phalanx", 5, Vector2(280.0, 520.0))
	largest.elapsed = 1.0
	largest.release_counter_reinforcement()
	_check("the largest living formation is the one answered", largest.groups[largest.groups.size() - 1].objective_group_id == big.id and largest.groups[largest.groups.size() - 1].formation.id == &"loose")

	var tied := _counter_encounter(1, [_reserve_stack(2)], 1.0)
	var earlier := _player_group(tied, &"column", 3, Vector2(300.0, 260.0))
	var later := _player_group(tied, &"column", 3, Vector2(300.0, 560.0))
	tied.elapsed = 1.0
	tied.release_counter_reinforcement()
	_check("equal formations keep the lower group id", tied.groups[tied.groups.size() - 1].objective_group_id == earlier.id and earlier.id < later.id)

	var skipped := _counter_encounter(1, [_reserve_stack(2)], 1.0)
	var gone := _player_group(skipped, &"wedge", 4, Vector2(300.0, 300.0))
	var remains := _player_group(skipped, &"line", 2, Vector2(300.0, 500.0))
	for member_id in gone.member_ids:
		skipped.units[member_id].alive = false
	skipped.elapsed = 1.0
	skipped.release_counter_reinforcement()
	_check("a wiped formation is not answered", skipped.groups[skipped.groups.size() - 1].objective_group_id == remains.id and skipped.groups[skipped.groups.size() - 1].formation.id == &"wedge")

	var aimed := _counter_encounter(1, [_reserve_stack(4)], 1.0)
	var marked := _player_group(aimed, &"line", 4, Vector2(260.0, 530.0))
	var bystander := aimed.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(180.0, 180.0))
	var before_anchor: Vector2 = marked.anchor
	var before_positions: PackedVector2Array = _all_positions(aimed)
	var opening_anchor: Vector2 = aimed.groups[0].anchor
	aimed.elapsed = 1.0
	var arrived: int = aimed.release_counter_reinforcement()
	var answer: FormationGroup = aimed.groups[aimed.groups.size() - 1]
	var lane := BattleSetup.enemy_entry_positions(_formation(&"wedge"), 4, Vector2(0.0, marked.anchor.y - BattleSetup.ARENA.get_center().y))
	var placed: bool = arrived == 4 and answer.objective_group_id == marked.id and answer.facing == Vector2.LEFT
	var mean_y := 0.0
	var nearest: float = INF
	for index in answer.member_ids.size():
		var member: BattleUnit = aimed.units[answer.member_ids[index]]
		mean_y += member.position.y
		if member.data.id != &"slimebug" or member.position.distance_to(lane[index]) > 0.1 or member.position.x < BattleSetup.ARENA.get_center().x + 200.0:
			placed = false
		nearest = minf(nearest, member.position.distance_to(marked.anchor))
	mean_y /= float(answer.member_ids.size())
	var tip := _member_of_rank(aimed, answer, 0)
	var tail := _member_of_rank(aimed, answer, 2)
	var undisturbed: bool = aimed.groups[0].anchor == opening_anchor and marked.anchor == before_anchor and bystander.group_id == BattleUnit.NO_GROUP and bystander.position == before_positions[bystander.id]
	for member_id in marked.member_ids:
		if aimed.units[member_id].position != before_positions[member_id]:
			undisturbed = false
	_check("the counter enters from the enemy edge in the target's lane", placed and tip != null and tail != null and tip.position.x < tail.position.x and absf(mean_y - marked.anchor.y) < 30.0 and nearest > 200.0)
	_check("spawning a counter leaves the units already there untouched", undisturbed and aimed.release_counter_reinforcement() == 0)

	var loyal := _counter_encounter(1, [_reserve_stack(3), _reserve_stack(2)], 1.0)
	var first_mark := _player_group(loyal, &"phalanx", 3, Vector2(300.0, 360.0))
	loyal.elapsed = 1.0
	loyal.release_counter_reinforcement()
	var rival := _player_group(loyal, &"line", 8, Vector2(300.0, 600.0))
	_tick_for(loyal, 0.4)
	var posted_group: FormationGroup = loyal.groups[loyal.groups.size() - 2]
	_check("a counter keeps its target while that formation lives", posted_group.objective_group_id == first_mark.id and first_mark.id != rival.id)
	for member_id in first_mark.member_ids:
		loyal.units[member_id].alive = false
	loyal.tick()
	var aim_before: float = posted_group.anchor.y
	_tick_for(loyal, 1.0)
	_check("a lost target is dropped and not replaced", posted_group.objective_group_id == -1 and posted_group.anchor.y > aim_before + 4.0)

	var waiting := _counter_encounter(1, [_reserve_stack(2), _reserve_stack(1)], 1.0)
	_player_group(waiting, &"loose", 3, Vector2(300.0, 400.0))
	var start_size: int = waiting.units.size()
	waiting.elapsed = 1.0
	var first_drop: int = waiting.release_counter_reinforcement()
	waiting.elapsed = 1.5
	var early_second: int = waiting.release_counter_reinforcement()
	waiting.elapsed = 2.0
	var second_drop: int = waiting.release_counter_reinforcement()
	waiting.elapsed = 6.0
	var third_drop: int = waiting.release_counter_reinforcement()
	var enemy_total := 0
	for unit in waiting.units:
		if unit.team == BattleUnit.Team.ENEMY:
			enemy_total += 1
	_check("reserves are spent once, on the response interval, and never past the pool", first_drop == 2 and early_second == 0 and second_drop == 1 and third_drop == 0 and enemy_total == 1 + 2 + 1 and waiting.units.size() == start_size + 3)

	var idle := _counter_encounter(1, [_reserve_stack(4)], 1.0)
	var idle_size: int = idle.units.size()
	idle.elapsed = 5.0
	_check("no counter is sent when no player formation remains", idle.release_counter_reinforcement() == 0 and idle.units.size() == idle_size)
	_player_group(idle, &"column", 2, Vector2(300.0, 400.0))
	_check("the same reserve is still available once a formation exists", idle.release_counter_reinforcement() == 4)

	var doomed := _counter_encounter(1, [_reserve_stack(5)], 2.0)
	var sacrifice := doomed.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, doomed.units[0].position + Vector2(-40.0, 0.0))
	sacrifice.health = 1
	var doomed_size: int = doomed.units.size()
	doomed.tick()
	var sacrifice_hits := 0
	while sacrifice.alive and doomed.result == BattleSimulation.Result.ONGOING and sacrifice_hits < 40:
		doomed.tick()
		sacrifice_hits += 1
	doomed.elapsed = 10.0
	_check("a finished battle does not spend reserves", doomed.result == BattleSimulation.Result.DEFEAT and doomed.release_counter_reinforcement() == 0 and doomed.units.size() == doomed_size)

	var mixed := _counter_encounter(2, [_reserve_stack(3)], 3.0, [_enemy_wave(0.5, &"column", 2, Vector2(0, -50))])
	var friendly := _player_group(mixed, &"wedge", 3, Vector2(280.0, 420.0))
	var friendly_anchor: Vector2 = friendly.anchor
	_keep_alive(mixed)
	_tick_for(mixed, 0.5)
	var wave_group: FormationGroup = mixed.groups[mixed.groups.size() - 1]
	var wave_only: bool = wave_group.formation.id == &"column" and wave_group.member_ids.size() == 2 and wave_group.objective_group_id == -1 and mixed.alive_count(BattleUnit.Team.ENEMY) == 4
	_check("a timed wave still arrives on its own and is not a counter", wave_only and friendly.anchor.distance_to(friendly_anchor) < 80.0)

	var again_a := _counter_encounter(1, [_reserve_stack(2)], 0.5)
	var again_b := _counter_encounter(1, [_reserve_stack(2)], 0.5)
	_player_group(again_a, &"loose", 3, Vector2(300.0, 450.0))
	_player_group(again_b, &"loose", 3, Vector2(300.0, 450.0))
	_tick_for(again_a, 1.5)
	_tick_for(again_b, 1.5)
	var first_battle := BattleSetup.create_first_battle(_content)
	var ungrouped := true
	for unit in first_battle.units:
		if unit.group_id != BattleUnit.NO_GROUP:
			ungrouped = false
	_check("the same reserves produce the same battle, and ungrouped fights stay ungrouped", _fingerprint(again_a) == _fingerprint(again_b) and ungrouped and first_battle.groups.is_empty())


func _counter_encounter(opening: int, stacks: Array, delay: float, waves: Array = []) -> BattleSimulation:
	var node := MapNodeData.new()
	node.enemy_id = &"goblin"
	node.enemy_count = opening
	node.counter_response_delay = delay
	var typed_stacks: Array[ReinforcementStack] = []
	for stack in stacks:
		typed_stacks.append(stack)
	node.reserve_stacks = typed_stacks
	var typed_waves: Array[ReinforcementWaveData] = []
	for wave in waves:
		typed_waves.append(wave)
	node.reinforcement_waves = typed_waves
	return BattleSetup.create_encounter_battle(_content, ArmyState.new(), node, _none())


func _player_group(sim: BattleSimulation, formation_id: StringName, count: int, centre: Vector2) -> FormationGroup:
	var formation := _formation(formation_id)
	var ids: Array[int] = []
	for point in FormationLayout.positions(formation, count, Vector2.RIGHT, centre):
		ids.append(sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, point).id)
	return sim.add_group(formation, Vector2.RIGHT, ids)


func _reserve_stack(count: int) -> ReinforcementStack:
	var stack := ReinforcementStack.new()
	stack.enemy_id = &"goblin"
	stack.count = count
	return stack


func _waved_battle(opening: int, waves: Array) -> BattleSimulation:
	var node := MapNodeData.new()
	node.enemy_id = &"goblin"
	node.enemy_count = opening
	var typed: Array[ReinforcementWaveData] = []
	for wave in waves:
		typed.append(wave)
	node.reinforcement_waves = typed
	return BattleSetup.create_encounter_battle(_content, ArmyState.new(), node, _none())


func _enemy_wave(arrival: float, formation_id: StringName, count: int, offset: Vector2) -> ReinforcementWaveData:
	var stack := ReinforcementStack.new()
	stack.enemy_id = &"goblin"
	stack.count = count
	var wave := ReinforcementWaveData.new()
	wave.arrival_time = arrival
	wave.formation_id = formation_id
	wave.entry_offset = offset
	wave.stacks = [stack]
	return wave


func _keep_alive(sim: BattleSimulation) -> void:
	var sturdy: UnitData = _unit(&"footman").duplicate()
	sturdy.max_health = 800
	sim.add_unit(sturdy, _strike(), BattleUnit.Team.FRIENDLY, Vector2(180.0, 200.0))


func _enemy_advance(formation_id: StringName) -> float:
	var node := MapNodeData.new()
	node.enemy_id = &"goblin"
	node.enemy_count = 4
	node.enemy_formation_id = formation_id
	var sim := BattleSetup.create_encounter_battle(_content, ArmyState.new(), node, _none())
	sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(180.0, 385.0))
	var start_x: float = sim.groups[0].anchor.x
	_tick_for(sim, 2.0)
	return start_x - sim.groups[0].anchor.x


func _enemy_hit(formation_id: StringName) -> int:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var target := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(880.0, 385.0))
	if formation_id != &"":
		sim.add_group(_formation(formation_id), Vector2.LEFT, [target.id])
	sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, target.position + Vector2(-40.0, 0.0))
	var before := target.health
	var swings := 0
	while target.health == before and sim.result == BattleSimulation.Result.ONGOING and swings < 40:
		sim.tick()
		swings += 1
	return before - target.health


func _in_enemy_half(point: Vector2) -> bool:
	var radius := BattleUnit.DEFAULT_RADIUS
	return point.x >= BattleSetup.ARENA.get_center().x + radius - 0.1 \
		and point.x <= BattleSetup.ARENA.end.x - radius + 0.1 \
		and point.y >= BattleSetup.ARENA.position.y + radius - 0.1 \
		and point.y <= BattleSetup.ARENA.end.y - radius + 0.1


func _same_point_set(actual: PackedVector2Array, expected: PackedVector2Array) -> bool:
	if actual.size() != expected.size():
		return false
	var used := {}
	for point in actual:
		var found := false
		for index in expected.size():
			if used.has(index):
				continue
			if point.distance_to(expected[index]) < 0.1:
				used[index] = true
				found = true
				break
		if not found:
			return false
	return true


func _hit_damage(formation_id: StringName, target_id: StringName, defense_override: int = -1) -> int:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var target := sim.add_unit(_unit(target_id), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(240.0, 400.0))
	if defense_override >= 0:
		target.defense = defense_override
	if formation_id != &"":
		sim.add_group(_formation(formation_id), Vector2.RIGHT, [target.id])
	var before := target.health
	var swings := 0
	while target.health == before and sim.result == BattleSimulation.Result.ONGOING and swings < 40:
		sim.tick()
		swings += 1
	return before - target.health


func _outgoing_damage() -> int:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	sim.add_group(_formation(&"phalanx"), Vector2.RIGHT, [sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0)).id])
	var target := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(240.0, 400.0))
	var before := target.health
	var swings := 0
	while target.health == before and sim.result == BattleSimulation.Result.ONGOING and swings < 40:
		sim.tick()
		swings += 1
	return before - target.health


func _unit_of(unit_id: StringName) -> BattleUnit:
	return BattleUnit.new(0, _unit(unit_id), _strike(), BattleUnit.Team.FRIENDLY, Vector2.ZERO)


func _formation_tips_match(picker: Node) -> bool:
	var expected := {
		&"line": ["Line", "Broad engagement frontage", "allowing more soldiers to engage across the front", "Limited defensive depth"],
		&"phalanx": ["Phalanx", "15% reduced incoming damage", "45% reduced movement speed"],
		&"wedge": ["Wedge", "Two engaging ranks", "Narrow engagement frontage"],
		&"column": ["Column", "Narrow deployment footprint", "Limited simultaneous engagement"],
		&"loose": ["Loose", "Greater spacing and individual independence", "Reduced cohesion"],
	}
	for formation_id in expected:
		var glyph := picker.get_node_or_null("FormationGlyph_%s" % formation_id)
		if glyph == null:
			return false
		var tip: String = glyph.tooltip_text
		if tip.find("Advantage:") == -1 or tip.find("Drawback:") == -1:
			return false
		for phrase in expected[formation_id]:
			if tip.find(phrase) == -1:
				return false
	return true


func _form_battle(formation_id: StringName, count: int, centre: Vector2, doctrine: int = EngagementDoctrine.Kind.DISCIPLINED) -> Dictionary:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var formation := _formation(formation_id)
	var points := FormationLayout.positions(formation, count, Vector2.RIGHT, centre)
	var ids: Array[int] = []
	for point in points:
		var unit := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, point)
		ids.append(unit.id)
	var group := sim.add_group(formation, Vector2.RIGHT, ids, doctrine)
	return {"sim": sim, "group": group}


func _add_enemy(sim: BattleSimulation, point: Vector2) -> BattleUnit:
	return sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, point)


func _add_statue(sim: BattleSimulation, point: Vector2) -> BattleUnit:
	var data: UnitData = _unit(&"slimebug").duplicate()
	data.move_speed = 0.0
	data.max_health = 5000
	return sim.add_unit(data, _strike(), BattleUnit.Team.ENEMY, point)


func _add_statue_rank(sim: BattleSimulation, count: int, centre: Vector2, spacing: float) -> void:
	var origin_y := centre.y - float(count - 1) * spacing * 0.5
	for index in count:
		_add_statue(sim, Vector2(centre.x, origin_y + float(index) * spacing))


func _add_enemy_rank(sim: BattleSimulation, count: int, centre: Vector2, spacing: float) -> void:
	var origin_y := centre.y - float(count - 1) * spacing * 0.5
	for index in count:
		_add_enemy(sim, Vector2(centre.x, origin_y + float(index) * spacing))


func _through_contact(sim: BattleSimulation, steps: int = 40) -> void:
	var count := 0
	while sim.result == BattleSimulation.Result.ONGOING and count < steps:
		sim.tick()
		count += 1


func _tick_for(sim: BattleSimulation, seconds: float) -> void:
	var steps := int(round(seconds / BattleSimulation.TICK_SECONDS))
	for _step in steps:
		if sim.result != BattleSimulation.Result.ONGOING:
			return
		sim.tick()


func _mean_slot_error(sim: BattleSimulation, group: FormationGroup) -> float:
	var total := 0.0
	var counted := 0
	for member_id in group.member_ids:
		var member := sim.units[member_id]
		if not member.alive:
			continue
		total += member.position.distance_to(group.slot_position(member.home_offset))
		counted += 1
	if counted == 0:
		return 0.0
	return total / float(counted)


func _min_member_gap(sim: BattleSimulation, group: FormationGroup) -> float:
	var best := INF
	for a in group.member_ids.size():
		for b in range(a + 1, group.member_ids.size()):
			var first: BattleUnit = sim.units[group.member_ids[a]]
			var second: BattleUnit = sim.units[group.member_ids[b]]
			best = minf(best, first.position.distance_to(second.position))
	return best


func _friendlies_in_contact(sim: BattleSimulation) -> int:
	var count := 0
	for unit in sim.units:
		if not unit.alive or unit.team != BattleUnit.Team.FRIENDLY:
			continue
		for other in sim.units:
			if not other.alive or other.team == unit.team:
				continue
			var edge := unit.position.distance_to(other.position) - unit.radius - other.radius
			if edge <= unit.attack_range + 6.0:
				count += 1
				break
	return count


func _rear_is_behind(sim: BattleSimulation, group: FormationGroup) -> bool:
	var front := 0.0
	var front_count := 0
	var rear := 0.0
	var rear_count := 0
	for member_id in group.member_ids:
		var member := sim.units[member_id]
		if not member.alive:
			continue
		var depth: float = member.position.dot(group.facing)
		if member.rank == 0:
			front += depth
			front_count += 1
		else:
			rear += depth
			rear_count += 1
	if front_count == 0 or rear_count == 0:
		return false
	return rear / float(rear_count) < front / float(front_count) - 20.0


func _member_of_rank(sim: BattleSimulation, group: FormationGroup, rank: int) -> BattleUnit:
	for member_id in group.member_ids:
		var member := sim.units[member_id]
		if member.rank == rank:
			return member
	return null


func _other_member_of_rank(sim: BattleSimulation, group: FormationGroup, rank: int, skip_id: int) -> BattleUnit:
	for member_id in group.member_ids:
		var member := sim.units[member_id]
		if member.rank == rank and member.id != skip_id:
			return member
	return null


func _nearest_friendly_distance(sim: BattleSimulation, enemy_index: int) -> float:
	var enemy := sim.units[enemy_index]
	var best := INF
	for unit in sim.units:
		if unit.alive and unit.team == BattleUnit.Team.FRIENDLY:
			best = minf(best, unit.position.distance_to(enemy.position))
	return best


func _nearest_rank_distance(sim: BattleSimulation, group: FormationGroup, rank: int) -> float:
	var best := INF
	for member_id in group.member_ids:
		var member := sim.units[member_id]
		if not member.alive or member.rank != rank:
			continue
		for other in sim.units:
			if other.alive and other.team != member.team:
				best = minf(best, member.position.distance_to(other.position))
	return best


func _all_positions(simulation: BattleSimulation) -> PackedVector2Array:
	var points := PackedVector2Array()
	for unit in simulation.units:
		points.append(unit.position)
	return points


func _centroid_is(points: PackedVector2Array, centre: Vector2) -> bool:
	if points.is_empty():
		return false
	var total := Vector2.ZERO
	for point in points:
		total += point
	return (total / float(points.size())).distance_to(centre) < 0.01


func _is_facing_mirror(friendly: PackedVector2Array, enemy: PackedVector2Array, centre: Vector2) -> bool:
	if friendly.size() != enemy.size() or friendly.is_empty():
		return false
	for point in friendly:
		var reflected := centre * 2.0 - point
		var found := false
		for other in enemy:
			if other.distance_to(reflected) < 0.01:
				found = true
				break
		if not found:
			return false
	return true


func _across_extent(points: PackedVector2Array, facing: Vector2) -> float:
	var across := facing.normalized().orthogonal()
	var low := points[0].dot(across)
	var high := low
	for point in points:
		var projected := point.dot(across)
		low = minf(low, projected)
		high = maxf(high, projected)
	return high - low


func _min_separation(points: PackedVector2Array) -> float:
	if points.size() < 2:
		return INF
	var best := INF
	for i in points.size():
		for j in range(i + 1, points.size()):
			best = minf(best, points[i].distance_to(points[j]))
	return best


func _is_foremost(tip: Vector2, points: PackedVector2Array, forward: Vector2) -> bool:
	var tip_dot := tip.dot(forward)
	for point in points:
		if point == tip:
			continue
		if point.dot(forward) >= tip_dot:
			return false
	return true


## Groups a wedge by depth. The front group is one soldier. Every complete rank
## is wider than the rank in front of it. A partial last rank stays behind.
func _wedge_is_progressive(formation: FormationData, count: int, facing: Vector2, centre: Vector2) -> bool:
	var points := FormationLayout.positions(formation, count, facing, centre)
	if points.size() != count or points.is_empty():
		return false
	var forward := facing.normalized()
	if not _is_foremost(points[0], points, forward):
		return false
	var depths: Array[float] = []
	var buckets: Array = []
	for point in points:
		var depth := snappedf(point.dot(forward), 0.01)
		var bucket := depths.find(depth)
		if bucket == -1:
			depths.append(depth)
			buckets.append([point])
		else:
			buckets[bucket].append(point)
	var order: Array[int] = []
	for index in depths.size():
		order.append(index)
	order.sort_custom(func(a: int, b: int) -> bool: return depths[a] > depths[b])
	if buckets[order[0]].size() != 1:
		return false
	var expected_width := 1
	for step in order.size():
		if step > 0 and depths[order[step]] >= depths[order[step - 1]]:
			return false
		var width: int = buckets[order[step]].size()
		var partial_tail := step == order.size() - 1 and width < expected_width
		if not partial_tail and width != expected_width:
			return false
		expected_width += 1
	return true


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
	_check("an ungrouped first battle lasts 821 ticks", sim.tick_count == 821, "ticks=%d" % sim.tick_count)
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
	BattleSetup.spawn_group(sim, _unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, 5, 6.0)
	_run_to_end(sim)
	_check("overpowered goblins cause DEFEAT", sim.result == BattleSimulation.Result.DEFEAT)

	# Two 1-HP units in range of each other both attack on tick 1 and both die.
	var fragile: UnitData = _unit(&"footman").duplicate()
	fragile.max_health = 1
	var duel := BattleSimulation.new(BattleSetup.ARENA)
	duel.add_unit(fragile, _strike(), BattleUnit.Team.FRIENDLY, Vector2(600.0, 300.0))
	duel.add_unit(fragile, _strike(), BattleUnit.Team.ENEMY, Vector2(630.0, 300.0))
	_through_contact(duel, 20)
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
	var target := BattleUnit.new(1, _unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2.ZERO)
	var expected: int = _unit(&"footman").attack + _strike().power - _unit(&"slimebug").defense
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
	var team_of := {}
	for unit in sim.units:
		team_of[unit.id] = unit.team
	sim.unit_died.connect(func(unit_id): deaths[team_of[unit_id]] += 1)
	while sim.result == BattleSimulation.Result.ONGOING and sim.tick_count < MAX_TICKS:
		sim.tick()
		if _has_overlap(sim):
			overlapping_ticks += 1
	_check("soldiers never visibly overlap (bodies never closer than touching)", overlapping_ticks == 0, "overlapping ticks=%d" % overlapping_ticks)
	_check("the planted melee fight still wipes the enemy side", deaths[BattleUnit.Team.ENEMY] == 5 and deaths[BattleUnit.Team.FRIENDLY] == 0, "friendly deaths=%d enemy deaths=%d" % [deaths[BattleUnit.Team.FRIENDLY], deaths[BattleUnit.Team.ENEMY]])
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
		BattleSetup.spawn_group(sim, _unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, n)
		_run_to_end(sim)
		_check("%d v %d finishes inside the arena" % [n, n], sim.result != BattleSimulation.Result.ONGOING and sim.units.all(func(u): return BattleSetup.ARENA.grow(1.0).has_point(u.position)), "ticks=%d" % sim.tick_count)
	var pile := BattleSimulation.new(BattleSetup.ARENA)
	for i in 6:
		pile.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(500.0, 300.0))
		pile.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(500.0, 300.0))
	_run_to_end(pile)
	_check("units stacked on one point still resolve", pile.result != BattleSimulation.Result.ONGOING)
	var lonely := BattleSimulation.new(BattleSetup.ARENA)
	lonely.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(300.0, 300.0))
	lonely.tick()
	_check("no enemies at all is an immediate VICTORY", lonely.result == BattleSimulation.Result.VICTORY)


func _test_army_state() -> void:
	print("--- ArmyState ---")
	var army := ArmyState.new()
	_check("a new army owns nothing", army.get_owned(&"footman") == 0 and army.get_owned(&"slimebug") == 0)
	_check("population is capped at 40", army.set_owned(&"footman", 99) == 40 and army.get_owned(&"footman") == 40)
	_check("population never goes below 0", army.set_owned(&"footman", -5) == 0 and army.get_owned(&"footman") == 0)
	_check("change_owned clamps at both ends", army.change_owned(&"slimebug", 55) == 40 and army.change_owned(&"slimebug", -100) == 0)
	_check("unknown unit types are ignored", army.set_owned(&"knight", 10) == 0 and army.get_owned(&"knight") == 0)
	army.set_owned(&"footman", 25)
	_check("one population number is the whole stock of that type", army.get_owned(&"footman") == 25)
	army.set_owned(&"footman", 0)
	_check("owning zero stores zero", army.get_owned(&"footman") == 0)

	var original := ArmyState.new()
	original.set_owned(&"footman", 12)
	original.set_owned(&"slimebug", 40)
	var restored := ArmyState.from_dict(original.to_dict())
	_check("to_dict / from_dict round trip", restored.get_owned(&"footman") == 12 and restored.get_owned(&"slimebug") == 40 and not restored.to_dict().has("deployed") and not restored.to_dict().has("slot_count"))
	var through_json: Variant = JSON.parse_string(JSON.stringify(original.to_dict()))
	var from_json := ArmyState.from_dict(through_json)
	_check("survives a JSON round trip", from_json.get_owned(&"footman") == 12 and from_json.get_owned(&"slimebug") == 40)
	var hostile := ArmyState.from_dict({"owned": {"footman": 500, "dragon": 5, "slimebug": "lots"}, "deployed": ["footman", "footman", "dragon", "slimebug"], "slot_count": 1})
	_check("from_dict keeps ownership and ignores a legacy deployment list", hostile.get_owned(&"footman") == 40 and hostile.get_owned(&"slimebug") == 0 and hostile.get_owned(&"dragon") == 5)
	_check("from_dict tolerates empty or garbage input", ArmyState.from_dict({}).get_owned(&"footman") == 0 and ArmyState.from_dict({"owned": 5, "deployed": "x"}).get_owned(&"footman") == 0)

	var session := GameSession.new()
	_check("a new session starts with 3 Footmen and 5 Goblins and an empty preparation", session.army.get_owned(&"footman") == 3 and session.army.get_owned(&"slimebug") == 5 and session.preparation.unit_ids().is_empty())


func _count_team_units(sim: BattleSimulation, team: BattleUnit.Team, unit_id: StringName) -> int:
	return sim.units.filter(func(u): return u.team == team and u.data.id == unit_id).size()


func _team_positions(sim: BattleSimulation, team: BattleUnit.Team, unit_id: StringName) -> PackedVector2Array:
	var found := PackedVector2Array()
	for unit in sim.units:
		if unit.team == team and unit.data.id == unit_id:
			found.append(unit.position)
	return found


func _offset_positions(points: PackedVector2Array, delta: Vector2) -> PackedVector2Array:
	var moved := PackedVector2Array()
	for point in points:
		moved.append(point + delta)
	return moved


func _same_positions(actual: PackedVector2Array, expected: PackedVector2Array) -> bool:
	if actual.size() != expected.size():
		return false
	for i in actual.size():
		if actual[i] != expected[i]:
			return false
	return true


## Like _same_positions, allowing the tiny drift of a project/unproject round trip.
func _near_positions(actual: PackedVector2Array, expected: PackedVector2Array, tolerance: float = 0.05) -> bool:
	if actual.size() != expected.size():
		return false
	for i in actual.size():
		if actual[i].distance_to(expected[i]) > tolerance:
			return false
	return true


func _distinct_xs(sim: BattleSimulation, unit_id: StringName) -> Array:
	var xs: Array = []
	for unit in sim.units:
		if unit.team == BattleUnit.Team.FRIENDLY and unit.data.id == unit_id and not xs.has(unit.position.x):
			xs.append(unit.position.x)
	return xs


func _front_x(sim: BattleSimulation, unit_id: StringName) -> float:
	var xs := _distinct_xs(sim, unit_id)
	var front := float(xs[0])
	for x in xs:
		front = maxf(front, float(x))
	return front


func _column_count(sim: BattleSimulation, unit_id: StringName) -> int:
	return _distinct_xs(sim, unit_id).size()


## True when each type occupies its own x columns, in the given front-to-back order.
func _blocks_are_separate(sim: BattleSimulation, front_to_back: Array) -> bool:
	var previous_rear := INF
	for unit_id in front_to_back:
		var xs := _distinct_xs(sim, unit_id)
		if xs.is_empty():
			return false
		var front := float(xs[0])
		var rear := float(xs[0])
		for x in xs:
			front = maxf(front, float(x))
			rear = minf(rear, float(x))
		if front >= previous_rear:
			return false
		if xs.size() > 1 and not is_equal_approx(front - rear, (xs.size() - 1) * BattleSetup.FORMATION_SPACING):
			return false
		previous_rear = rear
	return true


func _test_army_battle() -> void:
	print("--- battles built from an army ---")
	var army := ArmyState.new()
	army.set_owned(&"footman", 3)
	army.set_owned(&"slimebug", 5)
	var footmen := _field(army, [&"footman"])
	var sim := BattleSetup.create_battle(_content, army, footmen)
	_check("prepared Footmen fight and unprepared Goblins do not", _count_team_units(sim, BattleUnit.Team.FRIENDLY, &"footman") == 3 and _count_team_units(sim, BattleUnit.Team.FRIENDLY, &"slimebug") == 0)
	_check("the enemy side is still 5 Goblins", sim.alive_count(BattleUnit.Team.ENEMY) == 5)
	var first := BattleSetup.create_first_battle(_content)
	var a := BattleSetup.create_battle(_content, army, footmen)
	_run_to_end(a)
	var b := BattleSetup.create_first_battle(_content)
	_run_to_end(b)
	_check("3 prepared Footmen play out exactly like the original first battle", _fingerprint(a) == _fingerprint(b) and first.units.size() == 8)

	var mixed_prep := _field(army, [&"footman", &"slimebug"])
	var mixed := BattleSetup.create_battle(_content, army, mixed_prep)
	_check("a second prepared type joins the friendly side", _count_team_units(mixed, BattleUnit.Team.FRIENDLY, &"footman") == 3 and _count_team_units(mixed, BattleUnit.Team.FRIENDLY, &"slimebug") == 5)
	var positions := {}
	for u in mixed.units:
		positions[u.position] = true
	_check("every soldier starts on its own spot", positions.size() == mixed.units.size())
	_check("each prepared type keeps its own formation block", _blocks_are_separate(mixed, [&"footman", &"slimebug"]))
	var foot_front := BattleSetup.formation_positions(3, BattleSetup.ARENA, BattleUnit.Team.FRIENDLY)
	_check("the front type keeps the single-type coordinates", _same_positions(_team_positions(mixed, BattleUnit.Team.FRIENDLY, &"footman"), foot_front))
	var reversed := BattleSetup.create_battle(_content, army, _field(army, [&"slimebug", &"footman"]))
	_check("an earlier entry stands closer to the enemy", _front_x(reversed, &"slimebug") > _front_x(reversed, &"footman"))
	_check("the reversed front type uses single-type coordinates", _same_positions(_team_positions(reversed, BattleUnit.Team.FRIENDLY, &"slimebug"), BattleSetup.formation_positions(5, BattleSetup.ARENA, BattleUnit.Team.FRIENDLY)))

	var wide := ArmyState.new()
	wide.set_owned(&"footman", 17)
	wide.set_owned(&"slimebug", 40)
	var wide_sim := BattleSetup.create_battle(_content, wide, _field(wide, [&"footman", &"slimebug"]))
	_check("a partial extra column does not overlap the next type", _blocks_are_separate(wide_sim, [&"footman", &"slimebug"]))
	_check("40 soldiers take further columns without sharing the type in front", _blocks_are_separate(wide_sim, [&"footman", &"slimebug"]) and _column_count(wide_sim, &"footman") == 2 and _column_count(wide_sim, &"slimebug") == 3)
	var before := army.to_dict()
	_run_to_end(mixed)
	_check("fighting a battle never changes the army", army.to_dict() == before)

	army.set_owned(&"footman", 40)
	army.set_owned(&"slimebug", 40)
	var big := BattleSetup.create_battle(_content, army, _field(army, [&"footman", &"slimebug"]))
	_check("a 40-soldier type fields all 40", _count_team_units(big, BattleUnit.Team.FRIENDLY, &"footman") == 40 and big.alive_count(BattleUnit.Team.FRIENDLY) == 80)
	_run_to_end(big)
	_check("a battle with 80 friendly soldiers finishes", big.result != BattleSimulation.Result.ONGOING, "ticks=%d" % big.tick_count)

	var empty_army := ArmyState.new()
	var empty := BattleSetup.create_battle(_content, empty_army, _none())
	var empty_node := MapNodeData.new()
	empty_node.enemy_id = &"goblin"
	empty_node.enemy_count = 5
	var empty_encounter := BattleSetup.create_encounter_battle(_content, empty_army, empty_node, _none())
	_check("an empty preparation builds a battle with no friendly soldiers", empty.alive_count(BattleUnit.Team.FRIENDLY) == 0 and empty.alive_count(BattleUnit.Team.ENEMY) == 5 and empty_encounter.alive_count(BattleUnit.Team.FRIENDLY) == 0)

	var placed := ArmyState.new()
	placed.set_owned(&"footman", 3)
	placed.set_owned(&"slimebug", 5)
	var placed_prep := _field(placed, [&"footman"])
	var owned_before := placed.to_dict()
	var default_layout: Dictionary = BattleSetup.friendly_positions(_content, placed, placed_prep, {})
	_check("a single type with no offset keeps the default formation", _same_positions(default_layout[&"footman"], BattleSetup.formation_positions(3, BattleSetup.ARENA, BattleUnit.Team.FRIENDLY)))
	var shifted: Dictionary = BattleSetup.try_shift_formation(_content, placed, placed_prep, {}, &"footman", Vector2(0, -20))
	_check("a block can move inside the friendly half", shifted.get(&"footman", Vector2.ZERO) == Vector2(0, -20))
	var shifted_layout: Dictionary = BattleSetup.friendly_positions(_content, placed, placed_prep, shifted)
	_check("the whole block moves by the same offset", _same_positions(shifted_layout[&"footman"], _offset_positions(default_layout[&"footman"], Vector2(0, -20))))
	var too_far: Dictionary = BattleSetup.try_shift_formation(_content, placed, placed_prep, shifted, &"footman", Vector2(227, 0))
	_check("a block cannot cross into the enemy half", too_far.get(&"footman", Vector2.ZERO) == Vector2(0, -20))
	var on_the_line: Dictionary = BattleSetup.try_shift_formation(_content, placed, placed_prep, {}, &"footman", Vector2(226, 0))
	_check("a block may sit against the centre line", on_the_line[&"footman"] == Vector2(226, 0))
	_check("moving a formation never changes ownership", placed.to_dict() == owned_before)
	var with_offset := BattleSetup.create_battle(_content, placed, _field(placed, [&"footman"], shifted))
	var without_offset := BattleSetup.create_battle(_content, placed, placed_prep)
	_check("an offset does not move the enemy formation", _same_positions(_team_positions(with_offset, BattleUnit.Team.ENEMY, &"slimebug"), _team_positions(without_offset, BattleUnit.Team.ENEMY, &"slimebug")))

	var both_prep := _field(placed, [&"footman", &"slimebug"])
	var apart: Dictionary = BattleSetup.try_shift_formation(_content, placed, both_prep, {}, &"slimebug", Vector2(-30, 0))
	_check("a second block can move further back", apart.get(&"slimebug", Vector2.ZERO) == Vector2(-30, 0))
	var overlapping: Dictionary = BattleSetup.try_shift_formation(_content, placed, both_prep, apart, &"slimebug", Vector2(21, 0))
	_check("formation blocks cannot overlap", overlapping.get(&"slimebug", Vector2.ZERO) == Vector2(-30, 0))
	var touching: Dictionary = BattleSetup.try_shift_formation(_content, placed, both_prep, apart, &"slimebug", Vector2(20, 0))
	_check("formation blocks may touch without overlapping", touching.get(&"slimebug", Vector2.ZERO) == Vector2(20, 0))


func _play_out(sim: BattleSimulation) -> void:
	var guard := 0
	while sim.result == BattleSimulation.Result.ONGOING and guard < 5000:
		sim.advance(0.05)
		await process_frame
		guard += 1


func _test_battle_roster() -> void:
	print("--- battle roster and reinforcement entry ---")
	var roster := BattleRoster.new()
	_check("a type can be selected without entering", roster.select(&"type_0") and roster.is_selected(&"type_0") and not roster.has_entered(&"type_0") and not roster.can_enter(&"type_0"))
	for index in range(1, BattleRoster.MAX_TYPES):
		_check("roster accepts type %d" % index, roster.select(StringName("type_%d" % index)))
	_check("eight selected types fill the encounter", roster.count() == BattleRoster.MAX_TYPES and roster.selected_ids().size() == BattleRoster.MAX_TYPES)
	_check("a ninth type is rejected while eight are selected", not roster.select(&"type_extra") and not roster.is_selected(&"type_extra") and roster.count() == BattleRoster.MAX_TYPES)
	_check("deselecting during preparation frees a slot", roster.deselect(&"type_0") and not roster.is_selected(&"type_0") and roster.select(&"type_extra") and roster.count() == BattleRoster.MAX_TYPES)
	_check("an empty id cannot be selected", not roster.select(&""))

	var entering: Array[StringName] = [&"type_1"]
	roster.lock_in(entering)
	_check("locking the roster records only the types that entered", roster.is_locked() and roster.has_entered(&"type_1") and not roster.has_entered(&"type_extra") and roster.can_enter(&"type_extra"))
	_check("a locked roster rejects selection changes", not roster.select(&"type_0") and not roster.deselect(&"type_extra") and roster.is_selected(&"type_extra") and roster.count() == BattleRoster.MAX_TYPES)
	_check("a type can enter only once", roster.commit_entry(&"type_extra") and not roster.can_enter(&"type_extra") and not roster.commit_entry(&"type_extra") and not roster.can_enter(&"type_1"))
	_check("an unselected type cannot enter after lock", not roster.can_enter(&"type_0") and not roster.commit_entry(&"type_0"))
	roster.reset()
	_check("reset clears the encounter roster", roster.count() == 0 and not roster.is_locked() and not roster.is_selected(&"type_extra") and not roster.has_entered(&"type_1"))

	var edge := BattleSetup.reinforcement_positions(40)
	var min_x := edge[0].x
	var max_x := edge[0].x
	for point in edge:
		min_x = minf(min_x, point.x)
		max_x = maxf(max_x, point.x)
	var edge_x := BattleSetup.ARENA.position.x + BattleUnit.DEFAULT_RADIUS
	_check("forty reinforcements stand on the friendly edge", edge.size() == 40 and is_equal_approx(min_x, edge_x) and max_x < BattleSetup.ARENA.get_center().x - 100.0, "min %.1f max %.1f" % [min_x, max_x])

	var army := ArmyState.new()
	army.set_owned(&"footman", 3)
	army.set_owned(&"slimebug", 5)
	var before := army.to_dict()
	var owned_roster := BattleRoster.new()
	owned_roster.select(&"footman")
	owned_roster.select(&"slimebug")
	var restored := ArmyState.from_dict(JSON.parse_string(JSON.stringify(army.to_dict())))
	_check("roster selection does not change army ownership or its saved form", army.to_dict() == before and restored.to_dict() == before)

	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	var strike: AbilityData = _content.get_ability(&"strike")
	var occupied_at := Vector2(120, BattleSetup.ARENA.get_center().y)
	simulation.add_unit(_unit(&"footman"), strike, BattleUnit.Team.FRIENDLY, occupied_at)
	var added := BattleSetup.add_reinforcements(simulation, _content, army, &"slimebug")
	var appended: bool = added == 5 and simulation.units.size() == 6 and simulation.units[0].position == occupied_at and simulation.units[0].target_id == BattleUnit.NO_TARGET
	for index in range(1, 6):
		if simulation.units[index].position != BattleSetup.reinforcement_positions(5)[index - 1]:
			appended = false
	_check("reinforcements append at the edge without moving anyone already there", appended and army.to_dict() == before)


func _test_game_scene() -> void:
	print("--- game scene: HUD, restart, result label, real time ---")
	_gm().ensure_session()
	var army_before: Dictionary = _gm().session.army.to_dict()
	change_scene_to_file("res://scenes/game/game.tscn")
	for i in 3:
		await process_frame
	var game := current_scene
	_check("game scene loads", game != null and game.name == "Game")
	var view = game.get_node("%BattleView")
	var safe: Rect2 = view.available_viewport()
	var card: Control = game.get_node("%Roster")
	_check("the preparation card does not narrow the battlefield", safe.position.x <= 20.0 and card.position.x < 40.0 and card.size.y > 40.0 and card.size.y < 420.0, "inset %.1f card %s" % [safe.position.x, card.size])
	var goblin_call := game.find_child("ReinforceButton_slimebug", true, false) as Button
	_check("call in stays hidden during preparation", goblin_call != null and not goblin_call.visible)
	game.get_node("%RosterToggle").pressed.emit()
	await process_frame
	var summary: Label = game.get_node("%RosterSummary")
	_check("the preparation card collapses to a summary", not game.get_node("%RosterRows").visible and summary.visible and summary.text.find("Footman") != -1 and summary.text.find("reserve") != -1, summary.text)
	game.get_node("%RosterToggle").pressed.emit()
	await process_frame
	_check("the preparation card expands again", game.get_node("%RosterRows").visible and not summary.visible and card.get_global_rect().has_point(card.global_position + Vector2(8.0, 8.0)))
	await _check_family_preparation_roster(army_before)
	game = current_scene
	view = game.get_node("%BattleView")
	card = game.get_node("%Roster")
	var units_node: Node = view.get_node("%Units")
	var roster: Control = game.get_node("%Roster")
	var roster_at: Vector2 = roster.global_position
	var widget_at: Vector2 = view.position
	view.set_view_zoom(1.25)
	view.pan_view(Vector2(24.0, -8.0))
	await process_frame
	var screen_layer := roster.get_parent() as CanvasLayer
	_check("the menus stay still while the battlefield camera moves", screen_layer != null and not screen_layer.follow_viewport_enabled and roster.global_position.distance_to(roster_at) <= 0.5 and view.position.distance_to(widget_at) <= 0.01 and view.view_zoom() > 1.1)
	view.reset_view()
	_check("result label hidden at the start", not game.get_node("%ResultLabel").visible)
	_check("preparation does not create a simulation", view.get_simulation() == null and view.is_preparing() and units_node.get_child_count() == 0)
	_check("saved deployment does not fill the friendly side", not view.is_placed(&"footman") and not view.has_placements() and _gm().session.army.to_dict() == army_before)
	_check("combat cannot start with an empty field", game.get_node("%StartBattleButton").disabled and not view.start_battle() and view.get_simulation() == null)
	var prepared := Time.get_ticks_msec()
	while Time.get_ticks_msec() - prepared < 400:
		await process_frame
	_check("preparation does not advance combat", view.get_simulation() == null)

	var drop := BattleSetup.block_center(_gm().session.army.get_owned(&"footman"))
	var outside := BattleSetup.ARENA.get_center() + Vector2(120, 0)
	var foot_count: int = _gm().session.army.get_owned(&"footman")
	_check("an unselected roster row can be dragged", _emit_roster_press(game, &"footman") and view.is_dragging() and not view.is_placed(&"footman") and not view.is_type_selected(&"footman"))
	view.pointer_move(_at(view, outside))
	_check("releasing an unselected drag outside changes nothing", not view.pointer_up(_at(view, outside), false) and not view.is_placed(&"footman") and not view.is_type_selected(&"footman") and _gm().session.army.to_dict() == army_before)
	_check("pressing a roster row starts a drag without placing anyone", _emit_roster_press(game, &"footman") and not view.is_placed(&"footman") and view.drag_preview_positions().is_empty())
	view.pointer_move(_at(view, drop))
	_check("the drag preview follows the cursor with the owned formation", view.is_drag_preview_valid() and _near_positions(view.drag_preview_positions(), BattleSetup.positions_around(foot_count, drop)) and view.drag_preview_positions().size() == foot_count)
	_check("a preview creates no simulation units", view.get_simulation() == null and units_node.get_child_count() == 0 and _gm().session.army.to_dict() == army_before)
	_check("releasing over the roster holds the type in reserve", view.pointer_up(_at(view, drop), true) and view.is_type_selected(&"footman") and not view.is_placed(&"footman") and view.drag_preview_positions().is_empty() and _gm().session.army.to_dict() == army_before)
	await process_frame
	var foot_row: Control = game.find_child("RosterEntry_footman", true, false)
	_check("a reserved type is marked without a permanent formation row", game.find_child("RosterStatus_footman", true, false).text == "Reserve" and foot_row.tooltip_text.find("Footman") != -1 and foot_row.tooltip_text.find("In reserve") != -1 and game.find_child("UnitSymbol_footman", true, false) != null and game.find_child("RosterCount_footman", true, false).text.begins_with("×") and not game.find_child("FormationPicker_footman", true, false).visible)
	game.open_formation_selector(&"footman", true)
	var picker = game.find_child("FormationPicker_footman", true, false)
	var goblin_picker = game.find_child("FormationPicker_slimebug", true, false)
	var shapes_shown := true
	for shape in ["line", "phalanx", "wedge", "column", "loose"]:
		var glyph = picker.get_node_or_null("FormationGlyph_%s" % shape)
		if glyph == null or not glyph.visible:
			shapes_shown = false
	_check("pinning a selected type opens every formation", view.formation_of(&"footman") == &"line" and picker.visible and shapes_shown and picker.highlighted() == &"line" and not goblin_picker.visible and game.find_child("SelectButton_footman", true, false) == null)
	_check("formation tips state each shape's advantage and drawback", _formation_tips_match(picker))
	var wedge_press := InputEventMouseButton.new()
	wedge_press.button_index = MOUSE_BUTTON_LEFT
	wedge_press.pressed = true
	picker.get_node("FormationGlyph_wedge")._gui_input(wedge_press)
	_check("choosing a formation before placement is remembered", view.formation_of(&"footman") == &"wedge" and not view.is_placed(&"footman") and _gm().session.army.to_dict() == army_before)
	picker.get_node("FormationGlyph_line")._gui_input(wedge_press)
	_check("the line can be chosen again", view.formation_of(&"footman") == &"line")
	game.close_formation_selector()
	_check("closing the selector keeps the chosen formation", not picker.visible and view.formation_of(&"footman") == &"line" and not view.is_placed(&"footman"))
	_check("pressing the roster row again", _press_roster(game, &"footman"))
	view.pointer_move(_at(view, outside))
	_check("an outside cursor shows the formation but is not a valid drop", not view.is_drag_preview_valid() and _near_positions(view.drag_preview_positions(), BattleSetup.positions_around(foot_count, outside)) and not view.is_placed(&"footman"))
	_check("releasing outside leaves the reserve selection unplaced", not view.pointer_up(_at(view, outside), false) and not view.has_placements() and view.is_type_selected(&"footman") and _gm().session.army.to_dict() == army_before)

	_check("dragging a roster entry onto the battlefield deploys it", _drag_roster(game, &"footman", drop))
	_check("the formation appears at the drop", _near_positions(view.preview_positions(&"footman"), BattleSetup.positions_around(_gm().session.army.get_owned(&"footman"), drop)))
	await process_frame
	_check("a deployed type leaves the available roster", game.find_child("RosterStatus_footman", true, false).text == "Field" and foot_row.tooltip_text.find("On the field") != -1 and not _drag_roster(game, &"footman", drop))
	_check("deployment does not change ownership", _gm().session.army.to_dict() == army_before and not game.get_node("%StartBattleButton").disabled)

	var placed_points: PackedVector2Array = view.preview_positions(&"footman")
	var grabbed: Vector2 = placed_points[0]
	view.pointer_down(_at(view, grabbed))
	view.pointer_move(_at(view, grabbed + Vector2(500, 0)))
	_check("moving a formation previews the new arrangement without committing it", not view.is_drag_preview_valid() and _same_positions(view.preview_positions(&"footman"), placed_points) and view.drag_preview_positions().size() == foot_count)
	_check("an invalid formation drop puts it back", not view.pointer_up(_at(view, grabbed + Vector2(500, 0)), false) and _same_positions(view.preview_positions(&"footman"), placed_points))
	view.pointer_down(_at(view, grabbed))
	view.pointer_move(_at(view, grabbed + Vector2(0, -24)))
	_check("a formation can be previewed on a valid spot", view.is_drag_preview_valid() and _near_positions(view.drag_preview_positions(), BattleSetup.positions_around(foot_count, drop + Vector2(0, -24))))
	_check("releasing on that spot commits it", view.pointer_up(_at(view, grabbed + Vector2(0, -24)), false) and _near_positions(view.preview_positions(&"footman"), BattleSetup.positions_around(foot_count, drop + Vector2(0, -24))))
	var shifted_points: PackedVector2Array = view.preview_positions(&"footman")
	view.pointer_down(_at(view, shifted_points[0]))
	view.pointer_move(_at(view, shifted_points[0] + Vector2(0, 24)))
	view.pointer_up(_at(view, shifted_points[0] + Vector2(0, 24)), false)
	_check("the formation can be moved back to where it was", _same_positions(view.preview_positions(&"footman"), placed_points) and _gm().session.army.to_dict() == army_before)

	_check("pressing the other roster row", _press_roster(game, &"slimebug"))
	view.pointer_move(_at(view, drop))
	_check("a preview that would overlap is invalid and does not move the other formation", not view.is_drag_preview_valid() and _same_positions(view.preview_positions(&"footman"), placed_points) and view.drag_preview_positions().size() == _gm().session.army.get_owned(&"slimebug"))
	_check("releasing an overlapping drop cancels it", not view.pointer_up(_at(view, drop), false) and not view.is_placed(&"slimebug") and _same_positions(view.preview_positions(&"footman"), placed_points))
	var goblin_count: int = _gm().session.army.get_owned(&"slimebug")
	var goblin_drop := Vector2.ZERO
	_check("pressing the goblin row to place it beside the footmen", _press_roster(game, &"slimebug"))
	for step in 16:
		var candidate := BattleSetup.block_center(goblin_count) + Vector2(-48.0 * step, 80.0)
		view.pointer_move(_at(view, candidate))
		if view.is_drag_preview_valid():
			goblin_drop = candidate
			break
	_check("a second formation has a valid preview", goblin_drop != Vector2.ZERO and view.is_drag_preview_valid())
	_check("dropping the second formation keeps the first one", view.pointer_up(_at(view, goblin_drop), false) and view.is_placed(&"slimebug") and _same_positions(view.preview_positions(&"footman"), placed_points))
	game.open_formation_selector(&"footman", true)
	var both_picker = game.find_child("FormationPicker_footman", true, false)
	var both_shapes := true
	for shape in ["line", "phalanx", "wedge", "column", "loose"]:
		var both_glyph = both_picker.get_node_or_null("FormationGlyph_%s" % shape)
		if both_glyph == null or not both_glyph.visible:
			both_shapes = false
	var shape_before: StringName = view.formation_of(&"footman")
	game.close_formation_selector()
	_check("a second deployed type still offers all five formations", both_shapes and not both_picker.visible and view.formation_of(&"footman") == shape_before and _same_positions(view.preview_positions(&"footman"), placed_points))
	var goblin_points: PackedVector2Array = view.preview_positions(&"slimebug")
	view.pointer_down(_at(view, grabbed))
	view.pointer_move(_at(view, grabbed + Vector2(0, -16)))
	_check("dragging one formation leaves the other where it was committed", _same_positions(view.preview_positions(&"slimebug"), goblin_points) and view.get_simulation() == null)
	view.pointer_up(_at(view, grabbed), false)
	view.pointer_down(_at(view, goblin_points[0]))
	_check("sending the second formation back to the roster removes only that one", view.pointer_up(_at(view, goblin_points[0]), true) and not view.is_placed(&"slimebug") and not view.is_type_selected(&"slimebug") and view.is_type_selected(&"footman") and _same_positions(view.preview_positions(&"footman"), placed_points) and _gm().session.army.to_dict() == army_before)

	game = await _exercise_reinforcements(game, drop, army_before)
	view = game.get_node("%BattleView")
	units_node = view.get_node("%Units")
	_check("the opening fight still starts from the prepared Footmen", view.is_preparing() and view.is_placed(&"footman") and not view.is_placed(&"slimebug") and not view.is_type_selected(&"slimebug") and _gm().session.army.to_dict() == army_before)

	await _begin_fight(game)
	_check("one view per soldier (8)", units_node.get_child_count() == 8, str(units_node.get_child_count()))
	_check("status label shows counts", game.get_node("%StatusLabel").text == "Your army: 3    Enemies: 5", game.get_node("%StatusLabel").text)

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
	var field_screen: Vector2 = view.presentation_screen_size()
	var field_min: Vector2 = view.screen_from_logical(BattleSetup.ARENA.position, field_screen)
	var field_max: Vector2 = field_min
	for corner in [Vector2(BattleSetup.ARENA.end.x, BattleSetup.ARENA.position.y), BattleSetup.ARENA.end, Vector2(BattleSetup.ARENA.position.x, BattleSetup.ARENA.end.y)]:
		var at: Vector2 = view.screen_from_logical(corner, field_screen)
		field_min = field_min.min(at)
		field_max = field_max.max(at)
	var field_rect := Rect2(field_min, field_max - field_min)
	_check("result label sits outside the framed battlefield (covers no soldiers)", not label_rect.intersects(field_rect), "label=%s field=%s" % [label_rect, field_rect])

	game.get_node("%RestartButton").pressed.emit()
	await process_frame
	await process_frame
	_check("restart returns to preparation", view.get_simulation() == null and view.is_preparing() and not view.has_placements())
	_check("restart hides the result label", not game.get_node("%ResultLabel").visible)
	_check("dragging the roster entry back onto the field", _drag_roster(game, &"footman", drop))
	await _begin_fight(game)
	var sim_b = view.get_simulation()
	_check("start after restart creates a fresh simulation", sim_b != sim_a and sim_b.tick_count <= 2 and sim_b.result == BattleSimulation.Result.ONGOING)
	_check("restart leaves exactly 8 views", units_node.get_child_count() == 8, str(units_node.get_child_count()))
	_check("restarted soldiers are at full health", sim_b.units.all(func(u): return u.health == u.max_health))

	for i in 150:
		await process_frame
	game.get_node("%RestartButton").pressed.emit()
	await process_frame
	await process_frame
	_check("mid-battle restart returns to preparation", view.get_simulation() == null and not view.has_placements())
	_check("the same drop can be made again", _drag_roster(game, &"footman", drop))
	await _begin_fight(game)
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
	_check("New Game opens the campaign map", current_scene.name == "CampaignMap")
	current_scene.get_node("%ArmyButton").pressed.emit()
	for i in 3:
		await process_frame


func _button(screen: Node, button_name: String) -> Button:
	return screen.find_child(button_name, true, false) as Button


func _open_manage(screen: Node, family_id: String) -> void:
	_button(screen, "FamilyHeader_%s" % family_id).pressed.emit()
	await process_frame
	_button(screen, "ManageFamilyButton").pressed.emit()
	await process_frame


func _row_order(screen: Node) -> Array:
	var ids: Array = []
	for row in screen.get_node("%UnitRows").find_children("UnitRow_*", "Button", true, false):
		ids.append(String(row.name).trim_prefix("UnitRow_"))
	return ids


## Autoloads can't be referenced by name from a script run with -s, so fetch the
## GameManager from the scene tree (as _content does for GameData).
func _gm() -> Node:
	return root.get_node("GameManager")


func _field(army: ArmyState, ids: Array, offsets: Dictionary = {}) -> BattlePreparation:
	return BattleSetup.preparation_from_order(army, ids, offsets)


func _none() -> BattlePreparation:
	return BattlePreparation.new()


func _test_unit_classifications() -> void:
	print("--- unit classifications ---")
	var expected := [&"colossal", &"stalker", &"siege", &"soldier", &"specialist", &"arcane", &"monstrosity"]
	var loaded: Array[UnitClassification] = []
	var ids := {}
	for definition in _content.get_all(&"classifications"):
		var classification := definition as UnitClassification
		if classification != null:
			loaded.append(classification)
			ids[classification.id] = true
	loaded.sort_custom(func(a: UnitClassification, b: UnitClassification) -> bool:
		if a.sort_order == b.sort_order:
			return String(a.id) < String(b.id)
		return a.sort_order < b.sort_order
	)
	var names: Array[String] = []
	var ordered: Array[StringName] = []
	var metadata := true
	for classification in loaded:
		names.append(classification.display_name)
		ordered.append(classification.id)
		if classification.display_name == "" or classification.description == "" or classification.sort_order <= 0:
			metadata = false
	_check("the seven classifications load with unique ids and authored order", loaded.size() == 7 and ids.size() == 7 and ordered == expected and names == ["Colossal", "Stalker", "Siege", "Soldier", "Specialist", "Arcane", "Monstrosity"] and metadata)
	_check("classification lookup finds a label and misses an unknown one", _content.get_classification(&"arcane").display_name == "Arcane" and _content.get_classification(&"dragon") == null)

	var shipped_clear := true
	for definition in _content.get_all(&"units"):
		var unit := definition as UnitData
		if unit == null or not unit.classification_errors(_content).is_empty():
			shipped_clear = false
		elif unit.id == &"ballista":
			if unit.classification_ids != [&"siege"]:
				shipped_clear = false
		elif not unit.classification_ids.is_empty():
			shipped_clear = false
	_check("shipped units stay unclassified and valid, and the Ballista is Siege", shipped_clear)

	var tagged: UnitData = _unit(&"footman").duplicate()
	tagged.classification_ids = [&"colossal", &"arcane"]
	var bare: UnitData = _unit(&"slimebug").duplicate()
	bare.classification_ids = []
	var missing: UnitData = _unit(&"footman").duplicate()
	missing.classification_ids = [&"soldier", &"not_a_class"]
	var repeated: UnitData = _unit(&"footman").duplicate()
	repeated.classification_ids = [&"siege", &"siege"]
	var blank: UnitData = _unit(&"footman").duplicate()
	blank.classification_ids = [&""]
	_check("a unit may carry several classifications or none", tagged.classification_errors(_content).is_empty() and tagged.classification_ids == [&"colossal", &"arcane"] and bare.classification_errors(_content).is_empty())
	_check("validation reports an unknown, duplicate, or empty classification id", missing.classification_errors(_content).has("unknown classification 'not_a_class'") and repeated.classification_errors(_content).has("duplicate classification 'siege'") and blank.classification_errors(_content).has("a classification id is empty"))
	_check("tagging a copy does not reclassify the shipped unit", _unit(&"footman").classification_ids.is_empty() and _unit(&"footman").family_id == &"human_infantry" and UnitEvolution.recipes_for(_content, &"footman").size() == 2)

	var plain := BattleSimulation.new(BattleSetup.ARENA)
	var marked := BattleSimulation.new(BattleSetup.ARENA)
	plain.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	plain.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(430.0, 400.0))
	marked.add_unit(tagged, _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	marked.add_unit(bare, _strike(), BattleUnit.Team.ENEMY, Vector2(430.0, 400.0))
	_tick_for(plain, 2.0)
	_tick_for(marked, 2.0)
	_check("classifications do not change a fight", _fingerprint(plain) == _fingerprint(marked) and plain.units[0].health == marked.units[0].health and plain.units[1].target_id == marked.units[1].target_id)


func _test_body_and_standoff() -> void:
	print("--- body radius and standoff ---")
	var shipped_radius := true
	for definition in _content.get_all(&"units"):
		var data := definition as UnitData
		if data == null or not data.body_errors().is_empty():
			shipped_radius = false
		elif data.id == &"scumqueen":
			if not is_equal_approx(data.body_radius, 52.0):
				shipped_radius = false
		elif data.id == &"slave":
			if not is_equal_approx(data.body_radius, 14.0):
				shipped_radius = false
		elif data.id == &"warden":
			if not is_equal_approx(data.body_radius, 24.0):
				shipped_radius = false
		elif data.id == &"ballista":
			if not is_equal_approx(data.body_radius, 28.0):
				shipped_radius = false
		elif not is_equal_approx(data.body_radius, BattleUnit.DEFAULT_RADIUS):
			shipped_radius = false
	var historical := BattleSimulation.new(BattleSetup.ARENA)
	var explicit := BattleSimulation.new(BattleSetup.ARENA)
	var sized: UnitData = _unit(&"footman").duplicate()
	sized.body_radius = BattleUnit.DEFAULT_RADIUS
	var sized_foe: UnitData = _unit(&"slimebug").duplicate()
	sized_foe.body_radius = BattleUnit.DEFAULT_RADIUS
	historical.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(360.0, 420.0))
	historical.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(430.0, 420.0))
	explicit.add_unit(sized, _strike(), BattleUnit.Team.FRIENDLY, Vector2(360.0, 420.0))
	explicit.add_unit(sized_foe, _strike(), BattleUnit.Team.ENEMY, Vector2(430.0, 420.0))
	_tick_for(historical, 2.0)
	_tick_for(explicit, 2.0)
	_check("the default body radius keeps the current fight", shipped_radius and is_equal_approx(historical.units[0].radius, BattleUnit.DEFAULT_RADIUS) and _fingerprint(historical) == _fingerprint(explicit))

	var wide_data: UnitData = _unit(&"footman").duplicate()
	wide_data.body_radius = 36.0
	var slim_data: UnitData = _unit(&"slimebug").duplicate()
	slim_data.body_radius = 11.0
	var sized_fight := BattleSimulation.new(BattleSetup.ARENA)
	var wide := sized_fight.add_unit(wide_data, _strike(), BattleUnit.Team.FRIENDLY, Vector2(280.0, 400.0))
	var slim := sized_fight.add_unit(slim_data, _strike(), BattleUnit.Team.ENEMY, Vector2(560.0, 400.0))
	slim.move_speed = 0.0
	slim.attack = 0
	_check("a custom body radius is copied onto the runtime unit", is_equal_approx(wide.radius, 36.0) and is_equal_approx(slim.radius, 11.0))
	_tick_for(sized_fight, 6.0)
	var closed := wide.position.distance_to(slim.position) - wide.radius - slim.radius
	_check("different bodies meet without sharing a centre", wide.position.distance_to(slim.position) >= wide.radius + slim.radius - 0.5 and closed <= wide.attack_range + 0.5 and slim.health < slim.max_health, "edge %.2f" % closed)

	var blank: UnitData = _unit(&"footman").duplicate()
	blank.body_radius = 0.0
	var negative: UnitData = _unit(&"footman").duplicate()
	negative.body_radius = -4.0
	var broken: UnitData = _unit(&"footman").duplicate()
	broken.body_radius = NAN
	var rejected := BattleSimulation.new(BattleSetup.ARENA)
	var fallback := rejected.add_unit(blank, _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	_check("a radius that is not positive is rejected and does not shrink the body", blank.body_errors().has("body radius must be greater than 0") and negative.body_errors().has("body radius must be greater than 0") and broken.body_errors().has("body radius must be greater than 0") and is_equal_approx(fallback.radius, BattleUnit.DEFAULT_RADIUS))

	var measured: UnitData = _unit(&"footman").duplicate()
	measured.attack_range = 80.0
	measured.preferred_distance = 28.0
	measured.body_radius = 16.0
	var post_data: UnitData = _unit(&"slimebug").duplicate()
	post_data.body_radius = 20.0
	post_data.move_speed = 0.0
	var hold_fight := BattleSimulation.new(BattleSetup.ARENA)
	var measurer := hold_fight.add_unit(measured, _strike(), BattleUnit.Team.FRIENDLY, Vector2(240.0, 360.0))
	var post := hold_fight.add_unit(post_data, _strike(), BattleUnit.Team.ENEMY, Vector2(640.0, 360.0))
	post.attack = 0
	_tick_for(hold_fight, 7.0)
	var held_edge := measurer.position.distance_to(post.position) - measurer.radius - post.radius
	_check("melee closes to its preferred gap and still strikes", absf(held_edge - 28.0) < 1.5 and held_edge <= measurer.attack_range and post.health < post.max_health and measurer.position.distance_to(post.position) > measurer.radius + post.radius, "edge %.2f" % held_edge)

	var far_shot: UnitData = _unit(&"archer").duplicate()
	far_shot.preferred_distance = 90.0
	var bow := BattleSimulation.new(BattleSetup.ARENA)
	var near_archer := bow.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(260.0, 500.0))
	var far_archer := bow.add_unit(far_shot, _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(260.0, 620.0))
	var near_mark := _add_statue(bow, Vector2(860.0, 500.0))
	var far_mark := _add_statue(bow, Vector2(860.0, 620.0))
	_tick_for(bow, 8.0)
	var near_edge := near_archer.position.distance_to(near_mark.position) - near_archer.radius - near_mark.radius
	var far_edge := far_archer.position.distance_to(far_mark.position) - far_archer.radius - far_mark.radius
	_check("each ranged unit holds its own distance and still shoots", absf(near_edge - 180.0) < 1.5 and absf(far_edge - 90.0) < 1.5 and near_edge < near_archer.attack_range and far_edge < far_archer.attack_range and near_mark.health < near_mark.max_health and far_mark.health < far_mark.max_health, "near %.1f far %.1f" % [near_edge, far_edge])

	var formed := _form_battle(&"line", 5, Vector2(420.0, 400.0))
	var formed_sim: BattleSimulation = formed["sim"]
	var formed_group: FormationGroup = formed["group"]
	var homes: Array[Vector2] = []
	for member_id in formed_group.member_ids:
		var member: BattleUnit = formed_sim.units[member_id]
		homes.append(member.home_offset)
	_tick_for(formed_sim, 1.5)
	var on_slots := true
	for index in formed_group.member_ids.size():
		var member: BattleUnit = formed_sim.units[formed_group.member_ids[index]]
		if not is_equal_approx(member.radius, BattleUnit.DEFAULT_RADIUS) or member.home_offset != homes[index]:
			on_slots = false
		if member.position.distance_to(formed_group.slot_position(member.home_offset)) > member.radius:
			on_slots = false
	var bulky: UnitData = _unit(&"footman").duplicate()
	bulky.body_radius = 30.0
	var bulky_points := FormationLayout.positions(_formation(&"line"), 5, Vector2.RIGHT, Vector2(420.0, 400.0))
	var plain_points := FormationLayout.positions(_formation(&"line"), 5, Vector2.RIGHT, Vector2(420.0, 400.0))
	var bulky_sim := BattleSimulation.new(BattleSetup.ARENA)
	var bulky_ids: Array[int] = []
	for point in bulky_points:
		bulky_ids.append(bulky_sim.add_unit(bulky, _strike(), BattleUnit.Team.FRIENDLY, point).id)
	var bulky_group := bulky_sim.add_group(_formation(&"line"), Vector2.RIGHT, bulky_ids)
	var same_slots := bulky_points == plain_points and bulky_group.member_ids.size() == formed_group.member_ids.size()
	for index in bulky_group.member_ids.size():
		var bulky_member: BattleUnit = bulky_sim.units[bulky_group.member_ids[index]]
		var plain_member: BattleUnit = formed_sim.units[formed_group.member_ids[index]]
		if bulky_member.home_offset != plain_member.home_offset:
			same_slots = false
	_check("formation slots and cohesion ignore the new radius field", on_slots and same_slots)

	var choice := BattleSimulation.new(BattleSetup.ARENA)
	var chooser := choice.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var by_centre := _add_statue(choice, Vector2(480.0, 400.0))
	by_centre.radius = 8.0
	var by_edge := _add_statue(choice, Vector2(500.0, 400.0))
	by_edge.radius = 40.0
	_tick_for(choice, 0.1)
	_check("target choice still uses the nearer centre", chooser.target_id == by_centre.id and chooser.target_id != by_edge.id)

	var overreach: UnitData = _unit(&"archer").duplicate()
	overreach.preferred_distance = 400.0
	var anchor_fight := BattleSimulation.new(BattleSetup.ARENA)
	var anchor_ids: Array[int] = []
	for point in FormationLayout.positions(_formation(&"line"), 3, Vector2.RIGHT, Vector2(360.0, 280.0)):
		anchor_ids.append(anchor_fight.add_unit(overreach, _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, point).id)
	var anchor_group := anchor_fight.add_group(_formation(&"line"), Vector2.RIGHT, anchor_ids)
	var anchor_mark := _add_statue(anchor_fight, Vector2(1100.0, 280.0))
	var ordinary := BattleSimulation.new(BattleSetup.ARENA)
	var ordinary_ids: Array[int] = []
	for point in FormationLayout.positions(_formation(&"line"), 3, Vector2.RIGHT, Vector2(360.0, 480.0)):
		ordinary_ids.append(ordinary.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, point).id)
	var ordinary_group := ordinary.add_group(_formation(&"line"), Vector2.RIGHT, ordinary_ids)
	_tick_for(anchor_fight, 8.0)
	var anchor_edge := INF
	for member_id in anchor_group.member_ids:
		var member: BattleUnit = anchor_fight.units[member_id]
		anchor_edge = minf(anchor_edge, member.position.distance_to(anchor_mark.position) - member.radius - anchor_mark.radius)
	_check("a ranged anchor uses the same hold as its soldiers", is_equal_approx(anchor_fight._group_preferred_distance(anchor_group), 250.0) and is_equal_approx(ordinary._group_preferred_distance(ordinary_group), 180.0) and absf(anchor_edge - 250.0) < BattleSimulation.RANGED_HOLD_BAND and anchor_mark.health < anchor_mark.max_health, "edge %.1f" % anchor_edge)

	var loose_fight := BattleSimulation.new(BattleSetup.ARENA)
	var loose_group := _friendly_body(loose_fight, &"loose", 1, Vector2(400.0, 400.0))
	var bulky_threat := _add_statue(loose_fight, Vector2(470.0, 400.0))
	bulky_threat.radius = 40.0
	var plain_threat := _add_statue(loose_fight, Vector2(480.0, 400.0))
	var watcher: BattleUnit = loose_fight.units[loose_group.member_ids[0]]
	_tick_for(loose_fight, 0.1)
	var unchanged := BattleSimulation.new(BattleSetup.ARENA)
	var unchanged_group := _friendly_body(unchanged, &"loose", 1, Vector2(400.0, 400.0))
	var normal_threat := _add_statue(unchanged, Vector2(470.0, 400.0))
	var unchanged_watcher: BattleUnit = unchanged.units[unchanged_group.member_ids[0]]
	_tick_for(unchanged, 0.1)
	_check("an immediate threat uses both bodies and a normal body does not grow the bubble", watcher.target_id == bulky_threat.id and watcher.target_id != plain_threat.id and unchanged_watcher.target_id != normal_threat.id)

	var chase := BattleSimulation.new(BattleSetup.ARENA)
	var chasers := _friendly_body(chase, &"line", 3, Vector2(300.0, 360.0))
	var wide_enemy: UnitData = _unit(&"slimebug").duplicate()
	wide_enemy.body_radius = 40.0
	wide_enemy.move_speed = 0.0
	var wide_ids: Array[int] = []
	for point in FormationLayout.positions(_formation(&"line"), 1, Vector2.LEFT, Vector2(760.0, 360.0)):
		wide_ids.append(chase.add_unit(wide_enemy, _strike(), BattleUnit.Team.ENEMY, point).id)
	var wide_group := chase.add_group(_formation(&"line"), Vector2.LEFT, wide_ids)
	var relic := _objective_data(100, Vector2(980.0, 360.0))
	relic.radius = 26.0
	var objective_chase := BattleSimulation.new(BattleSetup.ARENA)
	var objective_group := _friendly_body(objective_chase, &"line", 3, Vector2(300.0, 520.0))
	objective_chase.objective = BattleObjective.from_data(relic)
	_tick_for(chase, 0.05)
	_tick_for(objective_chase, 0.05)
	var chase_sample: BattleUnit = chase.units[chasers.member_ids[0]]
	var objective_sample: BattleUnit = objective_chase.units[objective_group.member_ids[0]]
	_check("arrival uses the chased formation or the objective, not a body of 14", chasers.strategic_group_id == wide_group.id and chasers.strategic_unit_id < 0 and is_equal_approx(chase._strategic_body_radius(chasers), 40.0) and chase._anchor_reached(chasers, chase_sample, 70.0) and not chase._anchor_reached(chasers, chase_sample, 90.0) and objective_group.strategic_objective and is_equal_approx(objective_chase._strategic_body_radius(objective_group), 26.0) and objective_chase._anchor_reached(objective_group, objective_sample, 54.0) and not objective_chase._anchor_reached(objective_group, objective_sample, 70.0))

	var walled := BattleSimulation.new(BattleSetup.ARENA)
	var large_body: UnitData = _unit(&"footman").duplicate()
	large_body.body_radius = 30.0
	var wall_x := BattleSetup.ARENA.position.x + 70.0
	var large_wall := walled.add_unit(large_body, _strike(), BattleUnit.Team.FRIENDLY, Vector2(wall_x, 300.0))
	var large_wall_group := walled.add_group(_formation(&"line"), Vector2.RIGHT, [large_wall.id])
	var small_wall := walled.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(wall_x, 460.0))
	var small_wall_group := walled.add_group(_formation(&"line"), Vector2.RIGHT, [small_wall.id])
	_check("retreat treats two of the formation's own radii as the wall", walled._retreat_step(large_wall_group, Vector2(12.0, 0.0)).x == 0.0 and walled._retreat_step(small_wall_group, Vector2(12.0, 0.0)).x == 12.0)


func _test_defined_trials() -> void:
	print("--- defined trials ---")
	var loaded: TrialData = _content.get_trial(&"loader_fixture")
	_check("a trial definition loads and an unknown id does not", loaded != null and loaded.display_name == "Loader Fixture" and loaded.category_id == &"formation" and loaded.sort_order == 10 and loaded.blocks.size() == 2 and _content.get_trial(&"not_a_trial") == null)
	var friendly: TrialBlock = loaded.blocks[0]
	var enemy: TrialBlock = loaded.blocks[1]
	_check("trial blocks name both sides", friendly.team == BattleUnit.Team.FRIENDLY and friendly.unit_id == &"footman" and friendly.count == 4 and enemy.team == BattleUnit.Team.ENEMY and enemy.unit_id == &"slimebug" and enemy.count == 3)
	var session := GameSession.new()
	var provisions_before := session.provisions
	var footmen_before := session.army.get_owned(&"footman")
	var built := BattleSetup.create_defined_trial(_content, loaded)
	var friendly_positions := FormationLayout.positions(_formation(&"phalanx"), 4, Vector2.RIGHT, Vector2(320, 400))
	var enemy_positions := FormationLayout.positions(_formation(&"line"), 3, Vector2.LEFT, Vector2(980, 400))
	var placed := built != null and built.units.size() == 7 and built.groups.size() == 2
	if placed:
		var friends: FormationGroup = built.groups[0]
		var foes: FormationGroup = built.groups[1]
		placed = friends.formation.id == &"phalanx" and friends.doctrine == EngagementDoctrine.Kind.DISCIPLINED and friends.facing.dot(Vector2.RIGHT) > 0.99 and friends.member_ids.size() == 4
		placed = placed and foes.formation.id == &"line" and foes.doctrine == EngagementDoctrine.Kind.FLEXIBLE and foes.facing.dot(Vector2.LEFT) > 0.99 and foes.member_ids.size() == 3
		for index in friendly_positions.size():
			var soldier: BattleUnit = built.units[friends.member_ids[index]]
			if soldier.team != BattleUnit.Team.FRIENDLY or soldier.data.id != &"footman" or soldier.position.distance_to(friendly_positions[index]) > 0.01:
				placed = false
		for index in enemy_positions.size():
			var soldier: BattleUnit = built.units[foes.member_ids[index]]
			if soldier.team != BattleUnit.Team.ENEMY or soldier.data.id != &"slimebug" or soldier.position.distance_to(enemy_positions[index]) > 0.01:
				placed = false
	_check("a defined trial places both blocks with formation, facing and doctrine", placed)
	_check("optional terrain and objective are applied, and the environment id stays on the trial", built != null and built.terrain.data != null and built.terrain.data.id == &"dry" and built.objective != null and built.objective.id == &"loader_relic" and built.objective.max_health == 40 and built.objective.position == Vector2(860, 400) and loaded.environment_id == &"village_outskirts" and BattlefieldEnvironments.get_environment(loaded.environment_id) != null)
	_check("building a trial does not spend a campaign army", session.provisions == provisions_before and session.army.get_owned(&"footman") == footmen_before and session.army.get_owned(&"slimebug") == 5 and session.campaign.get_current_node() == null)

	var bare := TrialData.new()
	bare.id = &"bare_blocks"
	bare.category_id = &"unit"
	var wedge := TrialBlock.new()
	wedge.team = BattleUnit.Team.ENEMY
	wedge.unit_id = &"slimebug"
	wedge.count = 2
	wedge.formation_id = &"wedge"
	wedge.doctrine = EngagementDoctrine.Kind.FLEXIBLE
	wedge.centre = Vector2(200, 180)
	wedge.facing = Vector2.LEFT
	bare.blocks = [wedge]
	var bare_battle := BattleSetup.create_defined_trial(_content, bare)
	_check("a trial without terrain or an objective still fields its block", bare_battle != null and bare_battle.units.size() == 2 and bare_battle.terrain.data == null and bare_battle.objective == null and bare.environment_id == &"" and bare_battle.groups[0].formation.id == &"wedge")

	var broken := TrialData.new()
	broken.id = &""
	broken.category_id = &"siege"
	var missing := TrialBlock.new()
	missing.unit_id = &"not_a_unit"
	missing.count = 0
	missing.formation_id = &"not_a_formation"
	missing.facing = Vector2.ZERO
	broken.blocks = [missing]
	broken.terrain_id = &"not_terrain"
	broken.environment_id = &"not_an_environment"
	var elimination := BattleObjectiveData.new()
	elimination.id = &"none"
	elimination.kind = BattleObjectiveData.Kind.ELIMINATION
	broken.objective = elimination
	var problems := broken.validate(_content)
	var copy := loaded.duplicate()
	_check("invalid trials report the bad reference, count, category and objective", problems.has("trial id is empty") and problems.has("unknown category 'siege'") and problems.has("block 1 has a unit count below 1") and problems.has("block 1 has no facing") and problems.has("block 1 references unknown unit 'not_a_unit'") and problems.has("block 1 references unknown formation 'not_a_formation'") and problems.has("unknown terrain 'not_terrain'") and problems.has("unknown environment 'not_an_environment'") and problems.has("objective is not a destroy or protect objective") and BattleSetup.create_defined_trial(_content, broken) == null)
	_check("duplicate trial ids are reported", TrialData.duplicate_id_errors([loaded, copy]).has("duplicate trial id 'loader_fixture'"))

	var knight_trial: TrialData = _content.get_trial(&"knight_battle")
	var knight_battle := BattleSetup.create_defined_trial(_content, knight_trial)
	var catalog: UnitData = _unit(&"knight")
	var knight_lines := knight_trial != null and knight_trial.validate(_content).is_empty() and knight_battle != null and knight_battle.units.size() == 16 and knight_battle.groups.size() == 2 and knight_battle.objective == null
	if knight_lines:
		knight_lines = knight_battle.groups[0].formation.id == &"line" and knight_battle.groups[0].doctrine == EngagementDoctrine.Kind.DISCIPLINED and knight_battle.groups[0].member_ids.size() == 8 and knight_battle.groups[0].facing.dot(Vector2.RIGHT) > 0.99
		knight_lines = knight_lines and knight_battle.groups[1].formation.id == &"line" and knight_battle.groups[1].doctrine == EngagementDoctrine.Kind.DISCIPLINED and knight_battle.groups[1].member_ids.size() == 8 and knight_battle.groups[1].facing.dot(Vector2.LEFT) > 0.99
		for unit in knight_battle.units:
			if unit.data != catalog or unit.data.ability_ids[0] != &"strike":
				knight_lines = false
	var friend_x: float = knight_battle.groups[0].anchor.x
	var foe_x: float = knight_battle.groups[1].anchor.x
	_tick_for(knight_battle, 1.5)
	_check("the knight trial uses the existing Knight in two lines of eight", knight_lines and knight_battle.groups[0].anchor.x > friend_x + 20.0 and knight_battle.groups[1].anchor.x < foe_x - 20.0 and knight_battle.alive_count(BattleUnit.Team.FRIENDLY) == 8 and knight_battle.alive_count(BattleUnit.Team.ENEMY) == 8)
	_check("the knight reach matches the other melee units", is_equal_approx(catalog.attack_range, 18.0) and is_equal_approx(_unit(&"footman").attack_range, 18.0) and is_equal_approx(_unit(&"slimebug").attack_range, 18.0))
	_tick_for(knight_battle, 8.0)
	var friend_hurt := false
	var foe_hurt := false
	var in_reach := true
	var friend_max_x := -INF
	var foe_min_x := INF
	for unit in knight_battle.units:
		if not unit.alive:
			in_reach = false
			continue
		if unit.team == BattleUnit.Team.FRIENDLY:
			friend_max_x = maxf(friend_max_x, unit.position.x)
			if unit.health < unit.max_health:
				friend_hurt = true
		else:
			foe_min_x = minf(foe_min_x, unit.position.x)
			if unit.health < unit.max_health:
				foe_hurt = true
		if unit.target_id < 0 or unit.target_id >= knight_battle.units.size():
			in_reach = false
			continue
		var target: BattleUnit = knight_battle.units[unit.target_id]
		var edge := unit.position.distance_to(target.position) - unit.radius - target.radius
		if edge > unit.attack_range + 1.5:
			in_reach = false
	var settled_friend_x: float = knight_battle.groups[0].anchor.x
	var settled_foe_x: float = knight_battle.groups[1].anchor.x
	_tick_for(knight_battle, 1.0)
	var anchors_held: bool = absf(knight_battle.groups[0].anchor.x - settled_friend_x) < 4.0 and absf(knight_battle.groups[1].anchor.x - settled_foe_x) < 4.0 and settled_friend_x < settled_foe_x
	_check("both knight lines stand in reach and do not walk through each other", friend_hurt and foe_hurt and in_reach and friend_max_x < foe_min_x and anchors_held, "friend %.1f foe %.1f" % [friend_max_x, foe_min_x])

	var support := BattleSetup.create_archer_support_trial(_content)
	var support_counts := {}
	for unit in support.units:
		support_counts[unit.data.id] = int(support_counts.get(unit.data.id, 0)) + 1
	var wedge_trial := BattleSetup.create_enemy_wedge_trial(_content)
	_check("development trial builders are unchanged", support.objective == null and support_counts[&"footman"] == 6 and support_counts[&"archer"] == 4 and support_counts[&"slimebug"] == 6 and wedge_trial.units.size() == 14 and wedge_trial.groups.size() == 3)


func _test_unit_families() -> void:
	print("--- unit families ---")
	var footman: UnitData = _unit(&"footman")
	var warden: UnitData = _unit(&"warden")
	var ravager: UnitData = _unit(&"ravager")
	var archer: UnitData = _unit(&"archer")
	var knight: UnitData = _unit(&"knight")
	var goblin: UnitData = _unit(&"slimebug")
	_check("the Veteran resource is gone and the Knight keeps its identity", _unit(&"veteran") == null and knight.id == &"knight" and knight.display_name == "Knight" and knight.max_health == 96 and knight.attack == 7 and is_equal_approx(knight.move_speed, 68.0) and is_equal_approx(knight.attack_speed, 1.35) and is_equal_approx(knight.attack_range, 18.0))
	_check("infantry stages share a family that is not an evolution chain", footman.family_id == &"human_infantry" and knight.family_id == &"human_infantry" and warden.family_id == &"human_infantry" and ravager.family_id == &"human_infantry" and archer.family_id == &"human_infantry" and goblin.family_id == &"goblin_infantry")
	_check("Knight sits after Footman and before Warden, and Archer stays after Ravager", footman.roster_order < knight.roster_order and knight.roster_order < warden.roster_order and archer.roster_order > ravager.roster_order)
	_check("combat role names the battlefield job and does not choose the family", footman.combat_role == &"infantry" and knight.combat_role == &"infantry" and warden.combat_role == &"infantry" and ravager.combat_role == &"infantry" and goblin.combat_role == &"infantry" and archer.combat_role == &"ranged" and archer.family_id == footman.family_id and goblin.family_id != footman.family_id)
	var names: Array[String] = []
	for family in UnitCatalog.sorted_families(_content):
		names.append(family.display_name)
	_check("families stay in authored order", names == ["Human Infantry", "Human Ranged", "Goblin Infantry", "Undead Infantry"])
	var fresh := ArmyState.new()
	var visible: Array[String] = []
	for unit in UnitCatalog.visible_units(_content, fresh):
		visible.append(String(unit.id))
	var shown: Array[String] = []
	for family in UnitCatalog.visible_families(_content, fresh):
		shown.append(String(family.id))
	_check("a new army shows recruitable types and hides undiscovered ones", visible == ["footman", "slimebug"] and shown == ["human_infantry", "goblin_infantry"] and not shown.has("undead_infantry") and not shown.has("human_ranged"))
	var session := GameSession.new()
	_check("family totals add the owned populations", UnitCatalog.population(_content, session.army, &"human_infantry") == 3 and UnitCatalog.population(_content, session.army, &"goblin_infantry") == 5 and UnitCatalog.population(_content, session.army, &"undead_infantry") == 0)
	session.army.adopt(&"knight")
	session.army.set_owned(&"knight", 2)
	var evolved: Array[String] = []
	for unit in UnitCatalog.units_in(_content, session.army, &"human_infantry"):
		evolved.append(String(unit.id))
	_check("an unlocked evolution stays in its family and counts toward the total", evolved == ["footman", "knight"] and UnitCatalog.population(_content, session.army, &"human_infantry") == 5 and UnitCatalog.is_visible(session.army, _unit(&"archer")) == false)
	session.army.adopt(&"archer")
	session.army.set_owned(&"archer", 2)
	var ranged_in_infantry: Array[String] = []
	for unit in UnitCatalog.units_in(_content, session.army, &"human_infantry"):
		ranged_in_infantry.append(String(unit.id))
	var ranged_family: Array[String] = []
	for unit in UnitCatalog.units_in(_content, session.army, &"human_ranged"):
		ranged_family.append(String(unit.id))
	var families_after: Array[String] = []
	for family in UnitCatalog.visible_families(_content, session.army):
		families_after.append(String(family.id))
	_check("UnitCatalog groups by family id, so a ranged Archer counts as Human Infantry", ranged_in_infantry == ["footman", "knight", "archer"] and ranged_family.is_empty() and not families_after.has("human_ranged") and UnitCatalog.population(_content, session.army, &"human_infantry") == 7 and UnitCatalog.population(_content, session.army, &"human_ranged") == 0)


func _test_army_screen() -> void:
	print("--- army screen ---")
	await process_frame
	var screen := current_scene
	var session: GameSession = _gm().session
	_check("the map's Army button opens the army screen with the starting army", screen.name == "ArmyScreen" and session != null and session.army.get_owned(&"footman") == 3 and session.army.get_owned(&"slimebug") == 5)
	_check("the army screen lists the visible families and does not offer deployment controls", _button(screen, "DeployButton_footman") == null and _button(screen, "MoveForward_footman") == null and _button(screen, "MoveBack_slimebug") == null and _button(screen, "FamilyHeader_undead_infantry") == null and _button(screen, "FamilyHeader_human_ranged") == null and _button(screen, "UnitRow_archer") == null and screen.find_child("FamilyCount_human_infantry", true, false).text == "3" and screen.find_child("FamilyCount_goblin_infantry", true, false).text == "5" and session.army.get_owned(&"slimebug") == 5)
	_button(screen, "FamilyHeader_human_infantry").pressed.emit()
	await process_frame
	var foot_card := screen.find_child("OverviewUnit_footman", true, false)
	var foot_text := ""
	if foot_card != null:
		for line in foot_card.find_children("*", "Label", true, false):
			foot_text += line.text + " "
	_check("the family overview lists visible soldiers in roster order and hides undiscovered types", screen.find_child("OverviewTitle", true, false).text == "Human Infantry" and screen.find_child("OverviewPopulation", true, false).text == "3 soldiers" and foot_text.contains("A basic infantry soldier") and screen.find_child("OverviewCount_footman", true, false).text == "3 / 40" and screen.find_child("OverviewUnit_archer", true, false) == null and screen.find_child("OverviewUnit_knight", true, false) == null and screen.find_child("EvolutionLink_footman_knight", true, false).text == "Footman → Knights")
	var prep_at_overview := session.preparation.duplicate_plan()
	_button(screen, "ManageFamilyButton").pressed.emit()
	await process_frame
	_check("Manage Family opens that family's soldiers", _row_order(screen) == ["footman"] and _button(screen, "UnitRow_footman").button_pressed and session.preparation.unit_ids() == prep_at_overview.unit_ids())
	_button(screen, "TabDoctrine").pressed.emit()
	await process_frame
	var doctrine_button := _button(screen, "DoctrineButton_footman")
	_check("owned Footmen start on Flexible", doctrine_button.text == "Doctrine: Flexible" and doctrine_button.tooltip_text.find("return to formation") != -1)
	doctrine_button.pressed.emit()
	_check("the army screen can set Disciplined without changing ownership", doctrine_button.text == "Doctrine: Disciplined" and doctrine_button.tooltip_text.find("formation") != -1 and session.army.get_doctrine(&"footman") == EngagementDoctrine.Kind.DISCIPLINED and session.army.get_owned(&"footman") == 3)
	doctrine_button.pressed.emit()
	_check("switching the doctrine back leaves ownership", session.army.get_doctrine(&"footman") == EngagementDoctrine.Kind.FLEXIBLE and session.army.get_owned(&"footman") == 3 and session.army.get_owned(&"slimebug") == 5)
	var prep_before := session.preparation.duplicate_plan()
	_button(screen, "TabEvolution").pressed.emit()
	await process_frame
	_button(screen, "TabRoster").pressed.emit()
	await process_frame
	_check("switching tabs keeps the selected unit and the preparation", _button(screen, "UnitRow_footman").button_pressed and session.preparation.unit_ids() == prep_before.unit_ids() and session.preparation.encounter_id == prep_before.encounter_id)
	_button(screen, "LevelBackButton").pressed.emit()
	await process_frame
	_button(screen, "LevelBackButton").pressed.emit()
	await process_frame
	_check("back navigation returns to the family cards without clearing the preparation", _button(screen, "FamilyHeader_human_infantry") != null and _button(screen, "FamilyHeader_goblin_infantry") != null and session.preparation.unit_ids() == prep_before.unit_ids())
	await _open_manage(screen, "human_infantry")
	_check("returning to Manage Family keeps the selected soldier", _button(screen, "UnitRow_footman").button_pressed and session.preparation.encounter_id == prep_before.encounter_id)
	_button(screen, "LevelBackButton").pressed.emit()
	await process_frame
	_button(screen, "LevelBackButton").pressed.emit()
	await process_frame
	await _open_manage(screen, "goblin_infantry")
	_check("another family opens its own soldiers", _row_order(screen) == ["slimebug"] and _button(screen, "UnitRow_slimebug").button_pressed and session.preparation.unit_ids() == prep_before.unit_ids())
	_check("the temporary debug population controls are gone", screen.find_child("DebugTitle", true, false) == null and screen.find_child("DebugUp10_footman", true, false) == null and screen.find_child("DebugRows", true, false) == null)
	_check("the army screen shows Owned labels but no way to change populations", screen.find_child("OwnedLine", true, false).text.begins_with("Owned") and session.army.get_owned(&"footman") == 3)
	# Large army for the battle checks below, set through the logic layer (the
	# screen no longer edits populations; recruitment happens at camp vendors).
	session.army.set_owned(&"footman", 10)
	session.army.set_owned(&"slimebug", 40)

	var army_before := session.army.to_dict()
	screen.get_node("%BackToMapButton").pressed.emit()
	for i in 3:
		await process_frame
	_check("Back to Map returns to the campaign map", current_scene.name == "CampaignMap" and _gm().state == _gm().State.CAMPAIGN_MAP)
	_button(current_scene, "Node_start").pressed.emit()
	for i in 3:
		await process_frame
	var game := current_scene
	_check("choosing the first node opens the battle", game.name == "Game" and _gm().state == _gm().State.IN_GAME)
	var view = game.get_node("%BattleView")
	_check("the battlefield opens in preparation", view.get_simulation() == null and not view.has_placements() and game.get_node("%StartBattleButton").disabled)
	var goblins_owned := session.army.get_owned(&"slimebug")
	var footmen_owned := session.army.get_owned(&"footman")
	_place_for_battle(game, [&"footman", &"slimebug"])
	var goblin_points: PackedVector2Array = view.preview_positions(&"slimebug")
	view.pointer_down(_at(view, goblin_points[0]))
	_check("dragging a formation back to the roster undeploys it", view.pointer_up(_at(view, goblin_points[0]), true) and not view.is_placed(&"slimebug"))
	_check("returning a formation keeps ownership", session.army.get_owned(&"footman") == footmen_owned and session.army.get_owned(&"slimebug") == goblins_owned and session.army.to_dict() == army_before)
	_place_for_battle(game, [&"slimebug"])
	_check("repositioning does not change the army", session.army.to_dict() == army_before and view.get_simulation() == null)
	await _begin_fight(game)
	var sim_first = view.get_simulation()
	_check("the battle fields the prepared army (10 Footmen + 40 Goblins) vs the node's 2 enemies", sim_first.alive_count(BattleUnit.Team.FRIENDLY) == 50 and sim_first.alive_count(BattleUnit.Team.ENEMY) == 2)
	_check("combat locks further placement", not view.drop_from_roster(&"footman", Vector2(200, 300)) and not view.begin_roster_drag(&"slimebug"))
	_check("the HUD does not assume Footmen", game.get_node("%StatusLabel").text == "Your army: 50    Enemies: 2", game.get_node("%StatusLabel").text)
	_check("friendly and enemy Goblins are both on the field", _count_team_units(sim_first, BattleUnit.Team.FRIENDLY, &"slimebug") == 40 and _count_team_units(sim_first, BattleUnit.Team.ENEMY, &"slimebug") == 2)

	game.get_node("%RestartButton").pressed.emit()
	for i in 3:
		await process_frame
	_check("Restart during combat returns to preparation without changing the army", view.get_simulation() == null and not view.has_placements() and session.army.to_dict() == army_before)
	_place_for_battle(game, [&"footman", &"slimebug"])
	await _begin_fight(game)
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
	_check("a new run gets a fresh starting army", _gm().session != null and _gm().session.army.get_owned(&"footman") == 3 and _gm().session.army.get_owned(&"slimebug") == 5)


func _test_unit_evolution() -> void:
	print("--- unit evolution ---")
	var knight_recipe: EvolutionRecipe = _content.get_evolution(&"footman_to_knight")
	var warden_recipe: EvolutionRecipe = _content.get_evolution(&"knight_to_warden")
	var branches := UnitEvolution.recipes_for(_content, &"knight")
	_check(
		"footmen branch to Knights and Archers, and Knights branch only to Wardens",
		knight_recipe.destination_id == &"knight" and knight_recipe.source_count == 3 and knight_recipe.yield_count == 1 and knight_recipe.provisions_each == 4 and UnitEvolution.recipes_for(_content, &"footman").size() == 2 and UnitEvolution.recipe_to(_content, &"footman", &"archer") != null and branches.size() == 1 and warden_recipe.source_id == &"knight" and warden_recipe.destination_id == &"warden" and warden_recipe.source_count == 2 and warden_recipe.yield_count == 1 and warden_recipe.provisions_each == 6 and _content.get_evolution(&"veteran_to_ravager") == null and UnitEvolution.recipe_to(_content, &"knight", &"ravager") == null and UnitEvolution.recipe_to(_content, &"slimebug", &"knight") == null and _content.get_unit(&"ravager") != null
	)
	var warden_data: UnitData = _content.get_unit(&"warden")
	var ravager_data: UnitData = _content.get_unit(&"ravager")
	var warden_unit := BattleUnit.new(0, warden_data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2.ZERO)
	var ravager_unit := BattleUnit.new(1, ravager_data, _content.get_ability(&"hack"), BattleUnit.Team.FRIENDLY, Vector2.ZERO)
	_check(
		"wardens and ravagers fight differently",
		warden_unit.attack_range > ravager_unit.attack_range and warden_unit.defense > ravager_unit.defense and warden_unit.max_health > ravager_unit.max_health and ravager_unit.move_speed > warden_unit.move_speed and warden_unit.attack_cooldown > ravager_unit.attack_cooldown and (warden_unit.attack + warden_unit.ability_power) > (ravager_unit.attack + ravager_unit.ability_power) and is_zero_approx(warden_unit.evasion) and ravager_unit.evasion > 0.0 and warden_data.ability_ids[0] != ravager_data.ability_ids[0]
	)

	var session := GameSession.new(19)
	session.army.set_owned(&"footman", 5)
	session.army.set_doctrine(&"footman", EngagementDoctrine.Kind.DISCIPLINED)
	session.army.set_progression(&"footman", {"mark": "banner"})
	session.army.set_progression(&"slimebug", {"mark": "raid"})
	var rng_before := session.rng.state
	var evolved := session.evolve(knight_recipe, 3)
	_check(
		"a valid evolution moves the population and keeps progression",
		evolved == UnitEvolution.Result.OK and session.army.get_owned(&"footman") == 2 and session.army.get_owned(&"knight") == 1 and session.provisions == 56 and session.army.get_doctrine(&"knight") == EngagementDoctrine.Kind.DISCIPLINED and session.army.get_progression(&"knight").get("mark", "") == "banner" and session.army.get_progression(&"footman").get("mark", "") == "banner" and session.army.get_progression(&"slimebug").get("mark", "") == "raid" and not session.army.is_available(&"knight") and session.rng.state == rng_before
	)
	_check("the same soldiers cannot be evolved twice", session.evolve(knight_recipe, 3) == UnitEvolution.Result.NOT_ENOUGH_SOURCE and session.army.get_owned(&"footman") == 2 and session.army.get_owned(&"knight") == 1)
	session.army.set_owned(&"footman", 3)
	session.army.set_progression(&"knight", {"mark": "kept"})
	session.army.set_progression(&"footman", {"mark": "new"})
	session.evolve(knight_recipe, 3)
	_check("an existing destination keeps its own progression", session.army.get_owned(&"footman") == 0 and session.army.get_progression(&"knight").get("mark", "") == "kept" and session.army.get_owned(&"knight") == 2)

	var blocked := GameSession.new(19)
	blocked.provisions = 0
	blocked.army.set_owned(&"footman", 6)
	var blocked_army := blocked.army.to_dict()
	_check("an unpaid evolution changes nothing", blocked.evolve(knight_recipe, 3) == UnitEvolution.Result.NOT_ENOUGH_PROVISIONS and blocked.provisions == 0 and blocked.army.to_dict() == blocked_army)
	blocked.provisions = 100
	_check("a zero quantity and a missing recipe are rejected", blocked.evolve(knight_recipe, 0) == UnitEvolution.Result.INVALID_QUANTITY and blocked.evolve(null, 1) == UnitEvolution.Result.UNKNOWN_RECIPE and blocked.army.get_owned(&"footman") == 6)
	var gated := EvolutionRecipe.new()
	gated.source_id = &"footman"
	gated.destination_id = &"knight"
	gated.condition_id = &"reliquary"
	_check("a future special condition refuses without spending anyone", UnitEvolution.apply(blocked, gated, 1) == UnitEvolution.Result.CONDITION_UNAVAILABLE and blocked.army.get_owned(&"footman") == 6 and blocked.army.get_owned(&"knight") == 0)

	var crowded := GameSession.new(3)
	crowded.provisions = 200
	crowded.army.set_owned(&"footman", 6)
	crowded.army.adopt(&"knight")
	crowded.army.set_owned(&"knight", 39)
	var at_cap := crowded.army.to_dict()
	_check("an exact evolution past the cap is refused", crowded.evolve(knight_recipe, 6) == UnitEvolution.Result.NOT_ENOUGH_ROOM and crowded.army.to_dict() == at_cap and crowded.provisions == 200)
	_check("evolve-all fills only the remaining room", crowded.evolve_all(knight_recipe) == UnitEvolution.Result.OK and crowded.army.get_owned(&"knight") == 40 and crowded.army.get_owned(&"footman") == 3 and crowded.provisions == 196)

	var sacrifice := EvolutionRecipe.new()
	sacrifice.source_id = &"footman"
	sacrifice.destination_id = &"banneret"
	sacrifice.source_count = 2
	sacrifice.yield_count = 1
	var bulk := GameSession.new(4)
	bulk.army.set_owned(&"footman", 5)
	_check("a partial ratio keeps the leftover soldier", bulk.evolve_all(sacrifice) == UnitEvolution.Result.OK and bulk.army.get_owned(&"footman") == 1 and bulk.army.get_owned(&"banneret") == 2)
	_check("an uneven quantity is rejected whole", bulk.evolve(sacrifice, 1) == UnitEvolution.Result.INVALID_QUANTITY and bulk.army.get_owned(&"footman") == 1)

	var deployed := GameSession.new(8)
	deployed.provisions = 80
	deployed.army.set_owned(&"footman", 3)
	deployed.army.set_owned(&"slimebug", 2)
	var centre := Vector2(300, 400)
	deployed.preparation.place(&"footman", centre, &"line")
	deployed.preparation.place(&"slimebug", centre + Vector2(0, 80), &"wedge")
	_check("evolving every prepared soldier removes that entry and does not place the destination", deployed.evolve_all(knight_recipe) == UnitEvolution.Result.OK and deployed.army.get_owned(&"footman") == 0 and deployed.army.get_owned(&"knight") == 1 and not deployed.preparation.has(&"footman") and not deployed.preparation.has(&"knight") and deployed.preparation.get_entry(&"slimebug").formation_id == &"wedge")
	var split := GameSession.new(8)
	split.provisions = 80
	split.army.set_owned(&"footman", 4)
	split.preparation.place(&"footman", centre, &"line")
	_check("a partial evolution keeps the source entry", split.evolve(knight_recipe, 3) == UnitEvolution.Result.OK and split.army.get_owned(&"footman") == 1 and split.army.get_owned(&"knight") == 1 and split.preparation.has(&"footman") and not split.preparation.has(&"knight") and split.preparation.get_entry(&"footman").center == centre and split.preparation.get_entry(&"footman").formation_id == &"line")
	var reserves := GameSession.new(8)
	reserves.provisions = 80
	reserves.army.set_owned(&"footman", 4)
	_check("evolution does not place a type that was not prepared", reserves.evolve(knight_recipe, 3) == UnitEvolution.Result.OK and reserves.army.get_owned(&"knight") == 1 and reserves.preparation.unit_ids().is_empty())

	var branch := GameSession.new(12)
	branch.provisions = 100
	branch.army.adopt(&"knight")
	branch.army.set_owned(&"knight", 8)
	_check("the defensive branch does not assign a doctrine", branch.evolve(warden_recipe, 2) == UnitEvolution.Result.OK and not branch.army.has_doctrine(&"warden") and branch.army.get_doctrine(&"warden") == EngagementDoctrine.Kind.FLEXIBLE and branch.army.get_owned(&"knight") == 6)
	branch.army.set_doctrine(&"knight", EngagementDoctrine.Kind.DISCIPLINED)
	var warden_health: int = _content.get_unit(&"warden").max_health
	_check("a chosen doctrine is kept and does not change the unit", branch.army.set_doctrine(&"warden", EngagementDoctrine.Kind.DISCIPLINED) and branch.army.get_doctrine(&"warden") == EngagementDoctrine.Kind.DISCIPLINED and _content.get_unit(&"warden").max_health == warden_health and branch.evolve(warden_recipe, 2) == UnitEvolution.Result.OK and branch.army.get_doctrine(&"warden") == EngagementDoctrine.Kind.DISCIPLINED)
	_check("doctrine survives leaving the field", branch.army.get_doctrine(&"warden") == EngagementDoctrine.Kind.DISCIPLINED and branch.army.get_owned(&"knight") == 4 and branch.army.get_owned(&"warden") == 2 and branch.army.get_owned(&"ravager") == 0)
	branch.army.set_doctrine(&"warden", EngagementDoctrine.Kind.FLEXIBLE)
	branch.evolve(warden_recipe, 2)
	_check("further evolution does not overwrite a doctrine the player set", branch.army.get_doctrine(&"warden") == EngagementDoctrine.Kind.FLEXIBLE and branch.army.get_owned(&"knight") == 2 and branch.army.get_owned(&"warden") == 3 and branch.army.get_owned(&"ravager") == 0)
	var twin_a := GameSession.new(21)
	var twin_b := GameSession.new(21)
	twin_a.evolve(knight_recipe, 3)
	twin_b.evolve(knight_recipe, 3)
	_check("the same army and recipe evolve the same way", twin_a.army.to_dict() == twin_b.army.to_dict() and twin_a.provisions == twin_b.provisions)
	var restored := ArmyState.from_dict(JSON.parse_string(JSON.stringify(branch.army.to_dict())))
	_check("an evolved army round-trips ownership and doctrine", restored.get_owned(&"warden") == 3 and restored.get_owned(&"ravager") == 0 and restored.get_doctrine(&"warden") == EngagementDoctrine.Kind.FLEXIBLE and not restored.to_dict().has("deployed"))

	var field := BattleSimulation.new(BattleSetup.ARENA)
	var attacker := field.add_unit(_content.get_unit(&"footman"), _content.get_ability(&"strike"), BattleUnit.Team.ENEMY, Vector2(200, 400))
	var steady := field.add_unit(_content.get_unit(&"footman"), _content.get_ability(&"strike"), BattleUnit.Team.FRIENDLY, Vector2(240, 400))
	var dodger := field.add_unit(_content.get_unit(&"ravager"), _content.get_ability(&"hack"), BattleUnit.Team.FRIENDLY, Vector2(280, 400))
	var never := false
	var evaded := false
	var landed := false
	for tick in 80:
		field.tick_count = tick
		if field.direct_hit_evaded(attacker, steady):
			never = true
		if field.direct_hit_evaded(attacker, dodger):
			evaded = true
		else:
			landed = true
	dodger.evasion = 1.0
	var always := true
	for tick in 10:
		field.tick_count = tick
		if not field.direct_hit_evaded(attacker, dodger):
			always = false
	var twin := BattleSimulation.new(BattleSetup.ARENA)
	var twin_attacker := twin.add_unit(_content.get_unit(&"footman"), _content.get_ability(&"strike"), BattleUnit.Team.ENEMY, Vector2(200, 400))
	twin.add_unit(_content.get_unit(&"footman"), _content.get_ability(&"strike"), BattleUnit.Team.FRIENDLY, Vector2(240, 400))
	var twin_dodger := twin.add_unit(_content.get_unit(&"ravager"), _content.get_ability(&"hack"), BattleUnit.Team.FRIENDLY, Vector2(280, 400))
	field.tick_count = 4
	twin.tick_count = 4
	dodger.evasion = 0.22
	_check(
		"evasion is deterministic, skips soldiers without it, and can avoid a direct hit",
		not never and evaded and landed and always and field.direct_hit_evaded(attacker, dodger) == twin.direct_hit_evaded(twin_attacker, twin_dodger) and is_zero_approx(_content.get_unit(&"footman").evasion)
	)

	var preview := GameSession.new(15)
	preview.army.set_owned(&"footman", 6)
	var sim := BattleSetup.create_battle(_content, preview.army, _field(preview.army, [&"footman"]))
	var fielded := sim.units.size()
	preview.evolve(knight_recipe, 3)
	_check("evolution does not rewrite a battle that was already built", sim.units.size() == fielded and sim.alive_count(BattleUnit.Team.FRIENDLY) == 6)

	var ratios := GameSession.new(30)
	ratios.provisions = 40
	ratios.army.set_owned(&"footman", 2)
	var untouched := ratios.army.to_dict()
	_check("2 Footmen cannot produce a Knight", ratios.evolve(knight_recipe, 2) == UnitEvolution.Result.INVALID_QUANTITY and ratios.army.to_dict() == untouched and ratios.provisions == 40)
	ratios.army.set_owned(&"footman", 3)
	_check("3 Footmen produce 1 Knight", ratios.evolve(knight_recipe, 3) == UnitEvolution.Result.OK and ratios.army.get_owned(&"footman") == 0 and ratios.army.get_owned(&"knight") == 1 and ratios.provisions == 36)
	ratios.army.set_owned(&"footman", 6)
	ratios.army.set_owned(&"knight", 0)
	_check("6 Footmen produce 2 Knights", ratios.evolve_all(knight_recipe) == UnitEvolution.Result.OK and ratios.army.get_owned(&"footman") == 0 and ratios.army.get_owned(&"knight") == 2 and ratios.provisions == 28)
	ratios.army.set_owned(&"footman", 8)
	ratios.army.set_owned(&"knight", 0)
	_check("8 Footmen produce 2 Knights and leave 2 Footmen", ratios.evolve_all(knight_recipe) == UnitEvolution.Result.OK and ratios.army.get_owned(&"footman") == 2 and ratios.army.get_owned(&"knight") == 2 and ratios.provisions == 20)
	var archer_recipe: EvolutionRecipe = _content.get_evolution(&"footman_to_archer")
	var archers := GameSession.new(31)
	archers.army.set_owned(&"footman", 2)
	archers.army.set_doctrine(&"footman", EngagementDoctrine.Kind.DISCIPLINED)
	archers.army.set_progression(&"footman", {"mark": "bow"})
	_check("Archer is offered before it is discovered and stays off the rosters", UnitEvolution.recipe_to(_content, &"footman", &"archer") == archer_recipe and archer_recipe.provisions_each == 4 and not archers.army.is_tracked(&"archer") and not UnitCatalog.is_visible(archers.army, _unit(&"archer")))
	_check("2 Footmen produce 1 Archer and Provisions are charged once", archers.evolve(archer_recipe, 2) == UnitEvolution.Result.OK and archers.army.get_owned(&"footman") == 0 and archers.army.get_owned(&"archer") == 1 and archers.provisions == 56 and archers.army.is_tracked(&"archer") and archers.army.get_doctrine(&"archer") == EngagementDoctrine.Kind.DISCIPLINED and archers.army.get_progression(&"archer").get("mark", "") == "bow" and archers.preparation.unit_ids().is_empty())
	var archer_ids: Array[String] = []
	for unit in UnitCatalog.units_in(_content, archers.army, &"human_infantry"):
		archer_ids.append(String(unit.id))
	_check("a successful Archer evolution is visible only under Human Infantry", archer_ids == ["footman", "archer"] and UnitCatalog.units_in(_content, archers.army, &"human_ranged").is_empty() and not UnitCatalog.is_visible(archers.army, _unit(&"knight")))
	var five := GameSession.new(32)
	five.army.set_owned(&"footman", 5)
	five.preparation.place(&"footman", Vector2(240, 300), &"line")
	_check("5 Footmen produce 2 Archers and leave 1 Footman", five.evolve_all(archer_recipe) == UnitEvolution.Result.OK and five.army.get_owned(&"footman") == 1 and five.army.get_owned(&"archer") == 2 and five.provisions == 52 and five.preparation.has(&"footman") and not five.preparation.has(&"archer"))
	var spent := five.army.to_dict()
	var spent_provisions := five.provisions
	_check("a failed evolution changes neither population nor Provisions", five.evolve(archer_recipe, 2) == UnitEvolution.Result.NOT_ENOUGH_SOURCE and five.army.to_dict() == spent and five.provisions == spent_provisions)
	var capped_archers := GameSession.new(33)
	capped_archers.provisions = 40
	capped_archers.army.set_owned(&"footman", 10)
	capped_archers.army.adopt(&"archer")
	capped_archers.army.set_owned(&"archer", 38)
	_check("destination capacity limits Archer operations", capped_archers.evolve(archer_recipe, 6) == UnitEvolution.Result.NOT_ENOUGH_ROOM and capped_archers.army.get_owned(&"archer") == 38 and capped_archers.evolve_all(archer_recipe) == UnitEvolution.Result.OK and capped_archers.army.get_owned(&"archer") == 40 and capped_archers.army.get_owned(&"footman") == 6 and capped_archers.provisions == 32)


func _test_army_layout() -> void:
	print("--- army screen layout ---")
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1080)]:
		var host := SubViewport.new()
		host.size = size
		host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(host)
		var screen: Control = load("res://scenes/army/army_screen.tscn").instantiate()
		host.add_child(screen)
		for i in 2:
			await process_frame
		var view := Rect2(Vector2.ZERO, Vector2(size))
		var inside := true
		var detail := ""
		for node_name in ["BackToMapButton", "MainMenuButton", "FamilyHeader_human_infantry", "FamilyHeader_goblin_infantry"]:
			var control := screen.find_child(node_name, true, false) as Control
			if control == null or not view.encloses(control.get_global_rect()):
				inside = false
				detail = "%s %s" % [node_name, control.get_global_rect() if control != null else "missing"]
		var sheet := screen.find_child("Sheet", true, false) as Control
		var capped := sheet != null and sheet.size.x <= 1180.5 and sheet.size.x <= float(size.x) + 1.0
		await _open_manage(screen, "human_infantry")
		for node_name in ["LevelBackButton", "TabRoster", "TabEvolution", "TabDoctrine", "BrowserScroll", "DetailScroll"]:
			var manage_control := screen.find_child(node_name, true, false) as Control
			if manage_control == null or not view.encloses(manage_control.get_global_rect()):
				inside = false
				detail = "%s %s" % [node_name, manage_control.get_global_rect() if manage_control != null else "missing"]
		_button(screen, "TabEvolution").pressed.emit()
		await process_frame
		var evolve := _button(screen, "EvolveButton")
		var scroll := screen.find_child("DetailScroll", true, false) as ScrollContainer
		if evolve != null and scroll != null:
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
			await process_frame
			if not scroll.get_global_rect().intersects(evolve.get_global_rect()):
				inside = false
				detail = "EvolveButton outside the detail scroll"
		else:
			inside = false
			detail = "evolution controls missing"
		_check("%s keeps the army controls on screen" % size, inside and capped, detail)
		host.queue_free()


func _test_evolution_screen() -> void:
	print("--- evolution screen ---")
	await process_frame
	_gm().open_army_screen()
	for i in 3:
		await process_frame
	var screen := current_scene
	var session: GameSession = _gm().session
	session.army.set_owned(&"footman", 8)
	await _open_manage(screen, "human_infantry")
	_button(screen, "TabEvolution").pressed.emit()
	await process_frame
	var detail: Label = screen.find_child("EvolveDetail", true, false)
	var archer_path := _button(screen, "EvolveTo_archer")
	_check("the army screen offers the footman evolution and its cap", screen.name == "ArmyScreen" and _button(screen, "EvolveTo_knight") != null and archer_path != null and archer_path.text.find("locked") != -1 and detail.text.contains("40") and detail.text.contains("Provisions"))
	var spin := screen.find_child("EvolveQuantity", true, false) as SpinBox
	var totals: Label = screen.find_child("EvolveTotals", true, false)
	_check("the quantity control steps by whole operations", spin.step == 1 and spin.min_value == 0 and spin.max_value == 2 and spin.value == 1 and totals.text.find("Step 3 Footman") != -1 and totals.text.find("Consumes 3 Footman") != -1 and totals.text.find("Produces 1 Knight") != -1 and totals.text.find("Footman remaining: 5") != -1 and totals.text.find("this selection costs 4") != -1)
	spin.value = 2
	await process_frame
	_check("two operations show the combined totals", totals.text.find("Operations selected: 2") != -1 and totals.text.find("Consumes 6 Footman") != -1 and totals.text.find("Produces 2 Knight") != -1 and totals.text.find("Footman remaining: 2") != -1 and totals.text.find("this selection costs 8") != -1)
	spin.value = 1
	_button(screen, "EvolveButton").pressed.emit()
	_check(
		"evolving one operation updates both populations",
		session.army.get_owned(&"footman") == 5 and session.army.get_owned(&"knight") == 1 and session.preparation.unit_ids().is_empty() and session.provisions == 56 and screen.find_child("EvolveMessage", true, false).text == "Evolved."
	)
	_button(screen, "EvolveAllButton").pressed.emit()
	_check("evolving the rest of the footmen does not place the knights", session.army.get_owned(&"footman") == 2 and session.army.get_owned(&"knight") == 2 and session.preparation.unit_ids().is_empty())
	await process_frame
	_button(screen, "LevelBackButton").pressed.emit()
	await process_frame
	var overview_units: Array[String] = []
	for row in screen.find_children("OverviewUnit_*", "PanelContainer", true, false):
		overview_units.append(String(row.name).trim_prefix("OverviewUnit_"))
	_check("the overview shows the evolved branch and keeps undiscovered types hidden", overview_units == ["footman", "knight"] and screen.find_child("EvolutionLink_footman_knight", true, false).text == "Footman → Knights" and screen.find_child("EvolutionLink_footman_archer", true, false).text == "Footman → Archers" and screen.find_child("EvolutionLink_knight_warden", true, false).text == "Knight → Wardens" and screen.find_child("EvolutionLink_knight_ravager", true, false) == null and screen.find_child("OverviewUnit_warden", true, false) == null and screen.find_child("OverviewUnit_archer", true, false) == null and session.preparation.unit_ids().is_empty())
	_button(screen, "ManageFamilyButton").pressed.emit()
	await process_frame
	_button(screen, "UnitRow_knight").pressed.emit()
	await process_frame
	var choice: Label = screen.find_child("EvolveDetail", true, false)
	_check("the Knight row offers Warden and no Ravager path", choice.text.contains("spear") and _button(screen, "EvolveTo_warden") != null and _button(screen, "EvolveTo_ravager") == null)
	_button(screen, "EvolveTo_warden").pressed.emit()
	await process_frame
	spin = screen.find_child("EvolveQuantity", true, false) as SpinBox
	spin.value = 1
	_button(screen, "EvolveButton").pressed.emit()
	_check("the chosen branch is the population that arrives", session.army.get_owned(&"warden") == 1 and session.army.get_owned(&"ravager") == 0 and session.army.get_doctrine(&"warden") == EngagementDoctrine.Kind.FLEXIBLE and session.army.get_owned(&"knight") == 0)
	await process_frame
	_button(screen, "UnitRow_warden").pressed.emit()
	await process_frame
	_button(screen, "TabDoctrine").pressed.emit()
	await process_frame
	var warden_doctrine := _button(screen, "DoctrineButton_warden")
	var warden_owned := session.army.get_owned(&"warden")
	warden_doctrine.pressed.emit()
	_check("doctrine can be changed without changing the evolved unit", warden_doctrine.text == "Doctrine: Disciplined" and session.army.get_doctrine(&"warden") == EngagementDoctrine.Kind.DISCIPLINED and session.army.get_owned(&"warden") == warden_owned and session.preparation.unit_ids().is_empty())
	_gm().start_new_game()
	for i in 3:
		await process_frame
	_check("a new game clears the evolved army", current_scene.name == "CampaignMap" and _gm().session.army.get_owned(&"footman") == 3 and _gm().session.army.get_owned(&"knight") == 0)


func _map_node(id: StringName, type: MapNodeData.Type, next: Array[StringName]) -> MapNodeData:
	var map_node := MapNodeData.new()
	map_node.id = id
	map_node.type = type
	map_node.next_ids = next
	return map_node


func _region(start: StringName, nodes: Array[MapNodeData]) -> RegionData:
	var region := RegionData.new()
	region.id = &"test_region"
	region.start_node_id = start
	region.nodes = nodes
	return region


func _has_problem(region: RegionData, fragment: String) -> bool:
	return region.validate().any(func(problem: String): return problem.contains(fragment))


func _count_routes(region: RegionData, node_id: StringName) -> int:
	var map_node := region.find_node(node_id)
	if map_node.next_ids.is_empty():
		return 1
	var total := 0
	for next_id in map_node.next_ids:
		total += _count_routes(region, next_id)
	return total


func _test_region_validation() -> void:
	print("--- region data and validation ---")
	var region: RegionData = _content.get_region(&"region_1")
	_check("region_1 loads", region != null)
	_check("region_1 passes validation", region.validate().is_empty(), str(region.validate()))
	_check("region_1 has 13 nodes", region.nodes.size() == 13, str(region.nodes.size()))
	var by_type := {MapNodeData.Type.BATTLE: 0, MapNodeData.Type.CAMP: 0, MapNodeData.Type.BOSS: 0}
	for map_node in region.nodes:
		by_type[map_node.type] += 1
	_check("region_1 has battles, camps and exactly one boss", by_type[MapNodeData.Type.BATTLE] > 0 and by_type[MapNodeData.Type.CAMP] > 0 and by_type[MapNodeData.Type.BOSS] == 1)
	_check("region_1 branches from the start into 3 routes", region.find_node(region.start_node_id).next_ids.size() == 3 and _count_routes(region, region.start_node_id) == 3, str(_count_routes(region, region.start_node_id)))

	var ok := _region(&"s", [_map_node(&"s", MapNodeData.Type.BATTLE, [&"b"]), _map_node(&"b", MapNodeData.Type.BOSS, [])])
	_check("a minimal valid region passes", ok.validate().is_empty(), str(ok.validate()))
	_check("missing start is reported", _has_problem(_region(&"nope", [_map_node(&"b", MapNodeData.Type.BOSS, [])]), "start node"))
	_check("duplicate ids are reported", _has_problem(_region(&"s", [_map_node(&"s", MapNodeData.Type.BATTLE, [&"s"]), _map_node(&"s", MapNodeData.Type.BOSS, [])]), "duplicate"))
	_check("an exit to a missing node is reported", _has_problem(_region(&"s", [_map_node(&"s", MapNodeData.Type.BATTLE, [&"ghost", &"b"]), _map_node(&"b", MapNodeData.Type.BOSS, [])]), "does not exist"))
	_check("a region with no boss is reported", _has_problem(_region(&"s", [_map_node(&"s", MapNodeData.Type.BATTLE, [&"c"]), _map_node(&"c", MapNodeData.Type.CAMP, [&"s"])]), "exactly one boss"))
	_check("two bosses are reported", _has_problem(_region(&"s", [_map_node(&"s", MapNodeData.Type.BATTLE, [&"b1", &"b2"]), _map_node(&"b1", MapNodeData.Type.BOSS, []), _map_node(&"b2", MapNodeData.Type.BOSS, [])]), "exactly one boss"))
	_check("a boss with exits is reported", _has_problem(_region(&"s", [_map_node(&"s", MapNodeData.Type.BATTLE, [&"b"]), _map_node(&"b", MapNodeData.Type.BOSS, [&"s"])]), "no exits"))
	_check("a dead-end non-boss node is reported", _has_problem(_region(&"s", [_map_node(&"s", MapNodeData.Type.BATTLE, [&"d", &"b"]), _map_node(&"d", MapNodeData.Type.CAMP, []), _map_node(&"b", MapNodeData.Type.BOSS, [])]), "dead end"))
	_check("an unreachable node is reported", _has_problem(_region(&"s", [_map_node(&"s", MapNodeData.Type.BATTLE, [&"b"]), _map_node(&"orphan", MapNodeData.Type.CAMP, [&"b"]), _map_node(&"b", MapNodeData.Type.BOSS, [])]), "unreachable"))
	_check("a cycle is reported", _has_problem(_region(&"s", [_map_node(&"s", MapNodeData.Type.BATTLE, [&"a"]), _map_node(&"a", MapNodeData.Type.BATTLE, [&"c"]), _map_node(&"c", MapNodeData.Type.BATTLE, [&"a", &"b"]), _map_node(&"b", MapNodeData.Type.BOSS, [])]), "cycle"))


func _test_region_geography() -> void:
	print("--- region geography ---")
	var region: RegionData = _content.get_region(&"region_1")
	var geo: RegionGeography = load("res://resources/maps/region_1_geography.tres")
	var problems := geo.layout_problems(region)
	_check("the Goblin Marches geography fits without overlaps", problems.is_empty(), str(problems))
	var branch_gap := minf(absf(geo.position_of(&"a1").y - geo.position_of(&"b1").y), absf(geo.position_of(&"b1").y - geo.position_of(&"c1").y))
	_check("the three opening routes are physically separated", branch_gap >= 160.0 and geo.position_of(&"caravan").x > geo.position_of(&"merge").x, str(branch_gap))
	var boss_radius := geo.marker_radius(region.find_node(&"boss"))
	var largest := true
	for map_node in region.nodes:
		if map_node.id != &"boss" and geo.marker_radius(map_node) >= boss_radius:
			largest = false
	_check("the boss marker is the most prominent", largest and geo.role_of(region.find_node(&"lich")) == RegionGeography.ROLE_LICH and geo.role_of(region.find_node(&"caravan")) == RegionGeography.ROLE_CARAVAN and geo.role_of(region.find_node(&"gate")) == RegionGeography.ROLE_ELITE and geo.role_of(region.find_node(&"b1")) == RegionGeography.ROLE_CAMP and geo.role_of(region.find_node(&"a1")) == RegionGeography.ROLE_BATTLE)
	var roads := 0
	var aligned := true
	for map_node in region.nodes:
		for next_id in map_node.next_ids:
			roads += 1
			var ends := geo.road_ends(region, map_node.id, next_id)
			if ends.size() != 2 or ends[0].distance_to(geo.position_of(map_node.id)) > geo.marker_radius(map_node) + 1.0:
				aligned = false
	_check("roads follow the existing exits and stop at the markers", roads > 0 and aligned and region.find_node(&"boss").next_ids.is_empty() and region.validate().is_empty())


func _test_campaign_state() -> void:
	print("--- CampaignState ---")
	var region: RegionData = _content.get_region(&"region_1")
	var campaign := CampaignState.new()
	_check("an empty campaign allows nothing", not campaign.can_select(&"start") and not campaign.resolve_current() and campaign.get_current_node() == null)
	campaign.enter_region(region)
	_check("only the start node is available at the beginning", campaign.can_select(&"start") and region.nodes.all(func(n): return n.id == &"start" or not campaign.can_select(n.id)))
	_check("a node that is not connected cannot be entered", not campaign.select_node(&"boss") and campaign.current_node_id == &"")
	_check("unknown nodes are rejected", not campaign.can_select(&"ghost"))
	campaign.select_node(&"start")
	_check("selecting the start makes it current and unresolved", campaign.current_node_id == &"start" and not campaign.resolved and campaign.get_node_status(&"start") == CampaignState.NodeStatus.CURRENT)
	_check("connected nodes stay locked until the encounter is resolved", not campaign.can_select(&"a1") and not campaign.can_select(&"b1") and campaign.can_select(&"start"))
	_check("re-entering the unfinished node is allowed (retry after defeat)", campaign.select_node(&"start") and campaign.get_completed_ids().is_empty())
	_check("resolving works once", campaign.resolve_current() and campaign.resolved and not campaign.resolve_current())
	_check("after resolving, exactly the connected nodes are available", campaign.can_select(&"a1") and campaign.can_select(&"b1") and campaign.can_select(&"c1") and not campaign.can_select(&"start") and not campaign.can_select(&"a2") and not campaign.can_select(&"boss"))

	campaign.select_node(&"b1")
	_check("selecting a node completes the previous one", campaign.get_node_status(&"start") == CampaignState.NodeStatus.COMPLETED and campaign.current_node_id == &"b1" and not campaign.resolved)
	_check("routes that were not taken are locked for good", campaign.get_node_status(&"a1") == CampaignState.NodeStatus.LOCKED and not campaign.can_select(&"a1") and not campaign.can_select(&"c1"))
	_check("no travelling backwards", not campaign.can_select(&"start") and not campaign.select_node(&"start") and campaign.current_node_id == &"b1")
	campaign.resolve_current()
	_check("availability follows the taken route", campaign.can_select(&"b2") and not campaign.can_select(&"merge"))

	var snapshot := campaign.to_dict()
	var restored := CampaignState.from_dict(snapshot, _content)
	_check("to_dict / from_dict round trip", restored.current_node_id == &"b1" and restored.resolved and restored.get_completed_ids() == [&"start"] and restored.can_select(&"b2") and not restored.region_complete)
	var through_json: Variant = JSON.parse_string(JSON.stringify(snapshot))
	var from_json := CampaignState.from_dict(through_json, _content)
	_check("survives a JSON round trip", from_json.current_node_id == &"b1" and from_json.get_completed_ids() == [&"start"] and from_json.can_select(&"b2"))
	var hostile := CampaignState.from_dict({"region_id": "region_1", "current_node_id": "nowhere", "completed": ["ghost", "start"], "resolved": true}, _content)
	_check("from_dict drops progress that points at missing nodes", hostile.current_node_id == &"" and hostile.can_select(&"start"))
	_check("from_dict tolerates garbage input", CampaignState.from_dict({}, _content).region == null and CampaignState.from_dict({"region_id": 5}, _content).region == null and CampaignState.from_dict({"region_id": "nope"}, _content).region == null)

	for node_id: StringName in [&"b2", &"merge", &"camp", &"gate", &"lich", &"caravan"]:
		campaign.select_node(node_id)
		campaign.resolve_current()
	_check("the boss becomes available after the caravan", campaign.can_select(&"boss") and not campaign.region_complete)
	campaign.select_node(&"boss")
	_check("entering the boss does not complete the region yet", not campaign.region_complete and campaign.get_node_status(&"gate") == CampaignState.NodeStatus.COMPLETED)
	campaign.resolve_current()
	_check("defeating the boss completes the region", campaign.region_complete and campaign.get_node_status(&"boss") == CampaignState.NodeStatus.COMPLETED)
	_check("nothing can be entered once the region is complete", region.nodes.all(func(n): return not campaign.can_select(n.id)))
	var finished := CampaignState.from_dict(campaign.to_dict(), _content)
	_check("a completed region survives a round trip", finished.region_complete and finished.get_node_status(&"boss") == CampaignState.NodeStatus.COMPLETED)

	var every_route_ends_at_boss := true
	for first: StringName in region.find_node(&"start").next_ids:
		var walker := CampaignState.new()
		walker.enter_region(region)
		walker.select_node(&"start")
		walker.resolve_current()
		var next := first
		var steps := 0
		while next != &"" and steps < 50:
			walker.select_node(next)
			walker.resolve_current()
			var exits := walker.get_current_node().next_ids
			next = exits[0] if not exits.is_empty() else &""
			steps += 1
		every_route_ends_at_boss = every_route_ends_at_boss and walker.region_complete
	_check("every route from the start reaches the boss", every_route_ends_at_boss)


func _first_win_stats(army: ArmyState, node_id: StringName, ids: Array = [&"footman"]) -> Dictionary:
	var region: RegionData = _content.get_region(&"region_1")
	var sim := BattleSetup.create_encounter_battle(_content, army, region.find_node(node_id), _field(army, ids))
	var friendly_start := sim.alive_count(BattleUnit.Team.FRIENDLY)
	_run_to_end(sim)
	return {
		"won": sim.result == BattleSimulation.Result.VICTORY,
		"seconds": sim.elapsed,
		"friendly_lost": friendly_start - sim.alive_count(BattleUnit.Team.FRIENDLY),
		"friendly_start": friendly_start,
	}


func _test_campaign_balance() -> void:
	print("--- encounters and balance (starting army) ---")
	var region: RegionData = _content.get_region(&"region_1")
	var session := GameSession.new()
	var boss := region.find_node(&"boss")
	var start := region.find_node(&"start")
	var boss_sim := BattleSetup.create_encounter_battle(_content, session.army, boss, _field(session.army, [&"footman"]))
	var start_sim := BattleSetup.create_encounter_battle(_content, session.army, start, _field(session.army, [&"footman"]))
	_check("a node's enemy count is used", boss_sim.alive_count(BattleUnit.Team.ENEMY) == boss.enemy_count and start_sim.alive_count(BattleUnit.Team.ENEMY) == start.enemy_count)
	var base_health: int = _unit(&"slimebug").max_health
	var boss_unit: BattleUnit = boss_sim.units.filter(func(u): return u.team == BattleUnit.Team.ENEMY)[0]
	var start_unit: BattleUnit = start_sim.units.filter(func(u): return u.team == BattleUnit.Team.ENEMY)[0]
	_check("the boss reuses Goblin data with a stronger multiplier", boss_unit.data.id == &"slimebug" and boss_unit.max_health == roundi(base_health * boss.enemy_stat_multiplier) and boss_unit.max_health > start_unit.max_health and boss_unit.attack > start_unit.attack)
	_check("ordinary nodes use unmodified Goblin stats", start_unit.max_health == base_health)
	var before := session.army.to_dict()
	_check("building encounter battles never changes the army", session.army.to_dict() == before)

	var results := []
	for map_node in region.nodes:
		if map_node.type == MapNodeData.Type.BATTLE:
			var stats := _first_win_stats(session.army, map_node.id)
			results.append("%s %s lost %d/%d %.0fs" % [map_node.id, "W" if stats.won else "L", stats.friendly_lost, stats.friendly_start, stats.seconds])
			_check("3 deployed Footmen can win '%s'" % map_node.id, stats.won, results[-1])
	var all_in := GameSession.new().army
	var boss_stats := _first_win_stats(all_in, &"boss", [&"footman", &"slimebug"])
	_check("the boss is beatable with Footmen and the reserve Goblins deployed", boss_stats.won, "lost %d/%d %.0fs" % [boss_stats.friendly_lost, boss_stats.friendly_start, boss_stats.seconds])
	print("INFO  battle results: ", ", ".join(results))
	print("INFO  boss (all 8 deployed): lost %d/%d in %.0fs" % [boss_stats.friendly_lost, boss_stats.friendly_start, boss_stats.seconds])


func _enabled_nodes(map: Node, session: GameSession) -> Array[String]:
	var enabled: Array[String] = []
	for map_node in session.campaign.region.nodes:
		if not _button(map, "Node_%s" % map_node.id).disabled:
			enabled.append(String(map_node.id))
	return enabled


func _goto(button: Button) -> void:
	button.pressed.emit()
	for i in 3:
		await process_frame


## Runs the reinforcement cases on a prepared battle, then leaves a fresh
## encounter with Footmen placed at drop and the army restored.
func _exercise_reinforcements(game: Node, drop: Vector2, army_before: Dictionary) -> Node:
	print("--- reinforcements during combat ---")
	var view = game.get_node("%BattleView")
	var units_node: Node = view.get_node("%Units")
	var foot_count: int = _gm().session.army.get_owned(&"footman")
	var wedge: FormationData = _content.get_formation(&"wedge")
	_check("changing a placed formation redraws it at the same centre", view.set_formation(&"footman", &"wedge") and _near_positions(view.preview_positions(&"footman"), FormationLayout.positions(wedge, foot_count, Vector2.RIGHT, drop)))
	_check("each selected type keeps its own formation", view.select_type(&"slimebug") and view.set_formation(&"slimebug", &"column") and view.formation_of(&"slimebug") == &"column" and view.formation_of(&"footman") == &"wedge" and not view.is_placed(&"slimebug"))
	_check("the line can be restored", view.set_formation(&"footman", &"line"))
	view.return_to_roster(&"footman")
	var edge_centre := Vector2(-50.0, drop.y)
	_check("a line can be placed near the friendly edge", view.drop_from_roster(&"footman", edge_centre))
	var kept_edge: PackedVector2Array = view.preview_positions(&"footman")
	_check("an illegal shape keeps the previous formation and layout", not view.set_formation(&"footman", &"column") and view.formation_of(&"footman") == &"line" and _same_positions(view.preview_positions(&"footman"), kept_edge) and _gm().session.army.to_dict() == army_before)
	view.return_to_roster(&"footman")
	_check("the opening centre can be restored", view.drop_from_roster(&"footman", drop) and view.formation_of(&"footman") == &"line")
	_check("removing a placed formation deselects it and frees the slot", view.return_to_roster(&"footman") and not view.is_placed(&"footman") and not view.is_type_selected(&"footman") and view.can_select_type(&"footman") and _gm().session.army.to_dict() == army_before)
	_check("dragging it out again selects and places it", view.drop_from_roster(&"footman", drop) and view.is_placed(&"footman") and view.is_type_selected(&"footman"))

	var moved := false
	for delta_x in [-320.0, -280.0, -240.0, -200.0]:
		var grabbed: Vector2 = view.preview_positions(&"footman")[0]
		var cursor := grabbed + Vector2(delta_x, 0.0)
		view.pointer_down(_at(view, grabbed))
		view.pointer_move(_at(view, cursor))
		if view.is_drag_preview_valid() and view.pointer_up(_at(view, cursor), false):
			moved = true
			break
		view.pointer_up(_at(view, cursor), false)
	_check("the placed formation can stand in the reinforcement lane", moved and view.is_placed(&"footman"))
	if not view.is_type_selected(&"slimebug"):
		view.select_type(&"slimebug")
	_check("the reserve keeps the formation chosen for it", view.set_formation(&"slimebug", &"wedge"))

	var army_at_start: Dictionary = _gm().session.army.to_dict()
	var friendly_before := 0
	var placed_footmen: PackedVector2Array = view.preview_positions(&"footman")
	view.start_battle()
	var simulation = view.get_simulation()
	_check("spawned soldiers match the preparation preview", _same_positions(_team_positions(simulation, BattleUnit.Team.FRIENDLY, &"footman"), placed_footmen))
	friendly_before = simulation.alive_count(BattleUnit.Team.FRIENDLY)
	var views_before := units_node.get_child_count()
	_check("reinforcement is refused during the opening delay", not view.can_reinforce(&"slimebug") and not view.reinforce(&"slimebug") and simulation.units.size() == views_before)
	await process_frame
	var early_button := game.find_child("ReinforceButton_slimebug", true, false) as Button
	_check("the call-in control waits out the opening delay", early_button != null and early_button.visible and early_button.disabled)
	var deployed_button := game.find_child("ReinforceButton_footman", true, false) as Button
	_check("a deployed type has no call-in control", deployed_button != null and not deployed_button.visible)
	view.advance_battle(view.START_DELAY)
	await process_frame
	_check("an unselected type cannot reinforce", not view.reinforce(&"knight") and not view.can_reinforce(&"knight"))
	_check("a type already deployed cannot reinforce", not view.can_reinforce(&"footman") and not view.reinforce(&"footman") and simulation.units.size() == views_before)

	_advance_view(view, 0.4)
	var had_targets := true
	var snapshot := {}
	for unit in simulation.units:
		snapshot[unit.id] = {"position": unit.position, "target": unit.target_id}
		if unit.team == BattleUnit.Team.FRIENDLY and unit.target_id == BattleUnit.NO_TARGET:
			had_targets = false
	_check("the soldiers already fighting have targets before reinforcements arrive", had_targets)

	var goblin_owned: int = _gm().session.army.get_owned(&"slimebug")
	_gm().session.army.set_owned(&"slimebug", ArmyState.MAX_POPULATION)
	var call_button := game.find_child("ReinforceButton_slimebug", true, false) as Button
	var size_before: int = simulation.units.size()
	var called := false
	if call_button != null and not call_button.disabled:
		call_button.pressed.emit()
		called = view.has_type_entered(&"slimebug")
	_check("a full reserve can be called onto an occupied field", called)
	var expected := BattleSetup.reinforcement_positions_for(_content.get_formation(&"wedge"), ArmyState.MAX_POPULATION)
	var arrived: bool = simulation.units.size() == size_before + ArmyState.MAX_POPULATION and view.has_type_entered(&"slimebug")
	var unmoved := true
	var targets_kept := true
	for unit_id in snapshot:
		var unit = simulation.get_unit(unit_id)
		if unit.position != snapshot[unit_id]["position"]:
			unmoved = false
		if unit.target_id != snapshot[unit_id]["target"]:
			targets_kept = false
	for index in expected.size():
		var newcomer = simulation.units[size_before + index]
		if newcomer.position != expected[index] or newcomer.team != BattleUnit.Team.FRIENDLY or newcomer.data.id != &"slimebug":
			arrived = false
	var connected: bool = units_node.get_child_count() == simulation.units.size() and units_node.get_child_count() == size_before + ArmyState.MAX_POPULATION
	for index in range(size_before, simulation.units.size()):
		var child: Node = units_node.get_child(index)
		var soldier := child as UnitView
		if soldier == null or soldier.position.distance_to(soldier.projection.project(simulation.units[index].position)) > 0.01:
			connected = false
	_check("forty reinforcements spawn on the edge without moving the fight", arrived and unmoved and targets_kept and simulation.alive_count(BattleUnit.Team.FRIENDLY) == friendly_before + ArmyState.MAX_POPULATION, "units %d" % simulation.units.size())
	_check("new unit views are connected before the next tick", connected, "views %d units %d" % [units_node.get_child_count(), simulation.units.size()])
	_check("calling the same type again does nothing", not view.reinforce(&"slimebug") and simulation.units.size() == size_before + ArmyState.MAX_POPULATION)

	var mean_before := 0.0
	for point in expected:
		mean_before += point.x
	mean_before /= float(expected.size())
	_advance_view(view, 0.25)
	var mean_after := 0.0
	var still_fighting := true
	for index in expected.size():
		mean_after += simulation.units[size_before + index].position.x
	mean_after /= float(expected.size())
	for unit_id in snapshot:
		var unit = simulation.get_unit(unit_id)
		var target_id: int = snapshot[unit_id]["target"]
		if target_id == BattleUnit.NO_TARGET:
			continue
		var target = simulation.get_unit(target_id)
		if target != null and target.alive and unit.alive:
			var current: int = unit.target_id
			var still_legal: bool = current >= 0 and current < simulation.units.size() and simulation.units[current].alive and simulation.units[current].team != unit.team
			if not still_legal:
				still_fighting = false
		if unit.team == BattleUnit.Team.FRIENDLY and not unit.alive:
			still_fighting = false
	_check("reinforcements walk in while the existing soldiers stay in the fight", mean_after > mean_before + 5.0 and still_fighting, "mean x %.1f -> %.1f" % [mean_before, mean_after])

	var guard := 0
	while simulation.result == BattleSimulation.Result.ONGOING and guard < 200:
		_advance_view(view, 0.15)
		guard += 1
	_check("reinforcement is refused after victory", simulation.result == BattleSimulation.Result.VICTORY and not view.can_reinforce(&"slimebug") and not view.reinforce(&"slimebug"))

	var committed_victory: Dictionary = _gm().session.army.to_dict()
	game.get_node("%RestartButton").pressed.emit()
	await process_frame
	await process_frame
	_check("restart after victory clears the roster and does not apply casualties again", view.get_simulation() == null and not view.is_roster_locked() and not view.is_type_selected(&"footman") and not view.is_type_selected(&"slimebug") and not view.has_placements() and _gm().session.army.to_dict() == committed_victory)
	_gm().session.army = ArmyState.from_dict(army_before)
	_gm().session.army.set_owned(&"slimebug", goblin_owned)
	_check("the pre-fight army can be restored for the rest of this screen test", _gm().session.army.to_dict() == army_at_start and army_at_start == army_before)

	_check("a weakened force can be lined up", view.select_type(&"slimebug") and _drag_roster(game, &"footman", drop))
	var footman := _unit(&"footman")
	var saved_health := footman.max_health
	var saved_attack := footman.attack
	footman.max_health = 1
	footman.attack = 0
	var defeat_size := -1
	if view.start_battle():
		view.advance_battle(view.START_DELAY)
		simulation = view.get_simulation()
		defeat_size = simulation.units.size()
		guard = 0
		while simulation.result == BattleSimulation.Result.ONGOING and guard < 200:
			_advance_view(view, 0.15)
			guard += 1
	footman.max_health = saved_health
	footman.attack = saved_attack
	_check("reinforcement is refused after defeat", simulation != null and simulation.result == BattleSimulation.Result.DEFEAT and not view.can_reinforce(&"slimebug") and not view.reinforce(&"slimebug") and simulation.units.size() == defeat_size)

	var committed_defeat: Dictionary = _gm().session.army.to_dict()
	game.get_node("%RestartButton").pressed.emit()
	await process_frame
	await process_frame
	_check("restart after defeat does not apply the loss again", not view.is_type_selected(&"slimebug") and not view.has_placements() and _gm().session.army.to_dict() == committed_defeat and _gm().session.army.get_owned(&"footman") == 0)
	_gm().session.army = ArmyState.from_dict(army_before)
	view.select_type(&"footman")
	_gm().open_army_screen()
	for _i in 3:
		await process_frame
	_check("leaving the battle keeps army ownership", current_scene.name == "ArmyScreen" and _gm().session.army.to_dict() == army_before)
	_gm().start_battle()
	for _i in 3:
		await process_frame
	game = current_scene
	view = game.get_node("%BattleView")
	_check("a new encounter starts with a clear roster", game.name == "Game" and not view.is_type_selected(&"footman") and not view.is_type_selected(&"slimebug") and not view.is_roster_locked() and not view.has_placements() and _gm().session.army.to_dict() == army_before)
	_check("Footmen can be placed for the opening fight", _drag_roster(game, &"footman", drop) and view.is_placed(&"footman") and not view.is_type_selected(&"slimebug"))
	return game


func _advance_view(view, seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		var step := minf(left, 0.15)
		view.advance_battle(step)
		left -= step


func _begin_fight(game: Node) -> void:
	var button := game.get_node_or_null("%StartBattleButton")
	if button != null:
		button.pressed.emit()
	for i in 3:
		await process_frame


## Presses a roster row without selecting it and without releasing.
func _emit_roster_press(game: Node, unit_id: StringName) -> bool:
	var row := game.find_child("RosterEntry_%s" % unit_id, true, false)
	if row == null:
		return false
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = row.size * 0.5
	row.gui_input.emit(press)
	return game.get_node("%BattleView").is_dragging()


## Selects a type, then presses its roster row without releasing.
func _press_roster(game: Node, unit_id: StringName) -> bool:
	var view = game.get_node("%BattleView")
	if not view.is_type_selected(unit_id):
		view.select_type(unit_id)
	return _emit_roster_press(game, unit_id)


## Selects a type, presses its row, then releases over a battlefield point.
func _at(view, point: Vector2) -> Vector2:
	return view.projection.project(point)


func _family_block_ids(game: Node) -> Array:
	var ids: Array = []
	var rows: Node = game.get_node("%RosterRows")
	for child in rows.get_children():
		var text := String(child.name)
		if text.begins_with("FamilyBlock_"):
			ids.append(StringName(text.trim_prefix("FamilyBlock_")))
	return ids


func _member_ids(game: Node, family_id: StringName) -> Array:
	var ids: Array = []
	var members := game.find_child("FamilyMembers_%s" % family_id, true, false)
	if members == null:
		return ids
	for row in members.find_children("RosterEntry_*", "PanelContainer", true, false):
		ids.append(StringName(String(row.name).trim_prefix("RosterEntry_")))
	return ids


func _check_family_preparation_roster(army_before: Dictionary) -> void:
	var game := current_scene
	var view = game.get_node("%BattleView")
	var session: GameSession = _gm().session
	var catalog_ids: Array = []
	for family in UnitCatalog.visible_families(_content, session.army):
		catalog_ids.append(family.id)
	var shown := _family_block_ids(game)
	_check("family order follows the unit catalog", shown == catalog_ids and shown == [&"human_infantry", &"goblin_infantry"], str(shown))
	_check("unit types sit under their family", _member_ids(game, &"human_infantry") == [&"footman"] and _member_ids(game, &"goblin_infantry") == [&"slimebug"])
	_check("undiscovered types stay hidden", game.find_child("RosterEntry_knight", true, false) == null and game.find_child("RosterEntry_archer", true, false) == null and game.find_child("RosterEntry_knight", true, false) == null and game.find_child("FamilyBlock_human_ranged", true, false) == null and game.find_child("FamilyBlock_undead_infantry", true, false) == null)
	_check("a family header shows its population", game.find_child("FamilyRosterMeta_human_infantry", true, false).text == "3 owned" and game.find_child("FamilyRosterMeta_goblin_infantry", true, false).text == "5 owned")
	_check("the type row names the unit", game.find_child("RosterName_footman", true, false).text == "Footman")
	var header: Button = game.find_child("FamilyRoster_human_infantry", true, false)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = header.size * 0.5
	var attempts_before: int = view.placement_attempts
	header.gui_input.emit(press)
	_check("a family header cannot be dragged or deployed", not view.is_dragging() and view.placement_attempts == attempts_before and not view.is_placed(&"human_infantry") and session.preparation.unit_ids().find(&"human_infantry") == -1)
	header.pressed.emit()
	await process_frame
	_check("a family can collapse", not game.find_child("FamilyMembers_human_infantry", true, false).visible and not game.find_child("RosterEntry_footman", true, false).is_visible_in_tree())
	header.pressed.emit()
	await process_frame
	_check("a family can expand", game.find_child("RosterEntry_footman", true, false).is_visible_in_tree())
	session.army.set_owned(&"footman", 0)
	await process_frame
	await process_frame
	attempts_before = view.placement_attempts
	var refused: bool = view.drop_from_roster(&"footman", BattleSetup.block_center(3))
	_check("a visible type with no soldiers stays listed and cannot be deployed", game.find_child("RosterEntry_footman", true, false) != null and game.find_child("RosterEntry_footman", true, false).is_visible_in_tree() and game.find_child("RosterStatus_footman", true, false).text == "Unavailable" and game.find_child("RosterEntry_footman", true, false).tooltip_text.find("Cannot be deployed") != -1 and not refused and not view.begin_roster_drag(&"footman"))
	_check("a zero-owned type never reaches placement", view.placement_attempts == attempts_before and not view.is_placed(&"footman") and session.preparation.unit_ids().find(&"footman") == -1)
	session.army.set_owned(&"slimebug", 0)
	await process_frame
	_check("an army with nothing to place explains why", game.find_child("RosterEmptyNote", true, false).visible and game.find_child("RosterEmptyNote", true, false).text.find("No soldiers") != -1)
	session.army.set_owned(&"slimebug", 5)
	session.army.set_owned(&"footman", 3)
	session.army.adopt(&"knight")
	session.army.set_owned(&"knight", 0)
	await process_frame
	await process_frame
	attempts_before = view.placement_attempts
	_check("a tracked type with no soldiers appears under its family and cannot be placed", _member_ids(game, &"human_infantry") == [&"footman", &"knight"] and game.find_child("RosterStatus_knight", true, false).text == "Unavailable" and not view.drop_from_roster(&"knight", BattleSetup.block_center(1)) and view.placement_attempts == attempts_before)
	session.army.set_owned(&"knight", 2)
	await process_frame
	var foot_drop := BattleSetup.block_center(3)
	var veteran_drop := foot_drop + Vector2(-140.0, 110.0)
	var placed_foot := _drag_roster(game, &"footman", foot_drop)
	var placed_veteran := false
	for step in 8:
		var center := veteran_drop + Vector2(0.0, -36.0 * step)
		if _drag_roster(game, &"knight", center):
			placed_veteran = true
			veteran_drop = center
			break
	_check("two types from one family deploy on their own", placed_foot and placed_veteran and view.is_placed(&"footman") and view.is_placed(&"knight"))
	var shaped: bool = view.set_formation(&"knight", &"wedge")
	_check("two types from one family keep their own formation and centre", shaped and view.formation_of(&"footman") == &"line" and view.formation_of(&"knight") == &"wedge" and view.preview_positions(&"footman")[0].distance_to(view.preview_positions(&"knight")[0]) > 20.0)
	await process_frame
	var human_meta: String = game.find_child("FamilyRosterMeta_human_infantry", true, false).text
	var foot_status: String = game.find_child("RosterStatus_footman", true, false).text
	var veteran_status: String = game.find_child("RosterStatus_knight", true, false).text
	_check("deployed status names the unit types", foot_status == "Field" and veteran_status == "Field" and human_meta.find("Footman") != -1 and human_meta.find("Knight") != -1 and human_meta.find("Human Infantry") == -1)
	_check("the field label is the unit type", view.type_label(&"footman") == "Footman" and view.type_label(&"knight") == "Knight" and view.type_label(&"footman") != "Human Infantry")
	_check("deployment limits and fit checks stay in place", BattleRoster.MAX_TYPES == 8 and not view.drop_from_roster(&"slimebug", BattleSetup.ARENA.get_center() + Vector2(400.0, 0.0)))
	var saved_centers := {}
	var saved_formations := {}
	for entry in session.preparation.entries():
		saved_centers[entry.unit_id] = entry.center
		saved_formations[entry.unit_id] = entry.formation_id
	_gm().open_army_screen()
	for i in 4:
		await process_frame
	var away: bool = current_scene.name == "ArmyScreen"
	var preserved := true
	for unit_id in saved_centers:
		var entry = session.preparation.get_entry(unit_id)
		if entry == null or entry.center.distance_to(saved_centers[unit_id]) > 0.01 or entry.formation_id != saved_formations[unit_id]:
			preserved = false
	_check("leaving battle preparation keeps the same plan", away and preserved and session.preparation.unit_ids().size() == 2)
	_gm().start_battle()
	for i in 4:
		await process_frame
	game = current_scene
	view = game.get_node("%BattleView")
	var restored := true
	for unit_id in saved_centers:
		if not view.is_placed(unit_id) or view.formation_of(unit_id) != saved_formations[unit_id]:
			restored = false
		elif view.preview_positions(unit_id).is_empty():
			restored = false
	_check("returning to battle preparation restores that plan", game.name == "Game" and restored and view.type_label(&"footman") == "Footman")
	session.army = ArmyState.from_dict(army_before)
	view.restart()
	for i in 3:
		await process_frame
	_check("the roster returns to the starting army", not view.has_placements() and game.find_child("RosterEntry_knight", true, false) == null and session.army.get_owned(&"footman") == 3)


func _drag_roster(game: Node, unit_id: StringName, drop_center: Vector2) -> bool:
	var view = game.get_node("%BattleView")
	if game.find_child("RosterEntry_%s" % unit_id, true, false) == null:
		return false
	if not view.is_type_selected(unit_id):
		view.select_type(unit_id)
	_emit_roster_press(game, unit_id)
	return view.pointer_up(view.projection.project(drop_center), false)


func _place_for_battle(game: Node, unit_ids: Array) -> void:
	for unit_id in unit_ids:
		var count: int = _gm().session.army.get_owned(unit_id)
		var center := BattleSetup.block_center(count)
		var placed := false
		for step in 16:
			if _drag_roster(game, unit_id, center + Vector2(-48.0 * step, 0.0)):
				placed = true
				break
		_check("placed %s on the battlefield" % unit_id, placed)


func _test_campaign_flow() -> void:
	print("--- campaign flow (scenes) ---")
	var map := current_scene
	var session: GameSession = _gm().session
	_check("a new game starts on the map in region 1", map.name == "CampaignMap" and session.campaign.region != null and session.campaign.region.id == &"region_1" and _gm().state == _gm().State.CAMPAIGN_MAP)
	_check("only the start node can be clicked", _enabled_nodes(map, session) == ["start"], str(_enabled_nodes(map, session)))
	_check("the region-complete banner is hidden", not map.get_node("%RegionCompleteBanner").visible)

	await _goto(_button(map, "Node_start"))
	var game := current_scene
	var view = game.get_node("%BattleView")
	_check("a battle node opens on an empty friendly side", game.name == "Game" and view.get_encounter().id == &"start" and view.get_simulation() == null and not view.is_placed(&"footman"))
	_check("combat cannot start until a unit is dragged out", game.get_node("%StartBattleButton").disabled and not view.start_battle() and not session.campaign.resolved)
	_check("Continue is hidden until the node is won", not game.get_node("%ContinueButton").visible and game.get_node("%RestartButton").visible)
	await _goto(game.get_node("%ArmyButton"))
	_check("the army screen can be reached before the battle starts", current_scene.name == "ArmyScreen")
	await _goto(current_scene.get_node("%BackToMapButton"))
	map = current_scene
	_check("after the detour only the unfinished node can be retried", map.name == "CampaignMap" and _enabled_nodes(map, session) == ["start"], str(_enabled_nodes(map, session)))
	_check("the army detour kept ownership", session.army.get_owned(&"footman") == 3 and session.preparation.unit_ids().is_empty())

	await _goto(_button(map, "Node_start"))
	game = current_scene
	view = game.get_node("%BattleView")
	_place_for_battle(game, [&"footman"])
	await _begin_fight(game)
	_check("a battle node opens the battle with its own enemies", view.get_simulation().alive_count(BattleUnit.Team.ENEMY) == 2)
	await _play_out(view.get_simulation())
	await process_frame
	_check("victory pays 15 Provisions and shows it", game.get_node("%ResultLabel").text == "VICTORY  +15 Provisions" and session.provisions == 75, "%s / %d" % [game.get_node("%ResultLabel").text, session.provisions])
	_check("victory resolves the node and offers Continue", game.get_node("%ResultLabel").text.begins_with("VICTORY") and session.campaign.resolved and game.get_node("%ContinueButton").visible and not game.get_node("%RestartButton").visible)
	var lived_footmen: int = int(view.get_simulation().friendly_survivors().get(&"footman", 0))
	_check("winning keeps the survivors and the units that never fought", lived_footmen > 0 and session.army.get_owned(&"footman") == lived_footmen and session.army.get_owned(&"slimebug") == 5)
	await _goto(game.get_node("%ContinueButton"))
	map = current_scene
	_check("Continue returns to the map with the three routes open", map.name == "CampaignMap" and _enabled_nodes(map, session) == ["a1", "b1", "c1"], str(_enabled_nodes(map, session)))

	await _goto(_button(map, "Node_b1"))
	_check("a camp node opens the camp screen", current_scene.name == "CampScreen" and _gm().state == _gm().State.CAMP and session.campaign.current_node_id == &"b1")
	var army_before := session.army.to_dict()
	await _goto(current_scene.get_node("%LeaveCampButton"))
	map = current_scene
	_check("leaving camp resolves it and returns to the map", map.name == "CampaignMap" and session.campaign.resolved and _enabled_nodes(map, session) == ["b2"], str(_enabled_nodes(map, session)))
	_check("a camp changes nothing about the army", session.army.to_dict() == army_before)

	# Skip ahead through the logic layer to the boss, then fight it for real.
	for node_id: StringName in [&"b2", &"merge", &"camp", &"gate", &"lich", &"caravan"]:
		session.campaign.select_node(node_id)
		session.campaign.resolve_current()
	session.army.set_owned(&"footman", 40)
	_gm().open_map()
	for i in 3:
		await process_frame
	map = current_scene
	_check("the boss node is clickable once the caravan is cleared", _enabled_nodes(map, session) == ["boss"], str(_enabled_nodes(map, session)))
	await _goto(_button(map, "Node_boss"))
	game = current_scene
	view = game.get_node("%BattleView")
	_place_for_battle(game, [&"footman"])
	await _begin_fight(game)
	var boss_sim: BattleSimulation = view.get_simulation()
	_check("the boss fight uses the stronger enemies", view.get_encounter().type == MapNodeData.Type.BOSS and boss_sim.alive_count(BattleUnit.Team.ENEMY) == 5 and boss_sim.units.back().max_health > _unit(&"slimebug").max_health)
	await _play_out(boss_sim)
	await process_frame
	_check("beating the boss completes the region", session.campaign.region_complete and game.get_node("%ContinueButton").visible)
	await _goto(game.get_node("%ContinueButton"))
	map = current_scene
	_check("the map shows the Region Complete banner and nothing can be entered", map.get_node("%RegionCompleteBanner").visible and _enabled_nodes(map, session).is_empty())
	await _goto(map.get_node("%BannerMenuButton"))
	_check("the banner returns to the main menu", current_scene.name == "MainMenu" and _gm().session == null)


func _offer(unit_id: StringName, quantity: int, cost: int) -> VendorOffer:
	var offer := VendorOffer.new()
	offer.unit_id = unit_id
	offer.quantity = quantity
	offer.cost = cost
	return offer


func _test_vendor_and_trades() -> void:
	print("--- vendor data and trades ---")
	var vendor: VendorData = _content.get_vendor(&"camp_basic")
	_check("camp_basic vendor loads with two offers", vendor != null and vendor.offers.size() == 2)
	var footmen_offer: VendorOffer = vendor.offers[0]
	var goblin_offer: VendorOffer = vendor.offers[1]
	_check("stock is 5 Footmen for 20 and 5 Goblins for 25", footmen_offer.unit_id == &"footman" and footmen_offer.quantity == 5 and footmen_offer.cost == 20 and goblin_offer.unit_id == &"slimebug" and goblin_offer.quantity == 5 and goblin_offer.cost == 25)
	_check("every offer is valid (known unit, quantity >= 1, cost >= 0)", vendor.offers.all(func(o): return _unit(o.unit_id) != null and ArmyState.new().is_available(o.unit_id) and o.quantity >= 1 and o.cost >= 0))
	_check("every camp node points at an existing vendor", _content.get_region(&"region_1").nodes.all(func(n): return n.type != MapNodeData.Type.CAMP or _content.get_vendor(n.vendor_id) != null))

	var session := GameSession.new()
	_check("a new session starts with 60 Provisions", session.provisions == 60 and GameSession.STARTING_PROVISIONS == 60)
	var before := session.army.to_dict()
	_check("checking a trade changes nothing", session.check_trade(footmen_offer) == GameSession.TradeResult.OK and session.provisions == 60 and session.army.to_dict() == before)

	_check("trading Footmen succeeds", session.trade(footmen_offer) == GameSession.TradeResult.OK)
	_check("Provisions drops by the cost and owned rises by the quantity", session.provisions == 40 and session.army.get_owned(&"footman") == 8)
	_check("trading does not field anyone by itself", session.preparation.unit_ids().is_empty())
	_check("an already deployed type fields its larger population", BattleSetup.create_battle(_content, session.army, _field(session.army, [&"footman"])).alive_count(BattleUnit.Team.FRIENDLY) == 8)
	_check("trading Goblins succeeds", session.trade(goblin_offer) == GameSession.TradeResult.OK and session.provisions == 15 and session.army.get_owned(&"slimebug") == 10)
	_check("recruited Goblins stay in reserve and do not fight", not session.preparation.has(&"slimebug") and BattleSetup.create_battle(_content, session.army, _field(session.army, [&"footman"])).alive_count(BattleUnit.Team.FRIENDLY) == 8)

	var poor := session.army.to_dict()
	_check("not enough Provisions is rejected and nothing changes", session.trade(footmen_offer) == GameSession.TradeResult.NOT_ENOUGH_PROVISIONS and session.provisions == 15 and session.army.to_dict() == poor)

	var broke := GameSession.new()
	for i in 3:
		broke.trade(footmen_offer)
	_check("Provisions can reach exactly 0 and never goes below", broke.provisions == 0 and broke.army.get_owned(&"footman") == 18 and broke.trade(footmen_offer) == GameSession.TradeResult.NOT_ENOUGH_PROVISIONS and broke.provisions == 0)

	# The population cap: a bundle is accepted whole or rejected whole.
	var capped := GameSession.new()
	capped.provisions = 1000
	capped.army.set_owned(&"footman", 35)
	_check("a bundle that lands exactly on the cap is accepted", capped.trade(footmen_offer) == GameSession.TradeResult.OK and capped.army.get_owned(&"footman") == 40 and capped.provisions == 980)
	var at_cap := capped.army.to_dict()
	_check("at the cap, a bundle is rejected and the player is not charged", capped.trade(footmen_offer) == GameSession.TradeResult.WOULD_EXCEED_CAP and capped.provisions == 980 and capped.army.to_dict() == at_cap)
	capped.army.set_owned(&"slimebug", 38)
	_check("a bundle that would pass the cap is rejected whole, never trimmed", capped.trade(goblin_offer) == GameSession.TradeResult.WOULD_EXCEED_CAP and capped.army.get_owned(&"slimebug") == 38 and capped.provisions == 980)
	_check("room_for reports the space left under the cap", capped.army.room_for(&"slimebug") == 2 and capped.army.room_for(&"footman") == 0 and capped.army.room_for(&"knight") == 0)

	var picky := GameSession.new()
	var picky_before := picky.army.to_dict()
	_check("an unknown unit is rejected", picky.trade(_offer(&"dragon", 5, 10)) == GameSession.TradeResult.UNKNOWN_UNIT and picky.provisions == 60)
	_check("a unit that exists but is not recruitable is rejected", picky.trade(_offer(&"knight", 5, 10)) == GameSession.TradeResult.UNKNOWN_UNIT and picky.provisions == 60)
	_check("a zero or negative quantity is rejected", picky.trade(_offer(&"footman", 0, 10)) == GameSession.TradeResult.INVALID_OFFER and picky.trade(_offer(&"footman", -5, 10)) == GameSession.TradeResult.INVALID_OFFER)
	_check("a negative cost (which would add Provisions) is rejected", picky.trade(_offer(&"footman", 5, -10)) == GameSession.TradeResult.INVALID_OFFER and picky.provisions == 60)
	_check("a null offer is rejected", picky.trade(null) == GameSession.TradeResult.INVALID_OFFER)
	_check("rejected trades left Provisions and army untouched", picky.provisions == 60 and picky.army.to_dict() == picky_before)
	_check("a free bundle (cost 0) is allowed", picky.trade(_offer(&"footman", 1, 0)) == GameSession.TradeResult.OK and picky.provisions == 60 and picky.army.get_owned(&"footman") == 4)


func _test_vendor_screen() -> void:
	print("--- camp vendor screen ---")
	# Build a fresh run and walk to the first camp (b1) through the real scenes.
	var gm := _gm()
	gm.return_to_main_menu()
	for i in 3:
		await process_frame
	await _goto(current_scene.get_node("%NewGameButton"))
	var session: GameSession = gm.session
	var map := current_scene
	_check("the map shows the starting Provisions", map.get_node("%ProvisionsLabel").text == "Provisions: 60", map.get_node("%ProvisionsLabel").text)
	await _goto(_button(map, "Node_start"))
	session.campaign.resolve_current()
	gm.open_map()
	for i in 3:
		await process_frame
	await _goto(_button(current_scene, "Node_b1"))
	var camp := current_scene
	_check("the camp screen opens for a camp node", camp.name == "CampScreen")
	_check("the camp screen shows Provisions, the vendor and both offers", camp.get_node("%ProvisionsLabel").text == "Provisions: 60" and camp.get_node("%VendorTitle").text == "Camp Quartermaster" and _button(camp, "TradeButton_0") != null and _button(camp, "TradeButton_1") != null)
	_check("both Trade buttons start enabled", not _button(camp, "TradeButton_0").disabled and not _button(camp, "TradeButton_1").disabled)

	await _goto(_button(camp, "TradeButton_0"))
	_check("clicking Trade spends Provisions and adds Footmen", session.provisions == 40 and session.army.get_owned(&"footman") == 8 and camp.get_node("%ProvisionsLabel").text == "Provisions: 40")
	_check("the screen reports the trade", camp.get_node("%MessageLabel").text == "Traded 20 Provisions for 5 soldiers.")
	await _goto(_button(camp, "TradeButton_1"))
	_check("trading Goblins spends 25 and leaves them in reserve", session.provisions == 15 and session.army.get_owned(&"slimebug") == 10 and session.preparation.unit_ids().is_empty())
	_check("Trade buttons disable when Provisions runs out", _button(camp, "TradeButton_0").disabled and _button(camp, "TradeButton_1").disabled)
	var snapshot := session.army.to_dict()
	_button(camp, "TradeButton_0").pressed.emit()
	_check("a forced click on a disabled offer changes nothing", session.provisions == 15 and session.army.to_dict() == snapshot and camp.get_node("%MessageLabel").text == "Not enough Provisions.")

	await _goto(camp.get_node("%LeaveCampButton"))
	map = current_scene
	_check("Leave Camp resolves the node and returns to the map", map.name == "CampaignMap" and session.campaign.resolved and _enabled_nodes(map, session) == ["b2"], str(_enabled_nodes(map, session)))
	_check("Provisions and army carry over to the map and the next screens", map.get_node("%ProvisionsLabel").text == "Provisions: 15" and session.provisions == 15 and session.army.get_owned(&"footman") == 8)
	await _goto(map.get_node("%ArmyButton"))
	await _open_manage(current_scene, "goblin_infantry")
	_button(current_scene, "UnitRow_slimebug").pressed.emit()
	await process_frame
	_button(current_scene, "TabDoctrine").pressed.emit()
	await process_frame
	_check("the army screen shows the recruited soldiers", current_scene.name == "ArmyScreen" and session.army.get_owned(&"slimebug") == 10 and _button(current_scene, "DoctrineButton_slimebug") != null)

	# The map's Provisions label must follow the session (here after a change made elsewhere).
	session.army.set_owned(&"footman", 38)
	session.provisions = 100
	gm.open_map()
	for i in 3:
		await process_frame
	_button(current_scene, "Node_b2").pressed.emit()
	for i in 3:
		await process_frame
	session.campaign.resolve_current()
	gm.open_map()
	for i in 3:
		await process_frame
	_check("the Provisions label on the map follows the session", current_scene.get_node("%ProvisionsLabel").text == "Provisions: 100")
	gm.return_to_main_menu()
	for i in 3:
		await process_frame
	_check("returning to the menu and starting again resets Provisions and army", gm.session == null)
	await _goto(current_scene.get_node("%NewGameButton"))
	_check("a new game starts with 60 Provisions and the starting army", gm.session.provisions == 60 and gm.session.army.get_owned(&"footman") == 3 and gm.session.army.get_owned(&"slimebug") == 5)


func _machine(symbol_ids: Array[StringName], cost: int = 10) -> ReliquaryData:
	var machine := ReliquaryData.new()
	machine.id = &"test_reliquary"
	machine.spin_cost = cost
	machine.reel_count = 3
	machine.symbol_ids = symbol_ids
	machine.three_quantity = 6
	machine.pair_quantity = 3
	machine.single_quantity = 1
	return machine


func _test_reliquary() -> void:
	print("--- black reliquary ---")
	var machine: ReliquaryData = _content.get_reliquary(&"black_reliquary")
	var footman_mark: ReelSymbolData = _content.get_reel_symbol(&"footman_mark")
	var goblin_mark: ReelSymbolData = _content.get_reel_symbol(&"goblin_mark")
	var cache: ReelSymbolData = _content.get_reel_symbol(&"supply_cache")
	_check("the reliquary and its three symbols load", machine != null and machine.reel_count == 3 and footman_mark != null and goblin_mark != null and cache != null)
	_check("a spin costs 10 and pays 6 / 3 / 1 recruits", machine.spin_cost == 10 and machine.three_quantity == 6 and machine.pair_quantity == 3 and machine.single_quantity == 1)
	_check("the strip is Footman, Goblin and Supplies, identified by id", machine.symbol_ids == [&"footman_mark", &"goblin_mark", &"supply_cache"])
	_check("unit symbols point at recruitable units and the cache pays 5 Provisions", footman_mark.unit_id == &"footman" and goblin_mark.unit_id == &"slimebug" and cache.unit_id == &"" and cache.provisions == 5 and ArmyState.new().is_available(footman_mark.unit_id) and ArmyState.new().is_available(goblin_mark.unit_id))
	_check("symbols carry no icon yet", footman_mark.icon == null and goblin_mark.icon == null and cache.icon == null)

	var untouched := GameSession.new(7)
	var untouched_rng := untouched.rng.state
	var untouched_army := untouched.army.to_dict()
	var pair := Reliquary.resolve([&"footman_mark", &"footman_mark", &"supply_cache"], machine, _content)
	_check("a pair resolves without touching the session", pair.result == ReliquarySpin.Result.OK and pair.outcome_id == Reliquary.OUTCOME_PAIR and pair.unit_grants[&"footman"] == machine.pair_quantity and pair.provisions_gained == 5 and untouched.provisions == 60 and untouched.army.to_dict() == untouched_army and untouched.rng.state == untouched_rng)
	var mixed := Reliquary.resolve([&"footman_mark", &"goblin_mark", &"supply_cache"], machine, _content)
	_check("no match pays the single quantity of each unit and the cache", mixed.outcome_id == Reliquary.OUTCOME_MIXED and mixed.unit_grants[&"footman"] == machine.single_quantity and mixed.unit_grants[&"slimebug"] == machine.single_quantity and mixed.provisions_gained == cache.provisions)
	var triple := Reliquary.resolve([&"goblin_mark", &"goblin_mark", &"goblin_mark"], machine, _content)
	_check("three of a kind pays the three-of-a-kind quantity once", triple.outcome_id == Reliquary.OUTCOME_THREE and triple.unit_grants[&"slimebug"] == machine.three_quantity and triple.provisions_gained == 0 and triple.unit_grants.size() == 1)
	var caches := Reliquary.resolve([&"supply_cache", &"supply_cache", &"supply_cache"], machine, _content)
	_check("three caches pay Provisions and no soldiers", caches.outcome_id == Reliquary.OUTCOME_THREE and caches.unit_grants.is_empty() and caches.provisions_gained == cache.provisions * 3)
	_check("resolving unknown symbols grants nothing", Reliquary.resolve([&"missing"], machine, _content).result == ReliquarySpin.Result.INVALID)
	_check("resolving no symbols grants nothing", Reliquary.resolve([], machine, _content).result == ReliquarySpin.Result.INVALID)

	var forced := _machine([&"footman_mark"])
	var session := GameSession.new(99)
	var fielded := session.preparation.unit_ids()
	var rng_before_check := session.rng.state
	_check("checking a spin does not roll or spend", Reliquary.check(session, forced, _content) == ReliquarySpin.Result.OK and session.rng.state == rng_before_check and session.provisions == 60)
	var spun := Reliquary.spin(session, forced, _content)
	_check("a strip of one symbol always lands on that symbol", spun.result == ReliquarySpin.Result.OK and spun.symbol_ids == [&"footman_mark", &"footman_mark", &"footman_mark"] and spun.outcome_id == Reliquary.OUTCOME_THREE)
	_check("the spin spends its cost and adds the recruits", session.provisions == 50 and session.army.get_owned(&"footman") == 9 and session.army.get_owned(&"slimebug") == 5)
	_check("recruiting does not change the preparation", session.preparation.unit_ids() == fielded and not session.preparation.has(&"slimebug"))
	_check("deployed Footmen bring the new population to battle", BattleSetup.create_battle(_content, session.army, _field(session.army, [&"footman"])).alive_count(BattleUnit.Team.FRIENDLY) == 9)
	var twin_a := GameSession.new(12345)
	var twin_b := GameSession.new(12345)
	var twin_rng := twin_a.rng.state
	var spin_a := Reliquary.spin(twin_a, machine, _content)
	var spin_b := Reliquary.spin(twin_b, machine, _content)
	_check("the same seed spins the same reels and pays the same", spin_a.symbol_ids == spin_b.symbol_ids and spin_a.outcome_id == spin_b.outcome_id and spin_a.unit_grants == spin_b.unit_grants and spin_a.provisions_gained == spin_b.provisions_gained and twin_a.provisions == twin_b.provisions and twin_a.army.to_dict() == twin_b.army.to_dict())
	_check("a roll with more than one possible symbol advances the rng", twin_a.rng.state != twin_rng)

	var poor := GameSession.new(3)
	poor.provisions = 9
	var poor_rng := poor.rng.state
	var poor_army := poor.army.to_dict()
	var refused := Reliquary.spin(poor, machine, _content)
	_check("a spin that cannot be paid does not roll", refused.result == ReliquarySpin.Result.NOT_ENOUGH_PROVISIONS and refused.symbol_ids.is_empty() and poor.provisions == 9 and poor.army.to_dict() == poor_army and poor.rng.state == poor_rng)

	var capped := GameSession.new(3)
	capped.provisions = 100
	capped.army.set_owned(&"footman", 35)
	var capped_rng := capped.rng.state
	# Two copies, so the draw has a choice and must advance the RNG, but every
	# result is still three Footman marks and cannot fit.
	var blocked := Reliquary.spin(capped, _machine([&"footman_mark", &"footman_mark"]), _content)
	_check("a result past the cap is not charged and grants nothing", blocked.result == ReliquarySpin.Result.WOULD_EXCEED_CAP and blocked.unit_grants[&"footman"] == 6 and capped.provisions == 100 and capped.army.get_owned(&"footman") == 35)
	_check("a rejected result still consumes the roll", capped.rng.state != capped_rng and blocked.symbol_ids.size() == 3)
	var blocked_again := Reliquary.spin(capped, forced, _content)
	_check("the next roll is also refused while the cap still cannot hold it", blocked_again.result == ReliquarySpin.Result.WOULD_EXCEED_CAP and capped.provisions == 100 and capped.army.get_owned(&"footman") == 35)

	var broken := _machine([])
	var idle := GameSession.new(8)
	var idle_rng := idle.rng.state
	_check("a machine with no symbols is refused without rolling", Reliquary.spin(idle, broken, _content).result == ReliquarySpin.Result.INVALID and idle.rng.state == idle_rng and idle.provisions == 60)

	var book := _SymbolBook.new()
	var knight := ReelSymbolData.new()
	knight.id = &"knight_mark"
	knight.unit_id = &"knight"
	book.symbols[knight.id] = knight
	var knight_machine := _machine([&"knight_mark"])
	var picky := GameSession.new(8)
	var picky_rng := picky.rng.state
	_check("a symbol for a unit that cannot be recruited is refused", Reliquary.spin(picky, knight_machine, book).result == ReliquarySpin.Result.INVALID and picky.rng.state == picky_rng and picky.army.get_owned(&"footman") == 3)

	var paid := GameSession.new(4)
	Reliquary.spin(paid, _machine([&"supply_cache"]), _content)
	_check("a cache spin adds Provisions on top of paying the cost", paid.provisions == 60 - 10 + 15 and paid.army.get_owned(&"footman") == 3 and paid.army.get_owned(&"slimebug") == 5)
	var offer: VendorOffer = _content.get_vendor(&"camp_basic").offers[0]
	_check("reliquary Provisions and vendor trades share one balance", paid.trade(offer) == GameSession.TradeResult.OK and paid.provisions == 65 - 20 and paid.army.get_owned(&"footman") == 8)


class _SymbolBook:
	extends RefCounted
	var symbols := {}
	func get_reel_symbol(symbol_id: StringName) -> ReelSymbolData:
		return symbols.get(symbol_id) as ReelSymbolData


func _test_reliquary_screen() -> void:
	print("--- black reliquary screen ---")
	var gm := _gm()
	gm.return_to_main_menu()
	for i in 3:
		await process_frame
	await _goto(current_scene.get_node("%NewGameButton"))
	var session: GameSession = gm.session
	await _goto(_button(current_scene, "Node_start"))
	session.campaign.resolve_current()
	gm.open_map()
	for i in 3:
		await process_frame
	await _goto(_button(current_scene, "Node_b1"))
	var camp := current_scene
	var reliquary := camp.get_node("%ReliquaryView")
	var reels := reliquary.get_node("%Reels")
	var spin_button := reliquary.get_node("%SpinButton")
	_check("the camp shows the reliquary beside the vendor", camp.name == "CampScreen" and reliquary.get_node("%Title").text == "The Black Reliquary" and reels.get_child_count() == 3 and spin_button.text == "Spin" and not spin_button.disabled)
	var blank := true
	for reel in reels.get_children():
		if reel.get_node("%SymbolName").text != "—":
			blank = false
	_check("the reels start empty", blank)

	await _goto(spin_button)
	var landed := true
	for reel in reels.get_children():
		var shown: String = reel.get_node("%SymbolName").text
		if shown != "Footman" and shown != "Goblin" and shown != "Supplies":
			landed = false
	_check("a spin shows three symbol names and the balance matches the session", landed and camp.get_node("%ProvisionsLabel").text == "Provisions: %d" % session.provisions and session.provisions >= 50 and session.provisions <= 65, reliquary.get_node("%OutcomeLabel").text)
	_check("the spin stays inside the population cap and does not redeploy", session.army.get_owned(&"footman") >= 3 and session.army.get_owned(&"footman") <= 9 and session.army.get_owned(&"slimebug") >= 5 and session.army.get_owned(&"slimebug") <= 11 and session.preparation.unit_ids().is_empty())
	_check("the outcome line reports the spin", reliquary.get_node("%OutcomeLabel").text != "" and reliquary.get_node("%OutcomeLabel").text != "Not enough Provisions.")

	var owned := session.army.get_owned(&"footman")
	var balance := session.provisions
	await _goto(_button(camp, "TradeButton_0"))
	_check("a vendor trade after a spin uses the same Provisions", session.provisions == balance - 20 and session.army.get_owned(&"footman") == owned + 5 and camp.get_node("%ProvisionsLabel").text == "Provisions: %d" % session.provisions)

	session.provisions = 0
	reliquary.refresh()
	_check("the spin button disables when Provisions run out", spin_button.disabled)
	var frozen := session.army.to_dict()
	spin_button.pressed.emit()
	for i in 3:
		await process_frame
	_check("a spin with no Provisions changes nothing", session.provisions == 0 and session.army.to_dict() == frozen and reliquary.get_node("%OutcomeLabel").text == "Not enough Provisions.")
	gm.return_to_main_menu()
	for i in 3:
		await process_frame


func _test_rewards() -> void:
	print("--- encounter rewards (logic) ---")
	var region: RegionData = _content.get_region(&"region_1")
	var session := GameSession.new()
	session.campaign.enter_region(region)
	_check("rewards are 15 for a battle, 30 for a boss and 0 for a camp", session.reward_for(region.find_node(&"start")) == 15 and session.reward_for(region.find_node(&"boss")) == 30 and session.reward_for(region.find_node(&"b1")) == 0 and session.reward_for(null) == 0)
	_check("the reward constants are 15 and 30", GameSession.BATTLE_REWARD == 15 and GameSession.BOSS_REWARD == 30)
	_check("with no current node nothing is paid", session.resolve_current_encounter() == 0 and session.provisions == 60)

	session.campaign.select_node(&"start")
	_check("entering a node pays nothing yet", session.provisions == 60)
	_check("winning an ordinary battle pays 15 once", session.resolve_current_encounter() == 15 and session.provisions == 75 and session.campaign.resolved)
	_check("resolving the same encounter again pays nothing", session.resolve_current_encounter() == 0 and session.resolve_current_encounter() == 0 and session.provisions == 75)
	_check("a resolved node cannot be selected again, so it cannot be farmed", not session.campaign.select_node(&"start") and not session.campaign.can_select(&"start") and session.resolve_current_encounter() == 0 and session.provisions == 75)
	_check("re-selecting the resolved node's neighbour then the old one is impossible", session.campaign.select_node(&"b1") and not session.campaign.select_node(&"start") and session.provisions == 75)

	_check("a camp pays nothing and still resolves", session.resolve_current_encounter() == 0 and session.campaign.resolved and session.provisions == 75)
	_check("resolving a camp twice still pays nothing", session.resolve_current_encounter() == 0 and session.provisions == 75)

	# Defeat never reaches the resolve call; retrying a node does not pay twice.
	session.campaign.select_node(&"b2")
	_check("an unfinished node can be re-entered any number of times without paying", session.campaign.select_node(&"b2") and session.campaign.select_node(&"b2") and session.provisions == 75 and not session.campaign.resolved)
	_check("after a defeat and a later win the reward is paid exactly once", session.resolve_current_encounter() == 15 and session.resolve_current_encounter() == 0 and session.provisions == 90)

	for node_id: StringName in [&"merge", &"camp", &"gate", &"lich", &"caravan"]:
		session.campaign.select_node(node_id)
		session.resolve_current_encounter()
	_check("a full route pays 15 per battle and nothing for camps", session.provisions == 60 + 15 * 6, str(session.provisions))
	session.campaign.select_node(&"boss")
	_check("the boss pays 30 once and completes the region", session.resolve_current_encounter() == 30 and session.campaign.region_complete and session.provisions == 60 + 15 * 6 + 30)
	_check("a finished region pays nothing more", session.resolve_current_encounter() == 0 and session.provisions == 60 + 15 * 6 + 30)

	var saved := CampaignState.from_dict(session.campaign.to_dict(), _content)
	var reloaded := GameSession.new()
	reloaded.campaign = saved
	_check("a loaded campaign does not pay again for a resolved encounter", reloaded.resolve_current_encounter() == 0 and reloaded.provisions == 60)

	var mixed := GameSession.new()
	mixed.campaign.enter_region(region)
	mixed.campaign.select_node(&"start")
	mixed.resolve_current_encounter()
	var offer: VendorOffer = _content.get_vendor(&"camp_basic").offers[0]
	_check("rewards and trades share the same Provisions", mixed.provisions == 75 and mixed.trade(offer) == GameSession.TradeResult.OK and mixed.provisions == 55 and mixed.army.get_owned(&"footman") == 8)


func _text_mentions(node: Node, word: String) -> bool:
	if (node is Label or node is Button) and word in node.text:
		return true
	for child in node.get_children():
		if _text_mentions(child, word):
			return true
	return false


func _test_reward_flow() -> void:
	print("--- encounter rewards (scenes) ---")
	var gm := _gm()
	gm.return_to_main_menu()
	for i in 3:
		await process_frame
	await _goto(current_scene.get_node("%NewGameButton"))
	var session: GameSession = gm.session
	var map := current_scene
	_check("the map labels the currency Provisions", map.get_node("%ProvisionsLabel").text == "Provisions: 60", map.get_node("%ProvisionsLabel").text)
	_check("the map never says Gold", not _text_mentions(map, "Gold"))

	# An empty preparation pays nothing and cannot start.
	await _goto(_button(map, "Node_start"))
	var game := current_scene
	var view = game.get_node("%BattleView")
	_check("an unstarted battle pays no Provisions", game.get_node("%StartBattleButton").disabled and view.get_simulation() == null and session.provisions == 60 and not session.campaign.resolved)
	_check("the battle screen never says Gold", not _text_mentions(game, "Gold"))

	# Victory pays once.
	_place_for_battle(game, [&"footman"])
	await _begin_fight(game)
	await _play_out(view.get_simulation())
	await process_frame
	_check("victory pays 15 and says so", game.get_node("%ResultLabel").text == "VICTORY  +15 Provisions" and session.provisions == 75)

	# Forced replay of the same encounter (the Restart button is hidden, so this
	# is the only way to try it): the second win must pay nothing.
	await _goto(game.get_node("%RestartButton"))
	_place_for_battle(game, [&"footman"])
	await _begin_fight(game)
	await _play_out(view.get_simulation())
	await process_frame
	_check("winning the same encounter again pays nothing", game.get_node("%ResultLabel").text == "VICTORY" and session.provisions == 75)

	await _goto(game.get_node("%ContinueButton"))
	map = current_scene
	_check("the map shows the new total and the paid node is closed", map.get_node("%ProvisionsLabel").text == "Provisions: 75" and _button(map, "Node_start").disabled)

	# Camp pays nothing.
	await _goto(_button(map, "Node_b1"))
	var camp := current_scene
	_check("the camp screen labels the currency Provisions and never says Gold", camp.get_node("%ProvisionsLabel").text == "Provisions: 75" and not _text_mentions(camp, "Gold") and _button(camp, "TradeButton_0").text == "Trade")
	await _goto(camp.get_node("%LeaveCampButton"))
	map = current_scene
	_check("leaving a camp pays nothing", session.provisions == 75 and map.get_node("%ProvisionsLabel").text == "Provisions: 75")

	# Boss pays 30. Skip ahead through the campaign logic directly (no rewards).
	for node_id: StringName in [&"b2", &"merge", &"camp", &"gate", &"lich", &"caravan"]:
		session.campaign.select_node(node_id)
		session.campaign.resolve_current()
	session.army.set_owned(&"footman", 40)
	gm.open_map()
	for i in 3:
		await process_frame
	await _goto(_button(current_scene, "Node_boss"))
	game = current_scene
	_place_for_battle(game, [&"footman"])
	await _begin_fight(game)
	await _play_out(game.get_node("%BattleView").get_simulation())
	await process_frame
	_check("the boss pays 30 and says so", game.get_node("%ResultLabel").text == "VICTORY  +30 Provisions" and session.provisions == 105 and session.campaign.region_complete)
	await _goto(game.get_node("%ContinueButton"))
	_check("the map shows the final total", current_scene.get_node("%ProvisionsLabel").text == "Provisions: 105" and current_scene.get_node("%RegionCompleteBanner").visible)
	gm.return_to_main_menu()
	for i in 3:
		await process_frame
	_check("no Gold wording on the main menu either", not _text_mentions(current_scene, "Gold"))


func _test_display() -> void:
	print("--- display configuration ---")
	var display: Node = root.get_node("DisplaySettings")

	# project.godot: design resolution, scaling and the default window size.
	_check("the design resolution stays 1280x720", ProjectSettings.get_setting("display/window/size/viewport_width") == 1280 and ProjectSettings.get_setting("display/window/size/viewport_height") == 720 and display.DESIGN_SIZE == Vector2i(1280, 720))
	_check("the default window size is 1920x1080", ProjectSettings.get_setting("display/window/size/window_width_override") == 1920 and ProjectSettings.get_setting("display/window/size/window_height_override") == 1080 and display.DEFAULT_WINDOW_SIZE == Vector2i(1920, 1080))
	_check("content scales to fill the window (canvas_items + expand)", ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items" and ProjectSettings.get_setting("display/window/stretch/aspect") == "expand")
	_check("the minimum window size is 1280x720", display.MIN_WINDOW_SIZE == Vector2i(1280, 720))

	# Headless tests must never be affected by window configuration.
	var before_mode := DisplayServer.window_get_mode()
	var before_min := root.min_size
	_check("window configuration is disabled under the headless display server", DisplayServer.get_name() != "headless" or not display.can_configure_window())
	display.set_mode(display.Mode.FULLSCREEN)
	_check("with no configurable window, choosing a mode only records it", display.get_mode() == display.Mode.FULLSCREEN and (display.can_configure_window() or DisplayServer.window_get_mode() == before_mode))
	display.set_mode(display.Mode.WINDOWED)
	_check("the test window gets no minimum size or resizing", display.can_configure_window() or root.min_size == before_min)

	# Modes.
	_check("three modes are offered in order", display.MODE_ORDER == [display.Mode.WINDOWED, display.Mode.BORDERLESS_WINDOWED, display.Mode.FULLSCREEN])
	_check("modes have readable names", display.mode_name(display.Mode.WINDOWED) == "Windowed" and display.mode_name(display.Mode.BORDERLESS_WINDOWED) == "Borderless Windowed" and display.mode_name(display.Mode.FULLSCREEN) == "Exclusive Fullscreen")
	_check("Windowed and Borderless Windowed use the windowed engine mode, Fullscreen the exclusive one", display.window_mode_for(display.Mode.WINDOWED) == DisplayServer.WINDOW_MODE_WINDOWED and display.window_mode_for(display.Mode.BORDERLESS_WINDOWED) == DisplayServer.WINDOW_MODE_WINDOWED and display.window_mode_for(display.Mode.FULLSCREEN) == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	display.set_mode(99)
	_check("an unknown mode is ignored", display.get_mode() == display.Mode.WINDOWED)
	var announced := []
	display.mode_changed.connect(func(m): announced.append(m))
	display.set_mode(display.Mode.BORDERLESS_WINDOWED)
	display.set_mode(display.Mode.WINDOWED)
	_check("mode_changed is announced", announced == [display.Mode.BORDERLESS_WINDOWED, display.Mode.WINDOWED])
	_check(
		"a debug launch can request the monitor's fullscreen without a hardcoded size",
		display.launch_mode_from_args(PackedStringArray(["--fullscreen"]), true) == display.Mode.FULLSCREEN and display.launch_mode_from_args(PackedStringArray(["--windowed"]), true) == display.Mode.WINDOWED and display.launch_mode_from_args(PackedStringArray(["--fullscreen", "--windowed"]), true) == display.Mode.WINDOWED
	)
	_check(
		"release builds ignore the fullscreen launch flag",
		display.launch_mode_from_args(PackedStringArray(["--fullscreen"]), false) == -1 and display.launch_mode_from_args(PackedStringArray(), true) == -1
	)

	# The three modes are distinct window configurations.
	_check("only Borderless Windowed asks for the borderless flag", display.is_borderless_for(display.Mode.BORDERLESS_WINDOWED) and not display.is_borderless_for(display.Mode.WINDOWED) and not display.is_borderless_for(display.Mode.FULLSCREEN))
	_check("the dropdown names are distinct and mention what they are", display.mode_name(display.Mode.FULLSCREEN) == "Exclusive Fullscreen" and display.mode_name(display.Mode.BORDERLESS_WINDOWED) == "Borderless Windowed")
	_check("every mode has a description and they all differ", display.MODE_ORDER.all(func(m): return display.mode_description(m) != "") and display.mode_description(display.Mode.WINDOWED) != display.mode_description(display.Mode.FULLSCREEN) and display.mode_description(display.Mode.BORDERLESS_WINDOWED) != display.mode_description(display.Mode.FULLSCREEN))
	var usable := Rect2i(0, 0, 1920, 1040)
	var monitor := Rect2i(0, 0, 1920, 1080)
	_check("borderless covers the usable desktop area, not the whole monitor", display.borderless_rect(usable, monitor) == usable)
	_check("with a hidden taskbar borderless stays a pixel short of the monitor", display.borderless_rect(monitor, monitor) == Rect2i(0, 0, 1920, 1079))
	_check("a second monitor's offset is kept", display.borderless_rect(Rect2i(1920, 0, 1920, 1040), Rect2i(1920, 0, 1920, 1080)) == Rect2i(1920, 0, 1920, 1040))

	# Layout offsets for other aspect ratios.
	_check("16:9 needs no offset", display.design_offset(Vector2(1280, 720)) == Vector2.ZERO)
	_check("16:10 centres vertically", display.design_offset(Vector2(1280, 800)) == Vector2(0, 40))
	_check("ultrawide 21:9 centres horizontally", display.design_offset(Vector2(1680, 720)) == Vector2(200, 0))
	_check("the offset is never negative", display.design_offset(Vector2(1000, 500)) == Vector2.ZERO)

	# Startup window fitting.
	_check("1920x1080 fits on a 4K screen unchanged", display.fit_window_size(Vector2i(1920, 1080), Vector2i(3840, 2071)) == Vector2i(1920, 1080))
	_check("1920x1080 on a 1920x1040 screen shrinks, keeping 16:9", display.fit_window_size(Vector2i(1920, 1080), Vector2i(1920, 1040)) == Vector2i(1664, 936))
	_check("the fitted window never drops below 1280x720", display.fit_window_size(Vector2i(1920, 1080), Vector2i(1366, 728)) == Vector2i(1280, 720))

	# Settings panel.
	change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
	for i in 3:
		await process_frame
	var menu := current_scene
	var option: OptionButton = menu.find_child("DisplayModeOption", true, false)
	_check("the Settings panel has a display mode selector with three options", option != null and option.item_count == 3 and option.get_item_text(0) == "Windowed" and option.get_item_text(1) == "Borderless Windowed" and option.get_item_text(2) == "Exclusive Fullscreen")
	_check("the selector starts on Windowed", option.get_item_id(option.selected) == display.Mode.WINDOWED)
	option.select(2)
	option.item_selected.emit(2)
	_check("choosing Fullscreen in the panel changes the display mode", display.get_mode() == display.Mode.FULLSCREEN)
	display.set_mode(display.Mode.BORDERLESS_WINDOWED)
	_check("the selector follows changes made elsewhere", option.get_item_id(option.selected) == display.Mode.BORDERLESS_WINDOWED)
	display.set_mode(display.Mode.WINDOWED)
	var panel: Control = menu.get_node("%SettingsPanel")
	menu.get_node("%SettingsButton").pressed.emit()
	_check("Settings opens the panel", panel.visible)
	panel.find_child("BackButton", true, false).pressed.emit()
	_check("Back closes the panel", not panel.visible)

	# Layout: the screens with fixed-position content follow the visible area. The
	# real scenes are loaded into a SubViewport shaped like each target display
	# (16:9, 16:10, ultrawide) with the project's scaling, so this works headless.
	var cases := {
		"16:9": Vector2i(1920, 1080),
		"16:10": Vector2i(1920, 1200),
		"21:9": Vector2i(2560, 1080),
	}
	for label: String in cases:
		var size: Vector2i = cases[label]
		var vp := SubViewport.new()
		vp.size = size
		vp.size_2d_override = Vector2i(1280, 720)
		vp.size_2d_override_stretch = true
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(vp)
		# Mirror project.godot: expand keeps the 1280x720 proportions and adds room.
		var scale := minf(float(size.x) / 1280.0, float(size.y) / 720.0)
		var visible_size := Vector2(size) / scale
		vp.size_2d_override = Vector2i(visible_size.round())
		var battle: Node2D = load("res://scenes/battle/battle_view.tscn").instantiate()
		vp.add_child(battle)
		await process_frame
		var expected: Vector2 = display.design_offset(Vector2(vp.size_2d_override))
		battle.call("_update_layout")
		_check("%s: the battle view is centred by the offset" % label, battle.position == expected, "%s vs %s" % [battle.position, expected])
		var arena_center: Vector2 = battle.position + BattleSetup.ARENA.get_center()
		var view_center := Vector2(vp.size_2d_override) / 2.0
		_check("%s: the arena centre sits inside the visible area" % label, Rect2(Vector2.ZERO, Vector2(vp.size_2d_override)).has_point(arena_center))
		if label != "16:9":
			_check("%s: the arena is no more than %.0f px off the true centre" % [label, 60.0], arena_center.distance_to(view_center) <= 60.0, "%s vs %s" % [arena_center, view_center])
		battle.queue_free()
		vp.queue_free()
	_check("the battlefield is 1440 by 780 and stays centred", BattleSetup.ARENA == Rect2(-80.0, -5.0, 1440.0, 780.0) and BattleSetup.ARENA.get_center().distance_to(Vector2(640.0, 385.0)) <= 0.01)
	var geography: RegionGeography = load("res://resources/maps/region_1_geography.tres")
	_check("the map reads geography rather than the embedded screen points", geography.position_of(&"start") != _content.get_region(&"region_1").find_node(&"start").map_position and geography.position_of(&"boss") != _content.get_region(&"region_1").find_node(&"boss").map_position)

	await _goto(menu.get_node("%NewGameButton"))
	var map := current_scene
	_check(
		"map layers fill the viewport from the origin",
		map.get_node("%NodesRoot").position == Vector2.ZERO and map.get_node("%Edges").position == Vector2.ZERO and map.get_node("%Edges").size == map.get_viewport_rect().size and map.get_node("%NodesRoot").size == map.get_viewport_rect().size
	)
	var start_marker: Button = map.find_child("Node_start", true, false)
	_check("the start marker is placed from the geography", (start_marker.position + start_marker.size * 0.5).is_equal_approx(map.presentation_of(geography.position_of(&"start"))) and map.find_child("Camera2D", true, false) == null)
	var map_scene: PackedScene = load("res://scenes/campaign/campaign_map.tscn")
	var boss_size := Vector2.ZERO
	var label_at_design := Vector2.INF
	for map_size in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2048, 1037)]:
		var host := SubViewport.new()
		host.size = map_size
		host.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(host)
		var wide = map_scene.instantiate()
		host.add_child(wide)
		await process_frame
		var scale_x: float = float(map_size.x) / RegionGeography.DESIGN_SIZE.x
		var design_boss: Vector2 = geography.position_of(&"boss")
		var design_start: Vector2 = geography.position_of(&"start")
		var design_a1: Vector2 = geography.position_of(&"a1")
		var shown_boss: Button = wide.find_child("Node_boss", true, false)
		var shown_start: Button = wide.find_child("Node_start", true, false)
		var boss_centre: Vector2 = shown_boss.position + shown_boss.size * 0.5
		var start_centre: Vector2 = shown_start.position + shown_start.size * 0.5
		var road: PackedVector2Array = wide.presentation_road(&"start", &"a1")
		var presented_a1: Vector2 = wide.presentation_of(design_a1)
		var start_label: Control = shown_start.get_node("Label")
		if boss_size == Vector2.ZERO:
			boss_size = shown_boss.size
			label_at_design = start_label.position
		var road_ok: bool = road.size() == 2 and is_equal_approx(road[0].distance_to(start_centre), geography.marker_radius(_content.get_region(&"region_1").find_node(&"start"))) and is_equal_approx(road[1].distance_to(presented_a1), geography.marker_radius(_content.get_region(&"region_1").find_node(&"a1")))
		_check(
			"%dx%d spreads map features across the width without scaling them" % [map_size.x, map_size.y],
			wide.presentation_of(Vector2(RegionGeography.DESIGN_SIZE.x, design_boss.y)) == Vector2(map_size.x, design_boss.y) and boss_centre.is_equal_approx(Vector2(design_boss.x * scale_x, design_boss.y)) and start_centre.is_equal_approx(Vector2(design_start.x * scale_x, design_start.y)) and shown_boss.size == boss_size and is_equal_approx(shown_boss.size.x, shown_boss.size.y) and start_label.position.is_equal_approx(label_at_design) and start_label.size == RegionGeography.LABEL_SIZE and wide.get_node("%Edges").size == Vector2(map_size) and road_ok,
			"boss %s road %s" % [boss_centre, road]
		)
		wide.free()
		host.free()
	_gm().return_to_main_menu()
	for i in 3:
		await process_frame


func _objective_data(health: int, at: Vector2) -> BattleObjectiveData:
	var data := BattleObjectiveData.new()
	data.id = &"relic"
	data.display_name = "Relic"
	data.kind = BattleObjectiveData.Kind.DESTROY
	data.max_health = health
	data.radius = 20.0
	data.position = at
	return data


func _objective_battle(health: int, at: Vector2, enemy_count: int) -> BattleSimulation:
	var node := MapNodeData.new()
	node.enemy_id = &"goblin"
	node.enemy_count = enemy_count
	node.objective = _objective_data(health, at)
	var army := GameSession.new().army
	return BattleSetup.create_encounter_battle(_content, army, node, _field(army, [&"footman"]))


func _kill(simulation: BattleSimulation, unit: BattleUnit) -> void:
	if unit != null and unit.alive:
		simulation.inflict_damage(unit, unit.health)


func _finish(simulation: BattleSimulation, outcome: BattleSimulation.Result) -> void:
	simulation.result = outcome


func _test_battlefield_projection() -> void:
	print("--- battlefield projection ---")
	var identity := BattlefieldProjection.new()
	identity.y_scale = 1.0
	identity.shear = 0.0
	var sample := Vector2(412.5, 267.25)
	_check("identity projection preserves battlefield coordinates", identity.preserves_circles() and identity.project(sample).distance_to(sample) <= 0.0001 and identity.unproject(sample).distance_to(sample) <= 0.0001 and identity.project_radius(18.0).distance_to(Vector2(18.0, 18.0)) <= 0.0001)
	var elevated := BattlefieldProjection.new()
	var rested: Vector2 = elevated.unproject(elevated.project(Vector2(640.0, 385.0)))
	_check("a new projection uses the elevated ground plane", is_equal_approx(elevated.y_scale, 0.96) and is_equal_approx(elevated.shear, 0.08) and rested.distance_to(Vector2(640.0, 385.0)) <= 0.001 and is_equal_approx(elevated.project(Vector2(0.0, 100.0)).y, 96.0))

	var tilted := BattlefieldProjection.new()
	tilted.y_scale = 0.62
	tilted.shear = -0.37
	tilted.height_scale = 1.8
	var round_trip := true
	var lifted_ok := true
	for spot in [Vector2.ZERO, Vector2(40, 90), Vector2(1240, 680), Vector2(-20, 15), Vector2(640, 385)]:
		if tilted.unproject(tilted.project(spot)).distance_to(spot) > 0.001:
			round_trip = false
		var lifted: Vector2 = tilted.project(spot, 14.0)
		var ground := lifted + Vector2(0.0, 14.0 * tilted.height_scale)
		if tilted.unproject(ground).distance_to(spot) > 0.001:
			lifted_ok = false
		if absf(lifted.x - tilted.project(spot).x) > 0.001 or absf(lifted.y - (tilted.project(spot).y - 14.0 * tilted.height_scale)) > 0.001:
			lifted_ok = false
		if (tilted.ground_transform(0.0) * spot).distance_to(tilted.project(spot)) > 0.001:
			round_trip = false
	_check("project then unproject recovers the logical ground point", round_trip)
	_check("height lifts the picture without changing ground recovery", lifted_ok)

	var flat := BattlefieldProjection.new()
	flat.y_scale = 0.5
	flat.shear = 0.0
	var scaled: Vector2 = flat.project(Vector2(80.0, 40.0))
	_check("y scaling squashes battlefield depth", scaled.distance_to(Vector2(80.0, 20.0)) <= 0.001 and flat.unproject(scaled).distance_to(Vector2(80.0, 40.0)) <= 0.001 and flat.project_radius(40.0).distance_to(Vector2(40.0, 20.0)) <= 0.001)

	var sheared := BattlefieldProjection.new()
	sheared.y_scale = 1.0
	sheared.shear = 0.25
	var shifted: Vector2 = sheared.project(Vector2(100.0, 40.0))
	_check("horizontal shear slides a point by its logical depth", shifted.distance_to(Vector2(110.0, 40.0)) <= 0.001 and sheared.unproject(shifted).distance_to(Vector2(100.0, 40.0)) <= 0.001)

	var ring := tilted.project_circle(Vector2(100.0, 80.0), 30.0)
	var on_circle := ring.size() >= 8
	for point in ring:
		if absf(tilted.unproject(point).distance_to(Vector2(100.0, 80.0)) - 30.0) > 0.05:
			on_circle = false
	var radii := tilted.project_radius(30.0)
	var along := 30.0 * sqrt(tilted.shear * tilted.shear + tilted.y_scale * tilted.y_scale)
	_check("a logical radius projects into the ground plane's shape", on_circle and absf(radii.x - 30.0) <= 0.05 and absf(radii.y - along) <= 0.05)

	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var soldier := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(220.0, 310.0))
	var alone := UnitView.new()
	root.add_child(alone)
	alone.setup(soldier, flat)
	await process_frame
	_check("a unit view stands on the projected position", alone.position.distance_to(flat.project(soldier.position)) <= 0.01 and alone.position.distance_to(soldier.position) > 1.0)
	alone.queue_free()

	var left: Dictionary = _form_battle(&"line", 3, Vector2(280.0, 300.0))
	var right: Dictionary = _form_battle(&"line", 3, Vector2(280.0, 300.0))
	_add_enemy(left["sim"], Vector2(900.0, 300.0))
	_add_enemy(right["sim"], Vector2(900.0, 300.0))
	_tick_for(left["sim"], 1.0)
	tilted.project(left["sim"].units[0].position, 6.0)
	_tick_for(right["sim"], 1.0)
	var same_fight := true
	for index in left["sim"].units.size():
		var a: BattleUnit = left["sim"].units[index]
		var b: BattleUnit = right["sim"].units[index]
		if a.position.distance_to(b.position) > 0.001 or a.health != b.health:
			same_fight = false
	_check("combat keeps its logical coordinates beside the projection", same_fight and left["sim"].units[0].position.distance_to(tilted.project(left["sim"].units[0].position)) > 1.0)

	_gm().ensure_session()
	var field = load("res://scenes/battle/battle_view.tscn").instantiate()
	root.add_child(field)
	await process_frame
	var opening: Vector2 = field.projection.project(Vector2(12.0, 34.0))
	_check("the battlefield view starts from the elevated projection", is_equal_approx(field.projection.y_scale, BattlefieldProjection.REST_Y_SCALE) and is_equal_approx(field.projection.shear, BattlefieldProjection.REST_SHEAR) and field.projection.unproject(opening).distance_to(Vector2(12.0, 34.0)) <= 0.01)
	var viewport := Vector2(1280, 720)
	var spot := Vector2(360.0, 400.0)
	var saved_widget: Vector2 = field.position
	field.position = Vector2(220.0, 30.0)
	var screen: Vector2 = field.screen_from_logical(spot, viewport)
	var recovered: Vector2 = field.logical_from_screen(screen, viewport)
	_check("screen coordinates round-trip through the camera without the design offset", recovered.distance_to(spot) <= 0.05 and field.position.distance_to(Vector2(220.0, 30.0)) <= 0.01)
	field.position = saved_widget
	field.set_view_zoom(1.25)
	var zoomed: Vector2 = field.logical_from_screen(screen, viewport)
	var centre_logical: Vector2 = field.logical_from_screen(viewport * 0.5, viewport)
	_check("zooming changes which ground point lies under a screen pixel", field.view_zoom() > 1.2 and zoomed.distance_to(spot) > 1.0 and centre_logical.distance_to(field.projection.unproject(field.camera_position())) <= 0.05)
	var aim := Vector2(260.0, 340.0)
	var aim_visual: Vector2 = field.projection.project(field.logical_from_screen(field.screen_from_logical(aim, viewport), viewport))
	var aimed: bool = field.begin_roster_drag(&"slimebug")
	field.pointer_move(aim_visual)
	aimed = aimed and field.pointer_up(aim_visual, false)
	var aimed_points: PackedVector2Array = field.preview_positions(&"slimebug")
	var aimed_expected := FormationLayout.positions(_content.get_formation(&"line"), _gm().session.army.get_owned(&"slimebug"), Vector2.RIGHT, aim)
	var aimed_ok := aimed and aimed_points.size() == aimed_expected.size()
	for index in mini(aimed_points.size(), aimed_expected.size()):
		if aimed_points[index].distance_to(aimed_expected[index]) > 0.05:
			aimed_ok = false
	_check("a drop at a zoomed camera still lands on the logical centre", aimed_ok)
	if field.is_placed(&"slimebug"):
		field.return_to_roster(&"slimebug")
	field.reset_view()
	var framed: Rect2 = field.projected_arena_bounds()
	var frame_screen: Vector2 = field.presentation_screen_size()
	var frame_available: Rect2 = field.available_viewport()
	var frame_settings: BattlefieldViewportSettings = field.viewport_settings
	var frame_zoom: float = frame_settings.fit_zoom(framed, frame_available, false)
	var arena_screen: Vector2 = field.screen_from_logical(BattleSetup.ARENA.get_center(), frame_screen)
	_check("the camera frames the composition in the available viewport", is_equal_approx(field.view_zoom(), frame_zoom) and arena_screen.distance_to(frame_available.get_center()) <= 2.0, "zoom %.3f expected %.3f at %s vs %s" % [field.view_zoom(), frame_zoom, arena_screen, frame_available.get_center()])
	field.pan_view(Vector2(2000.0, 2000.0))
	var arena_still: Vector2 = field.screen_from_logical(BattleSetup.ARENA.get_center(), frame_screen)
	_check("panning stays on the battlefield and does not move the widget", frame_available.has_point(arena_still) and field.position.distance_to(saved_widget) <= 0.01)
	field.reset_view()
	field.projection.y_scale = 0.65
	field.projection.shear = 0.15
	field.projection.height_scale = 1.4
	var drop := Vector2(300.0, 360.0)
	var placed: bool = field.drop_from_roster(&"footman", drop)
	await process_frame
	var logical_points: PackedVector2Array = field.preview_positions(&"footman")
	var previews_match := placed and logical_points.size() > 0
	var previews_moved := false
	for point in logical_points:
		var visual: Vector2 = field.projection.project(point)
		var found := false
		for drawn in field.projected_preview_points:
			if drawn.distance_to(visual) <= 0.01:
				found = true
		if not found:
			previews_match = false
		if visual.distance_to(point) > 1.0:
			previews_moved = true
	_check("formation previews are drawn through the projection", previews_match and previews_moved)

	field.projection.y_scale = 1.0
	field.projection.shear = -0.5
	var outside := Vector2(700.0, 200.0)
	var outside_visual: Vector2 = field.projection.project(outside)
	var rejected := BattleSetup.in_friendly_half(outside_visual) and not BattleSetup.in_friendly_half(outside)
	rejected = rejected and field.begin_roster_drag(&"slimebug")
	rejected = rejected and not field.pointer_up(outside_visual, false) and not field.is_placed(&"slimebug")
	_check("a cursor over the friendly half is rejected when its logical point is not", rejected)

	field.projection.y_scale = 0.7
	field.projection.shear = 0.8
	var inside := Vector2(400.0, 400.0)
	var inside_visual: Vector2 = field.projection.project(inside)
	var accepted := BattleSetup.in_friendly_half(inside) and not BattleSetup.in_friendly_half(inside_visual)
	accepted = accepted and field.begin_roster_drag(&"slimebug")
	field.pointer_move(inside_visual)
	accepted = accepted and field.is_drag_preview_valid()
	accepted = accepted and field.pointer_up(inside_visual, false)
	var expected := FormationLayout.positions(_content.get_formation(&"line"), _gm().session.army.get_owned(&"slimebug"), Vector2.RIGHT, inside)
	var got: PackedVector2Array = field.preview_positions(&"slimebug")
	var at_logical := got.size() == expected.size() and got.size() > 0
	for index in mini(got.size(), expected.size()):
		if got[index].distance_to(expected[index]) > 0.05:
			at_logical = false
	_check("placement validation uses the unprojected logical centre", accepted and at_logical and got[0].distance_to(inside_visual) > 20.0)

	field.begin_trial(&"environment")
	field.advance_battle(field.START_DELAY)
	field.advance_battle(0.2)
	await process_frame
	var trial: BattleSimulation = field.get_simulation()
	var units_node: Node = field.get_node("%Units")
	var views_match: bool = trial != null and units_node.get_child_count() == trial.units.size() and trial.units.size() > 0
	for index in mini(units_node.get_child_count(), trial.units.size()):
		var body := units_node.get_child(index) as UnitView
		if body == null or body.position.distance_to(field.projection.project(trial.units[index].position)) > 0.01:
			views_match = false
		elif body.position.distance_to(trial.units[index].position) <= 1.0:
			views_match = false
	var markers: Array = field.hazard_markers()
	var bomb_drawn: bool = markers.size() >= 1 and markers[0]["position"].distance_to(field.projection.project(trial.bombs[0].position)) <= 0.01 and markers[0]["impact"].distance_to(field.projection.project(trial.bombs[0].impact)) <= 0.01 and markers[0]["position"].distance_to(trial.bombs[0].position) > 1.0
	var effects: Array = field.hazard_effect_positions()
	var cloud_drawn := false
	for effect in trial.effects:
		var visual: Vector2 = field.projection.project(effect.position)
		for drawn in effects:
			if drawn.distance_to(visual) <= 0.01 and drawn.distance_to(effect.position) > 1.0:
				cloud_drawn = true
	var shot := Projectile.new()
	shot.position = Vector2(480.0, 360.0)
	shot.aim = shot.position + Vector2(400.0, 0.0)
	shot.direction = Vector2.RIGHT
	shot.speed = 0.0
	shot.remaining_lifetime = 5.0
	shot.active = true
	trial.projectiles.append(shot)
	field._refresh_hazards()
	await process_frame
	var shot_points: Array[Vector2] = field.projectile_positions()
	var shot_drawn: bool = shot_points.size() == 1 and shot_points[0].distance_to(field.projection.project(shot.position)) <= 0.01 and shot_points[0].distance_to(shot.position) > 1.0
	_check("soldiers, projectiles, bombs and clouds use the same projection", views_match and bomb_drawn and cloud_drawn and shot_drawn, "views %s bombs %s clouds %s shots %d" % [views_match, bomb_drawn, cloud_drawn, shot_points.size()])

	var objective_at := Vector2(510.0, 360.0)
	field._start_delay_remaining = 30.0
	field._simulation = _objective_battle(40, objective_at, 2)
	field.queue_redraw()
	await process_frame
	_check("the objective is drawn at its projected position", field.objective_has_visual and field.objective_visual_position.distance_to(field.projection.project(objective_at)) <= 0.01 and field.objective_visual_position.distance_to(objective_at) > 1.0)
	field.queue_free()
	await process_frame


func _test_battlefield_measure() -> void:
	print("--- battlefield measure ---")
	_check(
		"48 pixels is one tile",
		is_equal_approx(BattlefieldMeasure.PIXELS_PER_TILE, 48.0) and is_equal_approx(BattlefieldMeasure.pixels_to_tiles(48.0), 1.0) and BattlefieldMeasure.format_distance(48.0) == "1 tile"
	)
	_check(
		"96 pixels is two tiles",
		is_equal_approx(BattlefieldMeasure.pixels_to_tiles(96.0), 2.0) and BattlefieldMeasure.format_distance(96.0) == "2 tiles"
	)
	_check(
		"192 pixels is four tiles",
		is_equal_approx(BattlefieldMeasure.pixels_to_tiles(192.0), 4.0) and BattlefieldMeasure.format_distance(192.0) == "4 tiles" and BattlefieldMeasure.format_radius(192.0) == "radius of 4 tiles"
	)
	_check(
		"one tile is 48 pixels",
		is_equal_approx(BattlefieldMeasure.tiles_to_pixels(1.0), 48.0) and is_equal_approx(BattlefieldMeasure.tiles_to_pixels(2.0), 96.0) and is_equal_approx(BattlefieldMeasure.tiles_to_pixels(0.5), 24.0)
	)
	_check(
		"fractional lengths keep their pixel value",
		is_equal_approx(BattlefieldMeasure.pixels_to_tiles(24.0), 0.5) and is_equal_approx(BattlefieldMeasure.pixels_to_tiles(18.0), 0.375) and is_equal_approx(BattlefieldMeasure.pixels_to_tiles(72.0), 1.5) and is_equal_approx(BattlefieldMeasure.pixels_to_tiles(36.0), 0.75)
	)
	_check(
		"tile text rounds to the nearest hundredth and drops trailing zeros",
		BattlefieldMeasure.format_tiles(0.375) == "0.38 tiles" and BattlefieldMeasure.format_distance(18.0) == "0.38 tiles" and BattlefieldMeasure.format_distance(24.0) == "0.5 tiles" and BattlefieldMeasure.format_distance(36.0) == "0.75 tiles" and BattlefieldMeasure.format_distance(72.0) == "1.5 tiles" and BattlefieldMeasure.format_tiles(1.004) == "1 tile" and BattlefieldMeasure.format_tiles(1.006) == "1.01 tiles" and BattlefieldMeasure.format_distance(0.0) == "0 tiles"
	)
	var radius := BattlefieldMeasure.tiles_to_pixels(1.0)
	var diagonal := Vector2(36.0, 36.0)
	_check(
		"a one-tile radius stays a Euclidean circle of 48 pixels",
		is_equal_approx(radius, 48.0) and Vector2(47.0, 0.0).length() <= radius and Vector2(49.0, 0.0).length() > radius and diagonal.length() > radius and maxf(absf(diagonal.x), absf(diagonal.y)) < radius and is_equal_approx(Vector2(96.0, 0.0).distance_to(Vector2.ZERO), 96.0)
	)
	var archer := _unit(&"archer")
	var footman := _unit(&"footman")
	var warden := _unit(&"warden")
	var line := _formation(&"line")
	var loose := _formation(&"loose")
	var phalanx := _formation(&"phalanx")
	var rain: AbilityData = _content.get_ability(&"blood_rain")
	var bomb: AbilityData = _content.get_ability(&"fire_bomb")
	var sludge := load("res://data/projectiles/sludge.tres") as ProjectileProfile
	_check(
		"catalog reach and areas are still the pixel values combat uses",
		is_equal_approx(footman.attack_range, 18.0) and is_equal_approx(warden.attack_range, 36.0) and is_equal_approx(archer.attack_range, 250.0) and is_equal_approx(archer.preferred_distance, 180.0) and is_equal_approx(line.front_spacing, 48.0) and is_equal_approx(loose.front_spacing, 72.0) and is_equal_approx(phalanx.front_spacing, 40.0) and is_equal_approx(rain.area_radius, 160.0) and is_equal_approx(bomb.fire_bomb.explosion_radius, 70.0) and is_equal_approx(sludge.impact_radius, 22.0) and is_equal_approx(BattleSimulation.TOXIC_POOL_RADIUS, 200.0)
	)
	_check(
		"those same pixel values format as tiles without being rewritten",
		BattlefieldMeasure.format_distance(footman.attack_range) == "0.38 tiles" and BattlefieldMeasure.format_distance(warden.attack_range) == "0.75 tiles" and BattlefieldMeasure.format_distance(archer.attack_range) == "5.21 tiles" and BattlefieldMeasure.format_distance(archer.preferred_distance) == "3.75 tiles" and BattlefieldMeasure.format_distance(line.front_spacing) == "1 tile" and BattlefieldMeasure.format_distance(loose.front_spacing) == "1.5 tiles" and BattlefieldMeasure.format_distance(phalanx.front_spacing) == "0.83 tiles" and BattlefieldMeasure.format_radius(rain.area_radius) == "radius of 3.33 tiles" and BattlefieldMeasure.format_radius(bomb.fire_bomb.explosion_radius) == "radius of 1.46 tiles" and BattlefieldMeasure.format_radius(sludge.impact_radius) == "radius of 0.46 tiles" and BattlefieldMeasure.format_radius(BattleSimulation.TOXIC_POOL_RADIUS) == "radius of 4.17 tiles"
	)


func _test_battlefield_grid() -> void:
	print("--- battlefield grid ---")
	var step := BattlefieldMeasure.PIXELS_PER_TILE
	var arena := Rect2(-80.0, -5.0, 1440.0, 780.0)
	var lines := BattlefieldGrid.logical_lines(arena)
	var vertical := lines[0]
	var horizontal := PackedVector2Array()
	var gap := 0.0
	var vertical_count := 0
	var horizontal_count := 0
	for segment in lines:
		if is_equal_approx(segment[0].x, segment[1].x):
			vertical_count += 1
			if vertical_count == 2:
				gap = segment[0].x - vertical[0].x
		else:
			horizontal_count += 1
			if horizontal.is_empty():
				horizontal = segment
	var partial := BattlefieldGrid.logical_lines(Rect2(0.0, 0.0, 100.0, 50.0))
	var partial_xs: Array[float] = []
	var partial_ys: Array[float] = []
	for segment in partial:
		if is_equal_approx(segment[0].x, segment[1].x):
			partial_xs.append(segment[0].x)
		else:
			partial_ys.append(segment[0].y)
	_check(
		"grid lines start at the arena corner and step one tile",
		is_equal_approx(step, 48.0) and is_equal_approx(gap, step) and vertical_count == 31 and horizontal_count == 17 and vertical[0] == Vector2(-80.0, -5.0) and vertical[1] == Vector2(-80.0, 775.0) and horizontal[0] == Vector2(-80.0, -5.0) and horizontal[1] == Vector2(1360.0, -5.0) and partial_xs == [0.0, 48.0, 96.0] and partial_ys == [0.0, 48.0]
	)
	var ground := BattlefieldProjection.new()
	var projected := BattlefieldGrid.projected_lines(arena, ground)
	var leaned := projected[0]
	var level := PackedVector2Array()
	for segment in projected:
		if not is_equal_approx(segment[0].y, segment[1].y):
			continue
		level = segment
		break
	var origin := ground.project(Vector2(-80.0, -5.0))
	var foot := ground.project(Vector2(-80.0, 775.0))
	_check(
		"grid endpoints pass through the battlefield projection",
		leaned[0].distance_to(origin) <= 0.001 and leaned[1].distance_to(foot) <= 0.001 and absf(leaned[1].x - leaned[0].x) > 1.0 and level.size() == 2 and absf(level[0].y - level[1].y) <= 0.001 and not ground.preserves_circles()
	)
	var grid := BattlefieldGrid.new()
	grid.visible = false
	grid.toggle()
	var shown := grid.visible
	grid.toggle()
	_check("the grid starts hidden and toggles", not grid.visible and shown)
	grid.free()
	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	var soldier := simulation.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 300.0))
	var placed := soldier.position
	var reach := soldier.attack_range
	BattlefieldGrid.logical_lines(BattleSetup.ARENA)
	BattlefieldGrid.projected_lines(BattleSetup.ARENA, ground)
	_check(
		"building the grid leaves the soldier where combat put him",
		soldier.position == placed and is_equal_approx(soldier.attack_range, reach) and is_equal_approx(reach, 18.0)
	)


func _test_battlefield_range() -> void:
	print("--- battlefield range ---")
	var simulation := BattleSimulation.new(BattleSetup.ARENA)
	var friend := simulation.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 300.0))
	var foe := simulation.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(520.0, 300.0))
	var archer := simulation.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 500.0))
	var bomber := simulation.add_unit(_unit(&"footman"), _content.get_ability(&"fire_bomb"), BattleUnit.Team.ENEMY, Vector2(700.0, 300.0))
	var picked := BattlefieldRange.pick(simulation.units, friend.position)
	var changed := BattlefieldRange.pick(simulation.units, foe.position)
	var missed := BattlefieldRange.pick(simulation.units, friend.position + Vector2(friend.radius + 2.0, 0.0))
	var cleared := BattlefieldRange.pick(simulation.units, Vector2.ZERO)
	var edge := BattlefieldRange.pick(simulation.units, friend.position + Vector2(friend.radius - 0.5, 0.0))
	friend.alive = false
	var dead := BattlefieldRange.pick(simulation.units, friend.position)
	friend.alive = true
	_check(
		"a click selects either side, switches, and empty ground clears it",
		picked == friend.id and friend.team == BattleUnit.Team.FRIENDLY and changed == foe.id and foe.team == BattleUnit.Team.ENEMY and missed == -1 and cleared == -1 and edge == friend.id and dead == -1
	)
	var melee_ring := BattlefieldRange.ring_radius(friend, simulation.attack_reach(friend))
	var archer_ring := BattlefieldRange.ring_radius(archer, simulation.attack_reach(archer))
	var bomb_ring := BattlefieldRange.ring_radius(bomber, simulation.attack_reach(bomber))
	_check(
		"the ring is the body plus the strike reach, not the preferred distance",
		is_equal_approx(simulation.attack_reach(friend), friend.attack_range) and is_equal_approx(melee_ring, friend.radius + friend.attack_range) and is_equal_approx(simulation.attack_reach(archer), 250.0) and is_equal_approx(archer.preferred_distance, 180.0) and is_equal_approx(archer_ring, archer.radius + 250.0) and not is_equal_approx(archer_ring, archer.radius + archer.preferred_distance)
	)
	_check(
		"a fire bomb ring uses cast range",
		bomber.ability_kind == AbilityData.Kind.FIRE_BOMB and is_equal_approx(bomber.fire_bomb.cast_range, 180.0) and is_equal_approx(simulation.attack_reach(bomber), bomber.fire_bomb.cast_range) and is_equal_approx(bomb_ring, bomber.radius + 180.0) and is_equal_approx(bomber.attack_range, 18.0) and not is_equal_approx(bomb_ring, bomber.radius + bomber.attack_range)
	)
	var ground := BattlefieldProjection.new()
	var moved := archer.position + Vector2(30.0, -12.0)
	archer.position = moved
	var outline := BattlefieldRange.ring_points(archer.position, archer_ring, ground)
	var ahead := ground.project(moved + Vector2(archer_ring, 0.0))
	var quarter := int(BattlefieldRange.SEGMENTS / 4)
	var leaned := ground.project(moved + Vector2(cos(TAU * 0.25), sin(TAU * 0.25)) * archer_ring)
	_check(
		"the ring follows the soldier and is drawn through the projection",
		outline.size() == BattlefieldRange.SEGMENTS and outline[0].distance_to(ahead) <= 0.001 and outline[quarter].distance_to(leaned) <= 0.001 and absf(outline[quarter].x - ground.project(moved).x) > 1.0 and not ground.preserves_circles()
	)
	var marker := BattlefieldRange.new()
	var hidden := not marker.visible
	marker.visible = true
	var enabled := marker.visible
	marker.visible = false
	var closed := not marker.visible
	marker.free()
	var health := friend.health
	var reach := friend.attack_range
	var hold := archer.preferred_distance
	var parked := friend.position
	var measured := BattlefieldRange.ring_radius(friend, simulation.attack_reach(friend))
	BattlefieldRange.pick(simulation.units, friend.position)
	_check(
		"the indicator starts hidden and reading it does not touch the fight",
		hidden and enabled and closed and friend.health == health and is_equal_approx(friend.attack_range, reach) and is_equal_approx(archer.preferred_distance, hold) and friend.position == parked and is_equal_approx(measured, friend.radius + friend.attack_range)
	)


func _test_ballista_resources() -> void:
	print("--- ballista resources ---")
	var data := _unit(&"ballista")
	var ability: AbilityData = _content.get_ability(&"ballista_shot")
	var profile: ProjectileProfile = load("res://data/projectiles/ballista_bolt.tres")
	var presentation := UnitBattleSprite.presentation_for(&"ballista")
	var fresh := ArmyState.new()
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.spawn_group(sim, data, ability, BattleUnit.Team.FRIENDLY, 1)
	var engine := sim.units[0]
	var clip_seconds := 9.0 / 11.0
	_check(
		"the Ballista, its shot, and its bolt load as a ranged siege unit",
		data != null and data.display_name == "Ballista" and data.max_health == 120 and data.attack == 16 and data.defense == 3 and is_equal_approx(data.move_speed, 40.0) and data.move_speed < _unit(&"warden").move_speed and is_equal_approx(data.body_radius, 28.0) and is_equal_approx(data.attack_range, 800.0) and is_equal_approx(data.preferred_distance, 250.0) and data.preferred_distance < data.attack_range and is_equal_approx(data.attack_speed, 1.0) and data.size_class == UnitData.SizeClass.HUGE and data.armour_class == UnitData.ArmourClass.ARMOURED and data.ability_ids == [&"ballista_shot"] and data.signature_ability == null and data.family_id == &"human_ranged" and data.classification_ids == [&"siege"] and data.combat_role == &"ranged" and data.classification_errors(_content).is_empty() and ability != null and ability.kind == AbilityData.Kind.RANGED and ability.power == 0 and is_equal_approx(ability.cooldown, 4.0) and ability.cooldown > clip_seconds and ability.projectile_speed == 0.0 and ability.projectile_profile == profile and profile != null and profile.trajectory == ProjectileProfile.Trajectory.ARC and is_equal_approx(profile.speed, 720.0) and is_equal_approx(profile.travel_duration, 0.0) and is_equal_approx(profile.arc_height, 56.0) and is_equal_approx(profile.launch_height, 94.0) and is_equal_approx(profile.launch_forward, 61.0) and is_equal_approx(profile.spin_speed, 0.0) and is_equal_approx(profile.visual_scale, 0.4) and profile.impact == ProjectileProfile.Impact.UNIT and profile.impact_damage == 0 and is_equal_approx(profile.impact_radius, 0.0) and profile.release_frame == 5 and is_equal_approx(profile.release_fps, 11.0) and is_equal_approx(profile.splash_radius, 125.0) and is_equal_approx(profile.splash_scale, 0.25) and is_equal_approx(profile.knockback, 50.0) and is_equal_approx(profile.splash_knockback, 14.0) and is_equal_approx(profile.recoil, 9.0) and is_equal_approx(profile.recoil_seconds, 0.5) and profile.recoil_seconds > BattleSimulation.SHOVE_SECONDS
	)
	_check(
		"the Ballista can be spawned for a fight and is not recruitable",
		presentation != null and presentation.unit_id == &"ballista" and sim.units.size() == 1 and sim._is_ranged(engine) and engine.ability_kind == AbilityData.Kind.RANGED and engine.projectile_profile == profile and is_equal_approx(engine.radius, 28.0) and is_equal_approx(engine.move_speed, 40.0) and is_equal_approx(engine.attack_range, 800.0) and is_equal_approx(engine.preferred_distance, 250.0) and is_equal_approx(engine.attack_cooldown, 4.0) and engine.attack_cooldown > clip_seconds and not fresh.is_available(&"ballista") and not fresh.is_tracked(&"ballista") and not ArmyState.AVAILABLE_UNIT_IDS.has(&"ballista") and not UnitCatalog.is_visible(fresh, data) and UnitCatalog.units_in(_content, fresh, &"human_ranged").is_empty() and UnitEvolution.recipes_for(_content, &"ballista").is_empty() and UnitEvolution.recipe_to(_content, &"footman", &"ballista") == null
	)


## Flies the latest shot until it lands. Returns null when none appears.
func _land_shot(sim: BattleSimulation) -> Projectile:
	var guard := 0
	while sim.projectiles.is_empty() and guard < 180:
		sim.tick()
		guard += 1
	if sim.projectiles.is_empty():
		return null
	var shot: Projectile = sim.projectiles[sim.projectiles.size() - 1]
	while shot.active and guard < 500:
		sim.tick()
		guard += 1
	return shot


func _finish_shove(sim: BattleSimulation, unit: BattleUnit) -> void:
	var guard := 0
	while unit.alive and unit.shove_active and guard < 40:
		sim.tick()
		guard += 1


func _resistant(sim: BattleSimulation, at: Vector2, size: int, armour: int) -> BattleUnit:
	var body := _still_soldier(&"footman", BattleUnit.Team.ENEMY, at, sim)
	body.size_class = size
	body.armour_class = armour
	return body


func _test_bolt_knockback() -> void:
	print("--- bolt knockback ---")
	var data := _unit(&"ballista")
	var ability: AbilityData = _content.get_ability(&"ballista_shot")
	var profile: ProjectileProfile = ability.projectile_profile
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var engine := sim.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	engine.move_speed = 0.0
	var mark := _resistant(sim, Vector2(700.0, 400.0), UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED)
	var splash := _resistant(sim, Vector2(700.0, 480.0), UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED)
	var friend := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(640.0, 400.0), sim)
	var mark_at := mark.position
	var splash_at := splash.position
	var friend_at := friend.position
	var mark_health := mark.health
	var splash_health := splash.health
	var friend_health := friend.health
	var direct_loss: int = BattleSimulation.calculate_damage(engine, mark)
	var splash_loss: int = BattleSimulation.calculate_damage(engine, splash, profile.splash_scale)
	sim._launch_ranged(engine, mark.id)
	var shot := _land_shot(sim)
	_finish_shove(sim, mark)
	_finish_shove(sim, splash)
	var direct_slide := mark.position - mark_at
	var splash_slide := splash.position - splash_at
	var direct_expect := Knockback.distance(profile.knockback, mark)
	var splash_expect := Knockback.distance(profile.splash_knockback, splash)
	_check(
		"a bolt shoves the aimed soldier along its flight and the splash soldier less",
		shot != null and shot.hit and mark.alive and absf(direct_slide.x - direct_expect) < 0.6 and absf(direct_slide.y) < 0.6 and absf(splash_slide.x - splash_expect) < 0.6 and absf(splash_slide.y) < 0.6 and direct_expect > splash_expect + 20.0 and mark.health == mark_health - direct_loss and splash.health == splash_health - splash_loss and friend.position.is_equal_approx(friend_at) and friend.health == friend_health
	)
	_check(
		"knockback still settles on the shared shove duration",
		is_equal_approx(BattleSimulation.SHOVE_SECONDS, 0.28) and is_equal_approx(mark.shove_seconds, BattleSimulation.SHOVE_SECONDS) and absf(mark.shove_elapsed - BattleSimulation.SHOVE_SECONDS) < BattleSimulation.TICK_SECONDS and is_equal_approx(splash.shove_seconds, BattleSimulation.SHOVE_SECONDS)
	)

	var heavy := BattleSimulation.new(BattleSetup.ARENA)
	var heavy_gun := heavy.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(200.0, 300.0))
	heavy_gun.move_speed = 0.0
	var plated := _resistant(heavy, Vector2(700.0, 300.0), UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.ARMOURED)
	heavy._launch_ranged(heavy_gun, plated.id)
	_land_shot(heavy)
	_finish_shove(heavy, plated)
	var giant_sim := BattleSimulation.new(BattleSetup.ARENA)
	var giant_gun := giant_sim.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(200.0, 300.0))
	giant_gun.move_speed = 0.0
	var giant := _resistant(giant_sim, Vector2(700.0, 300.0), UnitData.SizeClass.HUGE, UnitData.ArmourClass.UNARMOURED)
	giant_sim._launch_ranged(giant_gun, giant.id)
	_land_shot(giant_sim)
	_finish_shove(giant_sim, giant)
	_check(
		"armour and a larger body take less of the bolt's knockback",
		plated.position.x - 700.0 < direct_expect - 5.0 and giant.position.x - 700.0 < direct_expect - 5.0 and absf(plated.position.x - 700.0 - Knockback.distance(profile.knockback, plated)) < 0.6 and absf(giant.position.x - 700.0 - Knockback.distance(profile.knockback, giant)) < 0.6,
		"plated %.2f giant %.2f full %.2f" % [plated.position.x - 700.0, giant.position.x - 700.0, direct_expect]
	)

	var blocked := BattleSimulation.new(BattleSetup.ARENA)
	var blocked_gun := blocked.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(200.0, 240.0))
	blocked_gun.move_speed = 0.0
	var front := _resistant(blocked, Vector2(700.0, 240.0), UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED)
	var wall := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, front.position + Vector2(front.radius + 14.0 + 8.0, 0.0), blocked)
	var front_at := front.position
	var wall_at := wall.position
	var wall_health := wall.health
	blocked._launch_ranged(blocked_gun, front.id)
	_land_shot(blocked)
	_finish_shove(blocked, front)
	var short_slide := front.position.x - front_at.x
	var doomed := BattleSimulation.new(BattleSetup.ARENA)
	var doomed_gun := doomed.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(200.0, 160.0))
	doomed_gun.move_speed = 0.0
	var corpse := _resistant(doomed, Vector2(700.0, 160.0), UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED)
	corpse.health = 1
	var corpse_at := corpse.position
	doomed._launch_ranged(doomed_gun, corpse.id)
	_land_shot(doomed)
	_finish_shove(doomed, corpse)
	_check(
		"a body in the way shortens the knockback and a killing blow does not move the corpse",
		short_slide > 1.0 and short_slide < direct_expect - 10.0 and wall.position.x - wall_at.x < 15.0 and wall.health == wall_health and not corpse.alive and corpse.position.is_equal_approx(corpse_at),
		"slide %.2f wall %s corpse %s alive %s" % [short_slide, wall.position, corpse.position, corpse.alive]
	)

	var bows := BattleSimulation.new(BattleSetup.ARENA)
	var archer := bows.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0))
	archer.move_speed = 0.0
	var quarry := _still_soldier(&"slimebug", BattleUnit.Team.ENEMY, Vector2(500.0, 200.0), bows)
	var quarry_at := quarry.position
	bows._launch_ranged(archer, quarry.id)
	var arrow := _land_shot(bows)
	_check(
		"an archer's shot does not knock its target back",
		arrow != null and arrow.hit and is_zero_approx(arrow.knockback) and is_zero_approx(arrow.splash_knockback) and quarry.position.is_equal_approx(quarry_at)
	)

	var kick := BattleSimulation.new(BattleSetup.ARENA)
	var siege := kick.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(320.0, 400.0))
	siege.move_speed = 0.0
	var siege_group := kick.add_group(_formation(&"line"), Vector2.RIGHT, [siege.id], EngagementDoctrine.Kind.DISCIPLINED)
	_resistant(kick, Vector2(780.0, 400.0), UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED)
	var planted := siege.position
	var anchor_x := siege_group.anchor.x
	var siege_health := siege.health
	var windup_held := true
	var recoil_reactions: Array[int] = []
	kick.unit_shoved.connect(func(unit_id: int, _direction: Vector2) -> void:
		recoil_reactions.append(unit_id)
	)
	var guard := 0
	while kick.projectiles.is_empty() and guard < 180:
		kick.tick()
		guard += 1
		if kick.projectiles.is_empty() and siege.position.distance_to(planted) > 0.05:
			windup_held = false
	var opened := planted.x - siege.position.x
	var still_firing := siege.attack_motion_remaining > 0.0
	_finish_shove(kick, siege)
	var settled := planted.x - siege.position.x
	_check(
		"the Ballista kicks back when the bolt is released",
		windup_held and kick.projectiles.size() == 1 and opened > 0.2 and opened < profile.recoil * 0.5 and absf(settled - profile.recoil) < 0.2 and is_equal_approx(siege.position.y, planted.y) and still_firing and is_equal_approx(siege.shove_seconds, profile.recoil_seconds) and absf(siege.shove_elapsed - profile.recoil_seconds) < BattleSimulation.TICK_SECONDS and not recoil_reactions.has(siege.id) and siege.health == siege_health and is_equal_approx(siege_group.anchor.x, anchor_x)
	)
	while siege.attack_motion_remaining > 0.0 and guard < 400:
		kick.tick()
		guard += 1
	var leash := kick._slot_leash(siege, siege_group)
	var after_clip := siege.position.distance_to(siege_group.slot_position(siege.home_offset)) <= leash + 0.5
	siege.cooldown_remaining = 0.0
	siege.attack_motion_remaining = 0.0
	var shots_before := kick.projectiles.size()
	while kick.projectiles.size() == shots_before and guard < 700:
		kick.tick()
		guard += 1
	var after_second := siege.position.distance_to(siege_group.slot_position(siege.home_offset)) <= leash + 0.5
	_check(
		"recoil stays inside the slot leash across a second shot",
		after_clip and after_second and kick.projectiles.size() == shots_before + 1
	)


func _loose_bolt(sim: BattleSimulation) -> Projectile:
	var guard := 0
	while sim.projectiles.is_empty() and guard < 180:
		sim.tick()
		guard += 1
	if sim.projectiles.is_empty():
		return null
	return sim.projectiles[sim.projectiles.size() - 1]


func _test_missed_aim_splash_knockback() -> void:
	print("--- missed aim splash knockback ---")
	var data := _unit(&"ballista")
	var ability: AbilityData = _content.get_ability(&"ballista_shot")
	var profile: ProjectileProfile = ability.projectile_profile
	var direct_base := profile.knockback
	var splash_base := profile.splash_knockback

	var hit := BattleSimulation.new(BattleSetup.ARENA)
	var hit_gun := hit.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	hit_gun.move_speed = 0.0
	var struck := _resistant(hit, Vector2(700.0, 400.0), UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED)
	var struck_health := struck.health
	var struck_loss: int = BattleSimulation.calculate_damage(hit_gun, struck)
	hit._launch_ranged(hit_gun, struck.id)
	_land_shot(hit)
	_finish_shove(hit, struck)
	_check(
		"a direct hit knocks the aimed soldier back once and does not add the splash slide",
		hit.projectiles[0].hit and struck.alive and struck.health == struck_health - struck_loss and is_equal_approx(struck.shove_distance, Knockback.distance(direct_base, struck)) and absf(struck.position.x - 700.0 - struck.shove_distance) < 0.6 and absf(struck.position.y - 400.0) < 0.6
	)

	var missed := BattleSimulation.new(BattleSetup.ARENA)
	var missed_gun := missed.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(200.0, 320.0))
	missed_gun.move_speed = 0.0
	var slipped := _resistant(missed, Vector2(700.0, 320.0), UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED)
	var bystander := _resistant(missed, Vector2(700.0, 400.0), UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED)
	var friend := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(700.0, 250.0), missed)
	var slipped_health := slipped.health
	var bystander_health := bystander.health
	var friend_health := friend.health
	var friend_at := friend.position
	var bystander_loss: int = BattleSimulation.calculate_damage(missed_gun, bystander, profile.splash_scale)
	missed._launch_ranged(missed_gun, slipped.id)
	var flying := _loose_bolt(missed)
	slipped.position = flying.aim + Vector2(70.0, 0.0)
	var slipped_at := slipped.position
	var missed_guard := 0
	while flying.active and missed_guard < 400:
		missed.tick()
		missed_guard += 1
	_finish_shove(missed, slipped)
	_finish_shove(missed, bystander)
	var splash_slide := Knockback.distance(splash_base, slipped)
	_check(
		"a missed target inside the splash is shoved by the splash distance only",
		flying != null and not flying.hit and slipped.alive and slipped.health == slipped_health and is_equal_approx(slipped.shove_distance, splash_slide) and absf(slipped.position.x - slipped_at.x - splash_slide) < 0.6 and bystander.health == bystander_health - bystander_loss and is_equal_approx(bystander.shove_distance, Knockback.distance(splash_base, bystander)) and friend.health == friend_health and friend.position.is_equal_approx(friend_at)
	)

	var wide := BattleSimulation.new(BattleSetup.ARENA)
	var wide_gun := wide.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(200.0, 180.0))
	wide_gun.move_speed = 0.0
	var escaped := _resistant(wide, Vector2(700.0, 180.0), UnitData.SizeClass.MEDIUM, UnitData.ArmourClass.UNARMOURED)
	var escaped_health := escaped.health
	wide._launch_ranged(wide_gun, escaped.id)
	var wide_shot := _loose_bolt(wide)
	escaped.position = wide_shot.aim + Vector2(180.0, 0.0)
	var escaped_at := escaped.position
	var wide_guard := 0
	while wide_shot.active and wide_guard < 400:
		wide.tick()
		wide_guard += 1
	_finish_shove(wide, escaped)
	_check(
		"a missed target outside the splash is not knocked back",
		wide_shot != null and not wide_shot.hit and escaped.alive and escaped.health == escaped_health and not escaped.shove_active and is_zero_approx(escaped.shove_distance) and escaped.position.is_equal_approx(escaped_at)
	)


func _test_ballista_splash() -> void:
	print("--- ballista splash ---")
	var data := _unit(&"ballista")
	var ability: AbilityData = _content.get_ability(&"ballista_shot")
	var profile: ProjectileProfile = ability.projectile_profile
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(sim)
	var engine := sim.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(180.0, 400.0))
	engine.move_speed = 0.0
	var aim := Vector2(700.0, 400.0)
	var primary := _still_soldier(&"footman", BattleUnit.Team.ENEMY, aim, sim)
	var near := _still_soldier(&"footman", BattleUnit.Team.ENEMY, aim + Vector2(0.0, 100.0), sim)
	var edge := _still_soldier(&"footman", BattleUnit.Team.ENEMY, aim + Vector2(125.0, 0.0), sim)
	var outside := _still_soldier(&"footman", BattleUnit.Team.ENEMY, aim + Vector2(0.0, -126.0), sim)
	var friend := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, aim + Vector2(0.0, 50.0), sim)
	var alongside := _still_soldier(&"footman", BattleUnit.Team.ENEMY, aim + Vector2(-40.0, 0.0), sim)
	var turned := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, aim + Vector2(0.0, -40.0), sim)
	var shielded := _still_soldier(&"footman", BattleUnit.Team.ENEMY, aim + Vector2(-125.0, 0.0), sim)
	var frail := _still_soldier(&"footman", BattleUnit.Team.ENEMY, aim + Vector2(40.0, 40.0), sim)
	frail.defense = 15
	sim.add_group(_content.get_formation(&"phalanx"), Vector2.LEFT, [shielded.id])
	sim.apply_charm(alongside.id, BattleUnit.Team.FRIENDLY, 10.0)
	sim.apply_charm(turned.id, BattleUnit.Team.ENEMY, 10.0)
	var full: int = BattleSimulation.calculate_damage(engine, primary)
	var quarter: int = BattleSimulation.calculate_damage(engine, near, profile.splash_scale)
	var phalanx_scale: float = BattleSimulation.PHALANX_INCOMING_SCALE * profile.splash_scale
	var shielded_amount: int = BattleSimulation.calculate_damage(engine, shielded, phalanx_scale)
	var minimum: int = BattleSimulation.calculate_damage(engine, frail, profile.splash_scale)
	var primary_before := primary.health
	var near_before := near.health
	var edge_before := edge.health
	var outside_before := outside.health
	var friend_before := friend.health
	var alongside_before := alongside.health
	var turned_before := turned.health
	var shielded_before := shielded.health
	var frail_before := frail.health
	sim._launch_ranged(engine, primary.id)
	var shot := _land_shot(sim)
	var raw := engine.attack - near.defense
	_check(
		"a bolt deals full damage to the aimed soldier and a quarter to each other enemy",
		shot != null and shot.arrived and shot.hit and is_equal_approx(shot.speed, 720.0) and is_equal_approx(shot.arc_height, 56.0) and is_equal_approx(shot.travel_duration * shot.speed, shot.origin.distance_to(shot.aim) + profile.launch_forward) and is_equal_approx(shot.splash_radius, 125.0) and is_equal_approx(shot.splash_scale, 0.25) and shot.position.distance_to(aim) < 1.0 and full == 14 and primary.health == primary_before - full and quarter == roundi(float(raw) * 0.25) and quarter == 4 and near.health == near_before - quarter and edge.position.x >= aim.x + 124.0 and edge.health == edge_before - quarter and outside.position.distance_to(aim) > 125.0 and outside.health == outside_before and friend.health == friend_before and alongside.team == BattleUnit.Team.FRIENDLY and alongside.health == alongside_before and turned.team == BattleUnit.Team.ENEMY and turned.health == turned_before - quarter and shielded_amount == roundi(float(raw) * phalanx_scale) and shielded_amount == 3 and shielded.health == shielded_before - shielded_amount and roundi(0.25) == 0 and minimum == BattleSimulation.MIN_DAMAGE and frail.health == frail_before - minimum and primary.health == primary_before - full
	)

	var evaded := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(evaded)
	var evader_gun := evaded.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(180.0, 300.0))
	evader_gun.move_speed = 0.0
	var dodger := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(520.0, 300.0), evaded)
	dodger.evasion = 1.0
	var bystander := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(520.0, 380.0), evaded)
	var dodger_before := dodger.health
	var bystander_before := bystander.health
	evaded._launch_ranged(evader_gun, dodger.id)
	var evaded_shot := _land_shot(evaded)
	var bystander_loss: int = BattleSimulation.calculate_damage(evader_gun, bystander, profile.splash_scale)
	_check(
		"an evaded bolt still splashes other enemies and does not hit the aimed soldier",
		evaded_shot != null and evaded_shot.arrived and not evaded_shot.hit and dodger.health == dodger_before and bystander.health == bystander_before - bystander_loss
	)

	var shifted := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(shifted)
	var shifted_gun := shifted.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(180.0, 240.0))
	shifted_gun.move_speed = 0.0
	var runner := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(520.0, 240.0), shifted)
	var stayed := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(600.0, 240.0), shifted)
	var runner_before := runner.health
	var stayed_before := stayed.health
	shifted._launch_ranged(shifted_gun, runner.id)
	var release_guard := 0
	while shifted.projectiles.is_empty() and release_guard < 180:
		shifted.tick()
		release_guard += 1
	var shifted_shot: Projectile = shifted.projectiles[0]
	var landed_at := shifted_shot.aim
	runner.position = landed_at + Vector2(0.0, 200.0)
	while shifted_shot.active and release_guard < 500:
		shifted.tick()
		release_guard += 1
	var stayed_loss: int = BattleSimulation.calculate_damage(shifted_gun, stayed, profile.splash_scale)
	_check(
		"a soldier who leaves the aim point takes no damage, and splash still lands there",
		shifted_shot.arrived and not shifted_shot.hit and runner.position.distance_to(landed_at) > 125.0 and runner.health == runner_before and stayed.position.distance_to(landed_at) < 125.0 and stayed.health == stayed_before - stayed_loss
	)

	var archer_sim := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(archer_sim)
	var archer := archer_sim.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 500.0))
	archer.move_speed = 0.0
	var archer_target := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(460.0, 500.0), archer_sim)
	var archer_near := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(500.0, 500.0), archer_sim)
	var archer_full: int = BattleSimulation.calculate_damage(archer, archer_target)
	var archer_target_before := archer_target.health
	var archer_near_before := archer_near.health
	archer_sim._launch_ranged(archer, archer_target.id)
	var arrow := _land_shot(archer_sim)
	var queen_sim := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(queen_sim)
	var queen := queen_sim.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 180.0))
	queen.move_speed = 0.0
	var queen_target := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(520.0, 180.0), queen_sim)
	var queen_near := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(620.0, 180.0), queen_sim)
	var queen_full: int = BattleSimulation.calculate_damage(queen, queen_target)
	var queen_target_before := queen_target.health
	var queen_near_before := queen_near.health
	queen_sim._launch_ranged(queen, queen_target.id)
	queen.cooldown_remaining = 100.0
	_quiet_slaves(queen_sim)
	var glob := _land_shot(queen_sim)
	var sludge: ProjectileProfile = load("res://data/projectiles/sludge.tres")
	var mud := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(mud)
	var bucket := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(200.0, 620.0), mud)
	var mud_target := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(460.0, 620.0), mud)
	var mud_wide := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(560.0, 620.0), mud)
	var mud_friend := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(470.0, 620.0), mud)
	mud_target.attack_motion_remaining = 30.0
	mud_wide.attack_motion_remaining = 30.0
	mud_friend.attack_motion_remaining = 30.0
	var mud_target_before := mud_target.health
	var mud_wide_before := mud_wide.health
	var mud_friend_before := mud_friend.health
	var mud_shot := mud.launch_projectile(bucket.position, mud_target.position, bucket.team, bucket.id, mud_target.id, sludge, 0)
	var mud_guard := 0
	while mud_shot.active and mud_guard < 80:
		mud.tick()
		mud_guard += 1
	var bomb_ability: AbilityData = _content.get_ability(&"fire_bomb")
	var bomb_profile: FireBombProfile = bomb_ability.fire_bomb.duplicate()
	bomb_profile.travel_speed = 4000.0
	bomb_profile.roll_speed = 4000.0
	var blast := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(blast)
	var thrower := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(300.0, 300.0), blast)
	var blast_at := Vector2(460.0, 300.0)
	var blast_enemy := _still_soldier(&"footman", BattleUnit.Team.ENEMY, blast_at, blast)
	var blast_friend := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, blast_at + Vector2(16.0, 0.0), blast)
	var blast_enemy_before := blast_enemy.health
	var blast_friend_before := blast_friend.health
	blast.launch_fire_bomb(thrower.position, blast_at - Vector2(bomb_profile.roll_distance, 0.0), bomb_profile)
	var blast_guard := 0
	while blast.bombs[0].phase != FireBomb.Phase.EXPLODED and blast_guard < 40:
		blast.tick()
		blast_guard += 1
	var kept_arrow := arrow != null and arrow.arrived and arrow.hit and is_zero_approx(arrow.splash_radius) and is_zero_approx(arrow.splash_scale) and archer_full == 6 and archer_target.health == archer_target_before - archer_full and archer_near.health == archer_near_before
	var kept_glob := glob != null and glob.arrived and glob.hit and is_zero_approx(glob.splash_radius) and is_zero_approx(queen.projectile_profile.splash_scale) and queen_full == 7 and queen_target.health == queen_target_before - queen_full and queen_near.health == queen_near_before
	var kept_mud := is_zero_approx(sludge.splash_radius) and is_zero_approx(sludge.splash_scale) and mud_shot.arrived and mud_shot.hit and mud_target.health == mud_target_before - sludge.impact_damage and mud_wide.position.distance_to(mud_shot.position) > sludge.impact_radius and mud_wide.position.distance_to(mud_shot.position) < 125.0 and mud_wide.health == mud_wide_before and mud_friend.position.distance_to(mud_shot.position) <= sludge.impact_radius and mud_friend.health == mud_friend_before
	var kept_bomb := blast.bombs[0].phase == FireBomb.Phase.EXPLODED and blast_enemy.health == blast_enemy_before - bomb_ability.fire_bomb.explosion_damage and blast_friend.health == blast_friend_before - bomb_ability.fire_bomb.explosion_damage
	_check(
		"archer, scumqueen, sludge, and fire bomb shots keep their own damage",
		kept_arrow and kept_glob and kept_mud and kept_bomb,
		"arrow %s glob %s mud %s bomb %s enemy %d friend %d phase %d" % [kept_arrow, kept_glob, kept_mud, kept_bomb, blast_enemy.health, blast_friend.health, blast.bombs[0].phase]
	)


func _test_ballista_release() -> void:
	print("--- ballista release ---")
	var data := _unit(&"ballista")
	var ability: AbilityData = _content.get_ability(&"ballista_shot")
	var profile: ProjectileProfile = ability.projectile_profile
	var attack := UnitBattleSprite.presentation_for(&"ballista").clip(&"attack")
	var queen_attack := UnitBattleSprite.presentation_for(&"scumqueen").clip(&"attack")
	var queen_profile: ProjectileProfile = _content.get_ability(&"scumqueen_throw").projectile_profile
	var shoot: AbilityData = _content.get_ability(&"shoot")
	var wait := 4.0 / 11.0
	var clip_span := 9.0 / 11.0
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(sim)
	var engine := sim.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	var foe := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(700.0, 400.0), sim)
	var planted := engine.position
	var armed_at := -1.0
	var released_at := -1.0
	var recoil_reactions: Array[int] = []
	sim.unit_shoved.connect(func(unit_id: int, _direction: Vector2) -> void:
		recoil_reactions.append(unit_id)
	)
	var steps := 0
	while steps < 80 and sim.projectiles.is_empty():
		sim.tick()
		steps += 1
		if armed_at < 0.0 and engine.attack_motion_remaining > 0.0:
			armed_at = sim.elapsed
			planted = engine.position
		if armed_at >= 0.0:
			engine.cooldown_remaining = 0.0
		if not sim.projectiles.is_empty():
			released_at = sim.elapsed
	var flight := Vector2.RIGHT
	if not sim.projectiles.is_empty():
		flight = sim.projectiles[0].direction
	var release_kick := (planted - engine.position).dot(flight)
	var release_motion := engine.attack_motion_remaining
	var span := engine.shove_seconds
	var eased := engine.shove_active and is_equal_approx(span, profile.recoil_seconds) and release_kick > profile.recoil * (engine.shove_elapsed / span) and release_kick < profile.recoil * 0.5 and absf(release_kick - profile.recoil * BattleSimulation.shove_fraction(engine.shove_elapsed / span)) < 0.35
	var previous := release_kick
	var slide_guard := 0
	while engine.shove_active and slide_guard < 50:
		sim.tick()
		slide_guard += 1
		var travelled := (planted - engine.position).dot(flight)
		var expect := profile.recoil * BattleSimulation.shove_fraction(minf(engine.shove_elapsed, span) / span)
		if travelled + 0.05 < previous or absf(travelled - expect) > 0.35:
			eased = false
		previous = travelled
	var held := release_motion > 0.0 and eased and absf(previous - profile.recoil) < 0.35 and absf(engine.shove_elapsed - profile.recoil_seconds) < BattleSimulation.TICK_SECONDS and not recoil_reactions.has(engine.id) and foe.position == Vector2(700.0, 400.0)
	_check(
		"the bolt is released at 4/11 seconds and the Ballista kicks back without walking",
		attack != null and attack.release_frame == 5 and is_equal_approx(attack.fps, 11.0) and attack.skips_frame(5) and profile.release_frame == 5 and is_equal_approx(profile.release_fps, 11.0) and is_equal_approx(float(profile.release_frame - 1) / profile.release_fps, wait) and is_equal_approx(engine.attack_cooldown, 4.0) and engine.attack_cooldown > clip_span and armed_at >= 0.0 and released_at >= 0.0 and absf(released_at - armed_at - wait) < BattleSimulation.TICK_SECONDS and sim.projectiles.size() == 1 and held,
		"armed %.3f released %.3f kick %.2f pos %s planted %s motion %.3f foe %s shots %d" % [armed_at, released_at, previous, engine.position, planted, engine.attack_motion_remaining, foe.position, sim.projectiles.size()]
	)
	sim.release_armed_throw(engine.id)
	sim.tick()
	_check(
		"the simulation timer releases one bolt, and a second release does not fire again",
		sim.projectiles.size() == 1 and absf((planted - engine.position).length() - profile.recoil) < 0.2 and is_equal_approx(engine.attack_cooldown, 4.0),
		"pos %s planted %s cd %.3f shots %d" % [engine.position, planted, engine.attack_cooldown, sim.projectiles.size()]
	)

	var shown := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(shown)
	var pictured := shown.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(220.0, 360.0))
	pictured.move_speed = 0.0
	var marked := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(620.0, 360.0), shown)
	shown._launch_ranged(pictured, marked.id)
	var view := UnitView.new()
	root.add_child(view)
	view.setup(pictured)
	view.set_process(false)
	var firing_reactions: Array[int] = []
	shown.unit_shoved.connect(func(unit_id: int, _direction: Vector2) -> void:
		firing_reactions.append(unit_id)
	)
	var releases: Array[int] = [0]
	view.attack_released.connect(func() -> void: releases[0] += 1)
	view.attack_released.connect(func() -> void: shown.release_armed_throw(pictured.id))
	var sprite := view.get_node("UnitSprite") as UnitBattleSprite
	var frames := sprite.sprite_frames
	var lead := 0.0
	for index in 4:
		lead += frames.get_frame_duration(&"attack", index)
	view.play_attack()
	sprite.frame = 3
	sprite.sync(pictured, 0.0)
	var before_frame := shown.projectiles.is_empty() and releases[0] == 0 and frames.get_frame_texture(&"attack", 3).resource_path.ends_with("solace_ballista_attack_04.png")
	sprite.frame = 4
	sprite.sync(pictured, 0.0)
	var on_frame := shown.projectiles.size() == 1 and releases[0] == 1 and frames.get_frame_texture(&"attack", 4).resource_path.ends_with("solace_ballista_attack_06.png") and is_equal_approx(frames.get_frame_duration(&"attack", 4), 2.0)
	sprite.sync(pictured, 0.0)
	var unmoved := pictured.position.distance_to(Vector2(220.0, 360.0)) < 0.05 and pictured.shove_active and is_equal_approx(pictured.shove_distance, profile.recoil)
	var still_attacking := sprite.animation == &"attack" and sprite.is_striking() and not sprite.is_hit_reacting()
	_tick_for(shown, 2.0)
	_check(
		"the skipped frame still releases on the attack signal at 4/11 seconds, and only once",
		is_equal_approx(lead / attack.fps, wait) and before_frame and on_frame and releases[0] == 1 and shown.projectiles.size() == 1 and unmoved and still_attacking and not firing_reactions.has(pictured.id) and absf(pictured.position.x - (220.0 - profile.recoil)) < 0.2 and is_equal_approx(pictured.position.y, 360.0) and is_equal_approx(pictured.attack_cooldown, 4.0)
	)
	view.queue_free()

	var archers := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(archers)
	var archer := archers.add_unit(_unit(&"archer"), shoot, BattleUnit.Team.FRIENDLY, Vector2(200.0, 280.0))
	archer.move_speed = 0.0
	var archer_target := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(460.0, 280.0), archers)
	var launched: bool = archers._launch_ranged(archer, archer_target.id)
	archers.release_armed_throw(archer.id)
	_check(
		"archer and scumqueen release timing is unchanged",
		launched and archers.projectiles.size() == 1 and shoot.projectile_profile == null and queen_attack.release_frame == 13 and is_equal_approx(queen_attack.fps, 11.0) and queen_profile.release_frame == 13 and is_equal_approx(queen_profile.release_fps, 11.0) and is_equal_approx(float(queen_profile.release_frame - 1) / queen_profile.release_fps, 12.0 / 11.0)
	)


func _test_ballista_combat_bolt() -> void:
	print("--- ballista combat bolt ---")
	var Shots = load("res://scripts/presentation/ballista_shot_view.gd")
	var field = load("res://scenes/battle/battle_view.tscn").instantiate()
	root.add_child(field)
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var ability: AbilityData = _content.get_ability(&"ballista_shot")
	var engine_a := sim.add_unit(_unit(&"ballista"), ability, BattleUnit.Team.FRIENDLY, Vector2(200.0, 300.0))
	var foe_a := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(700.0, 300.0), sim)
	var engine_b := sim.add_unit(_unit(&"ballista"), ability, BattleUnit.Team.FRIENDLY, Vector2(200.0, 520.0))
	var foe_b := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(700.0, 560.0), sim)
	var spare := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(40.0, 420.0), sim)
	engine_a.move_speed = 0.0
	engine_b.move_speed = 0.0
	field.begin_simulation(sim)
	field._start_delay_remaining = 10000.0
	var launched := false
	for _step in 50:
		sim.tick()
		if sim.projectiles.size() == 2:
			launched = true
			break
	var units_root: Node = field.get_node("%Units")
	var flight_count: int = int(field.ballista_flight_count())
	var tails_on_muzzles: bool = launched and flight_count == 2
	var muzzle_by_id := {}
	for shot in sim.projectiles:
		var body := units_root.get_child(shot.source_id).get_node("UnitSprite") as UnitBattleSprite
		var pixel := Vector2(213.0, 99.0) - Vector2(128.0, 128.0)
		if body.flip_h:
			pixel.x = -pixel.x
		var mouth: Vector2 = body.get_parent().position + body.position + pixel * body.scale
		muzzle_by_id[shot.id] = mouth
		if not is_zero_approx(shot.progress) or not is_equal_approx(shot.visual_scale, BallistaBolt.DEFAULT_SCALE):
			tails_on_muzzles = false
	for index in flight_count:
		var shot: Projectile = sim.projectiles[index]
		var tail: Vector2 = field.ballista_flight_centre(index) + BallistaBolt.world_offset(field.ballista_flight_rotation(index), field.ballista_flight_scale(index), Vector2(-BallistaBolt.VISIBLE_HALF_LENGTH, 0.0))
		if tail.distance_to(muzzle_by_id[shot.id]) > 0.05:
			tails_on_muzzles = false
	_check(
		"each Ballista shot gets one bolt and its tail sits on the live muzzle",
		tails_on_muzzles and is_equal_approx(ability.cooldown, 4.0) and is_equal_approx(ability.projectile_profile.splash_radius, 125.0) and spare.alive and foe_a.alive and foe_b.alive
	)
	for _step in 20:
		sim.tick()
	field.present_ballista_shots(0.0)
	var follows: bool = int(field.ballista_flight_count()) == 2
	for index in 2:
		var shot: Projectile = sim.projectiles[index]
		var origin: Vector2 = Shots.track_point(shot, field.projection, 0.0)
		var correction: Vector2 = muzzle_by_id[shot.id] - origin
		var expected: Vector2 = field.projection.project(shot.position, shot.visual_elevation()) + correction * (1.0 - shot.progress)
		if shot.progress <= 0.05 or shot.progress >= 0.9 or field.ballista_flight_anchor(index).distance_to(expected) > 0.05:
			follows = false
	var held_centre: Vector2 = field.ballista_flight_centre(0)
	var held_zoom: float = float(field.view_zoom())
	field.set_view_zoom(held_zoom * 1.2)
	field.pan_view(Vector2(30.0, -20.0))
	await process_frame
	var generic: Array[Vector2] = field.projectile_positions()
	_check(
		"the bolt follows the simulation shot and stays with the camera",
		follows and generic.is_empty() and field.ballista_flight_centre(0).distance_to(held_centre) <= 0.01 and not is_equal_approx(field.view_zoom(), held_zoom)
	)
	sim.inflict_damage(engine_a, engine_a.health)
	var settled := false
	for _step in 120:
		sim.tick()
		var flying := false
		for shot in sim.projectiles:
			if shot.active:
				flying = true
		if not flying and sim.projectiles.size() == 2:
			settled = true
			break
	var impacts_match: bool = settled and not engine_a.alive and engine_b.alive and int(field.ballista_flight_count()) == 0 and int(field.ballista_lodged_count()) == 2 and int(field.ballista_dust_count()) == 2
	var seen := [false, false]
	for index in 2:
		var shot: Projectile = sim.projectiles[index]
		var impact: Vector2 = field.projection.project(shot.aim, 0.0)
		var correction: Vector2 = muzzle_by_id[shot.id] - Shots.track_point(shot, field.projection, 0.0)
		var arrival: float = float(Shots.track_angle(shot, field.projection, 1.0, correction))
		var matched := false
		for lodged_index in 2:
			var entry: Vector2 = field.ballista_lodged_position(lodged_index) + BallistaBolt.world_offset(field.ballista_lodged_rotation(lodged_index), field.ballista_lodged_scale(lodged_index), BallistaBolt.ENTRY_LOCAL)
			if entry.distance_to(impact) > 0.05:
				continue
			matched = absf(field.ballista_lodged_rotation(lodged_index) - arrival) <= 0.0001 and is_equal_approx(field.ballista_lodged_scale(lodged_index), BallistaBolt.DEFAULT_SCALE) and is_equal_approx(field.ballista_lodged_ground_y(lodged_index), impact.y) and absf(field.ballista_lodged_ground_y(lodged_index) - field.projection.project(shot.aim, 24.0).y) > 1.0
			seen[lodged_index] = true
		if not matched:
			impacts_match = false
		var dust_found := false
		for dust_index in field.ballista_dust_count():
			if is_equal_approx(field.ballista_dust_scale(dust_index), 0.383) and field.ballista_dust_playing(dust_index) and field.ballista_dust_anchor(dust_index).distance_to(shot.position) <= 0.01:
				dust_found = true
		if not dust_found:
			impacts_match = false
	if not seen[0] or not seen[1]:
		impacts_match = false
	_check(
		"each impact lodges on the arrival tangent, plays dust, and clips at the combat ground",
		impacts_match and sim.result == BattleSimulation.Result.ONGOING
	)
	field.present_ballista_shots(2.0)
	_check(
		"finished dust is removed and the lodged bolts stay",
		field.ballista_dust_count() == 0 and field.ballista_lodged_count() == 2 and field.ballista_flight_count() == 0
	)

	var archers := BattleSimulation.new(BattleSetup.ARENA)
	var shoot: AbilityData = _content.get_ability(&"shoot")
	var archer := archers.add_unit(_unit(&"archer"), shoot, BattleUnit.Team.FRIENDLY, Vector2(200.0, 280.0))
	archer.move_speed = 0.0
	var archer_target := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(420.0, 280.0), archers)
	field.begin_simulation(archers)
	field._start_delay_remaining = 10000.0
	var arrow: bool = archers._launch_ranged(archer, archer_target.id)
	await process_frame
	var arrow_points: Array[Vector2] = field.projectile_positions()
	var arrow_visual := Vector2.ZERO
	var arrow_drawn := archers.projectiles.size() == 1 and arrow_points.size() == 1
	if arrow_drawn:
		arrow_visual = field.projection.project(archers.projectiles[0].position)
		arrow_drawn = arrow_points[0].distance_to(arrow_visual) <= 0.01
	var arrow_plain: bool = int(field.ballista_flight_count()) == 0 and int(field.ballista_lodged_count()) == 0
	var queen_sim := BattleSimulation.new(BattleSetup.ARENA)
	var throw_ability: AbilityData = _content.get_ability(&"scumqueen_throw")
	var queen := queen_sim.add_unit(_unit(&"scumqueen"), throw_ability, BattleUnit.Team.FRIENDLY, Vector2(180.0, 300.0))
	queen.move_speed = 0.0
	_quiet_slaves(queen_sim)
	var queen_target := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(380.0, 300.0), queen_sim)
	field.begin_simulation(queen_sim)
	field._start_delay_remaining = 10000.0
	var glob: bool = queen_sim._launch_ranged(queen, queen_target.id)
	queen_sim.release_armed_throw(queen.id)
	await process_frame
	var glob_points: Array[Vector2] = field.projectile_positions()
	var glob_drawn := queen_sim.projectiles.size() == 1 and glob_points.size() == 1
	if glob_drawn:
		glob_drawn = glob_points[0].distance_to(field.projection.project(queen_sim.projectiles[0].position)) <= 0.01
	_check(
		"archer and scumqueen projectile presentation is unchanged",
		arrow and glob and arrow_drawn and arrow_plain and int(field.ballista_flight_count()) == 0 and int(field.ballista_lodged_count()) == 0 and glob_drawn and throw_ability.projectile_profile.release_frame == 13 and shoot.projectile_profile == null,
		"arrow %s drawn %s plain %s glob %s drawn %s flights %s lodged %s" % [arrow, arrow_drawn, arrow_plain, glob, glob_drawn, field.ballista_flight_count(), field.ballista_lodged_count()]
	)
	field.queue_free()
	await process_frame


func _test_ballista_battle() -> void:
	print("--- ballista battle ---")
	var trial: TrialData = _content.get_trial(&"ballista_battle")
	var field := BattleSetup.create_defined_trial(_content, trial)
	var engine: BattleUnit = null
	var friend: BattleUnit = null
	var bugs: Array[BattleUnit] = []
	if field != null:
		for soldier in field.units:
			if soldier.data.id == &"ballista":
				engine = soldier
			elif soldier.data.id == &"footman":
				friend = soldier
			elif soldier.data.id == &"slimebug":
				bugs.append(soldier)
	var placed := engine != null and friend != null and bugs.size() == 5
	var expected := PackedVector2Array([
		Vector2(1000.0, 470.0),
		Vector2(1000.0, 430.0),
		Vector2(1000.0, 390.0),
		Vector2(1000.0, 350.0),
		Vector2(1000.0, 310.0),
	])
	var spots := placed and engine.position.is_equal_approx(Vector2(220.0, 390.0)) and friend.position.is_equal_approx(Vector2(760.0, 390.0))
	for point in expected:
		var found := false
		for bug in bugs:
			if bug.position.is_equal_approx(point):
				found = true
		spots = spots and found
	var clear := placed
	for bug in bugs:
		var gap := friend.position.distance_to(bug.position)
		if gap <= friend.radius + bug.radius + bug.attack_range or gap < friend.radius + bug.radius:
			clear = false
	var ballista_group := false
	var phalanx_group := false
	var footman_alone := placed and friend.group_id == BattleUnit.NO_GROUP
	if field != null:
		for group in field.groups:
			if engine != null and group.member_ids.has(engine.id) and group.member_ids.size() == 1 and group.formation.id == &"line":
				ballista_group = true
			if group.formation.id == &"phalanx" and group.member_ids.size() == 5:
				phalanx_group = true
	var reach := placed and engine.position.distance_to(Vector2(1000.0, 390.0)) - engine.radius - bugs[0].radius <= engine.attack_range and engine.position.distance_to(Vector2(1000.0, 390.0)) > 700.0
	var menu := FileAccess.get_file_as_string("res://scripts/presentation/main_menu.gd")
	var launcher := FileAccess.get_file_as_string("res://scripts/presentation/ballista_battle_launch.gd")
	_check(
		"the ballista battle trial places the engine, the phalanx, and the footman",
		trial != null and trial.validate(_content).is_empty() and trial.terrain_id == &"dry" and trial.objective == null and trial.category_id == &"unit" and spots and clear and ballista_group and phalanx_group and footman_alone and reach and not menu.contains("ballista_battle") and launcher.contains("start_development_trial") and launcher.contains("ballista_battle") and FileAccess.file_exists("res://scenes/dev/ballista_battle.tscn"),
		"engine %s foot %s bugs %d" % [engine.position if engine != null else Vector2.ZERO, friend.position if friend != null else Vector2.ZERO, bugs.size()]
	)
	var bolt_speed := 0.0
	var impact := Vector2.ZERO
	var landed := false
	if field != null and engine != null:
		for _step in 400:
			field.tick()
			for projectile in field.projectiles:
				if projectile.source_id == engine.id:
					bolt_speed = projectile.speed
				if projectile.source_id == engine.id and not projectile.active and projectile.arrived:
					impact = projectile.position
					landed = true
					break
			if landed:
				break
	var splash_gap := friend.position.distance_to(impact) if friend != null else 999.0
	_check(
		"the footman stands inside the first bolt's splash and is not hurt by it",
		landed and friend != null and splash_gap <= 125.0 and friend.health == friend.max_health and friend.position.distance_to(Vector2(760.0, 390.0)) > 1.0 and is_equal_approx(bolt_speed, 720.0),
		"impact %s gap %.1f health %d speed %.0f" % [impact, splash_gap, friend.health if friend != null else -1, bolt_speed]
	)
	var dust := BallistaWheelDust.new()
	root.add_child(dust)
	var walker_sim := BattleSimulation.new(BattleSetup.ARENA)
	var walker := walker_sim.add_unit(_unit(&"ballista"), _content.get_ability(&"ballista_shot"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	var walker_view := UnitView.new()
	root.add_child(walker_view)
	walker_view.setup(walker)
	walker_view.set_process(false)
	var walker_body := walker_view.get_node("UnitSprite") as UnitBattleSprite
	var attached: BallistaWheelDust = walker_view.get_node("WheelDust")
	walker_body.play(&"walk")
	attached.follow(walker, walker_body, 0.4)
	var near_puff := attached.get_child(0) as AnimatedSprite2D
	var far_puff := attached.get_child(1) as AnimatedSprite2D
	var near_contact: Vector2 = BallistaWheelDust.wheel_point(walker_body, BallistaWheelDust.WHEELS[0])
	var near_emerged: Vector2 = BallistaWheelDust.wheel_point(walker_body, BallistaWheelDust.WHEELS[0] + BallistaWheelDust.NEAR_EMERGE)
	var far_wheel: Vector2 = BallistaWheelDust.wheel_point(walker_body, BallistaWheelDust.WHEELS[1])
	var puff_layer := _canvas_layer(near_puff)
	var rolling: bool = attached.spawned_count() == 2 and near_puff != null and far_puff != null and near_puff.position.is_equal_approx(near_emerged) and not near_puff.position.is_equal_approx(near_contact) and far_puff.position.is_equal_approx(far_wheel) and near_contact.x > 0.0 and near_puff.z_index == 0 and attached.z_index < 0 and puff_layer == 0 and is_equal_approx(near_puff.scale.x, BallistaWheelDust.NEAR_PUFF_SCALE) and is_equal_approx(far_puff.scale.x, BallistaWheelDust.PUFF_SCALE) and near_puff.frame == 0 and far_puff.frame == 0
	attached.follow(walker, walker_body, 0.9)
	var shared_frame := int(floor(0.9 * BallistaWheelDust.PLAYBACK_FPS))
	var both_wheels: bool = attached.spawned_count() == 2 and near_puff.frame == shared_frame and far_puff.frame == shared_frame
	walker_body.play(&"attack")
	attached.follow(walker, walker_body, 3.0)
	var planted_quiet: bool = attached.spawned_count() == 2 and attached.puff_count() == 0
	var foot_view := UnitView.new()
	root.add_child(foot_view)
	foot_view.setup(friend if friend != null else walker)
	var foot_dust := foot_view.get_node_or_null("WheelDust")
	_check(
		"wheel dust puffs while the Ballista walks and stops when it fires",
		rolling and both_wheels and planted_quiet and foot_dust == null and dust.spawned_count() == 0,
		"spawned %d left %d" % [attached.spawned_count(), attached.puff_count()]
	)
	walker_body.play_strike(&"attack")
	walker.shove_active = true
	walker.shove_direction = Vector2.LEFT
	walker.shove_distance = 9.0
	walker.shove_seconds = 0.5
	var walks_at_rest := attached.spawned_count()
	attached.follow(walker, walker_body, 0.0)
	attached.follow(walker, walker_body, 0.0)
	var shift := BallistaWheelDust.recoil_shift(Vector2.LEFT, walker_view.projection)
	var near_kick: Vector2 = BallistaWheelDust.wheel_point(walker_body, BallistaWheelDust.WHEELS[0]) + shift
	var far_kick: Vector2 = BallistaWheelDust.wheel_point(walker_body, BallistaWheelDust.WHEELS[1]) + shift
	var near_recoil := attached.get_node_or_null("RecoilNear") as AnimatedSprite2D
	var far_recoil := attached.get_node_or_null("RecoilFar") as AnimatedSprite2D
	var kicked: bool = walker_body.is_striking() and attached.recoil_spawned_count() == 2 and attached.recoil_count() == 2 and attached.spawned_count() == walks_at_rest and near_recoil != null and far_recoil != null and near_recoil.position.is_equal_approx(near_kick) and far_recoil.position.is_equal_approx(far_kick) and shift.x < 0.0 and near_recoil.frame == 0 and far_recoil.frame == 0 and near_recoil.z_index == 0 and is_equal_approx(near_recoil.scale.x, BallistaWheelDust.NEAR_PUFF_SCALE) and is_equal_approx(far_recoil.scale.x, BallistaWheelDust.PUFF_SCALE) and near_recoil.sprite_frames == far_recoil.sprite_frames
	var opening := false
	var spent := false
	if near_recoil != null and far_recoil != null:
		attached.follow(walker, walker_body, 1.0 / BallistaWheelDust.RECOIL_FPS)
		opening = near_recoil.frame == 1 and far_recoil.frame == 1 and attached.recoil_spawned_count() == 2
		attached.follow(walker, walker_body, 1.0)
		spent = attached.recoil_count() == 0 and attached.recoil_spawned_count() == 2
	walker.shove_active = false
	attached.follow(walker, walker_body, 0.0)
	walker.shove_active = true
	attached.follow(walker, walker_body, 0.0)
	var second_shot := attached.recoil_spawned_count() == 4 and attached.recoil_count() == 2 and attached.spawned_count() == walks_at_rest
	walker.shove_active = false
	walker_body.cancel_strike()
	walker_body.play(&"walk")
	attached.follow(walker, walker_body, 1.0)
	var rolled_again := attached.spawned_count() == walks_at_rest + 2
	walker_view.play_attack()
	walker.shove_active = true
	walker.shove_direction = Vector2.RIGHT
	attached.follow(walker, walker_body, 0.0)
	var from_a_roll := attached.recoil_spawned_count() == 6 and attached.spawned_count() == walks_at_rest + 2 and attached.puff_count() > 0
	_check(
		"firing recoil throws one dust pair back from the wheels and does not start the walk puffs",
		kicked and opening and spent and second_shot and rolled_again and from_a_roll,
		"recoil %d walk %d" % [attached.recoil_spawned_count(), attached.spawned_count()]
	)
	dust.free()
	var battle = load("res://scenes/battle/battle_view.tscn").instantiate()
	root.add_child(battle)
	battle.begin_trial(&"goblin_field")
	_key(battle, KEY_G)
	var others_hidden: bool = not battle.grid_visible()
	battle.begin_trial(&"ballista_battle")
	var starts_hidden: bool = not battle.grid_visible()
	_key(battle, KEY_G)
	var grid: Node2D = battle.get_node("Stage/BattlefieldGrid")
	var units: Node = battle.get_node("%Units")
	var shown: bool = battle.grid_visible() and grid.z_index == 0 and grid.get_index() < units.get_index() and is_equal_approx(BattlefieldMeasure.PIXELS_PER_TILE, 48.0)
	battle.begin_simulation(BattleSimulation.new(BattleSetup.ARENA))
	_key(battle, KEY_G)
	var isolated: bool = not battle.grid_visible()
	_check(
		"the measurement grid toggles only in the Ballista trial",
		others_hidden and starts_hidden and shown and isolated
	)
	battle.free()
	var shots = load("res://scripts/presentation/ballista_shot_view.gd")
	var layer = shots.new()
	root.add_child(layer)
	layer.projection = BattlefieldProjection.new()
	var first := Projectile.new()
	first.id = 1
	first.origin = Vector2(80.0, 300.0)
	first.aim = Vector2(420.0, 300.0)
	first.position = first.aim
	first.progress = 1.0
	first.launch_height = 94.0
	first.arc_height = 56.0
	first.visual_scale = 0.4
	first.active = false
	layer.launch(first, Vector2.INF)
	layer.resolve(first)
	for _tick in 12:
		layer.present([], 1.0 / 60.0)
	var early_dust: BallistaImpactDust = layer.get_node("ImpactDust")
	var early: bool = layer.dust_count() == 1 and layer.dust_playing(0) and layer.lodged_count() == 1 and early_dust.frame < BallistaImpactDust.FRAME_COUNT - 1 and is_equal_approx(early_dust.scale.x, early_dust.preview_scale)
	var on_last := 0.0
	var grounded := true
	for _tick in 180:
		layer.present([], 1.0 / 60.0)
		if layer.dust_count() == 0:
			break
		var impact_dust: BallistaImpactDust = layer.get_node("ImpactDust")
		if impact_dust.playback_frame() == BallistaImpactDust.FRAME_COUNT:
			on_last += 1.0 / 60.0
			var planted: Vector2 = layer.projection.project(impact_dust.anchor + BallistaImpactDust.VISUAL_DROP, impact_dust.anchor_height) + BallistaImpactDust.anchor_shift(impact_dust.preview_scale)
			if not impact_dust.position.is_equal_approx(planted) or not is_equal_approx(impact_dust.scale.x, impact_dust.preview_scale):
				grounded = false
	var second := Projectile.new()
	second.id = 2
	second.origin = Vector2(80.0, 360.0)
	second.aim = Vector2(640.0, 360.0)
	second.position = second.aim
	second.progress = 1.0
	second.launch_height = 94.0
	second.arc_height = 56.0
	second.visual_scale = 0.4
	second.active = false
	layer.launch(second, Vector2.INF)
	layer.resolve(second)
	var again: bool = layer.dust_count() == 1 and layer.lodged_count() == 2 and layer.remnant_count() == 2
	layer.present([], 3.0)
	var orphans := 0
	for child in layer.get_children():
		if str(child.name) == "ImpactDust" and not child.is_queued_for_deletion():
			orphans += 1
	var stayed: bool = layer.dust_count() == 0 and layer.remnant_count() == 2 and layer.lodged_count() == 2
	var remnant_ground: Vector2 = layer.projection.project(second.position + BallistaImpactDust.VISUAL_DROP, 0.0) + BallistaImpactDust.remnant_shift(0.425)
	var remnant_planted: bool = stayed and layer.remnant_position(1).is_equal_approx(remnant_ground)
	layer.clear()
	var wiped: bool = layer.remnant_count() == 0 and layer.lodged_count() == 0 and layer.dust_count() == 0
	_check(
		"the impact cloud ends with its animation and each impact keeps its own ground debris",
		early and grounded and on_last > 0.0 and on_last < 0.2 and again and orphans == 0 and remnant_planted and wiped,
		"held %.3f" % on_last
	)
	layer.free()


func _test_ballista_presentation() -> void:
	print("--- ballista presentation ---")
	var sheet := load("res://data/presentation/ballista.tres") as UnitPresentation
	var idle := sheet.clip(&"idle")
	var walk := sheet.clip(&"walk")
	var attack := sheet.clip(&"attack")
	var hit := sheet.clip(&"hit")
	var death := sheet.clip(&"death")
	var listed := false
	for unit in _content.get_all(&"units"):
		if unit.id == &"ballista":
			listed = true
	_check(
		"the Ballista presentation is five numbered clips and matches its unit",
		listed and sheet.unit_id == &"ballista" and idle.last_frame == 9 and walk.last_frame == 12 and attack.last_frame == 9 and hit.last_frame == 9 and death.last_frame == 9 and idle.loop and walk.loop and not attack.loop and not hit.loop and not death.loop and is_equal_approx(idle.fps, 8.0) and is_equal_approx(walk.fps, 8.0) and is_equal_approx(attack.fps, 11.0) and is_equal_approx(hit.fps, 14.0) and is_equal_approx(death.fps, 12.0) and attack.release_frame == 5 and attack.contact_frame == 0 and sheet.death_holds_frame and is_equal_approx(sheet.visual_scale, 0.72) and is_equal_approx(sheet.ground_offset, 105.0) and idle.file_prefix == "solace_ballista_idle" and walk.file_prefix == "solace_ballista_walk"
	)
	var data := UnitData.new()
	data.id = &"ballista"
	data.display_name = "Ballista"
	data.max_health = 1
	data.attack = 0
	data.move_speed = 0.0
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var engine := sim.add_unit(data, _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var view := UnitView.new()
	root.add_child(view)
	view.setup(engine)
	view.set_process(false)
	var sprite := view.get_node("UnitSprite") as UnitBattleSprite
	var planted := is_equal_approx(sprite.position.y, -105.0 * 0.72)
	view.play_attack()
	var firing := sprite.animation == &"attack" and sprite.frame == 0 and sprite.presentation.clip(&"attack").release_frame == 5
	sprite.emit_signal("animation_finished")
	view.play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
	var reacting := sprite.animation == &"hit" and sprite.frame == 0
	view.play_death()
	sprite.frame = 8
	sprite.emit_signal("animation_finished")
	view._process(1.0)
	_check(
		"the Ballista plays its numbered frames and holds the wreck",
		sprite.sprite_frames.get_frame_count(&"idle") == 9 and sprite.sprite_frames.get_frame_count(&"walk") == 12 and sprite.sprite_frames.get_frame_count(&"attack") == 8 and sprite.sprite_frames.get_frame_count(&"hit") == 9 and sprite.sprite_frames.get_frame_count(&"death") == 9 and sprite.sprite_frames.get_animation_loop(&"idle") and sprite.sprite_frames.get_animation_loop(&"walk") and not sprite.sprite_frames.get_animation_loop(&"attack") and not sprite.sprite_frames.get_animation_loop(&"hit") and not sprite.sprite_frames.get_animation_loop(&"death") and is_equal_approx(sprite.sprite_frames.get_animation_speed(&"idle"), 8.0) and is_equal_approx(sprite.sprite_frames.get_animation_speed(&"walk"), 8.0) and is_equal_approx(sprite.sprite_frames.get_animation_speed(&"attack"), 11.0) and is_equal_approx(sprite.sprite_frames.get_animation_speed(&"hit"), 14.0) and is_equal_approx(sprite.sprite_frames.get_animation_speed(&"death"), 12.0) and is_equal_approx(sprite.reference_speed(), 32.0) and sprite.sprite_frames.get_frame_texture(&"idle", 0).resource_path.ends_with("solace_ballista_idle_01.png") and sprite.sprite_frames.get_frame_texture(&"walk", 0).resource_path.ends_with("solace_ballista_walk_01.png") and sprite.sprite_frames.get_frame_texture(&"walk", 11).resource_path.ends_with("solace_ballista_walk_12.png") and sprite.sprite_frames.get_frame_texture(&"attack", 3).resource_path.ends_with("solace_ballista_attack_04.png") and sprite.sprite_frames.get_frame_texture(&"attack", 4).resource_path.ends_with("solace_ballista_attack_06.png") and is_equal_approx(sprite.sprite_frames.get_frame_duration(&"attack", 3), 1.0) and is_equal_approx(sprite.sprite_frames.get_frame_duration(&"attack", 4), 2.0) and sprite.presentation.clip(&"attack").skips_frame(5) and not sprite.presentation.clip(&"attack").skips_frame(4) and not sprite.presentation.clip(&"attack").skips_frame(6) and sprite.sprite_frames.get_frame_texture(&"death", 8).resource_path.ends_with("solace_ballista_death_09.png") and planted and firing and reacting and sprite.animation == &"death" and sprite.frame == 8 and is_equal_approx(sprite.scale.x, 0.72) and is_equal_approx(sprite.modulate.a, 1.0),
		"anim %s frame %d" % [sprite.animation, sprite.frame]
	)


func _test_ballista_impact_field() -> void:
	print("--- ballista impact field ---")
	var scene: PackedScene = load("res://scenes/dev/ballista_impact_field.tscn")
	var field: Node = scene.instantiate()
	root.add_child(field)
	field.set_process(false)
	var dust := field.get_node("Stage/ImpactDust") as AnimatedSprite2D
	var camera := field.get_node("Stage/BattlefieldCamera") as Camera2D
	var frames := dust.sprite_frames
	var first := frames.get_frame_texture(&"impact", 0) as AtlasTexture
	var last := frames.get_frame_texture(&"impact", BallistaImpactDust.FRAME_COUNT - 1) as AtlasTexture
	var buildup := frames.get_frame_texture(&"impact", 4) as AtlasTexture
	var mature := frames.get_frame_texture(&"impact", 5) as AtlasTexture
	var breakup := frames.get_frame_texture(&"impact", BallistaImpactDust.BREAKUP_AT) as AtlasTexture
	var menu := FileAccess.get_file_as_string("res://scenes/main_menu/main_menu.tscn")
	var game := FileAccess.get_file_as_string("res://scenes/game/game.tscn")
	_check(
		"the impact preview skips the repeated cloud and keeps the final debris",
		frames.get_frame_count(&"impact") == BallistaImpactDust.FRAME_COUNT and BallistaImpactDust.FRAME_COUNT == 15 and BallistaImpactDust.PLAYBACK_CELLS.size() == BallistaImpactDust.FRAME_COUNT and not frames.get_animation_loop(&"impact") and is_equal_approx(frames.get_animation_speed(&"impact"), 18.0) and first.region == Rect2(256, 0, 256, 256) and buildup.region == Rect2(0, 256, 256, 256) and mature.region == Rect2(0, 512, 256, 256) and breakup.region == Rect2(256, 768, 256, 256) and last.region == Rect2(768, 1024, 256, 256) and field.playback_frame() == 0 and is_equal_approx(field.preview_scale, 1.0) and field.anchor == Vector2(640, 400) and is_equal_approx(field.anchor_shift(1.0).y, -98.0) and is_zero_approx(field.anchor_shift(1.0).x) and not menu.contains("ballista_impact") and not game.contains("ballista_impact")
	)
	_key(field, KEY_SPACE)
	var followed := true
	for step in BallistaImpactDust.FRAME_COUNT - 1:
		if field.playback_frame() != step + 1:
			followed = false
		field.advance(1.0 / BallistaImpactDust.PLAYBACK_FPS)
	var finished: bool = field.playback_frame() == BallistaImpactDust.FRAME_COUNT and dust.visible and field.playing()
	field.advance(0.5 / BallistaImpactDust.PLAYBACK_FPS)
	var held: bool = field.playback_frame() == BallistaImpactDust.FRAME_COUNT and dust.visible and field.playing() and is_equal_approx(dust.scale.x, field.preview_scale) and dust.position.is_equal_approx(field.projection.project(field.anchor + BallistaImpactDust.VISUAL_DROP) + BallistaImpactDust.anchor_shift(field.preview_scale))
	field.advance(1.0 / BallistaImpactDust.PLAYBACK_FPS)
	var cleared: bool = field.playback_frame() == 0 and not dust.visible and not field.playing() and is_equal_approx(field.playback_progress(), 1.0)
	_key(field, KEY_SPACE)
	var replayed: bool = field.playback_frame() == 1 and dust.visible and is_equal_approx(field.playback_progress(), 0.0)
	_check(
		"space plays the shortened impact, ends with the clip, and replays",
		followed and finished and held and cleared and replayed
	)
	for _step in 5:
		_key(field, KEY_MINUS)
	var reduced: Vector2 = field.projection.project(field.anchor + BallistaImpactDust.VISUAL_DROP) + field.anchor_shift(0.5)
	var scaled := is_equal_approx(field.preview_scale, 0.5) and is_equal_approx(dust.scale.x, 0.5) and dust.position.is_equal_approx(reduced)
	_key(field, KEY_RIGHT)
	_key(field, KEY_DOWN)
	var moved_anchor: bool = field.anchor.is_equal_approx(Vector2(640.0 + BattlefieldMeasure.PIXELS_PER_TILE, 400.0 + BattlefieldMeasure.PIXELS_PER_TILE))
	var planted: Vector2 = field.projection.project(field.anchor + BallistaImpactDust.VISUAL_DROP) + field.anchor_shift(field.preview_scale)
	var tracked := dust.position.is_equal_approx(planted) and camera.position.is_equal_approx(field.projection.project(field.anchor)) and is_equal_approx(camera.zoom.x, 1.0)
	_key(field, KEY_R)
	var restored: bool = field.playback_frame() == 0 and not dust.visible and is_equal_approx(field.preview_scale, 1.0) and field.anchor == Vector2(640, 400) and is_equal_approx(field.playback_progress(), 0.0)
	_check(
		"scale, anchor, and reset keep the source point on the marker",
		scaled and moved_anchor and tracked and restored
	)
	field.free()


func _test_ballista_projectile_field() -> void:
	print("--- ballista projectile field ---")
	var footman := _unit(&"footman")
	var foot_attack := footman.attack_range
	var foot_health := footman.max_health
	var sludge := load("res://data/projectiles/sludge.tres") as ProjectileProfile
	var sludge_damage := sludge.impact_damage
	var scene: PackedScene = load("res://scenes/dev/ballista_projectile_field.tscn")
	var field: Node = scene.instantiate()
	root.add_child(field)
	field.set_process(false)
	var bolt := field.get_node("Stage/BallistaBolt") as BallistaBolt
	var sprite := bolt.get_node("BoltSprite") as Sprite2D
	var menu := FileAccess.get_file_as_string("res://scenes/main_menu/main_menu.tscn")
	var game := FileAccess.get_file_as_string("res://scenes/game/game.tscn")
	_check(
		"the bolt texture loads at native scale and stays off the menus",
		sprite.texture != null and sprite.texture.get_width() == 256 and sprite.texture.get_height() == 256 and sprite.texture.resource_path.ends_with("solace_ballista_bolt.png") and sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and is_equal_approx(field.projectile_scale, BallistaBolt.DEFAULT_SCALE) and is_equal_approx(field.flight_speed, 720.0) and is_equal_approx(bolt.visual_scale, BallistaBolt.DEFAULT_SCALE) and is_equal_approx(BallistaBolt.VISIBLE_HALF_LENGTH, 121.0) and not bolt.visible and not menu.contains("ballista_projectile") and not game.contains("ballista_projectile")
	)
	var body := field.get_node("Stage/BallistaView/UnitSprite") as UnitBattleSprite
	_key(field, KEY_SPACE)
	body.frame = 3
	field.poll_release()
	var waiting: bool = body.animation == &"attack" and body.is_striking() and not field.in_flight()
	body.frame = 4
	field.poll_release()
	var started: Vector2 = field.bolt_position()
	var tail: Vector2 = bolt.position - Vector2(cos(bolt.rotation), sin(bolt.rotation)) * BallistaBolt.VISIBLE_HALF_LENGTH * bolt.visual_scale
	var muzzle_visual: float = field.projection.project(started, field.flight_height()).y
	var shown: bool = body.sprite_frames.get_frame_count(&"attack") == 8 and body.sprite_frames.get_frame_texture(&"attack", 3).resource_path.ends_with("solace_ballista_attack_04.png") and body.sprite_frames.get_frame_texture(&"attack", 4).resource_path.ends_with("solace_ballista_attack_06.png") and is_equal_approx(body.sprite_frames.get_frame_duration(&"attack", 4), 2.0)
	var level: bool = waiting and shown and bolt.rotation < -0.05 and is_equal_approx(bolt.position.y, muzzle_visual) and tail.distance_to(field.muzzle_view()) < 1.0 and field.in_flight() and started.x > field._ballista.position.x and is_equal_approx(started.y, field._ballista.position.y) and is_equal_approx(field.arc_height, 56.0)
	var held_at: Vector2 = field.bolt_position()
	_key(field, KEY_SPACE)
	var blocked: bool = body.is_striking() and field.bolt_position().is_equal_approx(held_at)
	field.advance_projectile(0.25)
	var moved: Vector2 = field.bolt_position()
	var climbed: float = field.projection.project(moved, field.flight_height()).y - bolt.position.y
	var climb_span: float = field.flight_span()
	var climb_progress := 180.0 / climb_span
	var start_height: float = field.flight_height()
	var end_height: float = field.center_end_height()
	var expected_climb: float = BallistaBolt.arc_lift(climb_progress, 56.0) + (end_height - start_height) * climb_progress
	var stepped := moved.x > started.x and is_equal_approx(moved.y, started.y) and is_equal_approx(moved.x - started.x, 180.0) and is_equal_approx(field.distance_travelled(), 180.0) and bolt.rotation < 0.0 and is_equal_approx(climbed, expected_climb)
	_key(field, KEY_RIGHT)
	field.advance_projectile(0.1)
	var quicker: Vector2 = field.bolt_position()
	var sped := is_equal_approx(field.flight_speed, 760.0) and is_equal_approx(quicker.x - moved.x, 76.0)
	var remain: float = field.target_distance - field.distance_travelled()
	field.advance_projectile(remain / field.flight_speed + 0.01)
	var impact_at: Vector2 = field.projection.project(field.target_point(), field.impact_height())
	var span_now: float = field.flight_span()
	var arc_now: float = field.arc_height
	var arrival: float = BallistaBolt.arrival_tangent(span_now, arc_now, field.flight_height(), field.center_end_height())
	var flying_entry: Vector2 = bolt.position + BallistaBolt.world_offset(bolt.rotation, bolt.visual_scale, BallistaBolt.ENTRY_LOCAL)
	var landed: bool = field.has_arrived() and not field.in_flight() and is_equal_approx(field.bolt_position().y, field._ballista.position.y) and flying_entry.distance_to(impact_at) < 1.0 and is_equal_approx(bolt.rotation, arrival) and bolt.rotation > 0.05
	var buried_at: Vector2 = field.embedded_position(0)
	var buried_angle: float = field.embedded_rotation(0)
	var buried_scale: float = field.embedded_scale(0)
	var buried_entry: Vector2 = buried_at + BallistaBolt.world_offset(buried_angle, buried_scale, BallistaBolt.ENTRY_LOCAL)
	var lodged: bool = field.embedded_count() == 1 and field.impact_playing() and field.embedded_visible(0) and field.embedded_clipped(0) and is_equal_approx(buried_scale, BallistaBolt.DEFAULT_SCALE) and is_equal_approx(buried_angle, bolt.rotation) and buried_at.is_equal_approx(bolt.position) and buried_entry.distance_to(impact_at) < 1.0 and is_equal_approx(field.impact_scale(), 0.5) and field.impact_position(0).is_equal_approx(field.projection.project(field.target_point() + BallistaImpactDust.VISUAL_DROP, field.impact_height()) + BallistaImpactDust.anchor_shift(0.5)) and is_equal_approx(field.impact_height(), 24.0)
	field.advance_impacts(BallistaImpactDust.FRAME_COUNT / BallistaImpactDust.PLAYBACK_FPS + 0.02)
	var settled: bool = lodged and field.embedded_count() == 1 and field.embedded_visible(0) and not field.impact_playing()
	body.frame = body.sprite_frames.get_frame_count(&"attack") - 1
	body.emit_signal("animation_finished")
	var rested: bool = body.animation == &"idle" and not body.is_striking()
	_key(field, KEY_SPACE)
	var rearmed: bool = body.animation == &"attack" and not field.in_flight()
	body.frame = 4
	field.poll_release()
	var again: bool = rested and rearmed and field.in_flight() and is_equal_approx(field.distance_travelled(), 0.0) and field.bolt_position().is_equal_approx(field.launch_origin()) and field.embedded_count() == 1
	var kept_at: Vector2 = field.embedded_position(0)
	field.advance_projectile(field.target_distance / field.flight_speed + 0.05)
	var paired: bool = field.embedded_count() == 2 and field.embedded_position(0).is_equal_approx(kept_at) and field.embedded_visible(0) and field.embedded_visible(1) and field.impact_playing()
	_key(field, KEY_MINUS)
	_key(field, KEY_UP)
	_key(field, KEY_R)
	var restored: bool = is_equal_approx(field.projectile_scale, BallistaBolt.DEFAULT_SCALE) and is_equal_approx(field.flight_speed, 720.0) and is_equal_approx(field.arc_height, 56.0) and is_equal_approx(field.target_distance, 640.0) and not bolt.visible and not field.in_flight() and not field.has_arrived() and field.embedded_count() == 0 and not field.impact_playing()
	var soldier: BattleUnit = field._ballista
	_check(
		"launch, speed, arrival, replay, and reset stay on the logical line",
		level and blocked and stepped and sped and landed and settled and again and paired and restored and is_equal_approx(sprite.scale.x, BallistaBolt.DEFAULT_SCALE) and is_equal_approx(BallistaBolt.DEFAULT_SCALE, 0.4)
	)
	var ground := BattlefieldProjection.new()
	var angled := BallistaBolt.new()
	root.add_child(angled)
	angled.launch(Vector2.ZERO, Vector2(80.0, 40.0), 200.0, 1.0, 0.0, ground, 0.0)
	var visual: Vector2 = ground.project(Vector2(80.0, 40.0)) - ground.project(Vector2.ZERO)
	var aimed: bool = is_equal_approx(angled.rotation, visual.angle()) and angled.get_node("BoltSprite").texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
	angled.free()
	_check(
		"the bolt turns along the projected flight and does not touch combat",
		aimed and soldier.attack == 0 and soldier.health == 1 and is_equal_approx(soldier.move_speed, 0.0) and field._simulation.projectiles.is_empty() and is_zero_approx(field._simulation.elapsed) and is_equal_approx(footman.attack_range, foot_attack) and footman.max_health == foot_health and is_equal_approx(foot_attack, 18.0) and sludge.impact_damage == sludge_damage and sludge.impact_damage == 6
	)
	field.free()


func _canvas_layer(node: Node) -> int:
	if not node is CanvasItem:
		return -99
	var layer := (node as CanvasItem).z_index
	var cursor: Node = node
	while cursor is CanvasItem and (cursor as CanvasItem).z_as_relative:
		cursor = cursor.get_parent()
		if not cursor is CanvasItem:
			break
		layer += (cursor as CanvasItem).z_index
	return layer


func _key(host: Node, code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.physical_keycode = code
	if code == KEY_MINUS:
		event.unicode = 45
	host._unhandled_input(event)


func _test_knight_presentation() -> void:
	print("--- knight presentation ---")
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var footman := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 300.0))
	var knight := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(280.0, 300.0))
	var enemy := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(820.0, 300.0))
	var foot_view := UnitView.new()
	var knight_view := UnitView.new()
	var enemy_view := UnitView.new()
	root.add_child(foot_view)
	root.add_child(knight_view)
	root.add_child(enemy_view)
	foot_view.setup(footman)
	knight_view.setup(knight)
	enemy_view.setup(enemy)
	foot_view.set_process(false)
	knight_view.set_process(false)
	enemy_view.set_process(false)
	var sprite := knight_view.get_node_or_null("UnitSprite") as UnitBattleSprite
	var enemy_sprite := enemy_view.get_node_or_null("UnitSprite") as UnitBattleSprite
	var idle_path := ""
	var held_path := ""
	var walk_start := ""
	var walk_end := ""
	if sprite != null:
		idle_path = sprite.sprite_frames.get_frame_texture(&"idle_intro", 0).resource_path
		held_path = sprite.sprite_frames.get_frame_texture(&"idle", 0).resource_path
		walk_start = sprite.sprite_frames.get_frame_texture(&"walk", 0).resource_path
		walk_end = sprite.sprite_frames.get_frame_texture(&"walk", 7).resource_path
	var planted := sprite != null and is_equal_approx(sprite.position.y, -sprite.presentation.ground_offset * sprite.presentation.visual_scale)
	_check(
		"only a configured unit replaces the placeholder, and both Knight teams share the frames",
		foot_view.get_node_or_null("UnitSprite") == null and foot_view.get_node_or_null("DamageFloater") != null and foot_view.get_child_count() == 1 and sprite != null and enemy_sprite != null and sprite.animation == &"idle_intro" and sprite.sprite_frames.get_frame_count(&"idle_intro") == 3 and not sprite.sprite_frames.get_animation_loop(&"idle_intro") and sprite.sprite_frames.get_frame_count(&"idle") == 6 and sprite.sprite_frames.get_animation_loop(&"idle") and sprite.presentation.clip(&"idle").loop_from_frame == 4 and sprite.presentation.clip(&"walk").loop_from_frame == 0 and sprite.sprite_frames.get_frame_count(&"walk") == 8 and sprite.sprite_frames.get_frame_count(&"attack") == 9 and sprite.sprite_frames.get_frame_count(&"hit") == 9 and sprite.sprite_frames.get_frame_count(&"death") == 9 and not sprite.sprite_frames.has_animation(&"walk_intro") and idle_path.ends_with("solace_knight_idle_01.png") and held_path.ends_with("solace_knight_idle_04.png") and walk_start.ends_with("walk_02.png") and walk_end.ends_with("walk_09.png") and not sprite.flip_h and enemy_sprite.flip_h and planted and is_equal_approx(sprite.scale.x, 0.5) and is_equal_approx(sprite.presentation.ground_offset, 124.0) and sprite.presentation.hit_uses_animation and sprite.presentation.death_holds_frame
	)
	_check(
		"the Knight view stays on the projected logical position",
		knight_view.position.distance_to(knight_view.projection.project(knight.position)) <= 0.01
	)
	var health_before := knight.health
	var cooldown_before := knight.cooldown_remaining
	knight_view.play_attack()
	knight.position += Vector2(6.0, 0.0)
	sprite.sync(knight, 0.1)
	_check(
		"the swing plays without changing health or the attack cooldown",
		sprite.animation == &"attack" and knight.health == health_before and is_equal_approx(knight.cooldown_remaining, cooldown_before)
	)
	sprite.sync(knight, 0.1)
	sprite.emit_signal("animation_finished")
	sprite.play(&"walk")
	sprite.frame = 4
	knight.position += Vector2(6.0, 0.0)
	sprite.sync(knight, 0.1)
	var half_scale := sprite.speed_scale
	var phase := sprite.frame
	knight.position += Vector2(12.0, 0.0)
	sprite.sync(knight, 0.1)
	var reference := sprite.reference_speed()
	_check(
		"walk speed follows distance travelled and keeps the current frame",
		sprite.animation == &"walk" and sprite.frame == phase and is_equal_approx(half_scale, 60.0 / reference) and is_equal_approx(sprite.speed_scale, 120.0 / reference)
	)
	sprite.sync(knight, 0.1)
	knight.facing = Vector2.LEFT
	sprite.sync(knight, 0.1)
	var facing_left: bool = sprite.flip_h and sprite.animation == &"idle_intro"
	knight.facing = Vector2.RIGHT
	sprite.sync(knight, 0.1)
	_check("a Knight stands idle when it stops and faces the way it is looking", facing_left and not sprite.flip_h and sprite.animation == &"idle_intro")
	knight.facing = Vector2.LEFT
	knight.position += Vector2(-4.8, 0.0)
	sprite.sync(knight, 0.1)
	_check("a Knight walking the way he faces keeps the forward cycle", sprite.animation == &"walk" and sprite.flip_h and is_equal_approx(sprite.speed_scale, 48.0 / (56.0 * 9.0 / 8.0)))
	knight.facing = Vector2.RIGHT
	sprite.sync(knight, 0.1)
	_check("the Knight walk cycle still matches its stride and frame rate", is_equal_approx(reference, 56.0 * 9.0 / 8.0) and is_equal_approx(sprite.presentation.stride_length, 56.0) and sprite.animation == &"idle_intro")
	var intro_frame := sprite.frame
	sprite.sync(knight, 0.1)
	_check("staying in the Knight idle intro does not restart the shield raise", sprite.animation == &"idle_intro" and sprite.frame == intro_frame)
	sprite.emit_signal("animation_finished")
	_check("the Knight idle intro continues into the held shield loop", sprite.animation == &"idle" and sprite.frame == 0)
	sprite.frame = 2
	sprite.sync(knight, 0.1)
	_check("staying in the Knight idle loop does not replay the shield raise", sprite.animation == &"idle" and sprite.frame == 2)
	knight.position += Vector2(20.0, 0.0)
	sprite.sync(knight, 0.1)
	sprite.sync(knight, 0.1)
	_check("returning to idle plays the Knight shield raise again", sprite.animation == &"idle_intro")
	var knight_radius := knight.radius
	var knight_position := knight.position
	sprite.presentation.visual_scale = 1.25
	sprite.apply_body(1.0, false, -1.0)
	_check(
		"changing the Knight visual scale keeps the feet planted and does not change the collision footprint",
		is_equal_approx(sprite.position.y, -124.0 * 1.25) and is_equal_approx(sprite.scale.x, 1.25) and knight.position == knight_position and is_equal_approx(knight.radius, knight_radius) and is_equal_approx(enemy_sprite.presentation.visual_scale, 0.5)
	)
	sprite.presentation.visual_scale = 0.5
	sprite.apply_body(1.0, false, -1.0)
	var attack_clip: UnitClip = sprite.presentation.clip(&"attack")
	knight_view.set_process(true)
	knight_view.play_attack()
	knight_view.begin_melee_lunge(enemy.position, enemy.radius)
	knight_view.set_recoil_direction(Vector2.RIGHT)
	knight_view.play_hit(10)
	var ordinary_hit := sprite.animation != &"hit" and is_equal_approx(knight_view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	knight_view.play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
	var hit_instead := sprite.animation == &"hit" and knight_view.jolt_offset() == Vector2.ZERO and sprite.melee_lunge_offset().length() < 0.01
	knight_view.play_death()
	sprite.emit_signal("animation_finished")
	await process_frame
	var held_death := sprite.animation == &"death" and knight_view.visible and is_equal_approx(sprite.scale.x, 0.5) and is_equal_approx(sprite.modulate.a, 1.0) and sprite.melee_lunge_offset().length() < 0.01
	knight_view.set_process(false)
	_check(
		"an ordinary Knight hit jolts, a significant hit plays the clip, and death holds full size",
		ordinary_hit and hit_instead and held_death and attack_clip != null and attack_clip.contact_frame == 5 and is_equal_approx(attack_clip.fps, 11.0) and not attack_clip.loop
	)
	var bug := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(360.0, 300.0))
	var bug_view := UnitView.new()
	root.add_child(bug_view)
	bug_view.setup(bug)
	bug_view.set_process(false)
	var bug_sprite := bug_view.get_node_or_null("UnitSprite") as UnitBattleSprite
	var bug_idle := ""
	var bug_walk := ""
	if bug_sprite != null:
		bug_idle = bug_sprite.sprite_frames.get_frame_texture(&"idle", 0).resource_path
		bug_walk = bug_sprite.sprite_frames.get_frame_texture(&"walk", 0).resource_path
	var bug_planted := bug_sprite != null and is_equal_approx(bug_sprite.position.y, -107.0 * 0.36)
	_check(
		"Slimebug loads its own clips without borrowing the Knight frames",
		bug_sprite != null and bug_sprite.sprite_frames != sprite.sprite_frames and not bug_sprite.sprite_frames.has_animation(&"idle_intro") and bug_sprite.sprite_frames.get_frame_count(&"idle") == 9 and bug_sprite.sprite_frames.get_frame_count(&"walk") == 9 and bug_sprite.sprite_frames.get_frame_count(&"attack") == 13 and bug_sprite.sprite_frames.get_frame_count(&"hit") == 13 and bug_sprite.sprite_frames.get_frame_count(&"death") == 13 and bug_idle.ends_with("slimebug_idle_01.png") and bug_walk.ends_with("slimebug_walk_01.png") and bug_planted and is_equal_approx(bug_sprite.presentation.visual_scale, 0.36) and is_equal_approx(bug_sprite.presentation.ground_offset, 107.0) and is_equal_approx(bug_sprite.presentation.shadow_width, 120.0) and is_equal_approx(bug_sprite.presentation.shadow_height, 36.0) and is_equal_approx(bug_sprite.presentation.shadow_offset.x, -6.0) and is_equal_approx(bug_sprite.presentation.shadow_offset.y, 3.0) and bug_sprite.presentation.shadow_texture == null and is_equal_approx(bug_sprite.reference_speed(), 30.0)
	)
	var bug_radius := bug.radius
	var bug_position := bug.position
	bug_sprite.presentation.visual_scale = 0.8
	bug_sprite.apply_body(1.0, false, -1.0)
	_check(
		"changing the Slimebug visual scale keeps its feet planted and leaves the gameplay radius alone",
		is_equal_approx(bug_sprite.position.y, -107.0 * 0.8) and bug.position == bug_position and is_equal_approx(bug.radius, bug_radius) and is_equal_approx(bug_sprite.scale.x, 0.8)
	)
	bug_sprite.presentation.visual_scale = 0.36
	bug_sprite.apply_body(1.0, false, -1.0)
	bug_sprite.sync(bug, 0.1)
	bug.position += Vector2(3.0, 0.0)
	bug_sprite.sync(bug, 0.1)
	var bug_scale := bug_sprite.speed_scale
	var bug_frame := bug_sprite.frame
	bug.position += Vector2(6.0, 0.0)
	bug_sprite.sync(bug, 0.1)
	_check(
		"Slimebug walk speed follows distance travelled and keeps the current frame",
		bug_sprite.animation == &"walk" and bug_sprite.frame == bug_frame and is_equal_approx(bug_scale, 30.0 / 30.0) and is_equal_approx(bug_sprite.speed_scale, 60.0 / 30.0)
	)
	bug.position += Vector2(-3.0, 0.0)
	bug_sprite.sync(bug, 0.1)
	_check("a Slimebug stepping back against its facing plays the walk cycle in reverse", bug_sprite.animation == &"walk" and is_equal_approx(bug_sprite.speed_scale, -1.0) and is_equal_approx(bug.radius, bug_radius))
	bug_view.play_attack()
	bug.position += Vector2(20.0, 0.0)
	bug_sprite.sync(bug, 0.1)
	_check("a Slimebug attack is not replaced by walking", bug_sprite.animation == &"attack")
	bug_sprite.emit_signal("animation_finished")
	_check("a finished Slimebug attack returns to locomotion", bug_sprite.animation == &"walk")
	bug_view.play_hit(4)
	_check("a Slimebug hit jolts without replacing the walk", bug_sprite.animation == &"walk" and bug_sprite.material == null and bug.health == bug.max_health)
	bug_view.play_attack()
	_check("an attack still plays after a hit", bug_sprite.animation == &"attack")
	bug_view.play_hit(4)
	_check("a hit does not interrupt the attack", bug_sprite.animation == &"attack")
	bug_view.play_death()
	bug_sprite.apply_body(0.4, false, 1.0)
	_check("death plays the Slimebug death clip and drops the view behind the living", bug_sprite.animation == &"death" and bug_view.z_index == UnitView.Z_DEAD and bug.alive and is_equal_approx(bug_sprite.scale.x, 0.36))
	knight_view.play_death()
	sprite.apply_body(0.4, false, 1.0)
	_check("a Knight death clip does not shrink the body", is_equal_approx(sprite.scale.x, 0.5) and sprite.animation == &"death")
	var bare := UnitBattleSprite.new()
	root.add_child(bare)
	bare.presentation = sprite.presentation
	var bare_frames := sprite.sprite_frames.duplicate() as SpriteFrames
	bare_frames.remove_animation(&"death")
	bare.sprite_frames = bare_frames
	bare.play_death()
	bare.apply_body(0.4, false, 1.0)
	_check("a sprite without a death clip still shrinks as it fades", is_equal_approx(bare.scale.x, 0.5 * 0.6))
	bare.queue_free()
	bug_sprite.emit_signal("animation_finished")
	_check("a finished death clip does not resume walking", bug_sprite.animation == &"death")
	var field_army := ArmyState.new()
	field_army.adopt(&"knight")
	field_army.set_owned(&"knight", 1)
	field_army.set_owned(&"slimebug", 4)
	var field_plan := BattlePreparation.new()
	field_plan.place(&"knight", Vector2(280.0, 360.0), &"line")
	field_plan.place(&"slimebug", Vector2(280.0, 460.0), &"line")
	var field := BattleSetup.create_battle(_content, field_army, field_plan, &"goblin", 5)
	var field_scene: PackedScene = load("res://scenes/battle/unit_view.tscn")
	var field_views: Array[UnitView] = []
	var slime_views: Array[UnitView] = []
	var field_knight: UnitView = null
	var radii_before: Array[float] = []
	for unit in field.units:
		radii_before.append(unit.radius)
		var field_view: UnitView = field_scene.instantiate()
		root.add_child(field_view)
		field_view.setup(unit, BattlefieldProjection.new())
		field_view.set_process(false)
		field_views.append(field_view)
		if unit.data.id == &"slimebug":
			slime_views.append(field_view)
		elif unit.data.id == &"knight":
			field_knight = field_view
	var feet_ok := true
	var scales_ok := true
	for index in field.units.size():
		var field_unit: BattleUnit = field.units[index]
		if field_unit.data.id != &"slimebug":
			continue
		var field_view := field_views[index]
		var field_sprite := field_view.get_node_or_null("UnitSprite") as UnitBattleSprite
		if field_sprite == null or not is_equal_approx(field_sprite.presentation.visual_scale, 0.36) or not is_equal_approx(field_sprite.position.y, -107.0 * 0.36) or field_view.position.distance_to(field_view.projection.project(field_unit.position)) > 0.01:
			feet_ok = false
			scales_ok = false
	if slime_views.size() >= 2:
		slime_views[0].play_attack()
		var walker := slime_views[1].get_node("UnitSprite") as UnitBattleSprite
		var walker_unit := field.units[field_views.find(slime_views[1])]
		walker.sync(walker_unit, 0.1)
		walker_unit.position += Vector2(-4.0, 0.0)
		walker.sync(walker_unit, 0.1)
	for _step in 30:
		field.tick()
	var radii_same := true
	for index in field.units.size():
		if not is_equal_approx(field.units[index].radius, radii_before[index]):
			radii_same = false
	var attacker_still := slime_views.size() >= 2 and (slime_views[0].get_node("UnitSprite") as UnitBattleSprite).animation == &"attack"
	var walker_moving := slime_views.size() >= 2 and (slime_views[1].get_node("UnitSprite") as UnitBattleSprite).animation == &"walk"
	var knight_scale_ok := field_knight != null and is_equal_approx((field_knight.get_node("UnitSprite") as UnitBattleSprite).presentation.visual_scale, 0.5)
	_check(
		"a goblin battle shows several Slimebugs beside a Knight without changing collision",
		field.units.size() == 10 and slime_views.size() == 9 and feet_ok and scales_ok and radii_same and attacker_still and walker_moving and knight_scale_ok
	)
	for field_view in field_views:
		field_view.queue_free()
	bug_view.queue_free()
	foot_view.queue_free()
	knight_view.queue_free()
	enemy_view.queue_free()


func _test_warden_presentation() -> void:
	print("--- warden presentation ---")
	var sheet := UnitBattleSprite.presentation_for(&"warden")
	var idle: UnitClip = sheet.clip(&"idle") if sheet != null else null
	var trot: UnitClip = sheet.clip(&"walk") if sheet != null else null
	var gallop: UnitClip = sheet.clip(&"gallop") if sheet != null else null
	var attack: UnitClip = sheet.clip(&"attack") if sheet != null else null
	var charge_run: UnitClip = sheet.clip(&"charge_run") if sheet != null else null
	var charge: UnitClip = sheet.clip(&"charge") if sheet != null else null
	var hit: UnitClip = sheet.clip(&"hit") if sheet != null else null
	var death: UnitClip = sheet.clip(&"death") if sheet != null else null
	var data := _unit(&"warden")
	_check(
		"the Warden presentation plays idle, trot, gallop, lance, hit and a one-shot fall",
		sheet != null and data.max_health == 140 and data.attack == 9 and data.defense == 8 and is_equal_approx(data.move_speed, 56.0) and is_equal_approx(data.attack_range, 36.0) and is_equal_approx(data.attack_speed, 0.8) and data.ability_ids == [&"brace"] and idle != null and idle.file_prefix == "solace_warden_idle" and idle.last_frame == 9 and is_equal_approx(idle.fps, 8.0) and idle.loop and trot != null and trot.folder == "trot" and trot.file_prefix == "warden_trot_original" and trot.last_frame == 12 and is_equal_approx(trot.fps, 15.0) and trot.loop and is_equal_approx(trot.stride_length, 79.6) and trot.sheet_columns == 5 and trot.sheet_frame_size == 256 and trot.sheet_path.ends_with("warden_trot_original.png") and gallop != null and gallop.folder == "gallop" and gallop.last_frame == 8 and is_equal_approx(gallop.fps, 12.0) and gallop.loop and is_equal_approx(gallop.stride_length, 60.0) and attack != null and attack.file_prefix == "warden_attack_original" and attack.contact_frame == 16 and attack.first_frame == 1 and attack.last_frame == 21 and attack.sheet_columns == 5 and attack.sheet_frame_size == 256 and attack.sheet_path.ends_with("warden_attack_original.png") and is_equal_approx(attack.fps, 15.0) and not attack.loop and charge_run != null and charge_run.file_prefix == "warden_charge_original" and charge_run.first_frame == 1 and charge_run.last_frame == 12 and charge_run.loop_from_frame == 7 and charge_run.loop and charge_run.sheet_columns == 5 and charge_run.sheet_path.ends_with("warden_charge_original.png") and is_equal_approx(charge_run.stride_length, 45.0) and is_equal_approx(charge_run.fps, 12.0) and is_equal_approx(sheet.charge_acquire_distance, 800.0) and is_equal_approx(UnitBattleSprite.charge_acquire_distance_for(&"warden"), 800.0) and charge != null and charge.folder == "charge_strike" and charge.file_prefix == "solace_warden_charge_strike" and charge.contact_frame == 7 and charge.last_frame == 9 and is_equal_approx(charge.fps, 12.0) and not charge.loop and charge.sheet_columns == 0 and hit != null and hit.file_prefix == "solace_warden_hit" and hit.last_frame == 9 and is_equal_approx(hit.fps, 14.0) and not hit.loop and death != null and death.folder == "death" and death.file_prefix == "solace_warden_death" and death.first_frame == 1 and death.last_frame == 9 and is_equal_approx(death.fps, 10.0) and not death.loop and sheet.death_holds_frame and is_equal_approx(sheet.visual_scale, 0.62) and is_equal_approx(sheet.ground_offset, 124.0) and is_equal_approx(UnitBattleSprite.attack_contact_seconds(&"warden"), 15.0 / 15.0) and is_equal_approx(UnitBattleSprite.attack_clip_seconds(&"warden"), 21.0 / 15.0) and is_equal_approx(sheet.charge_speed, 300.0) and is_equal_approx(sheet.charge_launch_speed, 240.0) and is_equal_approx(UnitBattleSprite.charge_speed_for(&"warden"), 300.0) and is_equal_approx(UnitBattleSprite.charge_launch_speed_for(&"warden"), 240.0) and is_equal_approx(sheet.charge_animation_fps, 14.0) and is_equal_approx(sheet.charge_impact_animation_fps, 20.0) and is_equal_approx(UnitBattleSprite.clip_contact_frames(&"warden", &"charge"), 6.0) and is_equal_approx(UnitBattleSprite.clip_contact_seconds(&"warden", &"charge"), 6.0 / 14.0) and is_equal_approx(UnitBattleSprite.clip_seconds(&"warden", &"charge"), 9.0 / 12.0)
	)
	var shown := BattleSimulation.new(BattleSetup.ARENA)
	var rider := shown.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	var view := UnitView.new()
	root.add_child(view)
	view.setup(rider)
	view.set_process(false)
	var sprite := view.get_node("UnitSprite") as UnitBattleSprite
	var planted := is_equal_approx(sprite.position.y, -124.0 * 0.62)
	var idle_path := sprite.sprite_frames.get_frame_texture(&"idle", 0).resource_path
	var trot_sheet := sprite.sprite_frames.get_frame_texture(&"walk", 0) as AtlasTexture
	var trot_loop := sprite.sprite_frames.get_frame_texture(&"walk", 11) as AtlasTexture
	var gallop_path := sprite.sprite_frames.get_frame_texture(&"gallop", 7).resource_path
	var thrust_sheet := sprite.sprite_frames.get_frame_texture(&"attack", 0) as AtlasTexture
	var thrust_contact := sprite.sprite_frames.get_frame_texture(&"attack", 15) as AtlasTexture
	var charge_path := sprite.sprite_frames.get_frame_texture(&"charge", 6).resource_path
	sprite.sync(rider, 0.1)
	rider.position += Vector2(5.6, 0.0)
	sprite.sync(rider, 0.1)
	var trot_ref := 79.6 * 15.0 / 12.0
	var catalog_trot := sprite.animation == &"walk" and is_equal_approx(sprite.speed_scale, 56.0 / trot_ref)
	rider.position += Vector2(8.0, 0.0)
	sprite.sync(rider, 0.1)
	var fast_trot := sprite.animation == &"walk" and is_equal_approx(sprite.speed_scale, 80.0 / trot_ref)
	rider.position += Vector2(4.0, 0.0)
	sprite.sync(rider, 0.1)
	var slow_trot := sprite.animation == &"walk" and is_equal_approx(sprite.speed_scale, 40.0 / trot_ref)
	rider.charge_moving = true
	rider.position += Vector2(9.0, 0.0)
	sprite.sync(rider, 0.1)
	var run_intro := sprite.sprite_frames.get_frame_texture(&"charge_run_intro", 0) as AtlasTexture
	var run_loop := sprite.sprite_frames.get_frame_texture(&"charge_run", 0) as AtlasTexture
	var charging_gait := sprite.animation == &"charge_run_intro" and sprite.frame == 0 and sprite.animation != &"walk" and sprite.animation != &"gallop" and is_equal_approx(sprite.speed_scale, 14.0 / 12.0) and sprite.sprite_frames.get_frame_count(&"charge_run_intro") == 6 and not sprite.sprite_frames.get_animation_loop(&"charge_run_intro") and sprite.sprite_frames.get_frame_count(&"charge_run") == 6 and sprite.sprite_frames.get_animation_loop(&"charge_run") and run_intro != null and run_intro.region.position == Vector2.ZERO and run_loop != null and run_loop.region.position == Vector2(256, 256)
	sprite.emit_signal("animation_finished")
	var charging_loop := sprite.animation == &"charge_run" and sprite.frame == 0
	rider.position += Vector2(9.0, 0.0)
	sprite.sync(rider, 0.1)
	var loop_holds := sprite.animation == &"charge_run"
	sprite.frame = 3
	rider.position += Vector2(9.0, 0.0)
	sprite.sync(rider, 0.1)
	var loop_frame_holds := sprite.animation == &"charge_run" and sprite.frame == 3
	rider.charge_closing = true
	rider.position += Vector2(9.0, 0.0)
	sprite.sync(rider, 0.1)
	var closing_holds := sprite.animation == &"charge_run" and sprite.frame == 3 and sprite.animation != &"walk"
	rider.charge_closing = false
	rider.charge_moving = false
	rider.position += Vector2(4.8, 0.0)
	sprite.sync(rider, 0.1)
	var trot_resumes := sprite.animation == &"walk" and is_equal_approx(UnitBattleSprite.charge_speed_for(&"warden"), 300.0) and is_equal_approx(UnitBattleSprite.charge_launch_speed_for(&"warden"), 240.0)
	rider.facing = Vector2.LEFT
	sprite.sync(rider, 0.1)
	var faced := sprite.flip_h and sprite.animation == &"idle"
	rider.position += Vector2(-4.8, 0.0)
	sprite.sync(rider, 0.1)
	var reversed := sprite.flip_h and sprite.animation == &"walk" and sprite.speed_scale > 0.0
	view.play_attack()
	var thrusting := sprite.animation == &"attack" and sprite.frame == 0
	sprite.play_strike(&"charge")
	var charging := sprite.animation == &"charge" and sprite.frame == 0 and is_equal_approx(sprite.speed_scale, 14.0 / 12.0)
	sprite.play(&"charge_run")
	sprite.frame = 4
	var shared_frames := sprite.sprite_frames
	var authored_open := shared_frames.get_frame_texture(&"charge", 0)
	var next_gallop := shared_frames.get_frame_texture(&"charge_run", 5)
	var contact_drawing := shared_frames.get_frame_texture(&"charge", 6)
	sprite.play_strike(&"charge")
	var continued := sprite.animation == &"charge" and sprite.frame == 0 and sprite.sprite_frames != shared_frames and sprite.sprite_frames.get_frame_texture(&"charge", 0) == next_gallop and sprite.sprite_frames.get_frame_texture(&"charge", 1) == shared_frames.get_frame_texture(&"charge_run", 0) and sprite.sprite_frames.get_frame_texture(&"charge", 2) == shared_frames.get_frame_texture(&"charge_run", 1) and sprite.sprite_frames.get_frame_texture(&"charge", 3) == shared_frames.get_frame_texture(&"charge_run", 2) and sprite.sprite_frames.get_frame_texture(&"charge", 4) == shared_frames.get_frame_texture(&"charge_run", 3) and sprite.sprite_frames.get_frame_texture(&"charge", 5) == shared_frames.get_frame_texture(&"charge_run", 4) and sprite.sprite_frames.get_frame_texture(&"charge", 6) == contact_drawing and shared_frames.get_frame_texture(&"charge", 0) == authored_open and is_equal_approx(sprite.speed_scale, 14.0 / 12.0)
	sprite.play_hit()
	var reacting := sprite.animation == &"hit"
	_check(
		"catalog speed trots, gallop stays unused, and the lance and hit clips play",
		planted and idle_path.ends_with("solace_warden_idle_01.png") and trot_sheet != null and trot_sheet.atlas.resource_path.ends_with("warden_trot_original.png") and trot_sheet.region.position == Vector2.ZERO and trot_loop != null and trot_loop.region.position == Vector2(256, 512) and gallop_path.ends_with("solace_warden_gallop_08.png") and charge_path.ends_with("solace_warden_charge_strike_07.png") and thrust_sheet != null and thrust_sheet.atlas.resource_path.ends_with("warden_attack_original.png") and thrust_sheet.region.position == Vector2.ZERO and thrust_contact != null and thrust_contact.region.position == Vector2(0, 768) and sprite.sprite_frames.get_frame_count(&"idle") == 9 and sprite.sprite_frames.get_frame_count(&"walk") == 12 and sprite.sprite_frames.get_frame_count(&"gallop") == 8 and sprite.sprite_frames.get_frame_count(&"attack") == 21 and sprite.sprite_frames.get_frame_count(&"charge") == 9 and is_equal_approx(sprite.sprite_frames.get_animation_speed(&"attack"), 15.0) and not sprite.sprite_frames.get_animation_loop(&"attack") and sprite.sprite_frames.get_frame_count(&"hit") == 9 and sprite.sprite_frames.get_frame_count(&"death") == 9 and not sprite.sprite_frames.get_animation_loop(&"death") and is_equal_approx(sprite.sprite_frames.get_animation_speed(&"death"), 10.0) and sprite.sprite_frames.get_frame_texture(&"death", 0).resource_path.ends_with("solace_warden_death_01.png") and sprite.sprite_frames.get_frame_texture(&"death", 8).resource_path.ends_with("solace_warden_death_09.png") and catalog_trot and fast_trot and slow_trot and charging_gait and charging_loop and loop_holds and loop_frame_holds and closing_holds and trot_resumes and faced and reversed and thrusting and charging and continued and reacting and is_equal_approx(sprite.scale.x, 0.62),
		"anim %s frame %d scale %.3f" % [sprite.animation, sprite.frame, sprite.speed_scale]
	)
	var handoff_view := UnitView.new()
	root.add_child(handoff_view)
	var handoff_rider := shown.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(120.0, 240.0))
	handoff_view.setup(handoff_rider)
	handoff_view.set_process(false)
	var handoff_sprite := handoff_view.get_node("UnitSprite") as UnitBattleSprite
	handoff_sprite.sync(handoff_rider, 0.1)
	handoff_rider.position += Vector2(4.8, 0.0)
	handoff_sprite.sync(handoff_rider, 0.1)
	handoff_sprite.frame = 5
	handoff_sprite.frame_progress = 0.25
	handoff_rider.charge_moving = true
	handoff_rider.charge_trot_left = 30.0
	handoff_rider.position += Vector2(4.8, 0.0)
	handoff_sprite.sync(handoff_rider, 0.1)
	var kept_trot := handoff_sprite.animation == &"walk" and handoff_sprite.frame == 5 and is_equal_approx(handoff_sprite.speed_scale, 48.0 / trot_ref)
	handoff_rider.charge_trot_left = 0.0
	handoff_rider.charge_hold = 0.15
	handoff_sprite.sync(handoff_rider, 0.01)
	var held_pose := handoff_sprite.animation == &"charge_run_intro" and handoff_sprite.frame == 0 and is_equal_approx(handoff_sprite.speed_scale, 14.0 / 12.0)
	handoff_rider.charge_hold = 0.0
	handoff_rider.position += Vector2(9.0, 0.0)
	handoff_sprite.sync(handoff_rider, 0.01)
	var joined_charge := handoff_sprite.animation == &"charge_run_intro" and handoff_sprite.frame == 0 and is_equal_approx(handoff_sprite.speed_scale, 14.0 / 12.0)
	handoff_sprite.play(&"charge_run")
	handoff_sprite.frame = 2
	handoff_rider.charge_moving = false
	handoff_rider.position += Vector2(4.8, 0.0)
	handoff_sprite.sync(handoff_rider, 0.1)
	var resumed_trot := handoff_sprite.animation == &"walk" and handoff_sprite.frame == 10 and is_equal_approx(handoff_sprite.speed_scale, 48.0 / trot_ref)
	_check(
		"the trot finishes before the charge",
		kept_trot and held_pose and joined_charge and resumed_trot,
		"kept %s planted %s joined %s resumed %s frame %d" % [kept_trot, held_pose, joined_charge, resumed_trot, handoff_sprite.frame]
	)
	var mark_art := load("res://data/presentation/charge_target_mark.tres") as ChargeTargetMark
	var mark_knight := shown.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(420.0, 240.0))
	var mark_other := shown.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(520.0, 240.0))
	var mark_view := UnitView.new()
	var other_view := UnitView.new()
	root.add_child(mark_view)
	root.add_child(other_view)
	mark_view.setup(mark_knight)
	other_view.setup(mark_other)
	mark_view.set_process(false)
	other_view.set_process(false)
	handoff_rider.charge_target = mark_knight.id
	handoff_rider.charge_moving = true
	handoff_rider.charge_trot_left = 20.0
	var during_trot := not mark_view.shows_charge_mark() and not other_view.shows_charge_mark()
	handoff_rider.charge_trot_left = -1.0
	handoff_rider.charge_hold = 0.3
	var during_prep := mark_view.shows_charge_mark() and not other_view.shows_charge_mark()
	handoff_rider.charge_hold = 0.0
	handoff_rider.charge_pace = 240.0
	var during_run := mark_view.shows_charge_mark()
	handoff_rider.charge_closing = true
	var during_lance := mark_view.shows_charge_mark()
	handoff_rider.charge_moving = false
	handoff_rider.charge_closing = false
	var after_hit := not mark_view.shows_charge_mark() and not other_view.shows_charge_mark()
	handoff_rider.charge_moving = true
	handoff_rider.charge_trot_left = 12.0
	var again_trot := not mark_view.shows_charge_mark()
	handoff_rider.charge_moving = false
	handoff_rider.charge_trot_left = -1.0
	handoff_rider.charge_hold = 0.0
	handoff_rider.charge_closing = false
	var after_cancel := not mark_view.shows_charge_mark()
	handoff_rider.charge_moving = true
	handoff_rider.charge_hold = 0.2
	var prep_shown := mark_view.shows_charge_mark()
	mark_knight.alive = false
	var prep_death := not mark_view.shows_charge_mark() and not other_view.shows_charge_mark()
	mark_knight.alive = true
	handoff_rider.charge_hold = 0.0
	handoff_rider.charge_moving = false
	handoff_view.charge_mark_target()
	handoff_rider.charge_moving = true
	handoff_rider.charge_closing = true
	var run_without_prep := not mark_view.shows_charge_mark()
	handoff_rider.charge_hold = 0.2
	var run_shown := mark_view.shows_charge_mark()
	handoff_rider.charge_hold = 0.0
	mark_knight.alive = false
	var run_death := not mark_view.shows_charge_mark()
	mark_knight.alive = true
	handoff_rider.charge_moving = false
	handoff_rider.charge_closing = false
	handoff_view.charge_mark_target()
	handoff_rider.charge_moving = true
	handoff_rider.charge_hold = 0.2
	var before_death := mark_view.shows_charge_mark()
	handoff_rider.alive = false
	var warden_death := not mark_view.shows_charge_mark() and not other_view.shows_charge_mark()
	handoff_rider.alive = true
	handoff_rider.charge_moving = false
	handoff_rider.charge_hold = 0.0
	handoff_view.charge_mark_target()
	handoff_rider.charge_moving = true
	handoff_rider.charge_target = mark_knight.id
	handoff_rider.charge_hold = 0.2
	var first_target := mark_view.shows_charge_mark() and not other_view.shows_charge_mark()
	handoff_rider.charge_target = mark_other.id
	var switched := not mark_view.shows_charge_mark() and not other_view.shows_charge_mark()
	handoff_rider.charge_hold = 0.2
	var switch_stays := not mark_view.shows_charge_mark() and not other_view.shows_charge_mark()
	handoff_rider.charge_moving = false
	handoff_rider.charge_hold = 0.0
	handoff_view.charge_mark_target()
	handoff_rider.charge_moving = true
	handoff_rider.charge_target = mark_other.id
	var next_trot := not other_view.shows_charge_mark() and not mark_view.shows_charge_mark()
	handoff_rider.charge_hold = 0.2
	var next_charge := other_view.shows_charge_mark() and not mark_view.shows_charge_mark()
	handoff_rider.charge_moving = false
	handoff_rider.charge_hold = 0.0
	handoff_rider.charge_target = BattleUnit.NO_TARGET
	var mark_idle := not mark_view.shows_charge_mark() and not other_view.shows_charge_mark()
	_check(
		"the charge mark appears with the stationary preparation and leaves when that commitment ends",
		mark_art != null and mark_art.texture != null and is_equal_approx(mark_art.size.x, 18.0) and during_trot and during_prep and during_run and during_lance and after_hit and again_trot and after_cancel and prep_shown and prep_death and run_without_prep and run_shown and run_death and before_death and warden_death and first_target and switched and switch_stays and next_trot and next_charge and mark_idle,
		"trot %s prep %s run %s lance %s hit %s again %s cancel %s dead %s bare %s warden %s switch %s next %s" % [during_trot, during_prep, during_run, during_lance, after_hit, again_trot, after_cancel, prep_death, run_without_prep, warden_death, switched, next_charge]
	)
	handoff_view.queue_free()
	mark_view.queue_free()
	other_view.queue_free()
	view.play_death()
	var fall_started := sprite.animation == &"death" and sprite.frame == 0
	sprite.play_hit()
	view.play_attack()
	view.play_hit(40, false, BattleSimulation.Impact.SIGNIFICANT)
	rider.position += Vector2(30.0, 0.0)
	sprite.sync(rider, 0.1)
	sprite.emit_signal("animation_finished")
	view.play_death()
	view._process(0.7)
	var fall_held := sprite.animation == &"death" and sprite.frame == 0 and view.visible and is_equal_approx(sprite.scale.x, 0.62) and is_equal_approx(sprite.modulate.a, 1.0) and is_equal_approx(sprite.position.y, -124.0 * 0.62)
	view.queue_free()
	var again := UnitView.new()
	root.add_child(again)
	var fresh := shown.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(520.0, 400.0))
	again.setup(fresh)
	again.set_process(false)
	var fresh_sprite := again.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"a Warden death plays once, holds the fallen body, and a new sprite does not inherit it",
		fall_started and fall_held and fresh.alive and fresh_sprite.animation == &"idle" and fresh_sprite != sprite,
		"anim %s frame %d" % [sprite.animation, sprite.frame]
	)
	again.queue_free()

	var ordinary := BattleSimulation.new(BattleSetup.ARENA)
	var ordinary_unit := ordinary.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 300.0))
	var ordinary_view := UnitView.new()
	root.add_child(ordinary_view)
	ordinary_view.setup(ordinary_unit)
	ordinary_view.set_process(false)
	ordinary.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, impact: int) -> void: ordinary_view.play_hit(amount, false, impact))
	ordinary.unit_died.connect(func(_unit_id: int) -> void: ordinary_view.play_death())
	ordinary.inflict_damage(ordinary_unit, ordinary_unit.health)
	var ordinary_sprite := ordinary_view.get_node("UnitSprite") as UnitBattleSprite
	var heavy := BattleSimulation.new(BattleSetup.ARENA)
	var heavy_unit := heavy.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 460.0))
	var heavy_view := UnitView.new()
	root.add_child(heavy_view)
	heavy_view.setup(heavy_unit)
	heavy_view.set_process(false)
	heavy.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, impact: int) -> void: heavy_view.play_hit(amount, false, impact))
	heavy.unit_died.connect(func(_unit_id: int) -> void: heavy_view.play_death())
	heavy.inflict_damage(heavy_unit, heavy_unit.health, BattleUnit.NO_TARGET, BattleSimulation.Impact.SIGNIFICANT)
	var heavy_sprite := heavy_view.get_node("UnitSprite") as UnitBattleSprite
	_check(
		"ordinary and significant killing blows both play the Warden death clip",
		not ordinary_unit.alive and ordinary_sprite.animation == &"death" and ordinary_sprite.frame == 0 and not heavy_unit.alive and heavy_sprite.animation == &"death" and heavy_sprite.frame == 0 and is_equal_approx(heavy_sprite.scale.x, 0.62)
	)
	ordinary_view.queue_free()
	heavy_view.queue_free()

	var fight := BattleSimulation.new(BattleSetup.ARENA)
	var attacker := fight.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var victim := fight.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(460.0, 400.0))
	victim.attack = 0
	victim.move_speed = 0.0
	var before := victim.health
	fight.tick()
	var held := victim.health == before and attacker.strike_animation == &"attack" and attacker.charge_blocked and not attacker.charge_armed and attacker.attack_motion_remaining > 21.0 / 15.0 - 0.02
	_tick_for(fight, 1.0)
	_check(
		"a planted thrust deals its brace hit on the extended frame without changing the Warden's stats",
		held and victim.health == before - 22 and attacker.attack_motion_remaining > 0.3 and is_equal_approx(attacker.attack_cooldown, 1.8 / 0.8) and is_equal_approx(attacker.move_speed, 56.0) and attacker.attack == 9 and attacker.defense == 8,
		"hp %d hold %.3f clip %s" % [victim.health, attacker.attack_motion_remaining, attacker.strike_animation]
	)
	var charge_fight := BattleSimulation.new(BattleSetup.ARENA)
	var lancer := charge_fight.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var dummy := charge_fight.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(200.0, 400.0))
	dummy.attack = 0
	dummy.move_speed = 0.0
	var dummy_health := dummy.health
	var charge_hits: Array = []
	charge_fight.unit_damaged.connect(func(unit_id: int, amount: int, _attacker_id: int, impact: int) -> void:
		if unit_id == dummy.id:
			charge_hits.append([amount, impact])
	)
	var opened_with_charge := false
	var arm_gap := -1.0
	var faced_left := false
	for charge_step in 400:
		charge_fight.tick()
		if lancer.facing.x < 0.0:
			faced_left = true
		if lancer.strike_animation == &"charge" and lancer.attack_motion_remaining > 0.2 and arm_gap < 0.0:
			arm_gap = lancer.position.distance_to(dummy.position) - lancer.radius - dummy.radius
			opened_with_charge = true
			break
	var waiting := dummy.health == dummy_health and lancer.position.x < 400.0
	_tick_for(charge_fight, 0.5)
	var lance_landed := dummy.health == dummy_health - 31 and charge_hits.size() >= 1 and int(charge_hits[0][0]) == 31 and int(charge_hits[0][1]) == BattleSimulation.Impact.SIGNIFICANT
	var followed_with_thrust := false
	for thrust_step in 240:
		charge_fight.tick()
		if lancer.strike_animation == &"attack" and lancer.attack_motion_remaining > 1.0:
			followed_with_thrust = true
			break
	var between := dummy.health == dummy_health - 31
	_tick_for(charge_fight, 1.0)
	var thrust_ordinary := charge_hits.size() >= 2 and int(charge_hits[1][0]) == 22 and int(charge_hits[1][1]) == BattleSimulation.Impact.ORDINARY
	_check(
		"a far approach charges with the lance, then the next swing is an ordinary thrust",
		opened_with_charge and faced_left and waiting and arm_gap > 36.0 and lance_landed and followed_with_thrust and between and thrust_ordinary and dummy.health == dummy_health - 53 and lancer.charge_spent_id == dummy.id and is_equal_approx(lancer.move_speed, 56.0) and lancer.attack == 9 and lancer.charge_power == 9,
		"hp %d gap %.1f hits %s" % [dummy.health, arm_gap, charge_hits]
	)
	var shove := BattleSimulation.new(BattleSetup.ARENA)
	var shover := shove.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var planted_knight := shove.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 400.0))
	planted_knight.attack = 0
	planted_knight.move_speed = 0.0
	planted_knight.health = 200
	var planted_jump := 0.0
	var planted_damage := 0
	var planted_hold := 0.0
	for kb_step in 900:
		var planted_at := planted_knight.position
		shove.tick()
		if planted_knight.health < 200:
			planted_damage = 200 - planted_knight.health
			planted_jump = planted_knight.position.x - planted_at.x
			planted_hold = shover.attack_motion_remaining
			break
	var plain_jump := 0.0
	for th_step in 400:
		var plain_at := planted_knight.position
		var plain_health := planted_knight.health
		shove.tick()
		if planted_knight.health < plain_health:
			plain_jump = planted_knight.position.x - plain_at.x
			break
	var chasing := BattleSimulation.new(BattleSetup.ARENA)
	var chaser_rider := chasing.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 240.0))
	var coming_knight := chasing.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(980.0, 240.0))
	coming_knight.attack = 0
	coming_knight.move_speed = 68.0
	coming_knight.health = 200
	var coming_jump := 0.0
	var coming_damage := 0
	for ap_step in 900:
		var coming_at := coming_knight.position
		chasing.tick()
		if coming_knight.health < 200:
			coming_damage = 200 - coming_knight.health
			coming_jump = coming_knight.position.x - coming_at.x
			break
	var walled := BattleSimulation.new(BattleSetup.ARENA)
	var wall_rider := walled.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(1000.0, 400.0))
	var wall_knight := walled.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1338.0, 400.0))
	wall_knight.attack = 0
	wall_knight.move_speed = 0.0
	wall_knight.health = 200
	var wall_jump := 0.0
	var wall_damage := 0
	var wall_room := 1346.0 - wall_knight.position.x
	for bd_step in 900:
		var wall_at := wall_knight.position
		walled.tick()
		if wall_knight.health < 200:
			wall_damage = 200 - wall_knight.health
			wall_jump = wall_knight.position.x - wall_at.x
			break
	var crowded := BattleSimulation.new(BattleSetup.ARENA)
	var crowd_rider := crowded.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(360.0, 200.0))
	var crowd_knight := crowded.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 200.0))
	var crowd_block := crowded.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(733.0, 200.0))
	var crowd_friend := crowded.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(700.0, 120.0))
	crowd_knight.attack = 0
	crowd_knight.move_speed = 0.0
	crowd_knight.health = 200
	crowd_block.attack = 0
	crowd_block.move_speed = 0.0
	crowd_block.health = 200
	crowd_friend.attack = 0
	crowd_friend.move_speed = 0.0
	var crowd_jump := 0.0
	var crowd_damage := 0
	var crowd_clear := true
	for cr_step in 900:
		var crowd_at := crowd_knight.position
		crowded.tick()
		if crowd_knight.health < 200:
			crowd_damage = 200 - crowd_knight.health
			crowd_jump = crowd_knight.position.x - crowd_at.x
			break
	if crowd_knight.position.distance_to(crowd_block.position) < crowd_knight.radius + crowd_block.radius - 0.2:
		crowd_clear = false
	if crowd_knight.position.x > crowd_block.position.x:
		crowd_clear = false
	var fatal := BattleSimulation.new(BattleSetup.ARENA)
	var fatal_rider := fatal.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 560.0))
	var fatal_knight := fatal.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 560.0))
	fatal_knight.attack = 0
	fatal_knight.move_speed = 0.0
	fatal_knight.health = 31
	var fatal_jump := 0.0
	for dd_step in 900:
		var fatal_at := fatal_knight.position
		fatal.tick()
		if not fatal_knight.alive:
			fatal_jump = fatal_knight.position.distance_to(fatal_at)
			break
	var second := BattleSimulation.new(BattleSetup.ARENA)
	var second_rider := second.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 120.0))
	var first_mark := second.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 120.0))
	var second_mark := second.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1200.0, 120.0))
	first_mark.attack = 0
	first_mark.move_speed = 0.0
	first_mark.health = 200
	second_mark.attack = 0
	second_mark.move_speed = 0.0
	second_mark.health = 200
	var first_jump := 0.0
	var second_jump := 0.0
	var first_hit := false
	for rp_step in 1400:
		var first_at := first_mark.position
		var second_at := second_mark.position
		var first_health := first_mark.health
		var second_health := second_mark.health
		second.tick()
		if not first_hit and first_mark.health < first_health:
			first_hit = true
			first_jump = first_mark.position.x - first_at.x
			first_mark.health = 0
			first_mark.alive = false
		if second_mark.health < second_health and second_jump == 0.0:
			second_jump = second_mark.position.x - second_at.x
			break
	_check(
		"a landed charge shoves only its living target, and only as far as the field allows",
		is_equal_approx(shover.charge_knockback, 35.0) and planted_damage == 31 and planted_jump > 18.5 and planted_jump < 21.0 and planted_hold > 0.0 and absf(plain_jump) < 4.0 and coming_damage == 31 and coming_jump > 17.0 and coming_jump < 22.0 and wall_damage == 31 and wall_jump > 0.0 and wall_jump <= wall_room + 0.2 and wall_knight.position.x <= 1346.05 and crowd_damage == 31 and crowd_jump > 0.0 and crowd_jump < 20.0 and crowd_clear and not fatal_knight.alive and fatal_jump < 0.5 and first_jump > 18.5 and first_jump < 21.0 and second_jump > 18.5 and second_jump < 21.0,
		"still %.1f approach %.1f wall %.1f crowd %.1f dead %.1f again %.1f %.1f plain %.1f" % [planted_jump, coming_jump, wall_jump, crowd_jump, fatal_jump, first_jump, second_jump, plain_jump]
	)
	var cd_lock := BattleSimulation.new(BattleSetup.ARENA)
	var cd_rider := cd_lock.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var cd_near := cd_lock.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(720.0, 400.0))
	var cd_far := cd_lock.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1200.0, 400.0))
	cd_near.attack = 0
	cd_near.move_speed = 0.0
	cd_near.health = 250
	cd_far.attack = 0
	cd_far.move_speed = 0.0
	cd_far.health = 250
	var cd_impact := -1.0
	var cd_left := -1.0
	var cd_ordinary := 0
	var cd_ordinary_left := -1.0
	var cd_rushed := false
	for cd_plain_step in 900:
		cd_lock.tick()
		if cd_impact < 0.0 and cd_near.health < 250:
			cd_impact = cd_lock.elapsed
			cd_left = cd_rider.charge_cooldown_remaining
		elif cd_impact >= 0.0:
			if cd_rider.charge_moving or cd_rider.charge_closing:
				cd_rushed = true
			if cd_ordinary == 0 and cd_near.health < 250 - 31:
				cd_ordinary = (250 - 31) - cd_near.health
				cd_ordinary_left = cd_rider.charge_cooldown_remaining
				break
	var cd_since := cd_lock.elapsed - cd_impact
	var paced := BattleSimulation.new(BattleSetup.ARENA)
	var paced_rider := paced.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var paced_first := paced.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(780.0, 400.0))
	var paced_second := paced.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1180.0, 400.0))
	var paced_third := paced.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1180.0, 80.0))
	paced_first.attack = 0
	paced_first.move_speed = 0.0
	paced_first.health = 31
	paced_second.attack = 0
	paced_second.move_speed = 0.0
	paced_second.health = 31
	paced_third.attack = 0
	paced_third.move_speed = 0.0
	paced_third.health = 200
	var paced_impact := -1.0
	var paced_start := -1.0
	var paced_second_impact := -1.0
	var paced_second_left := -1.0
	var paced_third_start := -1.0
	var paced_walk := 0.0
	var paced_from := Vector2.ZERO
	var paced_acquired := false
	for cd_expire_step in 1600:
		var paced_was_moving := paced_rider.charge_moving
		paced.tick()
		if paced_impact < 0.0 and not paced_first.alive:
			paced_impact = paced.elapsed
			paced_from = paced_rider.position
		elif paced_impact >= 0.0 and paced_start < 0.0 and paced_rider.charge_moving and not paced_was_moving:
			paced_start = paced.elapsed
			paced_walk = paced_rider.position.distance_to(paced_from)
			paced_acquired = paced_rider.target_id == paced_second.id
		elif paced_start >= 0.0 and paced_second_impact < 0.0 and not paced_second.alive:
			paced_second_impact = paced.elapsed
			paced_second_left = paced_rider.charge_cooldown_remaining
		elif paced_second_impact >= 0.0 and paced_third_start < 0.0 and paced_rider.charge_moving and not paced_was_moving:
			paced_third_start = paced.elapsed
			break
	var whiffed := BattleSimulation.new(BattleSetup.ARENA)
	var whiff_rider := whiffed.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(300.0, 300.0))
	var whiff_mark := whiffed.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 300.0))
	var whiff_next := whiffed.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1100.0, 300.0))
	whiff_mark.attack = 0
	whiff_mark.move_speed = 0.0
	whiff_mark.health = 200
	whiff_next.attack = 0
	whiff_next.move_speed = 0.0
	whiff_next.health = 200
	var whiff_pulled := false
	var whiff_at := -1.0
	var whiff_left := -1.0
	var whiff_start := -1.0
	var whiff_damage := 0
	for cd_whiff_step in 900:
		whiffed.tick()
		if not whiff_pulled and whiff_rider.charge_closing and whiff_rider.charge_target == whiff_mark.id:
			whiff_mark.position = Vector2(2000.0, 300.0)
			whiff_pulled = true
		if whiff_pulled and whiff_at < 0.0 and whiff_rider.charge_spent_id == whiff_mark.id and not whiff_rider.charge_closing:
			whiff_at = whiffed.elapsed
			whiff_left = whiff_rider.charge_cooldown_remaining
			whiff_damage = 200 - whiff_mark.health
			whiff_mark.health = 0
			whiff_mark.alive = false
		if whiff_at >= 0.0 and whiff_start < 0.0 and whiff_rider.charge_moving and whiff_rider.charge_target == whiff_next.id:
			whiff_start = whiffed.elapsed
			break
	_check(
		"a landed charge locks the next one for 5 seconds, and a miss or a thrust does not",
		is_equal_approx(cd_rider.charge_cooldown, 5.0) and is_equal_approx(cd_left, 5.0) and cd_ordinary == 22 and cd_far.health == 250 and not cd_rushed and cd_since > 1.0 and cd_since < 5.0 and absf(cd_ordinary_left - (5.0 - cd_since)) < BattleSimulation.TICK_SECONDS and is_equal_approx(paced_rider.move_speed, 56.0) and paced_walk > 100.0 and paced_acquired and absf(paced_start - paced_impact - 5.0) < 0.001 and not paced_second.alive and is_equal_approx(paced_second_left, 5.0) and absf(paced_third_start - paced_second_impact - 5.0) < 0.001 and whiff_pulled and whiff_damage == 0 and whiff_left <= 0.0 and whiff_start >= 0.0 and whiff_start - whiff_at < 3.0,
		"thrust %.3f left %.3f walk %.1f again %.3f third %.3f whiff %.3f" % [cd_since, cd_ordinary_left, paced_walk, paced_start - paced_impact, paced_third_start - paced_second_impact, whiff_start - whiff_at]
	)
	var acquire := BattleSimulation.new(BattleSetup.ARENA)
	var rider_right := acquire.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(80.0, 400.0))
	var far_knight := acquire.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1200.0, 400.0))
	far_knight.attack = 0
	far_knight.move_speed = 0.0
	var far_health := far_knight.health
	_tick_for(acquire, 0.4)
	var acquire_distance := UnitBattleSprite.charge_acquire_distance_for(&"warden")
	var still_far := rider_right.position.distance_to(far_knight.position) > acquire_distance and not rider_right.charge_armed and rider_right.strike_animation != &"charge" and far_knight.health == far_health
	var acquired_at := -1.0
	var acquired_gap := -1.0
	var right_gap := -1.0
	var lance_pace := 0.0
	var faced_right := false
	var moving_immediately := false
	var armed_at := Vector2.ZERO
	for acquire_step in 800:
		acquire.tick()
		var center := rider_right.position.distance_to(far_knight.position)
		if rider_right.charge_armed and acquired_at < 0.0:
			acquired_at = center
			acquired_gap = center - rider_right.radius - far_knight.radius
			moving_immediately = rider_right.charge_moving and rider_right.strike_animation != &"charge"
			armed_at = rider_right.position
			break
	var charge_view := UnitView.new()
	root.add_child(charge_view)
	charge_view.setup(rider_right)
	charge_view.set_process(false)
	var charge_sprite := charge_view.get_node("UnitSprite") as UnitBattleSprite
	charge_sprite.sync(rider_right, 0.1)
	var parked := rider_right.position
	rider_right.position += Vector2(9.0, 0.0)
	charge_sprite.sync(rider_right, 0.1)
	var posed := rider_right.charge_hold > 0.0 and charge_sprite.animation == &"charge_run_intro" and rider_right.strike_animation != &"charge"
	rider_right.position = parked
	_tick_for(acquire, 0.9)
	var rushed := rider_right.position.distance_to(armed_at) > 30.0 and rider_right.strike_animation != &"charge" and rider_right.charge_moving
	for acquire_step in 1200:
		acquire.tick()
		if rider_right.strike_animation == &"charge" and rider_right.attack_motion_remaining > 0.2 and right_gap < 0.0:
			right_gap = rider_right.position.distance_to(far_knight.position) - rider_right.radius - far_knight.radius
			lance_pace = rider_right.charge_pace
			faced_right = rider_right.facing.x > 0.0
			charge_sprite.play_strike(&"charge")
			break
	var acquire_hits: Array = []
	acquire.unit_damaged.connect(func(_unit_id: int, amount: int, _attacker_id: int, impact: int) -> void:
		acquire_hits.append([amount, impact])
	)
	_tick_for(acquire, 0.5)
	var right_lance := far_knight.health == far_health - 31 and acquire_hits.size() >= 1 and int(acquire_hits[0][0]) == 31 and int(acquire_hits[0][1]) == BattleSimulation.Impact.SIGNIFICANT
	_check(
		"a charge run starts at 800 pixels, and the lance is only the final approach",
		still_far and moving_immediately and posed and rushed and acquired_at > 700.0 and acquired_at <= acquire_distance and acquired_gap > 100.0 and right_gap > 55.0 and faced_right and rider_right.strike_animation == &"charge" and charge_sprite.animation == &"charge" and lance_pace > 270.0 and lance_pace <= 300.0 and right_lance and is_equal_approx(rider_right.move_speed, 56.0),
		"armed %.1f lance %.1f pace %.1f hp %d" % [acquired_at, right_gap, lance_pace, far_knight.health]
	)
	charge_view.queue_free()
	var drive := BattleSimulation.new(BattleSetup.ARENA)
	var driver := drive.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 280.0))
	var post := drive.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1100.0, 280.0))
	post.attack = 0
	post.move_speed = 0.0
	var post_health := post.health
	var windup_from := Vector2.ZERO
	var windup_edge := -1.0
	var windup_still := 0
	var windup_moved := 0
	var windup_prev := driver.position
	var contact_edge := -1.0
	var launch_pace := -1.0
	var climbed_pace := -1.0
	for drive_step in 900:
		drive.tick()
		var drive_edge := driver.position.distance_to(post.position) - driver.radius - post.radius
		if launch_pace < 0.0 and driver.charge_moving and driver.charge_hold <= 0.0 and driver.charge_trot_left <= 0.0 and not driver.charge_closing:
			launch_pace = driver.charge_pace
		if driver.strike_animation == &"charge" and windup_edge < 0.0:
			windup_edge = drive_edge
			windup_from = driver.position
			windup_prev = driver.position
		elif windup_edge >= 0.0 and post.health == post_health:
			climbed_pace = driver.charge_pace
			if driver.position.distance_to(windup_prev) < 0.05:
				windup_still += 1
			else:
				windup_moved += 1
			windup_prev = driver.position
		if post.health < post_health:
			contact_edge = drive_edge
			break
	var windup_travel := driver.position.distance_to(windup_from)
	var chase := BattleSimulation.new(BattleSetup.ARENA)
	var chaser := chase.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 520.0))
	var coming := chase.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1100.0, 520.0))
	coming.attack = 0
	var coming_health := coming.health
	var chase_edge := -1.0
	var chase_still := 0
	var chase_prev := chaser.position
	var chase_armed := false
	for chase_step in 700:
		chase.tick()
		var chase_gap := chaser.position.distance_to(coming.position) - chaser.radius - coming.radius
		if chaser.strike_animation == &"charge" and not chase_armed:
			chase_edge = chase_gap
			chase_armed = true
			chase_prev = chaser.position
		elif chase_armed and coming.health == coming_health:
			if chaser.position.distance_to(chase_prev) < 0.05:
				chase_still += 1
			chase_prev = chaser.position
		if coming.health < coming_health:
			break
	var cadence := UnitView.new()
	root.add_child(cadence)
	cadence.setup(driver)
	cadence.set_process(false)
	var cadence_sprite := cadence.get_node("UnitSprite") as UnitBattleSprite
	driver.charge_moving = true
	driver.charge_closing = false
	cadence_sprite.sync(driver, 0.1)
	var gallop_parked := driver.position
	driver.position += Vector2(24.0, 0.0)
	cadence_sprite.sync(driver, 0.1)
	var full_gallop := cadence_sprite.animation == &"charge_run_intro" and is_equal_approx(cadence_sprite.speed_scale, 14.0 / 12.0)
	driver.charge_pace = 300.0
	driver.position += Vector2(24.0, 0.0)
	cadence_sprite.sync(driver, 0.1)
	var intro_holds_launch := cadence_sprite.animation == &"charge_run_intro" and is_equal_approx(cadence_sprite.speed_scale, 14.0 / 12.0)
	cadence_sprite.play(&"charge_run")
	cadence_sprite.sync(driver, 0.1)
	var impact_gallop := cadence_sprite.animation == &"charge_run" and is_equal_approx(cadence_sprite.speed_scale, 20.0 / 12.0)
	driver.charge_pace = 240.0
	cadence_sprite.sync(driver, 0.1)
	var launch_gallop := cadence_sprite.animation == &"charge_run" and is_equal_approx(cadence_sprite.speed_scale, 14.0 / 12.0)
	driver.position = gallop_parked
	cadence.queue_free()
	_check(
		"the lance windup climbs to impact speed, and the gallop cadence climbs with it",
		windup_edge > 55.0 and windup_travel > 50.0 and windup_moved > 10 and windup_still == 0 and contact_edge > 20.0 and contact_edge <= 52.0 and post.health == post_health - 31 and chase_edge > windup_edge and chase_still == 0 and coming.health == coming_health - 31 and full_gallop and intro_holds_launch and impact_gallop and launch_gallop and is_equal_approx(launch_pace, 240.0) and climbed_pace > 285.0 and climbed_pace <= 300.0 and is_equal_approx(driver.move_speed, 56.0),
		"start %.1f travel %.1f still %d contact %.1f chase %.1f chase_still %d launch %.1f climb %.1f" % [windup_edge, windup_travel, windup_still, contact_edge, chase_edge, chase_still, launch_pace, climbed_pace]
	)
	for settle_step in 90:
		drive.tick()
	var settled_edge := driver.position.distance_to(post.position) - driver.radius - post.radius
	var settled_at := driver.position
	_check(
		"after the charge the Warden stands at her weapon reach",
		settled_edge > 28.0 and settled_edge <= 36.5 and post.alive and is_equal_approx(driver.radius, 24.0) and is_equal_approx(driver.move_speed, 56.0) and driver.charge_settle_left <= 0.5,
		"edge %.1f" % settled_edge
	)
	post.move_speed = 68.0
	for knight_press_step in 150:
		drive.tick()
	var press_edge := driver.position.distance_to(post.position) - driver.radius - post.radius
	var press_backed := driver.position.distance_to(settled_at)
	post.position = driver.position + Vector2(220.0, 0.0)
	post.move_speed = 0.0
	var reopen_at := driver.position
	for reopen_step in 180:
		drive.tick()
	_check(
		"a closer knight does not make her retreat again, and she advances once he is out of reach",
		press_backed < 8.0 and press_edge < settled_edge and driver.position.x > reopen_at.x + 10.0 and post.health < post_health,
		"backed %.1f press %.1f advanced %.1f" % [press_backed, press_edge, driver.position.x - reopen_at.x]
	)
	var latched := BattleSimulation.new(BattleSetup.ARENA)
	var holder := latched.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	var slipped := latched.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 400.0))
	slipped.attack = 0
	slipped.move_speed = 0.0
	var held_run := false
	for hold_step in 200:
		latched.tick()
		if holder.charge_moving:
			held_run = true
			break
	slipped.position = holder.position + Vector2(900.0, 0.0)
	latched.tick()
	_check(
		"a committed charge keeps running when the target slips back outside 800 pixels",
		held_run and holder.charge_moving and holder.position.distance_to(slipped.position) > 800.0 and holder.strike_animation != &"charge" and holder.charge_spent_id != slipped.id
	)
	var cancelled := BattleSimulation.new(BattleSetup.ARENA)
	var breaker := cancelled.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 360.0))
	var lost := cancelled.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(620.0, 360.0))
	lost.attack = 0
	lost.move_speed = 0.0
	var lost_id := lost.id
	var charge_started := false
	for cancel_step in 500:
		cancelled.tick()
		if breaker.charge_closing:
			charge_started = true
			break
	lost.health = 0
	lost.alive = false
	cancelled.tick()
	var dropped := charge_started and not breaker.charge_closing and not breaker.charge_moving and breaker.charge_spent_id != lost_id and breaker.attack_motion_remaining <= 0.0 and breaker.strike_animation == &"attack" and breaker.charge_cooldown_remaining <= 0.0
	var replacement := cancelled.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, breaker.position + Vector2(-220.0, 0.0))
	replacement.attack = 0
	replacement.move_speed = 0.0
	var replacement_health := replacement.health
	var replaced := false
	for replace_step in 500:
		cancelled.tick()
		if breaker.strike_animation == &"charge" and breaker.charge_target == replacement.id and breaker.facing.x < 0.0:
			replaced = true
			break
	_tick_for(cancelled, 0.5)
	_check(
		"a lost target cancels the charge, and the next enemy can be charged once",
		dropped and replaced and replacement.health == replacement_health - 31 and breaker.charge_spent_id == replacement.id and breaker.charge_spent_id != lost_id,
		"dropped %s replaced %s hp %d spent %d" % [dropped, replaced, replacement.health, breaker.charge_spent_id]
	)
	var field_script: GDScript = load("res://scripts/presentation/warden_field.gd")
	var field_sim: BattleSimulation = field_script.build_simulation(_content)
	var field_wardens := 0
	var field_enemies := 0
	var field_speed := 0.0
	var field_attack := 0
	var field_spread := 0.0
	for field_unit in field_sim.units:
		if field_unit.data.id == &"warden":
			field_wardens += 1
			field_speed = field_unit.move_speed
			field_attack = field_unit.attack
		elif field_unit.team == BattleUnit.Team.ENEMY:
			field_enemies += 1
			field_spread = maxf(field_spread, field_unit.position.x)
	_check(
		"the Warden field is one catalog Warden against a spread formation",
		field_wardens == 1 and field_enemies == 6 and field_enemies > 1 and is_equal_approx(field_speed, 56.0) and field_attack == 9 and field_spread > 1000.0 and data.max_health == 140
	)
	var film := BattleSimulation.new(BattleSetup.ARENA)
	var filmed := film.add_unit(data, _content.get_ability(&"brace"), BattleUnit.Team.FRIENDLY, Vector2(620.0, 400.0))
	var extra := film.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1280.0, 400.0))
	extra.attack = 0
	extra.move_speed = 0.0
	var film_view := UnitView.new()
	root.add_child(film_view)
	film_view.setup(filmed)
	film_view.set_process(false)
	var film_sprite := film_view.get_node("UnitSprite") as UnitBattleSprite
	film.unit_attacked.connect(func(attacker_id: int, _target_id: int) -> void:
		if attacker_id == filmed.id:
			film_sprite.play_strike(filmed.strike_animation)
	)
	var charge_sheets: Array[int] = []
	var last_charge_sheet := -1
	var saw_trot := false
	var run_started := false
	for film_step in 700:
		film.advance(1.0 / 60.0)
		film_sprite.sync(filmed, 1.0 / 60.0)
		await process_frame
		var charge_sheet := -1
		if film_sprite.animation == &"charge_run_intro":
			charge_sheet = film_sprite.frame + 1
		elif film_sprite.animation == &"charge_run":
			charge_sheet = film_sprite.frame + 7
		elif film_sprite.animation == &"walk" or film_sprite.animation == &"idle":
			charge_sheet = 0
		elif film_sprite.animation == &"charge":
			charge_sheet = 100
		if charge_sheet > 0 and charge_sheet < 100:
			run_started = true
		if run_started and filmed.charge_moving and charge_sheet == 0:
			saw_trot = true
		if charge_sheet != last_charge_sheet and charge_sheet > 0:
			charge_sheets.append(charge_sheet)
			last_charge_sheet = charge_sheet
		if charge_sheet == 100:
			break
	var ordered := not charge_sheets.is_empty() and charge_sheets[0] == 1
	var previous_sheet := 0
	for charge_shown in charge_sheets:
		if charge_shown == 100:
			break
		if previous_sheet > 0:
			var charge_step := charge_shown - previous_sheet
			if previous_sheet >= 7 and charge_shown < previous_sheet:
				charge_step = charge_shown + 6 - previous_sheet
			ordered = ordered and charge_step >= 1 and charge_step <= 2
		previous_sheet = charge_shown
	var intro_once := 0
	var returned_to_intro := false
	var galloping := false
	for charge_frame in charge_sheets:
		if charge_frame == 100:
			break
		if charge_frame == 1:
			intro_once += 1
		if charge_frame >= 7 and charge_frame <= 12:
			galloping = true
		elif galloping:
			returned_to_intro = true
	var looped_back := false
	var saw_twelve := false
	for charge_frame in charge_sheets:
		if charge_frame == 100:
			break
		if charge_frame == 12:
			saw_twelve = true
		elif saw_twelve and charge_frame == 7:
			looped_back = true
	var lance_gap := filmed.position.distance_to(extra.position) - filmed.radius - extra.radius
	_check(
		"the charge sheet plays 1-6 once, loops 7-12, and never returns to the trot before the lance",
		ordered and intro_once == 1 and looped_back and not returned_to_intro and not saw_trot and film_sprite.animation == &"charge" and filmed.strike_animation == &"charge" and lance_gap > 36.0,
		"sheets %s gap %.1f" % [charge_sheets, lance_gap]
	)
	film_view.queue_free()


func _scumbucket_harness() -> UnitData:
	var data := UnitData.new()
	data.id = &"scumbucket"
	data.display_name = "Scumbucket"
	data.description = "Presentation harness only. Not a combat unit."
	return data


func _test_slave_presentation() -> void:
	print("--- slave presentation ---")
	var sheet := UnitBattleSprite.presentation_for(&"slave")
	var idle: UnitClip = sheet.clip(&"idle") if sheet != null else null
	var walk: UnitClip = sheet.clip(&"walk") if sheet != null else null
	var attack: UnitClip = sheet.clip(&"attack") if sheet != null else null
	var hit: UnitClip = sheet.clip(&"hit") if sheet != null else null
	var death: UnitClip = sheet.clip(&"death") if sheet != null else null
	_check(
		"the Human Slave presentation loads five clips and holds the death frame",
		sheet != null and sheet.unit_id == &"slave" and idle != null and idle.last_frame == 9 and is_equal_approx(idle.fps, 8.0) and idle.loop and walk != null and walk.folder == "walk" and walk.last_frame == 17 and is_equal_approx(walk.fps, 9.0) and walk.loop and attack != null and attack.last_frame == 17 and is_equal_approx(attack.fps, 12.0) and not attack.loop and attack.contact_frame == 0 and hit != null and hit.last_frame == 17 and is_equal_approx(hit.fps, 14.0) and not hit.loop and death != null and death.last_frame == 17 and is_equal_approx(death.fps, 18.0) and death.file_prefix == "slave_death" and death.sheet_columns == 0 and not death.loop and sheet.death_holds_frame and sheet.hit_animation_threshold == 8 and is_equal_approx(sheet.visual_scale, 0.45) and is_equal_approx(sheet.ground_offset, 119.0)
	)
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var data := UnitData.new()
	data.id = &"slave"
	data.display_name = "Human Slave"
	var body := sim.add_unit(data, _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var view := UnitView.new()
	root.add_child(view)
	view.setup(body)
	view.set_process(false)
	var sprite := view.get_node("UnitSprite") as UnitBattleSprite
	var idle_path := sprite.sprite_frames.get_frame_texture(&"idle", 0).resource_path
	var walk_path := sprite.sprite_frames.get_frame_texture(&"walk", 0).resource_path
	var attack_path := sprite.sprite_frames.get_frame_texture(&"attack", 0).resource_path
	var hit_path := sprite.sprite_frames.get_frame_texture(&"hit", 0).resource_path
	var death_path := sprite.sprite_frames.get_frame_texture(&"death", 16).resource_path
	var idle_scale := sprite.scale.x
	var shadow := view.get_node("Shadow") as Node2D
	var shadow_scale := shadow.scale.x
	sprite.sync(body, 0.016)
	body.position += Vector2(2.0, 0.0)
	sprite.sync(body, 0.016)
	sprite.apply_body(1.0, false, -1.0)
	var walking := sprite.animation == &"walk"
	var walk_scale := sprite.scale.x
	view.play_attack()
	var attack_scale := sprite.scale.x
	var swinging := sprite.animation == &"attack" and sprite.frame == 0
	sprite.emit_signal("animation_finished")
	view.set_recoil_direction(Vector2.RIGHT)
	view.play_hit(7)
	var light := sprite.animation != &"hit" and is_equal_approx(view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	view.play_hit(8)
	var at_line := sprite.animation != &"hit" and is_equal_approx(view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	view.play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
	var heavy := sprite.animation == &"hit" and view.jolt_offset() == Vector2.ZERO
	var hit_scale := sprite.scale.x
	view.play_death()
	sprite.frame = 16
	sprite.emit_signal("animation_finished")
	view._process(1.0)
	_check(
		"the Human Slave idle, walk, attack, hit and death clips play from his frames",
		sprite.sprite_frames.get_frame_count(&"idle") == 9 and sprite.sprite_frames.get_frame_count(&"walk") == 17 and sprite.sprite_frames.get_frame_count(&"attack") == 17 and sprite.sprite_frames.get_frame_count(&"hit") == 17 and sprite.sprite_frames.get_frame_count(&"death") == 17 and is_equal_approx(sprite.sprite_frames.get_animation_speed(&"death"), 18.0) and not sprite.sprite_frames.get_animation_loop(&"death") and idle_path.ends_with("slave_idle_01.png") and walk_path.ends_with("slave_walk_01.png") and attack_path.ends_with("slave_attack_01.png") and hit_path.ends_with("slave_hit_01.png") and death_path.ends_with("slave_death_17.png") and swinging and light and at_line and heavy and sprite.animation == &"death" and sprite.frame == 16 and is_equal_approx(sprite.scale.x, 0.45) and is_equal_approx(sprite.modulate.a, 1.0) and is_equal_approx(sprite.position.y, -119.0 * 0.45) and body.position == Vector2(402.0, 400.0)
	)
	var death_scale := sprite.scale.x
	var slave_data := load("res://data/units/slave.tres") as UnitData
	var knight_sheet := UnitBattleSprite.presentation_for(&"knight")
	var bug_sheet := UnitBattleSprite.presentation_for(&"slimebug")
	var queen_sheet := UnitBattleSprite.presentation_for(&"scumqueen")
	var bucket_sheet := UnitBattleSprite.presentation_for(&"scumbucket")
	_check(
		"the Human Slave draws at 90 percent of his previous size and the other units keep theirs",
		is_equal_approx(sheet.visual_scale, 0.5 * 0.9) and is_equal_approx(idle_scale, 0.45) and walking and is_equal_approx(walk_scale, 0.45) and is_equal_approx(attack_scale, 0.45) and is_equal_approx(hit_scale, 0.45) and is_equal_approx(death_scale, 0.45) and is_equal_approx(shadow_scale, 0.45) and is_equal_approx(sprite.position.y, -119.0 * 0.45) and is_equal_approx(slave_data.body_radius, 14.0) and is_equal_approx(slave_data.move_speed, 63.0) and is_equal_approx(slave_data.attack_range, 8.0) and is_equal_approx(BattleSimulation.ESCORT_RING, 78.0) and is_equal_approx(knight_sheet.visual_scale, 0.5) and is_equal_approx(bug_sheet.visual_scale, 0.36) and is_equal_approx(queen_sheet.visual_scale, 0.56) and is_equal_approx(bucket_sheet.visual_scale, 0.44)
	)
	view.queue_free()


func _test_scumqueen_presentation() -> void:
	print("--- scumqueen presentation ---")
	var sheet := UnitBattleSprite.presentation_for(&"scumqueen")
	var idle: UnitClip = sheet.clip(&"idle") if sheet != null else null
	var walk: UnitClip = sheet.clip(&"walk") if sheet != null else null
	var attack: UnitClip = sheet.clip(&"attack") if sheet != null else null
	var hit: UnitClip = sheet.clip(&"hit") if sheet != null else null
	var death: UnitClip = sheet.clip(&"death") if sheet != null else null
	_check(
		"the Scumqueen presentation loads five clips and holds the death frame",
		sheet != null and sheet.unit_id == &"scumqueen" and sheet.mirror_artwork and idle != null and idle.last_frame == 17 and is_equal_approx(idle.fps, 8.0) and idle.loop and walk != null and walk.folder == "walk" and walk.last_frame == 17 and is_equal_approx(walk.fps, 9.0) and walk.loop and attack != null and attack.last_frame == 17 and is_equal_approx(attack.fps, 11.0) and not attack.loop and attack.contact_frame == 0 and attack.release_frame == 13 and hit != null and hit.last_frame == 17 and is_equal_approx(hit.fps, 14.0) and not hit.loop and death != null and death.last_frame == 21 and is_equal_approx(death.fps, 18.0) and not death.loop and sheet.death_holds_frame and sheet.hit_animation_threshold == 12 and is_equal_approx(sheet.visual_scale, 0.56) and is_equal_approx(sheet.ground_offset, 114.0) and is_equal_approx(sheet.melee_lunge_distance, 0.0)
	)
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var data := UnitData.new()
	data.id = &"scumqueen"
	data.display_name = "Scumqueen"
	var body := sim.add_unit(data, _strike(), BattleUnit.Team.FRIENDLY, Vector2(480.0, 400.0))
	var view := UnitView.new()
	root.add_child(view)
	view.setup(body)
	view.set_process(false)
	var sprite := view.get_node("UnitSprite") as UnitBattleSprite
	var idle_path := sprite.sprite_frames.get_frame_texture(&"idle", 0).resource_path
	var walk_path := sprite.sprite_frames.get_frame_texture(&"walk", 16).resource_path
	var attack_path := sprite.sprite_frames.get_frame_texture(&"attack", 0).resource_path
	var hit_path := sprite.sprite_frames.get_frame_texture(&"hit", 0).resource_path
	var death_path := sprite.sprite_frames.get_frame_texture(&"death", 20).resource_path
	var shadow := view.get_node("Shadow") as Node2D
	var planted := is_equal_approx(sprite.position.y, -114.0 * 0.56) and sprite.flip_h and is_equal_approx(shadow.position.x, 4.0 * 0.56)
	view.play_attack()
	var swinging := sprite.animation == &"attack" and sprite.frame == 0 and sprite.flip_h
	sprite.emit_signal("animation_finished")
	view.set_recoil_direction(Vector2.RIGHT)
	view.play_hit(11)
	var light := sprite.animation != &"hit" and is_equal_approx(view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	view.play_hit(12)
	var at_line := sprite.animation != &"hit" and is_equal_approx(view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	view.play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
	var heavy := sprite.animation == &"hit" and view.jolt_offset() == Vector2.ZERO and sprite.flip_h
	view.play_death()
	sprite.frame = 20
	sprite.emit_signal("animation_finished")
	view._process(1.0)
	body.facing = Vector2.LEFT
	sprite.sync(body, 0.0)
	var turned := not sprite.flip_h and is_equal_approx(sprite.position.y, -114.0 * 0.56) and is_equal_approx(shadow.position.x, -4.0 * 0.56)
	_check(
		"the Scumqueen idle, walk, attack, hit and death clips play from her frames",
		sprite.sprite_frames.get_frame_count(&"idle") == 17 and sprite.sprite_frames.get_frame_count(&"walk") == 17 and sprite.sprite_frames.get_frame_count(&"attack") == 17 and sprite.sprite_frames.get_frame_count(&"hit") == 17 and sprite.sprite_frames.get_frame_count(&"death") == 21 and idle_path.ends_with("scumqueen_idle_01.png") and walk_path.ends_with("scumqueen_walk_17.png") and attack_path.ends_with("scumqueen_attack_01.png") and hit_path.ends_with("scumqueen_hit_01.png") and death_path.ends_with("scumqueen_death_21.png") and planted and swinging and light and at_line and heavy and turned and sprite.animation == &"death" and sprite.frame == 20 and is_equal_approx(sprite.scale.x, 0.56) and is_equal_approx(sprite.modulate.a, 1.0) and body.position == Vector2(480.0, 400.0)
	)
	view.queue_free()


func _test_scumqueen_combat() -> void:
	print("--- scumqueen combat ---")
	var data := _unit(&"scumqueen")
	var ability: AbilityData = _content.get_ability(&"scumqueen_throw")
	var profile: ProjectileProfile = null if ability == null else ability.projectile_profile
	var attack_clip := UnitBattleSprite.presentation_for(&"scumqueen").clip(&"attack")
	var fresh := ArmyState.new()
	_check(
		"the Scumqueen is a provisional ranged thrower and is not recruitable",
		data != null and data.display_name == "Scumqueen" and data.max_health == 125 and data.attack == 9 and data.defense == 4 and is_equal_approx(data.move_speed, 60.0) and is_equal_approx(data.attack_range, 220.0) and is_equal_approx(data.preferred_distance, 150.0) and is_equal_approx(data.attack_speed, 1.0) and is_equal_approx(data.body_radius, 52.0) and data.ability_ids == [&"scumqueen_throw"] and data.signature_ability == null and data.family_id == &"goblin_infantry" and data.combat_role == &"ranged" and not fresh.is_available(&"scumqueen") and not fresh.is_tracked(&"scumqueen") and UnitEvolution.recipes_for(_content, &"scumqueen").is_empty() and ability != null and ability.kind == AbilityData.Kind.RANGED and ability.power == 0 and is_equal_approx(ability.cooldown, 1.8) and ability.projectile_speed == 0.0 and profile != null and profile.trajectory == ProjectileProfile.Trajectory.ARC and profile.impact == ProjectileProfile.Impact.UNIT and profile.release_frame == 13 and is_equal_approx(profile.release_fps, 11.0) and profile.impact_damage == 0 and profile.impact_radius == 0.0 and attack_clip != null and attack_clip.release_frame == 13
	)

	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var queen := sim.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	var knight := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(508.0, 400.0))
	var bystander := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(508.0, 480.0))
	knight.move_speed = 0.0
	bystander.move_speed = 0.0
	_quiet_slaves(sim)
	var knight_before := knight.health
	var bystander_before := bystander.health
	var armed_at := -1.0
	var released_at := -1.0
	while sim.tick_count < 200 and released_at < 0.0:
		sim.tick()
		if armed_at < 0.0 and queen.attack_motion_remaining > 0.0:
			armed_at = sim.elapsed
		if not sim.projectiles.is_empty():
			released_at = sim.elapsed
	var shot: Projectile = null if sim.projectiles.is_empty() else sim.projectiles[0]
	var expected_wait := float(profile.release_frame - 1) / profile.release_fps
	var one_release := shot != null and sim.projectiles.size() == 1 and shot.impact == Projectile.Impact.UNIT and shot.target_id == knight.id and shot.damage == 6 and shot.impact_radius == 0.0 and armed_at >= 0.0 and absf(released_at - armed_at - expected_wait) < BattleSimulation.TICK_SECONDS
	sim.release_armed_throw(queen.id)
	sim.tick()
	_check(
		"frame 13 releases one throw and a second release does not fire again",
		one_release and sim.projectiles.size() == 1 and is_equal_approx(queen.attack_cooldown, 1.8)
	)
	var guard := 0
	while shot != null and shot.active and guard < 80:
		sim.tick()
		guard += 1
	_check(
		"the throw hits the aimed knight for attack minus defence and does not splash",
		shot != null and shot.arrived and shot.hit and not shot.active and knight.health == knight_before - 6 and bystander.health == bystander_before and sim.effects.is_empty() and queen.target_id == knight.id
	)

	var evaded := BattleSimulation.new(BattleSetup.ARENA)
	var thrower := evaded.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	var slippery := evaded.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(508.0, 400.0))
	slippery.move_speed = 0.0
	slippery.evasion = 1.0
	_quiet_slaves(evaded)
	var slippery_before := slippery.health
	var evasive_shot: Projectile = null
	while evaded.tick_count < 200 and evasive_shot == null:
		evaded.tick()
		if not evaded.projectiles.is_empty():
			evasive_shot = evaded.projectiles[0]
	guard = 0
	while evasive_shot != null and evasive_shot.active and guard < 80:
		evaded.tick()
		guard += 1
	_check(
		"a certain evasion still avoids her direct throw",
		thrower.alive and evasive_shot != null and evasive_shot.arrived and not evasive_shot.hit and slippery.health == slippery_before
	)

	var releases: Array[int] = [0]
	var shown := BattleSimulation.new(BattleSetup.ARENA)
	var pictured := shown.add_unit(data, ability, BattleUnit.Team.FRIENDLY, Vector2(480.0, 400.0))
	var picture := UnitView.new()
	root.add_child(picture)
	picture.setup(pictured)
	picture.set_process(false)
	picture.attack_released.connect(func() -> void: releases[0] += 1)
	picture.play_attack()
	var sprite := picture.get_node("UnitSprite") as UnitBattleSprite
	sprite.frame = 11
	sprite.sync(pictured, 0.0)
	var before_release := releases[0]
	sprite.frame = 12
	sprite.sync(pictured, 0.0)
	var on_release := releases[0]
	sprite.sync(pictured, 0.0)
	_check(
		"the attack picture signals the release on frame 13 and only once",
		before_release == 0 and on_release == 1 and releases[0] == 1
	)
	picture.queue_free()

	var trial: TrialData = _content.get_trial(&"scumqueen_field")
	var field := BattleSetup.create_defined_trial(_content, trial)
	var boss: BattleUnit = null
	var foes := 0
	if field != null:
		for unit in field.units:
			if unit.data.id == &"scumqueen":
				boss = unit
			elif unit.team == BattleUnit.Team.ENEMY and unit.data.id == &"slimebug":
				foes += 1
	var spawned_at_centre := boss != null and boss.group_id == BattleUnit.NO_GROUP and boss.position.distance_to(Vector2(360.0, 400.0)) < 0.01
	var start_x := boss.position.x if boss != null else 0.0
	if field != null:
		_tick_for(field, 0.5)
	_check(
		"the Scumqueen field lets her fight ungrouped and walk toward the nearest enemy",
		trial != null and trial.validate(_content).is_empty() and field != null and field.groups.size() == 1 and foes == 3 and spawned_at_centre and boss.position.x > start_x + 20.0 and boss.target_id != BattleUnit.NO_TARGET and field.units[boss.target_id].team == BattleUnit.Team.ENEMY
	)


func _test_scumqueen_slaves() -> void:
	print("--- scumqueen slaves ---")
	var data := _unit(&"slave")
	var army := ArmyState.new()
	_check(
		"the Human Slave is a provisional melee soldier outside the roster",
		data != null and data.id == &"slave" and data.display_name == "Human Slave" and data.max_health == 30 and data.attack == 4 and data.defense == 0 and is_equal_approx(data.move_speed, 63.0) and data.move_speed > _unit(&"scumqueen").move_speed and is_equal_approx(_unit(&"scumqueen").move_speed, 60.0) and is_equal_approx(data.body_radius, 14.0) and is_equal_approx(data.attack_range, 8.0) and is_equal_approx(data.attack_speed, 1.0) and data.ability_ids == [&"strike"] and data.family_id == &"" and data.signature_ability == null and not data.poison_immune and not army.is_available(&"slave") and not army.is_tracked(&"slave") and UnitEvolution.recipes_for(_content, &"slave").is_empty() and not UnitCatalog.is_visible(army, data)
	)

	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var returned := sim.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 300.0))
	var slave_ids := sim.slaves_of(returned.id)
	var identity := slave_ids.size() == BattleSimulation.SLAVE_COUNT
	var ungrouped := true
	var spots := true
	var offsets := BattleSimulation.slave_spawn_offsets(returned.facing)
	for index in slave_ids.size():
		var slave: BattleUnit = sim.units[slave_ids[index]]
		if slave.data != data or slave.data.id != &"slave" or slave.team != returned.team or slave.health != 30 or slave.attack != 4 or slave.defense != 0 or not is_equal_approx(slave.move_speed, 63.0) or not is_equal_approx(slave.radius, 14.0):
			identity = false
		if slave.group_id != BattleUnit.NO_GROUP:
			ungrouped = false
		var expected: Vector2 = returned.position + offsets[index]
		var ahead := (slave.position - returned.position).dot(returned.facing) > 0.0
		var minimum := returned.radius + slave.radius + BattleSimulation.PERSONAL_SPACE
		if slave.position.distance_to(expected) > 0.01 or not is_equal_approx(slave.position.distance_to(returned.position), BattleSimulation.ESCORT_RING) or slave.position.distance_to(returned.position) < minimum or not ahead:
			spots = false
	var centre_leads := offsets[1].dot(returned.facing) > offsets[0].dot(returned.facing) + 8.0 and is_equal_approx(offsets[0].dot(returned.facing), offsets[2].dot(returned.facing))
	var flanks_mirror := is_equal_approx(offsets[0].dot(returned.facing.orthogonal()), -offsets[2].dot(returned.facing.orthogonal())) and absf(offsets[0].dot(returned.facing.orthogonal())) > 30.0
	spots = spots and centre_leads and flanks_mirror
	var kept_id := returned.id == 0 and sim.units[returned.id] == returned and slave_ids.size() == 3 and slave_ids[0] == 1 and slave_ids[1] == 2 and slave_ids[2] == 3
	_check(
		"adding a Scumqueen keeps her id and spawns three ungrouped Slaves ahead of her",
		kept_id and sim.units.size() == 4 and identity and ungrouped and spots
	)

	var before_foot := sim.units.size()
	var footman := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(100.0, 100.0))
	var bucket := sim.add_unit(_unit(&"scumbucket"), _content.get_ability(&"sludge"), BattleUnit.Team.ENEMY, Vector2(900.0, 100.0))
	_check(
		"a Footman and a Scumbucket do not spawn Slaves",
		footman.id == before_foot and bucket.id == before_foot + 1 and sim.units.size() == before_foot + 2 and sim.slaves_of(footman.id).is_empty() and sim.slaves_of(bucket.id).is_empty() and sim.slaves_of(returned.id).size() == 3
	)

	var second := sim.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, Vector2(700.0, 300.0))
	var second_ids := sim.slaves_of(second.id)
	var first_ids := sim.slaves_of(returned.id)
	var shared := false
	var second_spots := second_ids.size() == 3
	var second_offsets := BattleSimulation.slave_spawn_offsets(second.facing)
	for index in second_ids.size():
		var escort: BattleUnit = sim.units[second_ids[index]]
		if first_ids.has(second_ids[index]) or escort.data.id != &"slave" or escort.group_id != BattleUnit.NO_GROUP:
			shared = true
		if escort.position.distance_to(second.position + second_offsets[index]) > 0.01:
			second_spots = false
	var lone_field := BattleSimulation.new(BattleSetup.ARENA)
	var lone := lone_field.add_unit(data, _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0))
	_check(
		"a second Scumqueen gets her own three Slaves, and a Slave does not spawn more",
		second.id == bucket.id + 1 and sim.units[second.id] == second and second_ids.size() == 3 and first_ids.size() == 3 and second_ids[0] == second.id + 1 and not shared and second_spots and sim.units.size() == second.id + 4 and lone.id == 0 and lone_field.units.size() == 1 and lone_field.slaves_of(lone.id).is_empty()
	)

	var scene: PackedScene = load("res://scenes/battle/unit_view.tscn")
	var attached := true
	var view_count := 0
	for index in range(returned.id, first_ids[2] + 1):
		var view: UnitView = scene.instantiate()
		root.add_child(view)
		view.setup(sim.units[index])
		view.set_process(false)
		view_count += 1
		if sim.units[index].data.id == &"slave":
			var sprite := view.get_node_or_null("UnitSprite") as UnitBattleSprite
			if sprite == null or sprite.presentation == null or sprite.presentation.unit_id != &"slave" or sprite.sprite_frames.get_frame_count(&"idle") != 9 or sprite.sprite_frames.get_frame_count(&"walk") != 17 or sprite.sprite_frames.get_frame_count(&"attack") != 17 or sprite.sprite_frames.get_frame_count(&"hit") != 17 or sprite.sprite_frames.get_frame_count(&"death") != 17:
				attached = false
			else:
				var idle_path := sprite.sprite_frames.get_frame_texture(&"idle", 0).resource_path
				var walk_path := sprite.sprite_frames.get_frame_texture(&"walk", 0).resource_path
				var attack_path := sprite.sprite_frames.get_frame_texture(&"attack", 0).resource_path
				var hit_path := sprite.sprite_frames.get_frame_texture(&"hit", 0).resource_path
				var death_path := sprite.sprite_frames.get_frame_texture(&"death", 16).resource_path
				if not idle_path.ends_with("slave_idle_01.png") or not walk_path.ends_with("slave_walk_01.png") or not attack_path.ends_with("slave_attack_01.png") or not hit_path.ends_with("slave_hit_01.png") or not death_path.ends_with("slave_death_17.png"):
					attached = false
		view.queue_free()
	_check(
		"unit views attached from the Scumqueen's index include each Slave presentation",
		attached and view_count == 4 and first_ids[0] == returned.id + 1 and first_ids[2] == returned.id + 3
	)


func _escort_ready(sim: BattleSimulation, queen_id: int) -> bool:
	var queen := sim.get_unit(queen_id)
	if queen == null:
		return false
	var ids := sim.slaves_of(queen_id)
	if ids.size() != BattleSimulation.SLAVE_COUNT:
		return false
	for slave_id in ids:
		var slave := sim.get_unit(slave_id)
		if slave == null or not slave.alive or slave.group_id != BattleUnit.NO_GROUP or slave.leader_id != queen_id:
			return false
		if slave.position.distance_to(sim.escort_slot(queen_id, slave_id)) > BattleSimulation.SLAVE_FOLLOW_DEAD_ZONE:
			return false
		if slave.position.distance_to(queen.position) <= slave.radius + queen.radius:
			return false
		if (slave.position - queen.position).dot(queen.facing) <= 0.0:
			return false
	for left in ids.size():
		for right in range(left + 1, ids.size()):
			var a := sim.get_unit(ids[left])
			var b := sim.get_unit(ids[right])
			if a.position.distance_to(b.position) <= a.radius + b.radius:
				return false
	return true


func _escort_bodies_clear(sim: BattleSimulation, queen_id: int) -> bool:
	var queen := sim.get_unit(queen_id)
	if queen == null:
		return false
	var ids := sim.slaves_of(queen_id)
	for slave_id in ids:
		var slave := sim.get_unit(slave_id)
		if slave == null or slave.position.distance_to(queen.position) < slave.radius + queen.radius - 0.5:
			return false
	for left in ids.size():
		for right in range(left + 1, ids.size()):
			var a := sim.get_unit(ids[left])
			var b := sim.get_unit(ids[right])
			if a.position.distance_to(b.position) < a.radius + b.radius - 0.5:
				return false
	return true


func _test_scumqueen_escort() -> void:
	print("--- scumqueen escort ---")
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var anchor := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1100.0, 360.0), sim)
	var queen := sim.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 360.0))
	queen.move_speed = 0.0
	queen.attack_range = 0.0
	queen.cooldown_remaining = 100.0
	var ids := sim.slaves_of(queen.id)
	var listed := ids.duplicate()
	queen.position += Vector2(280.0, 0.0)
	var origins: Array[Vector2] = []
	for slave_id in ids:
		origins.append(sim.get_unit(slave_id).position)
	var gaps: Array[float] = []
	for index in ids.size():
		gaps.append(origins[index].distance_to(sim.escort_slot(queen.id, ids[index])))
	sim.tick()
	var paced := true
	var walked := true
	for index in ids.size():
		var slave := sim.get_unit(ids[index])
		var moved := slave.position.distance_to(origins[index])
		var remaining := slave.position.distance_to(sim.escort_slot(queen.id, ids[index]))
		var step := slave.move_speed * BattleSimulation.TICK_SECONDS
		if not is_equal_approx(slave.move_step_requested, step) or not is_equal_approx(slave.move_speed, 63.0):
			paced = false
		if moved <= 0.0 or moved > step + BattleSimulation.MAX_SEPARATION_PER_TICK + 0.01 or remaining > gaps[index] - 0.2 or remaining < 100.0:
			walked = false
	_check("slaves walk toward the escort slots at their normal speed and do not teleport", paced and walked and ids == listed)

	_tick_for(sim, 12.0)
	var settled := _escort_ready(sim, queen.id)
	var planted: Array[Vector2] = []
	for slave_id in ids:
		planted.append(sim.get_unit(slave_id).position)
	_tick_for(sim, 0.5)
	var still := true
	for index in ids.size():
		if sim.get_unit(ids[index]).position.distance_to(planted[index]) > 1.0:
			still = false
	_check("slaves settle inside the follow dead zone and stay there", settled and still and _escort_ready(sim, queen.id) and sim.slaves_of(queen.id) == listed)

	var followed := true
	for _step in 90:
		queen.position += Vector2(1.0, 0.0)
		sim.tick()
		if sim.result != BattleSimulation.Result.ONGOING:
			followed = false
			break
	for index in ids.size():
		var slave := sim.get_unit(ids[index])
		if slave.position.x <= planted[index].x or slave.leader_id != queen.id or slave.target_id != BattleUnit.NO_TARGET:
			followed = false
	_tick_for(sim, 3.0)
	_check(
		"slaves follow a moving Scumqueen and settle again when she stops",
		followed and _escort_ready(sim, queen.id) and anchor.health == anchor.max_health and sim.slaves_of(queen.id) == listed
	)

	var yaw_sim := BattleSimulation.new(BattleSetup.ARENA)
	var yaw_foe := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1100.0, 400.0), yaw_sim)
	var yaw_queen := yaw_sim.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(360.0, 400.0))
	var yaw_ids := yaw_sim.slaves_of(yaw_queen.id)
	var bottom_y := yaw_sim.get_unit(yaw_ids[2]).position.y
	var bottom_is_last := yaw_sim.get_unit(yaw_ids[0]).position.y < bottom_y and yaw_sim.get_unit(yaw_ids[1]).position.y < bottom_y
	for _step in 90:
		yaw_sim.tick()
	yaw_foe.position = Vector2(yaw_queen.position.x + 420.0, yaw_queen.position.y + 90.0)
	var kept := true
	var ahead := true
	for _step in 8:
		var lower := yaw_sim.get_unit(yaw_ids[2])
		yaw_sim.tick()
		var march := yaw_queen.facing
		if lower.target_id != BattleUnit.NO_TARGET or lower.facing.dot(march) <= 0.5:
			kept = false
		if (lower.position - yaw_queen.position).dot(march) <= 0.0:
			ahead = false
		if lower.position.distance_to(yaw_sim.escort_slot(yaw_queen.id, yaw_ids[2])) > 36.0:
			ahead = false
	_check(
		"the lower escort keeps the march facing through a sideways slot correction",
		bottom_is_last and kept and ahead
	)

	anchor.position = queen.position + Vector2(-400.0, 0.0)
	_tick_for(sim, 8.0)
	var turned := queen.facing.x < 0.0 and _escort_ready(sim, queen.id)
	_check(
		"slaves move ahead of her when she turns and stay ungrouped",
		turned and sim.groups.is_empty() and anchor.health == anchor.max_health
	)

	var right_slots := BattleSimulation.slave_spawn_offsets(Vector2.RIGHT)
	var left_slots := BattleSimulation.slave_spawn_offsets(Vector2.LEFT)
	var up_slots := BattleSimulation.slave_spawn_offsets(Vector2.UP)
	var slot_turn := true
	for index in 3:
		var quarter := Vector2(right_slots[index].y, -right_slots[index].x)
		if right_slots[index].distance_to(-left_slots[index]) > 0.01 or quarter.distance_to(up_slots[index]) > 0.01:
			slot_turn = false
	var flank_gap := right_slots[1].distance_to(right_slots[0])
	_check(
		"escort slots stay a forward triangle and rotate with facing",
		slot_turn and right_slots[1].x > right_slots[0].x + 8.0 and is_equal_approx(right_slots[0].y, -right_slots[2].y) and flank_gap > 38.0 and right_slots[0].distance_to(right_slots[2]) > 38.0
	)

	var spin := BattleSimulation.new(BattleSetup.ARENA)
	var marker := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1400.0, 500.0), spin)
	var turning := spin.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(500.0, 500.0))
	_park_queen(turning)
	var spin_ids := spin.slaves_of(turning.id)
	var spin_listed := spin_ids.duplicate()
	for slave_id in spin_ids:
		spin.get_unit(slave_id).attack_range = 0.0
	var aims: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.RIGHT]
	var spin_ok := true
	for pass_index in aims.size():
		var aim := aims[pass_index]
		marker.position = turning.position + aim * 800.0
		var arrived := false
		for _step in 600:
			spin.tick()
			if not _escort_bodies_clear(spin, turning.id):
				spin_ok = false
			if _escort_ready(spin, turning.id) and turning.facing.dot(aim) > 0.9 and spin.slaves_of(turning.id) == spin_listed:
				arrived = true
				break
		if not arrived:
			spin_ok = false
	var held_walk := true
	marker.position = turning.position + Vector2(900.0, 0.0)
	for _step in 90:
		turning.position += Vector2.RIGHT
		spin.tick()
		if not _escort_bodies_clear(spin, turning.id) or not _escort_ready(spin, turning.id):
			held_walk = false
	marker.position = turning.position + Vector2(-900.0, 0.0)
	for _step in 40:
		turning.position += Vector2.LEFT
		spin.tick()
		if not _escort_bodies_clear(spin, turning.id):
			spin_ok = false
	var recovered := false
	for _step in 700:
		spin.tick()
		if not _escort_bodies_clear(spin, turning.id):
			spin_ok = false
		if _escort_ready(spin, turning.id) and turning.facing.x < -0.9 and spin.slaves_of(turning.id) == spin_listed:
			recovered = true
			break
	_check("the forward escort reforms when she turns while stopped or walking", spin_ok and held_walk and recovered)

	var budget_sim := BattleSimulation.new(Rect2(-30000.0, -8000.0, 60000.0, 16000.0))
	var budget_foe := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(400.0, 400.0), budget_sim)
	var budget_queen := budget_sim.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(1100.0, 400.0))
	_park_queen(budget_queen)
	var budget_ids := budget_sim.slaves_of(budget_queen.id)
	var budget_listed := budget_ids.duplicate()
	for slave_id in budget_ids:
		budget_sim.get_unit(slave_id).attack_range = 0.0
	budget_foe.position = budget_queen.position + Vector2(800.0, 0.0)
	var budget_clear := true
	var formed := false
	for _step in 800:
		budget_sim.tick()
		if not _escort_bodies_clear(budget_sim, budget_queen.id):
			budget_clear = false
		if _escort_ready(budget_sim, budget_queen.id) and budget_queen.facing.x > 0.9 and budget_sim.slaves_of(budget_queen.id) == budget_listed:
			formed = true
			break
	for _step in 1500:
		budget_foe.position = budget_queen.position + Vector2(-900.0, 0.0)
		budget_queen.position += Vector2(-1.0, 0.0)
		budget_sim.tick()
		if not _escort_bodies_clear(budget_sim, budget_queen.id):
			budget_clear = false
	for _step in 1500:
		budget_foe.position = budget_queen.position + Vector2(900.0, 0.0)
		budget_queen.position += Vector2(1.0, 0.0)
		budget_sim.tick()
		if not _escort_bodies_clear(budget_sim, budget_queen.id):
			budget_clear = false
	var about_face := false
	for _step in 8000:
		budget_foe.position = budget_queen.position + Vector2(-900.0, 0.0)
		budget_queen.position += Vector2(-1.0, 0.0)
		budget_sim.tick()
		if not _escort_bodies_clear(budget_sim, budget_queen.id):
			budget_clear = false
		if _escort_ready(budget_sim, budget_queen.id) and budget_queen.facing.x < -0.9 and budget_sim.slaves_of(budget_queen.id) == budget_listed:
			about_face = true
			break
	var about_again := false
	for _step in 8000:
		budget_foe.position = budget_queen.position + Vector2(900.0, 0.0)
		budget_queen.position += Vector2(1.0, 0.0)
		budget_sim.tick()
		if not _escort_bodies_clear(budget_sim, budget_queen.id):
			budget_clear = false
		if _escort_ready(budget_sim, budget_queen.id) and budget_queen.facing.x > 0.9 and budget_sim.slaves_of(budget_queen.id) == budget_listed:
			about_again = true
			break
	_check(
		"slaves keep pace around a full-speed about-face and return to their own slots",
		formed and about_face and about_again and budget_clear
	)

	var field := BattleSimulation.new(BattleSetup.ARENA)
	var east := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(700.0, 200.0), field)
	var west := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(400.0, 520.0), field)
	var alpha := field.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(320.0, 200.0))
	var beta := field.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, Vector2(960.0, 520.0))
	alpha.move_speed = 0.0
	alpha.attack_range = 0.0
	alpha.cooldown_remaining = 100.0
	beta.move_speed = 0.0
	beta.attack_range = 0.0
	beta.cooldown_remaining = 100.0
	var alpha_ids := field.slaves_of(alpha.id)
	var beta_ids := field.slaves_of(beta.id)
	var alpha_x: Array[float] = []
	var beta_x: Array[float] = []
	for slave_id in alpha_ids:
		alpha_x.append(field.get_unit(slave_id).position.x)
	for slave_id in beta_ids:
		beta_x.append(field.get_unit(slave_id).position.x)
	for _step in 70:
		alpha.position += Vector2(1.0, 0.0)
		beta.position += Vector2(-1.0, 0.0)
		field.tick()
	var parted := true
	for index in alpha_ids.size():
		var slave := field.get_unit(alpha_ids[index])
		if slave.position.x <= alpha_x[index] or slave.leader_id != alpha.id:
			parted = false
	for index in beta_ids.size():
		var slave := field.get_unit(beta_ids[index])
		if slave.position.x >= beta_x[index] or slave.leader_id != beta.id:
			parted = false
	_tick_for(field, 3.0)
	var own_slots := _escort_ready(field, alpha.id) and _escort_ready(field, beta.id)
	var separate := true
	for slave_id in alpha_ids:
		var slave := field.get_unit(slave_id)
		if slave.position.distance_to(alpha.position) >= slave.position.distance_to(beta.position):
			separate = false
	for slave_id in beta_ids:
		var slave := field.get_unit(slave_id)
		if slave.position.distance_to(beta.position) >= slave.position.distance_to(alpha.position):
			separate = false
	_check(
		"two Scumqueens keep independent ungrouped entourages",
		parted and own_slots and separate and field.groups.is_empty() and east.health == east.max_health and west.health == west.max_health and field.slaves_of(alpha.id) == alpha_ids and field.slaves_of(beta.id) == beta_ids
	)


func _park_queen(queen: BattleUnit) -> void:
	queen.move_speed = 0.0
	queen.attack_range = 0.0
	queen.cooldown_remaining = 100.0


func _test_friendly_routing() -> void:
	print("--- friendly routing ---")
	var queen_data := _unit(&"scumqueen")
	var foot_data := _unit(&"footman")
	_check(
		"the Scumqueen body is larger than infantry and the other footprints stay put",
		is_equal_approx(queen_data.body_radius, 52.0) and is_equal_approx(foot_data.body_radius, BattleUnit.DEFAULT_RADIUS) and is_equal_approx(_unit(&"slave").body_radius, 14.0) and is_equal_approx(_unit(&"knight").body_radius, BattleUnit.DEFAULT_RADIUS) and is_equal_approx(queen_data.attack_range, 220.0) and is_equal_approx(BattleSimulation.SLAVE_LEASH, 300.0) and is_equal_approx(BattleSimulation.SLAVE_ENGAGE_RADIUS, 200.0)
	)

	var meet := BattleSimulation.new(BattleSetup.ARENA)
	var queen := meet.add_unit(queen_data, _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, Vector2(640.0, 400.0))
	_park_queen(queen)
	queen.preferred_distance = 0.0
	for slave_id in meet.slaves_of(queen.id):
		var parked := meet.get_unit(slave_id)
		parked.move_speed = 0.0
		parked.attack_range = 0.0
		parked.position = Vector2(1180.0, 40.0 + float(slave_id) * 24.0)
	var foot := meet.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(260.0, 400.0))
	var weapon := foot.attack_range
	var overlapped := false
	var in_reach := false
	var closest := INF
	for _step in 420:
		meet.tick()
		var gap := foot.position.distance_to(queen.position)
		closest = minf(closest, gap)
		if gap < foot.radius + queen.radius - 0.75:
			overlapped = true
		if gap - foot.radius - queen.radius <= weapon + BattleSimulation.REACH_EPSILON:
			in_reach = true
			break
	var edge_now := foot.position.distance_to(queen.position) - foot.radius - queen.radius
	_check(
		"a melee soldier stops at weapon reach beyond both bodies",
		in_reach and not overlapped and edge_now <= weapon + 1.0 and edge_now >= weapon - 2.0 and is_equal_approx(foot.attack_range, weapon) and is_equal_approx(queen.radius, 52.0) and is_equal_approx(foot.radius, BattleUnit.DEFAULT_RADIUS) and closest >= foot.radius + queen.radius - 0.75
	)

	var route := BattleSimulation.new(BattleSetup.ARENA)
	var blocker := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(480.0, 360.0), route)
	blocker.radius = 36.0
	var foe := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(760.0, 360.0), route)
	foe.max_health = 500
	foe.health = 500
	var walker := route.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(240.0, 360.0))
	var min_body := INF
	var reversals := 0
	var last_forward := 0.0
	var passed := false
	var gap_at_pass := 0.0
	var drifted := false
	var beside := false
	var arrived := false
	var previous := walker.position
	var blocker_home := blocker.position
	for _step in 700:
		route.tick()
		var gap := walker.position.distance_to(blocker_home)
		min_body = minf(min_body, gap)
		var forward := walker.position.x - previous.x
		if absf(forward) > 0.08 and absf(last_forward) > 0.08 and signf(forward) != signf(last_forward):
			reversals += 1
		if absf(forward) > 0.08:
			last_forward = forward
		if absf(walker.position.x - 480.0) < 36.0 and absf(walker.position.y - 360.0) > 22.0:
			beside = true
		if not passed and walker.position.x > blocker_home.x + blocker.radius:
			passed = true
			gap_at_pass = walker.position.distance_to(foe.position)
		elif passed and walker.position.distance_to(foe.position) > gap_at_pass + 28.0:
			drifted = true
		previous = walker.position
		blocker.position = blocker_home
		var edge := walker.position.distance_to(foe.position) - walker.radius - foe.radius
		if edge <= walker.attack_range + 0.5:
			arrived = true
			break
	_check(
		"a soldier walks around a friendly blocker and keeps going to the enemy",
		passed and arrived and beside and not drifted and reversals <= 8 and min_body >= walker.radius + blocker.radius - 1.0 and blocker.position.distance_to(blocker_home) < 1.0 and walker.position.distance_to(foe.position) < 240.0
	)

	var around := BattleSimulation.new(BattleSetup.ARENA)
	var anchor := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1100.0, 70.0), around)
	var guarded := around.add_unit(queen_data, _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(500.0, 400.0))
	_park_queen(guarded)
	var escort_ids := around.slaves_of(guarded.id)
	var mover_id: int = escort_ids[1]
	for slave_id in escort_ids:
		if slave_id == mover_id:
			continue
		var other := around.get_unit(slave_id)
		other.move_speed = 0.0
		other.attack_range = 0.0
		other.position = Vector2(70.0, 70.0 + float(slave_id))
	var mover := around.get_unit(mover_id)
	mover.position = guarded.position + Vector2(-96.0, 0.0)
	var slot := around.escort_slot(guarded.id, mover_id)
	var settled := false
	var slave_overlap := false
	var pushing := 0
	var last_point := mover.position
	for _step in 480:
		around.tick()
		var gap := mover.position.distance_to(guarded.position)
		if gap < mover.radius + guarded.radius - 0.75:
			slave_overlap = true
		var step := mover.position - last_point
		var into := guarded.position - mover.position
		if gap < mover.radius + guarded.radius + 6.0 and step.length_squared() > 0.01 and step.dot(into) > 0.15:
			pushing += 1
		last_point = mover.position
		if mover.position.distance_to(around.escort_slot(guarded.id, mover_id)) <= BattleSimulation.SLAVE_FOLLOW_DEAD_ZONE:
			settled = true
			break
	_check(
		"a Slave walks around the Scumqueen and settles in the escort slot",
		settled and not slave_overlap and pushing <= 8 and mover.leader_id == guarded.id and mover.group_id == BattleUnit.NO_GROUP and mover.target_id == BattleUnit.NO_TARGET and anchor.health == anchor.max_health and is_equal_approx(BattleSimulation.SLAVE_LEASH, 300.0) and slot.distance_to(guarded.position) > guarded.radius + mover.radius
	)

	var behind := BattleSimulation.new(BattleSetup.ARENA)
	var lookout := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1200.0, 400.0), behind)
	var parked := behind.add_unit(queen_data, _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(500.0, 400.0))
	_park_queen(parked)
	var rear_ids := behind.slaves_of(parked.id)
	var rear_id: int = rear_ids[1]
	for slave_id in rear_ids:
		var slave := behind.get_unit(slave_id)
		slave.attack_range = 0.0
		if slave_id == rear_id:
			slave.position = parked.position - parked.facing * 120.0
		else:
			slave.position = behind.escort_slot(parked.id, slave_id)
	var rear := behind.get_unit(rear_id)
	var rear_start := rear.position.distance_to(behind.escort_slot(parked.id, rear_id))
	var best_slot := rear_start
	var went_around := false
	var rear_overlap := false
	var rear_pushes := 0
	var side_flips := 0
	var held_side := 0
	var rear_last := rear.position
	var rear_home := false
	for _step in 900:
		behind.tick()
		var slot_now := behind.escort_slot(parked.id, rear_id)
		var slot_gap := rear.position.distance_to(slot_now)
		best_slot = minf(best_slot, slot_gap)
		var body_gap := rear.position.distance_to(parked.position)
		if body_gap < rear.radius + parked.radius - 0.75:
			rear_overlap = true
		var stride := rear.position - rear_last
		var into_queen := parked.position - rear.position
		if body_gap < rear.radius + parked.radius + 4.0 and stride.length_squared() > 0.01 and into_queen.length_squared() > 0.01 and stride.normalized().dot(into_queen.normalized()) > 0.35:
			rear_pushes += 1
		if absf(rear.position.y - parked.position.y) > 24.0 and rear.position.x > parked.position.x:
			went_around = true
		if rear.steer_side != 0 and held_side != 0 and rear.steer_side != held_side:
			side_flips += 1
		if rear.steer_side != 0:
			held_side = rear.steer_side
		rear_last = rear.position
		if slot_gap <= BattleSimulation.SLAVE_FOLLOW_DEAD_ZONE:
			rear_home = true
			break
	var others_home := false
	for _wait in 90:
		behind.tick()
		others_home = rear.position.distance_to(behind.escort_slot(parked.id, rear_id)) <= BattleSimulation.SLAVE_FOLLOW_DEAD_ZONE + 4.0
		for slave_id in rear_ids:
			if behind.get_unit(slave_id).position.distance_to(behind.escort_slot(parked.id, slave_id)) > BattleSimulation.SLAVE_FOLLOW_DEAD_ZONE:
				others_home = false
		if others_home:
			break
	_check(
		"the centre Slave goes around the Scumqueen to the forward slot without oscillating",
		rear_home and went_around and not rear_overlap and rear_pushes <= 4 and side_flips <= 1 and others_home and best_slot < rear_start * 0.5 and rear.leader_id == parked.id and rear.group_id == BattleUnit.NO_GROUP and lookout.health == lookout.max_health and is_equal_approx(parked.radius, 52.0) and is_equal_approx(rear.move_speed, 63.0)
	)

	var march := BattleSimulation.new(BattleSetup.ARENA)
	_still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1400.0, 400.0), march)
	var walking := march.add_unit(queen_data, _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	_park_queen(walking)
	walking.facing = Vector2.RIGHT
	var march_ids := march.slaves_of(walking.id)
	for slave_id in march_ids:
		var trailing := march.get_unit(slave_id)
		trailing.attack_range = 0.0
		var across := -40.0 if slave_id == march_ids[0] else (40.0 if slave_id == march_ids[2] else 0.0)
		trailing.position = walking.position + Vector2(80.0, across)
	for _step in 180:
		walking.position += Vector2(1.0, 0.0)
		walking.facing = Vector2.RIGHT
		march.tick()
	var reformed := false
	for _step in 720:
		walking.facing = Vector2.RIGHT
		march.tick()
		reformed = true
		for slave_id in march_ids:
			if march.get_unit(slave_id).position.distance_to(march.escort_slot(walking.id, slave_id)) > BattleSimulation.SLAVE_FOLLOW_DEAD_ZONE:
				reformed = false
		if reformed:
			break
	_check("all three Slaves reach their slots after the Scumqueen walks forward", reformed and is_equal_approx(walking.move_speed, 0.0))

	var pace := BattleSimulation.new(BattleSetup.ARENA)
	var pace_foe := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1600.0, 400.0), pace)
	var leader := pace.add_unit(queen_data, _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(420.0, 400.0))
	_park_queen(leader)
	leader.facing = Vector2.RIGHT
	var pace_ids := pace.slaves_of(leader.id)
	var pace_rear: int = pace_ids[1]
	for slave_id in pace_ids:
		var pacing := pace.get_unit(slave_id)
		pacing.attack_range = 0.0
		if slave_id == pace_rear:
			pacing.position = leader.position + Vector2(-90.0, 0.0)
	var pace_unit := pace.get_unit(pace_rear)
	var pace_flips := 0
	var pace_side := 0
	var pace_yanks := 0
	var pace_last := pace_unit.position
	var pace_step := Vector2.ZERO
	var pace_home := false
	var passed_her := false
	for _step in 700:
		leader.facing = Vector2.RIGHT
		pace.tick()
		var stride := pace_unit.position - pace_last
		if stride.length_squared() > 0.0001 and pace_step.length_squared() > 0.0001 and stride.normalized().dot(pace_step.normalized()) < 0.5:
			pace_yanks += 1
		if stride.length_squared() > 0.0001:
			pace_step = stride
		if pace_unit.steer_side != 0 and pace_side != 0 and pace_unit.steer_side != pace_side:
			pace_flips += 1
		if pace_unit.steer_side != 0:
			pace_side = pace_unit.steer_side
		if pace_unit.position.x > leader.position.x + leader.radius:
			passed_her = true
		pace_last = pace_unit.position
		if pace_unit.position.distance_to(pace.escort_slot(leader.id, pace_rear)) <= BattleSimulation.SLAVE_FOLLOW_DEAD_ZONE:
			pace_home = true
			break
	var pace_held := true
	if pace_home:
		for _step in 60:
			leader.position += Vector2(1.0, 0.0)
			leader.facing = Vector2.RIGHT
			pace.tick()
			if pace_unit.position.distance_to(pace.escort_slot(leader.id, pace_rear)) > BattleSimulation.SLAVE_FOLLOW_DEAD_ZONE + 4.0:
				pace_held = false
	var turned_home := false
	var turned_around := false
	for _step in 700:
		pace_foe.position = leader.position + Vector2(-800.0, 0.0)
		leader.facing = Vector2.LEFT
		pace.tick()
		if pace_unit.steer_side != 0:
			turned_around = true
		turned_home = true
		for slave_id in pace_ids:
			var pacing := pace.get_unit(slave_id)
			if pacing.position.distance_to(pace.escort_slot(leader.id, slave_id)) > BattleSimulation.SLAVE_FOLLOW_DEAD_ZONE:
				turned_home = false
			if (pacing.position - leader.position).dot(leader.facing) <= 0.0:
				turned_home = false
		if turned_home:
			break
	_check(
		"a faster Slave holds one side around a moving Scumqueen and returns to the slot",
		pace_home and pace_held and passed_her and pace_flips <= 2 and pace_yanks <= 8 and is_equal_approx(_unit(&"scumqueen").move_speed, 60.0) and is_equal_approx(pace_unit.move_speed, 63.0) and is_equal_approx(leader.radius, 52.0) and is_equal_approx(pace_unit.radius, 14.0)
	)
	_check(
		"Slaves reconsider the route when the Scumqueen reverses and settle ahead of her",
		turned_home and turned_around
	)


func _test_scumqueen_leash() -> void:
	print("--- scumqueen leash ---")
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var keeper := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1200.0, 80.0), sim)
	var queen := sim.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	_park_queen(queen)
	var ids := sim.slaves_of(queen.id)
	var listed := ids.duplicate()
	var foe := _still_soldier(&"footman", BattleUnit.Team.ENEMY, queen.position + Vector2(160.0, 0.0), sim)
	foe.max_health = 400
	foe.health = 400
	var before := foe.health
	_tick_for(sim, 10.0)
	var engaged := foe.health < before and foe.alive
	for slave_id in ids:
		var slave := sim.get_unit(slave_id)
		if slave.group_id != BattleUnit.NO_GROUP or slave.leader_id != queen.id:
			engaged = false
		if slave.target_id != foe.id and slave.target_id != BattleUnit.NO_TARGET:
			engaged = false
	_check("slaves engage an enemy inside the Scumqueen's radius and strike with the melee attack", engaged and keeper.health == keeper.max_health and sim.slaves_of(queen.id) == listed)

	var ranks := BattleSimulation.new(BattleSetup.ARENA)
	_still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1200.0, 80.0), ranks)
	var guarded := ranks.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	_park_queen(guarded)
	var decoy := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0), ranks)
	var attacker := _still_soldier(&"footman", BattleUnit.Team.ENEMY, guarded.position + Vector2(180.0, 30.0), ranks)
	var bystander := _still_soldier(&"footman", BattleUnit.Team.ENEMY, guarded.position + Vector2(90.0, -70.0), ranks)
	attacker.target_id = guarded.id
	bystander.target_id = decoy.id
	ranks.tick()
	var protect := true
	for slave_id in ranks.slaves_of(guarded.id):
		if ranks.get_unit(slave_id).target_id != attacker.id:
			protect = false
	_check("slaves prioritise the enemy who is attacking their Scumqueen", protect and bystander.health == bystander.max_health)

	var spread := BattleSimulation.new(BattleSetup.ARENA)
	_still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1200.0, 80.0), spread)
	var screened := spread.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	_park_queen(screened)
	var first_foe := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(520.0, 400.0), spread)
	var second_foe := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(400.0, 530.0), spread)
	first_foe.target_id = screened.id
	second_foe.target_id = screened.id
	spread.tick()
	var picked: Array[int] = []
	for slave_id in spread.slaves_of(screened.id):
		var choice: int = spread.get_unit(slave_id).target_id
		if not picked.has(choice):
			picked.append(choice)
	var pile := BattleSimulation.new(BattleSetup.ARENA)
	_still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1200.0, 80.0), pile)
	var lone_queen := pile.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	_park_queen(lone_queen)
	var lone_foe := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(520.0, 400.0), pile)
	lone_foe.target_id = lone_queen.id
	pile.tick()
	var piled := true
	for slave_id in pile.slaves_of(lone_queen.id):
		if pile.get_unit(slave_id).target_id != lone_foe.id:
			piled = false
	_check(
		"slaves split similar threats and can still share one target",
		picked.size() == 2 and picked.has(first_foe.id) and picked.has(second_foe.id) and piled
	)

	var touch := BattleSimulation.new(BattleSetup.ARENA)
	_still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1200.0, 80.0), touch)
	var guarded_queen := touch.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	_park_queen(guarded_queen)
	var escort_id: int = touch.slaves_of(guarded_queen.id)[1]
	var escort := touch.get_unit(escort_id)
	escort.position = guarded_queen.position + Vector2(260.0, 0.0)
	var pressed := _still_soldier(&"footman", BattleUnit.Team.ENEMY, escort.position + Vector2(16.0, 0.0), touch)
	var touched_at := escort.position
	touch.tick()
	var defended := escort.target_id == pressed.id and escort.position.distance_to(touched_at) <= BattleSimulation.MAX_SEPARATION_PER_TICK + 0.01
	pressed.position = guarded_queen.position + Vector2(460.0, 0.0)
	touch.tick()
	var released_at := escort.position.x
	var released_gap := escort.position.distance_to(touch.escort_slot(guarded_queen.id, escort_id))
	_tick_for(touch, 2.0)
	_check(
		"a Slave strikes an enemy in melee reach and returns instead of chasing",
		defended and escort.target_id == BattleUnit.NO_TARGET and escort.position.x < released_at and escort.position.distance_to(touch.escort_slot(guarded_queen.id, escort_id)) < released_gap
	)

	var held := BattleSimulation.new(BattleSetup.ARENA)
	_still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(1200.0, 80.0), held)
	var leashed := held.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	_park_queen(leashed)
	var distant := _still_soldier(&"footman", BattleUnit.Team.ENEMY, leashed.position + Vector2(260.0, 0.0), held)
	_tick_for(held, 1.0)
	var ignored := true
	for slave_id in held.slaves_of(leashed.id):
		if held.get_unit(slave_id).target_id != BattleUnit.NO_TARGET:
			ignored = false
	distant.position = leashed.position + Vector2(150.0, 0.0)
	held.tick()
	var chasing := false
	for slave_id in held.slaves_of(leashed.id):
		if held.get_unit(slave_id).target_id == distant.id:
			chasing = true
	distant.position = leashed.position + Vector2(450.0, 0.0)
	held.tick()
	var dropped := true
	var origins: Array[Vector2] = []
	for slave_id in held.slaves_of(leashed.id):
		var slave := held.get_unit(slave_id)
		origins.append(slave.position)
		if slave.target_id != BattleUnit.NO_TARGET:
			dropped = false
	_tick_for(held, 2.0)
	var returning := true
	var walked_back := true
	var slave_index := 0
	for slave_id in held.slaves_of(leashed.id):
		var slave := held.get_unit(slave_id)
		if slave.position.distance_to(held.escort_slot(leashed.id, slave_id)) > origins[slave_index].distance_to(held.escort_slot(leashed.id, slave_id)) + 2.0:
			returning = false
		if slave.position.distance_to(origins[slave_index]) > slave.move_speed * 2.0 + BattleSimulation.MAX_SEPARATION_PER_TICK * 120.0:
			walked_back = false
		slave_index += 1
	var displaced: BattleUnit = held.get_unit(held.slaves_of(leashed.id)[0])
	displaced.position = leashed.position + Vector2(430.0, 0.0)
	var near := _still_soldier(&"footman", BattleUnit.Team.ENEMY, leashed.position + Vector2(140.0, 40.0), held)
	var outside := displaced.position.distance_to(leashed.position)
	_tick_for(held, 1.5)
	_check(
		"slaves refuse a chase beyond the leash and a displaced Slave walks back",
		ignored and chasing and dropped and returning and walked_back and displaced.target_id != near.id and displaced.position.distance_to(leashed.position) < outside and distant.health == distant.max_health
	)

	var shot := BattleSimulation.new(BattleSetup.ARENA)
	var thrower := shot.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	var knight := shot.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(508.0, 400.0))
	knight.move_speed = 0.0
	var fired: Projectile = null
	while shot.tick_count < 200 and fired == null:
		shot.tick()
		for item in shot.projectiles:
			if item.source_id == thrower.id:
				fired = item
	var escorting := knight.position.distance_to(thrower.position) > BattleSimulation.SLAVE_ENGAGE_RADIUS
	for slave_id in shot.slaves_of(thrower.id):
		var slave := shot.get_unit(slave_id)
		if slave.target_id != BattleUnit.NO_TARGET or slave.group_id != BattleUnit.NO_GROUP:
			escorting = false
	_check(
		"the Scumqueen still throws while her Slaves escort",
		fired != null and fired.damage == 6 and fired.target_id == knight.id and thrower.target_id == knight.id and escorting and shot.slaves_of(thrower.id).size() == 3
	)

	var field := BattleSimulation.new(BattleSetup.ARENA)
	var alpha := field.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(280.0, 300.0))
	var beta := field.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, Vector2(980.0, 300.0))
	_park_queen(alpha)
	_park_queen(beta)
	var alpha_foe := _still_soldier(&"footman", BattleUnit.Team.ENEMY, alpha.position + Vector2(150.0, 0.0), field)
	var beta_foe := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, beta.position + Vector2(-150.0, 0.0), field)
	var far_foe := _still_soldier(&"footman", BattleUnit.Team.ENEMY, beta.position + Vector2(0.0, 160.0), field)
	alpha_foe.target_id = alpha.id
	beta_foe.target_id = beta.id
	far_foe.target_id = beta.id
	field.tick()
	var alpha_ids := field.slaves_of(alpha.id)
	var beta_ids := field.slaves_of(beta.id)
	var own := alpha_ids.size() == 3 and beta_ids.size() == 3
	for slave_id in alpha_ids:
		var slave := field.get_unit(slave_id)
		if slave.leader_id != alpha.id or slave.target_id != alpha_foe.id or slave.group_id != BattleUnit.NO_GROUP:
			own = false
	for slave_id in beta_ids:
		var slave := field.get_unit(slave_id)
		if slave.leader_id != beta.id or slave.target_id == alpha_foe.id or slave.group_id != BattleUnit.NO_GROUP:
			own = false
		if slave.target_id != beta_foe.id and slave.target_id != far_foe.id:
			own = false
	_check("two Scumqueens' Slaves answer only their own leader", own and field.groups.is_empty())


func _test_scumqueen_linked_death() -> void:
	print("--- scumqueen linked death ---")
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var keeper := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0), sim)
	var queen := sim.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, Vector2(640.0, 360.0))
	queen.move_speed = 0.0
	var ids := sim.slaves_of(queen.id)
	var fallen: BattleUnit = sim.get_unit(ids[0])
	var watcher := _still_soldier(&"knight", BattleUnit.Team.FRIENDLY, Vector2(200.0, 80.0), sim)
	watcher.target_id = ids[1]
	sim.apply_poison(sim.get_unit(ids[1]), 3, 4.0, 1.0)
	var damaged: Array[int] = []
	var died: Array[int] = []
	var pool_before_slaves := true
	sim.unit_damaged.connect(func(unit_id: int, _amount: int, _attacker: int, _impact: int) -> void:
		damaged.append(unit_id)
	)
	sim.unit_died.connect(func(unit_id: int) -> void:
		died.append(unit_id)
		if unit_id == ids[1] or unit_id == ids[2]:
			if _toxic_pool_count(sim) != 1 or queen.alive:
				pool_before_slaves = false
	)
	var linked_view := UnitView.new()
	root.add_child(linked_view)
	linked_view.setup(sim.get_unit(ids[2]))
	linked_view.set_process(false)
	sim.unit_died.connect(func(unit_id: int) -> void:
		if unit_id == ids[2]:
			linked_view.play_death()
	)
	sim.inflict_damage(fallen, fallen.health)
	var skipped := not fallen.alive and damaged == [fallen.id] and died == [fallen.id] and _toxic_pool_count(sim) == 0
	var enemies_before := sim.alive_count(BattleUnit.Team.ENEMY)
	sim.inflict_damage(queen, queen.health)
	var linked_sprite := linked_view.get_node("UnitSprite") as UnitBattleSprite
	var linked_path := linked_sprite.sprite_frames.get_frame_texture(&"death", 16).resource_path
	linked_sprite.frame = 16
	linked_sprite.emit_signal("animation_finished")
	linked_view._process(1.0)
	var linked_pose := linked_sprite.animation == &"death" and linked_sprite.frame == 16 and linked_path.ends_with("slave_death_17.png") and is_equal_approx(linked_sprite.modulate.a, 1.0) and is_equal_approx(linked_sprite.scale.x, 0.45)
	linked_view.queue_free()
	var linked := died.size() == 4 and died[1] == ids[1] and died[2] == ids[2] and died[3] == queen.id
	var quiet := damaged == [fallen.id, queen.id]
	var dead_escorts := true
	for slave_id in ids:
		var slave := sim.get_unit(slave_id)
		if slave.alive or slave.health != 0 or slave.poison_remaining > 0.0:
			dead_escorts = false
	var counts := sim.alive_count(BattleUnit.Team.ENEMY) == 0 and sim.alive_count(BattleUnit.Team.FRIENDLY) == 2 and sim.result == BattleSimulation.Result.ONGOING
	var cleared := watcher.target_id == BattleUnit.NO_TARGET
	sim.tick()
	_check(
		"a Scumqueen's death spills one pool, then quietly kills her living Slaves",
		skipped and enemies_before == 3 and pool_before_slaves and linked and quiet and dead_escorts and counts and cleared and linked_pose and _toxic_pool_count(sim) == 1 and sim.result == BattleSimulation.Result.VICTORY and keeper.alive
	)

	var alone := BattleSimulation.new(BattleSetup.ARENA)
	var lone := alone.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, Vector2(400.0, 400.0))
	var sacrifice: BattleUnit = alone.get_unit(alone.slaves_of(lone.id)[0])
	alone.inflict_damage(sacrifice, sacrifice.health)
	_check("a Slave's own death does not spill a toxic pool", not sacrifice.alive and lone.alive and _toxic_pool_count(alone) == 0 and alone.alive_count(BattleUnit.Team.ENEMY) == 3)

	var field := BattleSimulation.new(BattleSetup.ARENA)
	var alpha := field.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, Vector2(280.0, 300.0))
	var beta := field.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, Vector2(980.0, 300.0))
	var alpha_ids := field.slaves_of(alpha.id)
	var beta_ids := field.slaves_of(beta.id)
	field.inflict_damage(alpha, alpha.health)
	var separate := not alpha.alive and beta.alive and _toxic_pool_count(field) == 1
	for slave_id in alpha_ids:
		if field.get_unit(slave_id).alive:
			separate = false
	for slave_id in beta_ids:
		var slave := field.get_unit(slave_id)
		if not slave.alive or slave.leader_id != beta.id:
			separate = false
	var pending := field.result == BattleSimulation.Result.ONGOING and field.alive_count(BattleUnit.Team.FRIENDLY) == 0 and field.alive_count(BattleUnit.Team.ENEMY) == 4
	field.tick()
	_check(
		"killing one Scumqueen releases only her own Slaves",
		separate and pending and field.result == BattleSimulation.Result.DEFEAT and beta.alive and _toxic_pool_count(field) == 1
	)


func _test_poison() -> void:
	print("--- poison ---")
	var throw_ability: AbilityData = _content.get_ability(&"scumqueen_throw")
	var sludge_ability: AbilityData = _content.get_ability(&"sludge")
	var immune_ids: Array[StringName] = []
	for definition in _content.get_all(&"units"):
		var listed := definition as UnitData
		if listed != null and listed.poison_immune:
			immune_ids.append(listed.id)
	var same_family := _unit(&"slimebug").family_id == _unit(&"scumbucket").family_id and _unit(&"scumqueen").family_id == &"goblin_infantry"
	_check(
		"poison immunity is per soldier, and the provisional throw is a 50 percent 2-damage pulse",
		immune_ids.size() == 2 and immune_ids.has(&"scumbucket") and immune_ids.has(&"scumqueen") and not _unit(&"slimebug").poison_immune and not _unit(&"knight").poison_immune and not _unit(&"footman").poison_immune and same_family and _unit(&"scumqueen").poison_immune and _unit(&"scumbucket").poison_immune and throw_ability != null and is_equal_approx(throw_ability.poison_chance, 0.5) and throw_ability.poison_damage == 2 and is_equal_approx(throw_ability.poison_duration, 4.0) and is_equal_approx(throw_ability.poison_interval, 1.0) and sludge_ability != null and is_equal_approx(sludge_ability.poison_chance, 0.0) and sludge_ability.poison_damage == 0
	)

	var repeated := BattleSimulation.poison_proc(12, 3, 7, 0.5) == BattleSimulation.poison_proc(12, 3, 7, 0.5)
	var roll_hits := 0
	var roll_misses := 0
	for sample in 200:
		if BattleSimulation.poison_proc(sample, 1, 2, 0.5):
			roll_hits += 1
		else:
			roll_misses += 1
	_check(
		"the poison roll repeats for the same tick and ids and can both succeed and fail",
		repeated and not BattleSimulation.poison_proc(4, 1, 2, 0.0) and BattleSimulation.poison_proc(4, 1, 2, 1.0) and roll_hits > 0 and roll_misses > 0
	)

	var hit_pad := -1
	var miss_pad := -1
	var hit_drop := -1
	var miss_drop := -1
	var carried := false
	for pad in 24:
		var fight := _queen_poison_fight(pad)
		if not bool(fight["resolved"]):
			continue
		if pad == 0:
			carried = bool(fight["carried"])
		if bool(fight["poisoned"]):
			if hit_pad < 0:
				hit_pad = pad
				hit_drop = int(fight["health_drop"])
		elif miss_pad < 0:
			miss_pad = pad
			miss_drop = int(fight["health_drop"])
	var hit_again: Dictionary = _queen_poison_fight(hit_pad) if hit_pad >= 0 else {}
	var miss_again: Dictionary = _queen_poison_fight(miss_pad) if miss_pad >= 0 else {}
	_check(
		"a landed Scumqueen hit poisons on the 50 percent roll, and the same setup repeats",
		hit_pad >= 0 and bool(hit_again.get("poisoned", false)) and hit_drop == 6 and int(hit_again.get("health_drop", -1)) == 6
	)
	_check(
		"a landed Scumqueen hit can fail the 50 percent roll without losing the impact",
		miss_pad >= 0 and not bool(miss_again.get("poisoned", true)) and miss_drop == 6 and int(miss_again.get("health_drop", -1)) == 6 and carried
	)

	var evaded := _queen_poison_fight(0, true)
	_check(
		"an evaded throw does not poison",
		bool(evaded["resolved"]) and not bool(evaded["poisoned"]) and int(evaded["health_drop"]) == 0
	)

	var payload := BattleSimulation.new(BattleSetup.ARENA)
	var thrower := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0), payload)
	var marked := _still_soldier(&"knight", BattleUnit.Team.ENEMY, Vector2(360.0, 400.0), payload)
	thrower.poison_chance = 1.0
	thrower.poison_power = 3
	thrower.poison_duration = 2.0
	thrower.poison_interval = 0.5
	var launched := payload.launch_projectile(thrower.position, marked.position, thrower.team, thrower.id, marked.id, null, 1)
	while launched.active and payload.tick_count < 60:
		payload.tick()
	var configured := marked.poisoned() and marked.poison_tick_damage == 3 and is_equal_approx(marked.poison_tick_interval, 0.5) and marked.health == marked.max_health - 1
	var clean := _still_soldier(&"knight", BattleUnit.Team.ENEMY, Vector2(360.0, 480.0), payload)
	var ground := ProjectileProfile.new()
	ground.trajectory = ProjectileProfile.Trajectory.ARC
	ground.impact = ProjectileProfile.Impact.GROUND
	ground.travel_duration = 0.1
	ground.impact_radius = 30.0
	ground.impact_lifetime = 1.0
	var splashed := payload.launch_projectile(thrower.position, clean.position, thrower.team, thrower.id, clean.id, ground, 0)
	while splashed.active and payload.tick_count < 180:
		payload.tick()
	_check(
		"poison damage and interval come from the attack, and a ground impact does not poison",
		configured and splashed.hit and not clean.poisoned() and clean.health == clean.max_health and marked.poison_tick_damage == 3
	)

	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var patient := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0), sim)
	var watcher := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(200.0, 280.0), sim)
	var rival := _still_soldier(&"knight", BattleUnit.Team.ENEMY, Vector2(1000.0, 200.0), sim)
	patient.attack_motion_remaining = 5.0
	sim.add_group(_content.get_formation(&"line"), Vector2.RIGHT, [patient.id])
	var started := patient.health
	sim.apply_poison(patient, 2, 4.0, 1.0)
	_tick_for(sim, 1.0)
	var one_pulse := patient.health == started - 2 and patient.poisoned()
	_tick_for(sim, 3.0)
	var four_pulses := patient.health == started - 8 and not patient.poisoned() and patient.poison_remaining <= 0.0 and patient.alive
	_check(
		"poison deals its damage on the simulation clock and then ends",
		one_pulse and four_pulses and watcher.alive and rival.alive
	)

	var refresh := BattleSimulation.new(BattleSetup.ARENA)
	var renewed := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0), refresh)
	_still_soldier(&"knight", BattleUnit.Team.ENEMY, Vector2(1000.0, 200.0), refresh)
	var before_refresh := renewed.health
	refresh.apply_poison(renewed, 2, 4.0, 1.0)
	_tick_for(refresh, 0.5)
	var since_clock := renewed.poison_since
	var token_before := renewed.poison_token
	var refreshed := refresh.apply_poison(renewed, 2, 4.0, 1.0)
	var kept_clock := refreshed and is_equal_approx(renewed.poison_remaining, 4.0) and is_equal_approx(renewed.poison_since, since_clock) and renewed.poison_token == token_before + 1 and renewed.health == before_refresh
	_tick_for(refresh, 0.5)
	_check(
		"reapplying poison refreshes the duration without a second poison",
		kept_clock and renewed.health == before_refresh - 2 and renewed.poison_tick_damage == 2 and renewed.poisoned()
	)

	var blocked := BattleSimulation.new(BattleSetup.ARENA)
	var bucket := blocked.add_unit(_unit(&"scumbucket"), _content.get_ability(&"sludge"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0))
	var queen := blocked.add_unit(_unit(&"scumqueen"), throw_ability, BattleUnit.Team.FRIENDLY, Vector2(260.0, 200.0))
	var goblin := blocked.add_unit(_unit(&"slimebug"), null, BattleUnit.Team.ENEMY, Vector2(1000.0, 200.0))
	_quiet_slaves(blocked)
	bucket.move_speed = 0.0
	queen.move_speed = 0.0
	goblin.move_speed = 0.0
	var bucket_health := bucket.health
	var queen_refused := not blocked.apply_poison(queen, 2, 4.0, 1.0) and not queen.poisoned()
	var bucket_refused := not blocked.apply_poison(bucket, 2, 4.0, 1.0) and not bucket.poisoned() and is_equal_approx(bucket.poison_chance, 0.0)
	bucket.poison_remaining = 2.0
	bucket.poison_tick_damage = 5
	bucket.poison_tick_interval = 0.1
	blocked.tick()
	var flagged := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(200.0, 320.0), blocked)
	flagged.poison_immune = true
	var flag_refused := not blocked.apply_poison(flagged, 2, 4.0, 1.0)
	var goblin_accepted := blocked.apply_poison(goblin, 2, 4.0, 1.0) and goblin.poisoned() and goblin.data.family_id == bucket.data.family_id
	_check(
		"Scumqueen and Scumbucket are immune, and another Goblin is not",
		queen_refused and bucket_refused and bucket.health == bucket_health and bucket.poison_remaining <= 0.0 and flag_refused and goblin_accepted
	)

	var dying := BattleSimulation.new(BattleSetup.ARENA)
	var victim := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0), dying)
	_still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(240.0, 200.0), dying)
	_still_soldier(&"knight", BattleUnit.Team.ENEMY, Vector2(1000.0, 200.0), dying)
	victim.health = 2
	dying.apply_poison(victim, 2, 4.0, 1.0)
	_tick_for(dying, 1.0)
	var after_death := victim.health
	_tick_for(dying, 2.0)
	var killed_clean := not victim.alive and victim.health == 0 and after_death == 0 and victim.poison_remaining <= 0.0 and not dying.apply_poison(victim, 2, 4.0, 1.0)
	var other := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(280.0, 200.0), dying)
	dying.apply_poison(other, 2, 4.0, 1.0)
	dying.inflict_damage(other, other.health)
	_check(
		"a poisoned soldier takes no further poison after death",
		killed_clean and victim.health == 0 and not other.alive and other.poison_remaining <= 0.0
	)

	var held := BattleSimulation.new(BattleSetup.ARENA)
	var frozen := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0), held)
	_still_soldier(&"knight", BattleUnit.Team.ENEMY, Vector2(1000.0, 200.0), held)
	var frozen_health := frozen.health
	held.apply_poison(frozen, 2, 4.0, 1.0)
	_tick_for(held, 10.0 / 60.0)
	var held_remaining := frozen.poison_remaining
	var held_since := frozen.poison_since
	held.paused = true
	held.advance(4.0)
	held.tick()
	var stayed := frozen.health == frozen_health and is_equal_approx(frozen.poison_remaining, held_remaining) and is_equal_approx(frozen.poison_since, held_since)
	held.paused = false
	_tick_for(held, 50.0 / 60.0)
	_check(
		"tactical pause freezes poison, and the pulse arrives after the pause",
		stayed and frozen.health == frozen_health - 2 and frozen.poisoned()
	)

	var picture_sim := BattleSimulation.new(BattleSetup.ARENA)
	var pictured := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(400.0, 360.0), picture_sim)
	_still_soldier(&"knight", BattleUnit.Team.ENEMY, Vector2(1000.0, 360.0), picture_sim)
	var scene: PackedScene = load("res://scenes/battle/unit_view.tscn")
	var view: UnitView = scene.instantiate()
	root.add_child(view)
	view.setup(pictured)
	view.set_process(false)
	await _paint_unit(view)
	var bare := not view.shows_poison_mark() and view.observed_poison_token() == pictured.poison_token
	picture_sim.apply_poison(pictured, 2, 4.0, 1.0)
	await _paint_unit(view)
	var shown := view.shows_poison_mark() and view.observed_poison_token() == pictured.poison_token and not view.shows_blood_drop()
	var mark_token := pictured.poison_token
	picture_sim.apply_poison(pictured, 2, 4.0, 1.0)
	await _paint_unit(view)
	var redrawn := pictured.poison_token == mark_token + 1 and view.shows_poison_mark() and view.observed_poison_token() == pictured.poison_token
	pictured.attack_speed_bonus = 0.2
	await _paint_unit(view)
	var both_marks := view.shows_poison_mark() and view.shows_blood_drop()
	_tick_for(picture_sim, 4.0)
	await _paint_unit(view)
	var expired := not pictured.poisoned() and not view.shows_poison_mark() and view.observed_poison_token() == pictured.poison_token
	picture_sim.apply_poison(pictured, 2, 4.0, 1.0)
	picture_sim.inflict_damage(pictured, pictured.health)
	await _paint_unit(view)
	var dead_mark := not pictured.alive and not view.shows_poison_mark() and view.observed_poison_token() == pictured.poison_token
	var immune_view: UnitView = scene.instantiate()
	root.add_child(immune_view)
	immune_view.setup(bucket)
	immune_view.set_process(false)
	blocked.apply_poison(bucket, 2, 4.0, 1.0)
	await _paint_unit(immune_view)
	var immune_hidden := not immune_view.shows_poison_mark() and not bucket.poisoned()
	view.queue_free()
	immune_view.queue_free()
	_check(
		"the poison mark shows while the poison lasts and redraws when it changes",
		bare and shown and redrawn and both_marks and expired and dead_mark and immune_hidden
	)


func _queen_poison_fight(pad: int, evade: bool = false) -> Dictionary:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	for extra in pad:
		var filler := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(40.0, 40.0), sim)
		filler.attack_range = 0.0
	var ability: AbilityData = _content.get_ability(&"scumqueen_throw")
	var queen := sim.add_unit(_unit(&"scumqueen"), ability, BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	var knight := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(508.0, 400.0))
	knight.move_speed = 0.0
	_quiet_slaves(sim)
	if evade:
		knight.evasion = 1.0
	var before := knight.health
	var shot: Projectile = null
	while sim.tick_count < 400 and shot == null:
		sim.tick()
		for item in sim.projectiles:
			if item.source_id == queen.id:
				shot = item
	if shot == null:
		return {"resolved": false, "poisoned": false, "health_drop": 0, "carried": false}
	var carried := is_equal_approx(shot.poison_chance, 0.5) and shot.poison_damage == 2 and is_equal_approx(shot.poison_duration, 4.0) and is_equal_approx(shot.poison_interval, 1.0)
	while shot.active and sim.tick_count < 800:
		sim.tick()
	return {
		"resolved": not shot.active,
		"poisoned": knight.poisoned(),
		"health_drop": before - knight.health,
		"carried": carried,
	}


func _paint_unit(view: UnitView) -> void:
	view._process(0.0)
	await process_frame


func _test_scumbucket_presentation() -> void:
	print("--- scumbucket presentation ---")
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var knight := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(240.0, 360.0))
	var bug := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(340.0, 360.0))
	var buckets: Array[BattleUnit] = []
	for index in 3:
		buckets.append(sim.add_unit(_scumbucket_harness(), _strike(), BattleUnit.Team.FRIENDLY, Vector2(520.0 + float(index) * 80.0, 360.0)))
	var foe := sim.add_unit(_scumbucket_harness(), _strike(), BattleUnit.Team.ENEMY, Vector2(980.0, 360.0))
	var scene: PackedScene = load("res://scenes/battle/unit_view.tscn")
	var views: Array[UnitView] = []
	for unit in sim.units:
		var view: UnitView = scene.instantiate()
		root.add_child(view)
		view.setup(unit, BattlefieldProjection.new())
		view.set_process(false)
		views.append(view)
	var knight_sprite := views[0].get_node("UnitSprite") as UnitBattleSprite
	var bug_sprite := views[1].get_node("UnitSprite") as UnitBattleSprite
	var sprites: Array[UnitBattleSprite] = []
	for index in 3:
		sprites.append(views[index + 2].get_node("UnitSprite") as UnitBattleSprite)
	var foe_sprite := views[5].get_node("UnitSprite") as UnitBattleSprite
	var attack_path := sprites[0].sprite_frames.get_frame_texture(&"attack", 10).resource_path
	var planted := true
	for sprite in sprites:
		if not is_equal_approx(sprite.position.y, -119.0 * 0.44) or not is_equal_approx(sprite.scale.x, 0.44):
			planted = false
	_check(
		"Scumbucket loads his own frames beside Knight and Slimebug",
		sprites[0].sprite_frames != knight_sprite.sprite_frames and sprites[0].sprite_frames != bug_sprite.sprite_frames and sprites[0].sprite_frames == sprites[1].sprite_frames and sprites[0].sprite_frames.get_frame_count(&"idle") == 13 and sprites[0].sprite_frames.get_frame_count(&"walk") == 17 and sprites[0].sprite_frames.get_frame_count(&"attack") == 13 and sprites[0].sprite_frames.get_frame_count(&"hit") == 13 and sprites[0].sprite_frames.get_frame_count(&"death") == 17 and attack_path.ends_with("scumbucket_attack_11.png") and planted and is_equal_approx(sprites[0].presentation.visual_scale, 0.44) and is_equal_approx(sprites[0].presentation.ground_offset, 119.0) and is_equal_approx(sprites[0].presentation.shadow_width, 58.0) and is_equal_approx(sprites[0].presentation.shadow_height, 20.0) and is_equal_approx(sprites[0].presentation.shadow_offset.x, -24.0) and is_equal_approx(sprites[0].presentation.shadow_offset.y, 2.0) and sprites[0].presentation.shadow_texture == null and is_equal_approx(sprites[0].reference_speed(), 39.0 * 11.0 / 17.0) and sprites[0].sprite_frames.get_animation_loop(&"idle") and sprites[0].sprite_frames.get_animation_loop(&"walk") and not sprites[0].sprite_frames.get_animation_loop(&"attack") and not sprites[0].sprite_frames.get_animation_loop(&"death") and is_equal_approx(sprites[0].sprite_frames.get_animation_speed(&"walk"), 11.0) and is_equal_approx(sprites[0].sprite_frames.get_animation_speed(&"attack"), 11.0) and is_equal_approx(sprites[0].sprite_frames.get_animation_speed(&"death"), 24.0) and not foe_sprite.flip_h == false and foe_sprite.flip_h and not sprites[0].flip_h
	)
	var radii: Array[float] = []
	for unit in sim.units:
		radii.append(unit.radius)
	sprites[0].sync(buckets[0], 0.1)
	var walk_reference := sprites[0].reference_speed()
	buckets[0].position += Vector2(walk_reference * 0.1, 0.0)
	sprites[0].sync(buckets[0], 0.1)
	var walk_scale := sprites[0].speed_scale
	var walk_frame := sprites[0].frame
	buckets[0].position += Vector2(walk_reference * 0.2, 0.0)
	sprites[0].sync(buckets[0], 0.1)
	_check(
		"Scumbucket walk speed follows distance travelled and keeps the current frame",
		sprites[0].animation == &"walk" and sprites[0].frame == walk_frame and absf(walk_scale - 1.0) < 0.001 and absf(sprites[0].speed_scale - 2.0) < 0.001,
		"hop %.3f scale %.3f to %.3f frame %d to %d anim %s" % [buckets[0].hop_elapsed, walk_scale, sprites[0].speed_scale, walk_frame, sprites[0].frame, String(sprites[0].animation)]
	)
	var shadow := views[2].get_node("Shadow") as Polygon2D
	_check(
		"the Scumbucket shadow sits under his feet and stays an ellipse",
		shadow != null and shadow.polygon.size() == 16 and is_equal_approx(shadow.position.x, -24.0 * 0.44) and is_equal_approx(shadow.color.a, 0.4)
	)
	buckets[0].facing = Vector2.LEFT
	sprites[0].sync(buckets[0], 0.1)
	_check("the shadow offset flips with the character", sprites[0].flip_h and is_equal_approx(shadow.position.x, 24.0 * 0.44))
	buckets[0].facing = Vector2.RIGHT
	sprites[0].sync(buckets[0], 0.1)
	buckets[1].facing = Vector2.RIGHT
	sprites[1].sync(buckets[1], 0.1)
	buckets[1].position += Vector2(-sprites[1].reference_speed() * 0.2, 0.0)
	sprites[1].sync(buckets[1], 0.1)
	_check("a retreating Scumbucket plays the hop cycle backwards at the distance rate", sprites[1].animation == &"walk" and is_equal_approx(sprites[1].speed_scale, -2.0) and not sprites[1].flip_h)
	buckets[1].position += Vector2(-0.2, 0.0)
	sprites[1].sync(buckets[1], 0.1)
	_check("a very short retreat still plays the backward hop", sprites[1].animation == &"walk" and is_equal_approx(sprites[1].speed_scale, -1.0))
	sprites[1].sync(buckets[1], 0.1)
	_check("a Scumbucket who has stopped stands idle", sprites[1].animation == &"idle")
	buckets[1].position += Vector2(-0.05, 0.0)
	sprites[1].sync(buckets[1], 0.1)
	_check("a negligible shift does not start the hop", sprites[1].animation == &"idle" and is_equal_approx(buckets[1].radius, radii[3]))
	views[2].play_attack()
	buckets[0].position += Vector2(20.0, 0.0)
	sprites[0].sync(buckets[0], 0.1)
	_check("a Scumbucket attack is not replaced by walking", sprites[0].animation == &"attack")
	views[2].play_hit(4)
	_check("a hit does not interrupt the Scumbucket attack", sprites[0].animation == &"attack")
	sprites[0].emit_signal("animation_finished")
	_check("a finished Scumbucket attack returns to locomotion", sprites[0].animation == &"walk")
	views[3].play_hit(4)
	_check("a Scumbucket hit jolts without replacing idle", sprites[1].animation == &"idle" and sprites[1].material == null)
	views[3].play_attack()
	_check("an attack still plays after a Scumbucket hit", sprites[1].animation == &"attack")
	views[4].play_death()
	sprites[2].apply_body(0.4, false, 1.0)
	_check(
		"death plays the Scumbucket fall without an extra shrink",
		sprites[2].animation == &"death" and views[4].z_index == UnitView.Z_DEAD and is_equal_approx(sprites[2].scale.x, 0.44)
	)
	sprites[2].emit_signal("animation_finished")
	_check("a finished Scumbucket death does not resume walking", sprites[2].animation == &"death" and sprites[0].animation == &"walk" and sprites[1].animation == &"attack")
	for _step in 20:
		sim.tick()
	var radii_same := true
	for index in sim.units.size():
		if not is_equal_approx(sim.units[index].radius, radii[index]):
			radii_same = false
	_check(
		"Scumbucket presentation leaves Knight, Slimebug and collision unchanged",
		radii_same and is_equal_approx(knight.radius, radii[0]) and is_equal_approx(bug.radius, radii[1]) and is_equal_approx(knight_sprite.presentation.visual_scale, 0.5) and is_equal_approx(bug_sprite.presentation.visual_scale, 0.36) and is_equal_approx(knight_sprite.presentation.ground_offset, 124.0) and is_equal_approx(bug_sprite.presentation.ground_offset, 107.0) and foe.radius == radii[5]
	)
	for view in views:
		view.queue_free()


func _hold_battle(sim: BattleSimulation) -> void:
	_still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0), sim)
	_still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(80.0, 640.0), sim)


func _quiet_slaves(sim: BattleSimulation) -> void:
	for unit in sim.units:
		if unit.data != null and unit.data.id == &"slave":
			unit.move_speed = 0.0
			unit.attack_range = 0.0
			unit.cooldown_remaining = 100.0


func _still_soldier(unit_id: StringName, team: BattleUnit.Team, point: Vector2, sim: BattleSimulation) -> BattleUnit:
	var data: UnitData = _unit(unit_id).duplicate()
	data.move_speed = 0.0
	data.attack = 0
	data.attack_range = 0.0
	return sim.add_unit(data, null, team, point)


func _test_toxic_pool() -> void:
	print("--- toxic pool ---")
	var plain := BattleSimulation.new(BattleSetup.ARENA)
	var soldier := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(200.0, 200.0), plain)
	var bucket := plain.add_unit(_unit(&"scumbucket"), _content.get_ability(&"sludge"), BattleUnit.Team.ENEMY, Vector2(900.0, 200.0))
	bucket.move_speed = 0.0
	bucket.attack_range = 0.0
	plain.inflict_damage(soldier, soldier.health)
	plain.inflict_damage(bucket, bucket.health)
	_check("only a Scumqueen death creates a toxic pool", _toxic_pool_count(plain) == 0 and not soldier.alive and not bucket.alive)

	var ending := BattleSimulation.new(BattleSetup.ARENA)
	_still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0), ending)
	var queen := ending.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, Vector2(640.0, 360.0))
	queen.move_speed = 0.0
	var death_at := queen.position
	var snapshot := {"pools": -1, "result": -2}
	ending.unit_died.connect(func(_id: int) -> void:
		snapshot["pools"] = _toxic_pool_count(ending)
		snapshot["result"] = ending.result
	)
	for slave_id in ending.slaves_of(queen.id):
		var escort: BattleUnit = ending.units[slave_id]
		ending.inflict_damage(escort, escort.health)
	ending.inflict_damage(queen, queen.health)
	ending.inflict_damage(queen, 40)
	var spilled := _first_toxic_pool(ending)
	queen.position = Vector2(12.0, 12.0)
	var created := int(snapshot["pools"]) == 1 and int(snapshot["result"]) == BattleSimulation.Result.ONGOING and spilled != null and spilled.position.distance_to(death_at) < 0.01 and is_equal_approx(spilled.full_radius, BattleSimulation.TOXIC_POOL_RADIUS) and is_equal_approx(spilled.radius, BattleSimulation.TOXIC_POOL_RADIUS * ToxicPool.START_RATIO) and is_equal_approx(spilled.duration, BattleSimulation.TOXIC_POOL_DURATION) and spilled.damage_per_tick == BattleSimulation.TOXIC_POOL_DAMAGE and is_equal_approx(spilled.damage_interval, BattleSimulation.TOXIC_POOL_INTERVAL)
	ending.tick()
	_check(
		"a Scumqueen leaves one pool at her death position before the battle is resolved",
		created and ending.result == BattleSimulation.Result.VICTORY and _toxic_pool_count(ending) == 1 and spilled.position.distance_to(death_at) < 0.01 and queen.position.distance_to(death_at) > 100.0
	)

	var snow_data: TerrainData = load("res://data/terrain/snow.tres")
	var field := BattleSimulation.new(BattleSetup.ARENA)
	field.terrain.data = snow_data
	var anchor := Vector2(400.0, 400.0)
	var boss := field.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, anchor)
	var inside := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, anchor + Vector2(0.0, 100.0), field)
	var goblin := _still_soldier(&"slimebug", BattleUnit.Team.FRIENDLY, anchor + Vector2(100.0, 0.0), field)
	var slave_data := UnitData.new()
	slave_data.id = &"slave"
	slave_data.display_name = "Human Slave"
	slave_data.max_health = 40
	var slave := field.add_unit(slave_data, null, BattleUnit.Team.FRIENDLY, anchor + Vector2(0.0, -100.0))
	var immune_bucket := field.add_unit(_unit(&"scumbucket"), _content.get_ability(&"sludge"), BattleUnit.Team.FRIENDLY, anchor + Vector2(-100.0, 0.0))
	var immune_queen := field.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.FRIENDLY, anchor + Vector2(70.0, 70.0))
	var fragile := _still_soldier(&"footman", BattleUnit.Team.ENEMY, anchor + Vector2(-70.0, -70.0), field)
	var corpse := _still_soldier(&"footman", BattleUnit.Team.ENEMY, anchor + Vector2(50.0, 120.0), field)
	var outside := _still_soldier(&"knight", BattleUnit.Team.ENEMY, anchor + Vector2(0.0, 210.0), field)
	for body in [boss, slave, immune_bucket, immune_queen, fragile, corpse, outside, inside, goblin]:
		body.move_speed = 0.0
		body.attack_range = 0.0
		body.cooldown_remaining = 100.0
	_quiet_slaves(field)
	fragile.health = BattleSimulation.TOXIC_POOL_DAMAGE
	field.inflict_damage(corpse, corpse.health)
	var before_queen := _toxic_pool_count(field)
	var hits: Array[int] = []
	var deaths: Array[int] = []
	field.unit_damaged.connect(func(unit_id: int, amount: int, _attacker: int, _impact: int) -> void:
		if unit_id == inside.id:
			hits.append(amount)
	)
	field.unit_died.connect(func(unit_id: int) -> void:
		if unit_id == fragile.id:
			deaths.append(unit_id)
	)
	var inside_before := inside.health
	var goblin_before := goblin.health
	var slave_before := slave.health
	var bucket_before := immune_bucket.health
	var queen_before := immune_queen.health
	var outside_before := outside.health
	field.inflict_damage(boss, boss.health)
	var pool := _first_toxic_pool(field)
	var born := pool != null and before_queen == 0 and _toxic_pool_count(field) == 1 and pool.position.distance_to(anchor) < 0.01 and is_equal_approx(pool.duration, 20.0) and field.terrain.duration_scale(EnvironmentalEffect.Type.TOXIC_POOL) == 1.0 and is_equal_approx(field.terrain.duration_scale(EnvironmentalEffect.Type.POISON_CLOUD), 0.5)
	_tick_for(field, 0.4)
	var midway := pool.radius
	var linear_mid := BattleSimulation.TOXIC_POOL_RADIUS * lerpf(ToxicPool.START_RATIO, 1.0, 0.5)
	_tick_for(field, 0.4)
	var expanded := is_equal_approx(pool.radius, BattleSimulation.TOXIC_POOL_RADIUS) and pool.position.distance_to(anchor) < 0.01
	_tick_for(field, 0.2)
	boss.position = Vector2(20.0, 20.0)
	var poisoned_status := inside.poison_remaining <= 0.0 and goblin.poison_remaining <= 0.0 and slave.poison_remaining <= 0.0
	_check(
		"the pool grows to 200px and damages the living soldiers inside it",
		born and midway > linear_mid and midway < BattleSimulation.TOXIC_POOL_RADIUS and expanded and inside.health == inside_before - BattleSimulation.TOXIC_POOL_DAMAGE and goblin.health == goblin_before - BattleSimulation.TOXIC_POOL_DAMAGE and slave.health == slave_before - BattleSimulation.TOXIC_POOL_DAMAGE and hits == [BattleSimulation.TOXIC_POOL_DAMAGE] and poisoned_status and pool.position.distance_to(anchor) < 0.01
	)
	_check(
		"poison-immune soldiers and anyone outside the pool are untouched",
		immune_bucket.health == bucket_before and immune_queen.health == queen_before and outside.health == outside_before and outside.position.distance_to(anchor) > pool.full_radius and _toxic_pool_count(field) == 1
	)
	_check(
		"pool damage uses the death path and does not create another pool",
		fragile.health == 0 and not fragile.alive and corpse.health == 0 and deaths.size() == 1 and _toxic_pool_count(field) == 1 and immune_queen.alive
	)

	var burned := BattleSimulation.new(BattleSetup.ARENA)
	var watched := _still_soldier(&"knight", BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0), burned)
	var victim := burned.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, Vector2(700.0, 400.0))
	victim.move_speed = 0.0
	watched.cooldown_remaining = 100.0
	_quiet_slaves(burned)
	var burn := EnvironmentalEffect.new()
	burn.id = burned.effects.size()
	burn.type = EnvironmentalEffect.Type.BURNING_GROUND
	burn.position = victim.position
	burn.radius = 20.0
	burn.remaining = 3.0
	burn.duration = 3.0
	burn.damage_per_tick = victim.health
	burn.active = true
	burn.born_tick = burned.tick_count
	burned.effects.append(burn)
	burned.tick()
	_check(
		"a pool still appears exactly once when something other than her throw kills her",
		not victim.alive and _toxic_pool_count(burned) == 1 and _first_toxic_pool(burned).position.distance_to(Vector2(700.0, 400.0)) < 0.01
	)

	var held := BattleSimulation.new(BattleSetup.ARENA)
	_still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0), held)
	var held_queen := held.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, Vector2(600.0, 400.0))
	var held_target := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(600.0, 500.0), held)
	held_queen.move_speed = 0.0
	held_target.cooldown_remaining = 100.0
	_quiet_slaves(held)
	held_target.attack_range = 0.0
	held.inflict_damage(held_queen, held_queen.health)
	var held_pool := _first_toxic_pool(held)
	_tick_for(held, 10.0 / 60.0)
	var held_radius := held_pool.radius
	var held_age := held_pool.age
	var held_remaining := held_pool.remaining
	var held_health := held_target.health
	var picture := ToxicPoolView.new()
	var ground := BattlefieldProjection.new()
	root.add_child(picture)
	picture.present(held.effects, ground)
	var sprite := picture.effect_for(held_pool.id)
	var sheet := sprite.sprite_frames.get_frame_texture(&"pool", 0) as AtlasTexture
	var frame_before := sprite.frame
	var span_before := ground.project_radius(held_pool.radius)
	held.paused = true
	held.advance(4.0)
	held.tick()
	picture.present(held.effects, ground)
	var frozen := is_equal_approx(held_pool.radius, held_radius) and is_equal_approx(held_pool.age, held_age) and is_equal_approx(held_pool.remaining, held_remaining) and held_target.health == held_health and sprite.frame == frame_before and sprite.position.distance_to(ground.project(held_pool.position)) < 0.01 and is_equal_approx(sprite.scale.x, span_before.x / ToxicPool.POOL_REACH)
	held.paused = false
	_tick_for(held, 50.0 / 60.0)
	picture.present(held.effects, ground)
	var span_after := ground.project_radius(held_pool.radius)
	var resumed := held_target.health == held_health - BattleSimulation.TOXIC_POOL_DAMAGE and held_pool.age > held_age and sprite.frame == ToxicPool.frame_index(held_pool.age) and sprite.frame != frame_before and is_equal_approx(sprite.scale.x, span_after.x / ToxicPool.POOL_REACH)
	var painted := sheet != null and sheet.atlas.resource_path == ToxicPool.SHEET_PATH and sheet.atlas.resource_path != BloodRainView.POOL_PATH and sprite.modulate == Color.WHITE
	picture.queue_free()
	_check(
		"tactical pause freezes the pool, and the toxic sheet follows simulation time",
		frozen and resumed and painted and held_pool.position.distance_to(Vector2(600.0, 400.0)) < 0.01
	)

	var lasting := BattleSimulation.new(BattleSetup.ARENA)
	var keeper := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0), lasting)
	var lasting_queen := lasting.add_unit(_unit(&"scumqueen"), _content.get_ability(&"scumqueen_throw"), BattleUnit.Team.ENEMY, Vector2(800.0, 400.0))
	var witness := _still_soldier(&"knight", BattleUnit.Team.ENEMY, Vector2(800.0, 120.0), lasting)
	keeper.cooldown_remaining = 100.0
	witness.cooldown_remaining = 100.0
	lasting_queen.move_speed = 0.0
	_quiet_slaves(lasting)
	lasting.inflict_damage(lasting_queen, lasting_queen.health)
	var lasting_pool := _first_toxic_pool(lasting)
	_tick_for(lasting, BattleSimulation.TOXIC_POOL_DURATION)
	_check(
		"the toxic pool expires at the end of its duration",
		lasting.result == BattleSimulation.Result.ONGOING and keeper.alive and witness.alive and lasting_pool != null and not lasting_pool.active and lasting_pool.remaining <= 0.0 and _toxic_pool_count(lasting) == 1
	)


func _toxic_pool_count(sim: BattleSimulation) -> int:
	var count := 0
	for effect in sim.effects:
		if effect.type == EnvironmentalEffect.Type.TOXIC_POOL:
			count += 1
	return count


func _first_toxic_pool(sim: BattleSimulation) -> EnvironmentalEffect:
	for effect in sim.effects:
		if effect.type == EnvironmentalEffect.Type.TOXIC_POOL:
			return effect
	return null


func _test_projectiles() -> void:
	print("--- projectiles ---")
	var sludge: ProjectileProfile = load("res://data/projectiles/sludge.tres")
	_check(
		"sludge is a provisional arcing ground shot released on frame 11",
		sludge.trajectory == ProjectileProfile.Trajectory.ARC and sludge.impact == ProjectileProfile.Impact.GROUND and sludge.release_frame == 11 and is_equal_approx(sludge.travel_duration, 0.7) and is_equal_approx(sludge.arc_height, 72.0) and sludge.impact_damage == 6 and is_equal_approx(sludge.impact_radius, 22.0) and is_equal_approx(sludge.impact_lifetime, 4.0)
	)
	var fast := ProjectileProfile.new()
	fast.speed = 240.0
	var slow := ProjectileProfile.new()
	slow.speed = 120.0
	var straight := BattleSimulation.new(BattleSetup.ARENA)
	var fast_shot := straight.launch_projectile(Vector2(100.0, 400.0), Vector2(700.0, 400.0), BattleUnit.Team.FRIENDLY, -1, -1, fast, 0)
	var slow_shot := straight.launch_projectile(Vector2(100.0, 460.0), Vector2(700.0, 460.0), BattleUnit.Team.FRIENDLY, -1, -1, slow, 0)
	straight.tick()
	_check(
		"direct shots travel in a straight line and a faster shot covers more ground",
		is_equal_approx(fast_shot.position.y, 400.0) and is_equal_approx(slow_shot.position.y, 460.0) and is_equal_approx(fast_shot.position.x - 100.0, 240.0 / 60.0) and is_equal_approx(slow_shot.position.x - 100.0, 120.0 / 60.0) and fast_shot.visual_elevation() == 0.0
	)

	var high := sludge.duplicate()
	high.arc_height = 120.0
	var low := sludge.duplicate()
	low.arc_height = 24.0
	var lofted := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(lofted)
	var high_shot := lofted.launch_projectile(Vector2(200.0, 300.0), Vector2(560.0, 300.0), BattleUnit.Team.FRIENDLY, -1, -1, high, 0)
	var low_shot := lofted.launch_projectile(Vector2(200.0, 300.0), Vector2(560.0, 300.0), BattleUnit.Team.FRIENDLY, -1, -1, low, 0)
	for _step in 21:
		lofted.tick()
	var along: float = 21.0 * BattleSimulation.TICK_SECONDS / high.travel_duration
	var expected_ground := high_shot.origin.lerp(high_shot.aim, along)
	_check(
		"arc height changes elevation and leaves the ground track unchanged",
		high_shot.position.distance_to(low_shot.position) < 0.01 and high_shot.position.distance_to(expected_ground) < 0.5 and high_shot.visual_elevation() > low_shot.visual_elevation() + 40.0 and is_equal_approx(high_shot.position.y, high_shot.origin.y)
	)

	var brief := sludge.duplicate()
	brief.travel_duration = 0.2
	var quicker := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(quicker)
	var brief_shot := quicker.launch_projectile(Vector2(200.0, 300.0), Vector2(500.0, 300.0), BattleUnit.Team.FRIENDLY, -1, -1, brief, 0)
	var long_shot := quicker.launch_projectile(Vector2(200.0, 360.0), Vector2(500.0, 360.0), BattleUnit.Team.FRIENDLY, -1, -1, sludge, 0)
	for _step in 20:
		quicker.tick()
	_check(
		"a shorter flight arrives first while the longer one is still in the air",
		brief_shot.arrived and not brief_shot.active and not long_shot.arrived and long_shot.active and brief_shot.visual_elevation() == 0.0 and long_shot.visual_elevation() > 0.0 and brief_shot.position.distance_to(brief_shot.aim) < 0.01
	)

	var impact := BattleSimulation.new(BattleSetup.ARENA)
	var lob_profile: ProjectileProfile = sludge.duplicate()
	lob_profile.impact_radius = 80.0
	var thrower := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(240.0, 400.0), impact)
	var victim := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(640.0, 400.0), impact)
	var ally := _still_soldier(&"footman", BattleUnit.Team.FRIENDLY, Vector2(640.0, 438.0), impact)
	var bystander := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(640.0, 560.0), impact)
	var health_before := victim.health
	var ally_before := ally.health
	var bystander_before := bystander.health
	impact.arm_projectile(thrower, victim.position, lob_profile)
	for _early in 54:
		impact.tick()
	_check("the sludge waits through the frames before the release", impact.projectiles.is_empty() and victim.health == health_before)
	impact.tick()
	var lob: Projectile = impact.projectiles[0]
	var parked := lob.position
	_check("frame 11 releases one sludge projectile on the ground track", impact.projectiles.size() == 1 and lob.trajectory == Projectile.Trajectory.ARC and lob.visual_elevation() > 0.0 and is_equal_approx(lob.position.y, lob.origin.y))
	var guard := 0
	while lob.active and guard < 80:
		impact.tick()
		guard += 1
	_check(
		"impact damages each enemy in the radius once and leaves a slime patch",
		lob.arrived and not lob.active and lob.hit and lob.visual_elevation() == 0.0 and victim.health == health_before - sludge.impact_damage and ally.health == ally_before and bystander.health == bystander_before and impact.effects.size() == 1 and impact.effects[0].type == EnvironmentalEffect.Type.SLIME and impact.effects[0].position.distance_to(victim.position) < 0.01 and is_equal_approx(impact.effects[0].radius, lob_profile.impact_radius)
	)
	var after_hit := victim.health
	for _later in 20:
		impact.tick()
	_check("a landed projectile does not hit again and stays where it impacted", victim.health == after_hit and not lob.active and lob.position.distance_to(lob.aim) < 0.01 and lob.position.distance_to(parked) > 10.0)
	victim.move_speed = 0.0
	impact.tick()
	_check("the sludge patch slows the enemy who is standing in it", is_equal_approx(victim.slime_slow_remaining, BattleSimulation.SLIME_SLOW_LINGER) and ally.slime_slow_remaining == 0.0)

	var missed := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(missed)
	var mover := _still_soldier(&"footman", BattleUnit.Team.ENEMY, Vector2(700.0, 400.0), missed)
	var aimed := mover.position
	var dodge := ProjectileProfile.new()
	dodge.speed = 200.0
	dodge.impact = ProjectileProfile.Impact.UNIT
	var dodge_shot := missed.launch_projectile(Vector2(200.0, 400.0), aimed, BattleUnit.Team.FRIENDLY, -1, mover.id, dodge, 9)
	mover.position = Vector2(700.0, 200.0)
	var dodge_steps := 0
	while dodge_shot.active and dodge_steps < 200:
		missed.tick()
		dodge_steps += 1
	_check("a direct shot does not follow a target that leaves the aim point", dodge_shot.arrived and not dodge_shot.hit and mover.health == mover.max_health and dodge_shot.position.distance_to(aimed) < 0.01)

	var crowd := BattleSimulation.new(BattleSetup.ARENA)
	_hold_battle(crowd)
	var first := crowd.launch_projectile(Vector2(100.0, 280.0), Vector2(400.0, 280.0), BattleUnit.Team.FRIENDLY, -1, -1, sludge, 0)
	var second := crowd.launch_projectile(Vector2(100.0, 400.0), Vector2(460.0, 400.0), BattleUnit.Team.FRIENDLY, -1, -1, sludge, 0)
	var third := crowd.launch_projectile(Vector2(100.0, 520.0), Vector2(520.0, 520.0), BattleUnit.Team.FRIENDLY, -1, -1, sludge, 0)
	_check("several projectiles can be in the air together", first.active and second.active and third.active and crowd.projectiles.size() == 3)
	for _step in 50:
		crowd.tick()
	_check(
		"simultaneous shots each land on their own destination",
		first.arrived and second.arrived and third.arrived and not first.active and first.position.distance_to(first.aim) < 0.01 and second.position.distance_to(second.aim) < 0.01 and third.position.distance_to(third.aim) < 0.01 and crowd.effects.size() == 3
	)

	var animated := BattleSimulation.new(BattleSetup.ARENA)
	var bucket := animated.add_unit(_scumbucket_harness(), null, BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	bucket.move_speed = 0.0
	bucket.attack = 0
	animated.arm_projectile(bucket, Vector2(620.0, 400.0), sludge)
	var view := UnitView.new()
	root.add_child(view)
	view.setup(bucket)
	view.set_process(false)
	view.attack_released.connect(func() -> void: animated.release_armed_throw(bucket.id))
	var sprite := view.get_node("UnitSprite") as UnitBattleSprite
	sprite.play_strike()
	sprite.frame = 10
	sprite.sync(bucket, 0.1)
	sprite.sync(bucket, 0.1)
	_check("the attack frame releases one sludge shot and does not repeat", animated.projectiles.size() == 1)
	_tick_for(animated, 2.0)
	_check("the release timer does not launch a second shot after the frame", animated.projectiles.size() == 1)
	view.queue_free()


func _test_scumbucket_hop() -> void:
	print("--- scumbucket hop ---")
	var sheet := load("res://data/presentation/scumbucket.tres") as UnitPresentation
	var walk: UnitClip = sheet.clip(&"walk") if sheet != null else null
	var original := load("res://assets/units/goblin/scumbucket/animations/walk_13_backup/scumbucket_walk_01.png") as Texture2D
	var original_last := load("res://assets/units/goblin/scumbucket/animations/walk_13_backup/scumbucket_walk_13.png") as Texture2D
	var knight_walk: UnitClip = (load("res://data/presentation/knight.tres") as UnitPresentation).clip(&"walk")
	_check(
		"the approved Scumbucket walk is 17 frames at 11 fps and the original frames remain",
		walk != null and walk.folder == "walk_cycle" and walk.first_frame == 1 and walk.last_frame == 17 and is_equal_approx(walk.fps, 11.0) and walk.loop and original != null and original_last != null and not ResourceLoader.exists("res://assets/units/goblin/scumbucket/animations/walk/scumbucket_walk_01.png") and not ResourceLoader.exists("res://assets/units/goblin/scumbucket/animations/walk_test.png") and knight_walk != null and knight_walk.first_frame == 2 and knight_walk.last_frame == 9 and is_equal_approx(ScumbucketHop.cycle_seconds(), 17.0 / 11.0 + 0.12) and is_equal_approx(ScumbucketHop.air_speed(70.0) * ScumbucketHop.air_seconds(), 70.0 * ScumbucketHop.cycle_seconds())
	)
	var data := _unit(&"scumbucket")
	var sludge: AbilityData = _content.get_ability(&"sludge")
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var bucket := sim.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	bucket.cooldown_remaining = 30.0
	var foe := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(1100.0, 400.0))
	foe.move_speed = 0.0
	foe.attack = 0
	foe.attack_range = 0.0
	var scene: PackedScene = load("res://scenes/battle/unit_view.tscn")
	var hop_view: UnitView = scene.instantiate()
	root.add_child(hop_view)
	hop_view.setup(bucket, BattlefieldProjection.new())
	hop_view.set_process(false)
	sim.unit_attacked.connect(func(attacker_id: int, _target_id: int) -> void:
		if attacker_id == bucket.id:
			hop_view.play_attack()
	)
	sim.unit_damaged.connect(func(_unit_id: int, amount: int, _attacker_id: int, impact: int) -> void:
		hop_view.play_hit(amount, false, impact)
	)
	sim.unit_died.connect(func(_unit_id: int) -> void:
		hop_view.play_death()
	)
	var hop_sprite := hop_view.get_node("UnitSprite") as UnitBattleSprite
	var walk_path := hop_sprite.sprite_frames.get_frame_texture(&"walk", 0).resource_path
	var last_path := hop_sprite.sprite_frames.get_frame_texture(&"walk", 16).resource_path
	_check(
		"Scumbucket's walk sprite uses the new cycle and keeps his planted shadow",
		hop_sprite.sprite_frames.get_frame_count(&"walk") == 17 and is_equal_approx(hop_sprite.sprite_frames.get_animation_speed(&"walk"), 11.0) and walk_path.ends_with("walk_cycle/scumbucket_walk_01.png") and last_path.ends_with("walk_cycle/scumbucket_walk_17.png") and is_equal_approx(hop_sprite.position.y, -119.0 * 0.44)
	)
	var origin := bucket.position
	_tick_for(sim, 0.34)
	hop_sprite.sync(bucket, BattleSimulation.TICK_SECONDS)
	_check(
		"grounded anticipation does not move Scumbucket and holds the plant frames",
		bucket.hop_active() and bucket.position.distance_to(origin) < 0.05 and bucket.hop_elapsed < float(ScumbucketHop.AIR_FIRST) / ScumbucketHop.FPS and hop_sprite.animation == &"walk" and hop_sprite.frame < ScumbucketHop.AIR_FIRST and is_equal_approx(hop_sprite.speed_scale, 0.0) and is_equal_approx(hop_sprite.position.y, -119.0 * 0.44)
	)
	var planted := bucket.position.x
	_tick_for(sim, 0.2)
	hop_sprite.sync(bucket, BattleSimulation.TICK_SECONDS)
	_check(
		"only the airborne window carries him forward",
		bucket.position.x > planted + 10.0 and ScumbucketHop.in_air(bucket.hop_elapsed) and hop_sprite.frame >= ScumbucketHop.AIR_FIRST and hop_sprite.frame <= ScumbucketHop.AIR_LAST and is_equal_approx(hop_sprite.speed_scale, 0.0)
	)
	var held_x := bucket.position.x
	bucket.hop_elapsed = ScumbucketHop.anim_seconds() - 0.01
	_tick_for(sim, 0.1)
	hop_sprite.sync(bucket, BattleSimulation.TICK_SECONDS)
	_check(
		"the 0.12-second recovery hold keeps the settled frame without moving",
		absf(bucket.position.x - held_x) < 0.05 and bucket.hop_elapsed > ScumbucketHop.anim_seconds() and hop_sprite.frame == 16
	)
	var wraps: Array[float] = []
	var wrap_marks: Array[float] = []
	var previous := bucket.hop_elapsed
	for _hop_tick in 240:
		sim.tick()
		if previous > 1.4 and bucket.hop_elapsed < 0.2:
			wraps.append(bucket.position.x)
			wrap_marks.append(bucket.hop_elapsed)
			if wraps.size() == 2:
				break
		previous = bucket.hop_elapsed
	var cycle_travel := wraps[1] - wraps[0] if wraps.size() == 2 else 0.0
	_check(
		"a complete cycle averages 70 logical pixels per second",
		wraps.size() == 2 and absf(cycle_travel - 70.0 * ScumbucketHop.cycle_seconds()) < 0.2
	)
	var limit := sim.arena.end.x - bucket.radius
	bucket.position = Vector2(limit - 1.0, 400.0)
	bucket.hop_elapsed = float(ScumbucketHop.AIR_FIRST) / ScumbucketHop.FPS
	bucket.cooldown_remaining = 30.0
	foe.position = Vector2(limit + 300.0, 400.0)
	sim.tick()
	_check(
		"the airborne step stops on the arena edge",
		bucket.position.x <= limit + 0.01 and bucket.position.x > limit - 1.5
	)
	var approach := BattleSimulation.new(BattleSetup.ARENA)
	var closer := approach.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(400.0, 420.0))
	closer.cooldown_remaining = 30.0
	closer.hop_elapsed = float(ScumbucketHop.AIR_FIRST) / ScumbucketHop.FPS
	var near := approach.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(579.0, 420.0))
	near.move_speed = 0.0
	near.attack = 0
	near.attack_range = 0.0
	var gap_before := closer.position.distance_to(near.position)
	approach.tick()
	var gap_after := closer.position.distance_to(near.position)
	_check(
		"the airborne step does not pass the destination",
		gap_before - gap_after > 0.4 and gap_before - gap_after < 1.2
	)
	var aim_at := bucket.position
	# The wall tick leaves the old foe clamped onto Scumbucket, inside throw range.
	# Park that foe outside the throw so this check still follows the assigned target.
	foe.position = bucket.position + Vector2(-500.0, 0.0)
	var other := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(bucket.position.x, 720.0))
	other.move_speed = 0.0
	other.attack = 0
	other.attack_range = 0.0
	bucket.target_id = other.id
	bucket.hop_elapsed = float(ScumbucketHop.AIR_FIRST) / ScumbucketHop.FPS + 0.05
	bucket.cooldown_remaining = 30.0
	var aimed := bucket.hop_elapsed
	sim.tick()
	_check(
		"a new target steers the same hop instead of restarting it",
		bucket.target_id == other.id and bucket.hop_elapsed > aimed and bucket.hop_elapsed < aimed + 0.05 and bucket.position.y > aim_at.y and bucket.position.distance_to(aim_at) > 0.2
	)
	var frozen_x := bucket.position.x
	var frozen_elapsed := bucket.hop_elapsed
	hop_sprite.sync(bucket, BattleSimulation.TICK_SECONDS)
	var frozen_frame := hop_sprite.frame
	sim.paused = true
	sim.advance(0.5)
	hop_sprite.sync(bucket, 0.5)
	_check(
		"tactical pause freezes the hop phase, the frame, and the ground position",
		sim.paused and is_equal_approx(bucket.position.x, frozen_x) and is_equal_approx(bucket.hop_elapsed, frozen_elapsed) and hop_sprite.frame == frozen_frame and not hop_sprite.is_playing()
	)
	sim.paused = false
	bucket.hop_elapsed = float(ScumbucketHop.AIR_FIRST) / ScumbucketHop.FPS + 0.1
	foe.position = bucket.position + Vector2(180.0, 0.0)
	bucket.cooldown_remaining = 0.0
	bucket.target_id = foe.id
	sim.tick()
	hop_sprite.sync(bucket, BattleSimulation.TICK_SECONDS)
	var attacked := not bucket.hop_active() and bucket.attack_motion_remaining > 0.5 and hop_sprite.animation == &"attack"
	bucket.attack_motion_remaining = 0.0
	bucket.cooldown_remaining = 30.0
	foe.position = bucket.position + Vector2(-500.0, 0.0)
	other.position = bucket.position + Vector2(0.0, -500.0)
	hop_sprite.emit_signal("animation_finished")
	sim.tick()
	hop_sprite.sync(bucket, BattleSimulation.TICK_SECONDS)
	_check(
		"an attack clears the hop and the next step starts a new cycle",
		attacked and bucket.hop_active() and bucket.hop_elapsed <= BattleSimulation.TICK_SECONDS + 0.001 and hop_sprite.animation == &"walk" and hop_sprite.frame == 0,
		"attacked %s hop %.3f frame %d anim %s" % [attacked, bucket.hop_elapsed, hop_sprite.frame, String(hop_sprite.animation)]
	)
	bucket.hop_elapsed = float(ScumbucketHop.AIR_FIRST) / ScumbucketHop.FPS + 0.2
	sim.inflict_damage(bucket, 1, foe.id)
	var struck := not bucket.hop_active() and bucket.alive
	foe.position = bucket.position + Vector2(-500.0, 0.0)
	other.position = bucket.position + Vector2(0.0, -500.0)
	bucket.cooldown_remaining = 30.0
	sim.tick()
	hop_sprite.sync(bucket, BattleSimulation.TICK_SECONDS)
	_check(
		"a hit clears the hop and locomotion starts again on the plant frames",
		struck and bucket.hop_active() and bucket.hop_elapsed <= BattleSimulation.TICK_SECONDS + 0.001 and hop_sprite.animation == &"walk" and hop_sprite.frame == 0,
		"struck %s hop %.3f frame %d anim %s" % [struck, bucket.hop_elapsed, hop_sprite.frame, String(hop_sprite.animation)]
	)
	var fled_from := bucket.position
	bucket.flee_remaining = 0.25
	bucket.hop_elapsed = 0.05
	_tick_for(sim, 0.12)
	hop_sprite.sync(bucket, BattleSimulation.TICK_SECONDS)
	var fleeing := not bucket.hop_active() and bucket.position.distance_to(fled_from) > 4.0 and hop_sprite.animation == &"walk" and hop_sprite.speed_scale > 0.0
	bucket.flee_remaining = BattleSimulation.TICK_SECONDS
	bucket.cooldown_remaining = 30.0
	foe.position = bucket.position + Vector2(-500.0, 0.0)
	other.position = bucket.position + Vector2(0.0, -500.0)
	sim.tick()
	hop_sprite.sync(bucket, BattleSimulation.TICK_SECONDS)
	_check(
		"fleeing cancels the hop, and the next walk begins a new cycle",
		fleeing and bucket.flee_remaining <= 0.0 and bucket.hop_active() and bucket.hop_elapsed <= BattleSimulation.TICK_SECONDS + 0.001 and hop_sprite.frame == 0,
		"fleeing %s remain %.3f hop %.3f frame %d" % [fleeing, bucket.flee_remaining, bucket.hop_elapsed, hop_sprite.frame]
	)
	var death_at := bucket.position
	sim.inflict_damage(bucket, bucket.health, foe.id)
	hop_sprite.sync(bucket, BattleSimulation.TICK_SECONDS)
	sim.tick()
	_check(
		"death clears the hop, holds the death clip, and stops the body",
		not bucket.alive and not bucket.hop_active() and hop_sprite.animation == &"death" and bucket.position.distance_to(death_at) < 0.05
	)
	var plain := BattleSimulation.new(BattleSetup.ARENA)
	var knight := plain.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 300.0))
	knight.cooldown_remaining = 30.0
	var dummy := plain.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(900.0, 300.0))
	dummy.move_speed = 0.0
	dummy.attack = 0
	dummy.attack_range = 0.0
	var knight_x := knight.position.x
	plain.tick()
	_check("a Knight still steps on the first tick", knight.position.x > knight_x + 0.5 and not knight.hop_active())
	hop_view.queue_free()


func _test_scumbucket_combat() -> void:
	print("--- scumbucket combat ---")
	var data := _unit(&"scumbucket")
	var sludge: AbilityData = _content.get_ability(&"sludge")
	var sheet := load("res://data/presentation/scumbucket.tres") as UnitPresentation
	var attack_clip: UnitClip = sheet.clip(&"attack") if sheet != null else null
	_check(
		"the Scumbucket unit resource loads with provisional ranged stats",
		data != null and data.display_name == "Scumbucket" and data.max_health == 34 and data.attack == 6 and data.defense == 0 and is_equal_approx(data.move_speed, 70.0) and is_equal_approx(data.attack_range, 220.0) and is_equal_approx(data.preferred_distance, 150.0) and is_equal_approx(data.attack_speed, 1.0) and data.ability_ids == [&"sludge"] and data.combat_role == &"ranged" and is_equal_approx(data.body_radius, BattleUnit.DEFAULT_RADIUS)
	)
	_check(
		"Sludge uses the existing projectile profile and the attack releases on frame 11",
		sludge != null and sludge.kind == AbilityData.Kind.RANGED and is_equal_approx(sludge.cooldown, 1.8) and sludge.projectile_speed == 0.0 and sludge.projectile_profile != null and sludge.projectile_profile.impact_damage == 6 and sludge.projectile_profile.release_frame == 11 and sheet != null and is_equal_approx(sheet.visual_scale, 0.44) and attack_clip != null and attack_clip.release_frame == 11
	)
	var fresh := ArmyState.new()
	_check(
		"Scumbucket belongs to the Goblin family and is not a recruit or an evolution",
		data.family_id == &"goblin_infantry" and not fresh.is_available(&"scumbucket") and not fresh.is_tracked(&"scumbucket") and UnitEvolution.recipes_for(_content, &"slimebug").is_empty() and UnitEvolution.recipes_for(_content, &"scumbucket").is_empty() and _content.get_enemy(&"goblin").unit_id == &"slimebug" and _unit(&"slimebug").family_id == &"goblin_infantry"
	)

	var acquired := BattleSimulation.new(BattleSetup.ARENA)
	var thrower := acquired.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	var mark := acquired.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(530.0, 400.0))
	mark.move_speed = 0.0
	mark.attack = 0
	mark.attack_range = 0.0
	acquired.tick()
	_check("a Scumbucket acquires an enemy inside its throw range", thrower.target_id == mark.id and thrower.cooldown_remaining > 1.0 and acquired.projectiles.is_empty())

	var holding := BattleSimulation.new(BattleSetup.ARENA)
	var holder := holding.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var held := holding.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(578.0, 400.0))
	held.move_speed = 0.0
	held.attack = 0
	held.attack_range = 0.0
	var held_at := holder.position
	_tick_for(holding, 1.0)
	_check("a Scumbucket keeps its preferred distance instead of walking into melee", holder.position.distance_to(held_at) < 4.0 and holder.position.distance_to(held.position) > 140.0)

	var closing := BattleSimulation.new(BattleSetup.ARENA)
	var closer := closing.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	var distant := closing.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(900.0, 400.0))
	distant.move_speed = 0.0
	distant.attack = 0
	distant.attack_range = 0.0
	var far_x: float = closer.position.x
	_tick_for(closing, 1.0)
	_check("a Scumbucket closes while the enemy is beyond its hold and still short of melee", closer.position.x > far_x + 40.0 and closer.position.x < 400.0 and closing.projectiles.is_empty())

	var backing := BattleSimulation.new(BattleSetup.ARENA)
	var backer := backing.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(500.0, 400.0))
	var presser := backing.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(560.0, 400.0))
	presser.move_speed = 0.0
	presser.attack = 0
	presser.attack_range = 0.0
	backing.add_group(_formation(&"line"), Vector2.RIGHT, [backer.id])
	var back_x: float = backer.position.x
	_tick_for(backing, 0.5)
	var held_back: bool = backer.position.distance_to(Vector2(back_x, 400.0)) < 1.0
	_tick_for(backing, 1.2)
	_check("a threatened Scumbucket retreats toward the friendly side", held_back and backer.position.x < back_x - 8.0 and backer.position.x > backing.arena.position.x + backer.radius)

	var cornered := BattleSimulation.new(BattleSetup.ARENA)
	var pinned := cornered.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(-40.0, 400.0))
	var beside := cornered.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(30.0, 530.0))
	beside.move_speed = 0.0
	beside.attack = 0
	beside.attack_range = 0.0
	cornered.add_group(_formation(&"line"), Vector2.RIGHT, [pinned.id])
	var pinned_y: float = pinned.position.y
	_tick_for(cornered, 1.0)
	_check(
		"a cornered Scumbucket stays inside the battlefield and slides off the blocked axis",
		pinned.position.x >= cornered.arena.position.x + pinned.radius - 0.5 and pinned.position.y < pinned_y - 8.0 and pinned.position.y >= cornered.arena.position.y + pinned.radius - 0.5
	)

	var throwing := BattleSimulation.new(BattleSetup.ARENA)
	var hurler := throwing.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(280.0, 400.0))
	var victim := throwing.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(500.0, 400.0))
	victim.move_speed = 0.0
	victim.attack = 0
	victim.attack_range = 0.0
	var armed_on := 0
	while throwing.projectiles.is_empty() and armed_on < 80:
		throwing.tick()
		armed_on += 1
	var lob: Projectile = throwing.projectiles[0] if throwing.projectiles.size() == 1 else null
	_check("the sludge attack arms immediately and releases one arc on the matching timer", armed_on == 56 and lob != null and lob.trajectory == Projectile.Trajectory.ARC and lob.active and lob.position.distance_to(lob.origin) < 0.01 and victim.position.distance_to(lob.aim) < 0.01)
	var before := victim.health
	var flight := 0
	while lob != null and lob.active and flight < 80:
		throwing.tick()
		flight += 1
	var patch: EnvironmentalEffect = null
	for effect in throwing.effects:
		if effect.type == EnvironmentalEffect.Type.SLIME:
			patch = effect
	_check("the sludge hits the aimed enemy once for the provisional 6 damage", lob != null and lob.arrived and not lob.active and flight == 42 and victim.health == before - 6 and throwing.projectiles.size() == 1)
	_check("the impact leaves one slime patch owned by the thrower's team", patch != null and patch.owner_team == BattleUnit.Team.FRIENDLY and is_equal_approx(patch.radius, 22.0) and patch.position.distance_to(lob.aim) < 0.01)
	throwing.tick()
	_check("the slime patch slows the enemy soldier and not the Scumbucket", is_equal_approx(victim.slime_slow_remaining, BattleSimulation.SLIME_SLOW_LINGER) and hurler.slime_slow_remaining == 0.0)
	var after_hit := victim.health
	for _extra in 15:
		throwing.tick()
	_check("one attack does not launch a second projectile before the next throw is ready", victim.health == after_hit and throwing.projectiles.size() == 1)

	var tracking := BattleSimulation.new(BattleSetup.ARENA)
	var lobber := tracking.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(280.0, 440.0))
	var walker := tracking.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(500.0, 440.0))
	walker.move_speed = 0.0
	walker.attack = 0
	walker.attack_range = 0.0
	tracking.tick()
	var shifted := Vector2(500.0, 500.0)
	walker.position = shifted
	var tracked := 0
	while tracking.projectiles.is_empty() and tracked < 80:
		tracking.tick()
		tracked += 1
	var tracked_shot: Projectile = tracking.projectiles[0] if tracking.projectiles.size() == 1 else null
	var released_aim := tracked_shot.aim if tracked_shot != null else Vector2.ZERO
	walker.position = Vector2(500.0, 200.0)
	for _flight in 8:
		tracking.tick()
	_check(
		"the throw aims at the enemy's ground position when it is released and does not follow them afterwards",
		tracked_shot != null and released_aim.distance_to(shifted) < 0.01 and tracked_shot.aim.distance_to(shifted) < 0.01 and lobber.projectile_profile == sludge.projectile_profile
	)

	var framed := BattleSimulation.new(BattleSetup.ARENA)
	var actor := framed.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(280.0, 360.0))
	var spare := framed.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(500.0, 360.0))
	spare.move_speed = 0.0
	spare.attack = 0
	spare.attack_range = 0.0
	framed.tick()
	var view := UnitView.new()
	root.add_child(view)
	view.setup(actor)
	view.set_process(false)
	view.attack_released.connect(func() -> void: framed.release_armed_throw(actor.id))
	var sprite := view.get_node("UnitSprite") as UnitBattleSprite
	_check("the battle sprite is the shared component at the tuned Scumbucket scale", sprite != null and sprite.presentation != null and is_equal_approx(sprite.presentation.visual_scale, 0.44))
	sprite.play_strike()
	sprite.frame = 10
	sprite.sync(actor, 0.1)
	sprite.sync(actor, 0.1)
	_check("attack frame 11 releases exactly one sludge projectile", framed.projectiles.size() == 1 and framed.projectiles[0].trajectory == Projectile.Trajectory.ARC)
	_tick_for(framed, 2.0)
	_check("the release timer does not add a projectile after the animation already released one", framed.projectiles.size() == 1)
	view.queue_free()

	var safe := BattleSimulation.new(BattleSetup.ARENA)
	safe.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(240.0, 400.0))
	var mover := safe.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(460.0, 400.0))
	mover.move_speed = 0.0
	mover.attack = 0
	mover.attack_range = 0.0
	var waited := 0
	while safe.projectiles.is_empty() and waited < 80:
		safe.tick()
		waited += 1
	var aim := Vector2.ZERO
	if safe.projectiles.size() == 1:
		aim = safe.projectiles[0].aim
	mover.position = Vector2(460.0, 160.0)
	var friend := safe.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, aim)
	friend.move_speed = 0.0
	friend.attack = 0
	friend.attack_range = 0.0
	var friend_health := friend.health
	var landed := 0
	while safe.projectiles.size() == 1 and safe.projectiles[0].active and landed < 80:
		safe.tick()
		landed += 1
	var friendly_patch: EnvironmentalEffect = null
	for effect in safe.effects:
		if effect.type == EnvironmentalEffect.Type.SLIME:
			friendly_patch = effect
	_check("sludge does not damage a friendly standing on the impact", friend.health == friend_health and mover.health == mover.max_health and friendly_patch != null and friendly_patch.owner_team == BattleUnit.Team.FRIENDLY)
	safe.tick()
	_check("a friendly is not slowed by sludge from their own team", friend.slime_slow_remaining == 0.0)
	friend.position = Vector2(240.0, 200.0)
	mover.position = aim
	safe.tick()
	_check("the same slime patch slows a hostile soldier", is_equal_approx(mover.slime_slow_remaining, BattleSimulation.SLIME_SLOW_LINGER) and friend.slime_slow_remaining == 0.0)

	var pair := BattleSimulation.new(BattleSetup.ARENA)
	var first := pair.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(220.0, 280.0))
	var second := pair.add_unit(data, sludge, BattleUnit.Team.FRIENDLY, Vector2(220.0, 520.0))
	var first_mark := pair.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(450.0, 280.0))
	var second_mark := pair.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(450.0, 520.0))
	for still in [first_mark, second_mark]:
		still.move_speed = 0.0
		still.attack = 0
		still.attack_range = 0.0
	var pair_ticks := 0
	while pair.projectiles.size() < 2 and pair_ticks < 80:
		pair.tick()
		pair_ticks += 1
	var independent := pair.projectiles.size() == 2 and pair_ticks == 56 and first.target_id == first_mark.id and second.target_id == second_mark.id
	if independent:
		var high: Projectile = pair.projectiles[0]
		var low: Projectile = pair.projectiles[1]
		independent = high.active and low.active and high.source_id != low.source_id and high.aim.distance_to(low.aim) > 100.0 and high.trajectory == Projectile.Trajectory.ARC and low.trajectory == Projectile.Trajectory.ARC
	_check("two Scumbuckets arm and release their own sludge shots", independent)
	var first_before := first_mark.health
	var second_before := second_mark.health
	for _step in 50:
		pair.tick()
	_check("those shots land on their own targets", first_mark.health == first_before - 6 and second_mark.health == second_before - 6 and pair.effects.size() == 2)

	var bows := BattleSimulation.new(BattleSetup.ARENA)
	var bow := bows.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	var arrow_mark := bows.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(470.0, 400.0))
	arrow_mark.move_speed = 0.0
	arrow_mark.attack = 0
	arrow_mark.attack_range = 0.0
	bows.tick()
	bows.tick()
	var arrow: Projectile = bows.projectiles[0] if bows.projectiles.size() == 1 else null
	_check(
		"an Archer still fires one straight shot",
		arrow != null and arrow.trajectory == Projectile.Trajectory.DIRECT and is_equal_approx(arrow.speed, 420.0) and bow.projectile_profile == null and absf(arrow.position.distance_to(Vector2(200.0, 400.0)) - 7.0) < 0.05
	)

	var panic := BattleSimulation.new(BattleSetup.ARENA)
	var bug := panic.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var hunter := panic.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.ENEMY, Vector2(470.0, 400.0))
	hunter.move_speed = 0.0
	bug.health = 20
	panic.tick()
	var knight_sim := BattleSimulation.new(BattleSetup.ARENA)
	var knight := knight_sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	knight_sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(470.0, 400.0))
	knight.health = 48
	knight_sim.tick()
	_check("a wounded Slimebug still flees once and a wounded Knight does not", bug.flee_used and bug.flee_remaining > BattleSimulation.SLIME_FLEE_SECONDS - 0.5 and not knight.flee_used and knight.flee_remaining == 0.0)

	var trial: TrialData = _content.get_trial(&"goblin_field")
	var field := BattleSetup.create_defined_trial(_content, trial)
	var knights := 0
	var friends := 0
	var buckets := 0
	var foes := 0
	if field != null:
		for soldier in field.units:
			if soldier.data.id == &"knight" and soldier.team == BattleUnit.Team.FRIENDLY:
				knights += 1
			elif soldier.data.id == &"slimebug" and soldier.team == BattleUnit.Team.FRIENDLY:
				friends += 1
			elif soldier.data.id == &"scumbucket" and soldier.team == BattleUnit.Team.FRIENDLY and soldier.projectile_profile != null:
				buckets += 1
			elif soldier.data.id == &"slimebug" and soldier.team == BattleUnit.Team.ENEMY:
				foes += 1
	_check(
		"the goblin field trial places a Knight, Slimebugs, and Scumbuckets against Slimebugs",
		trial != null and trial.validate(_content).is_empty() and knights == 1 and friends == 4 and buckets == 3 and foes == 5 and field.groups.size() == 4
	)


func _test_hobgoblin() -> void:
	print("--- hobgoblin ---")
	var data := _unit(&"hobgoblin")
	var strike := _strike()
	var sheet := load("res://data/presentation/hobgoblin.tres") as UnitPresentation
	var fresh := ArmyState.new()
	_check(
		"the Hobgoblin unit loads as a tougher Goblin melee soldier",
		data != null and data.display_name == "Hobgoblin" and data.max_health == 72 and data.attack == 6 and data.defense == 2 and is_equal_approx(data.move_speed, 64.0) and is_equal_approx(data.attack_range, 18.0) and is_equal_approx(data.attack_speed, 1.1) and data.ability_ids == [&"strike"] and data.family_id == &"goblin_infantry" and data.combat_role == &"infantry" and is_equal_approx(data.body_radius, BattleUnit.DEFAULT_RADIUS) and not fresh.is_available(&"hobgoblin") and UnitEvolution.recipes_for(_content, &"slimebug").is_empty() and UnitEvolution.recipes_for(_content, &"hobgoblin").is_empty()
	)
	var attack_clip: UnitClip = sheet.clip(&"attack") if sheet != null else null
	var walk_clip: UnitClip = sheet.clip(&"walk") if sheet != null else null
	_check(
		"the Hobgoblin presentation uses his own frames",
		sheet != null and sheet.unit_id == &"hobgoblin" and is_equal_approx(sheet.visual_scale, 0.46) and is_equal_approx(sheet.ground_offset, 124.0) and is_equal_approx(sheet.shadow_width, 112.0) and is_equal_approx(sheet.shadow_height, 28.0) and is_equal_approx(sheet.shadow_offset.x, 4.0) and is_equal_approx(sheet.shadow_offset.y, 3.0) and sheet.shadow_texture == null and is_equal_approx(sheet.stride_length, 72.0) and attack_clip != null and attack_clip.last_frame == 13 and is_equal_approx(attack_clip.fps, 13.0) and walk_clip != null and walk_clip.last_frame == 13 and is_equal_approx(walk_clip.fps, 9.0) and sheet.clip(&"idle").last_frame == 9 and sheet.clip(&"hit").last_frame == 13 and sheet.clip(&"death").last_frame == 13
	)

	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var knight := sim.add_unit(_unit(&"knight"), strike, BattleUnit.Team.FRIENDLY, Vector2(180.0, 360.0))
	var bug := sim.add_unit(_unit(&"slimebug"), strike, BattleUnit.Team.FRIENDLY, Vector2(260.0, 360.0))
	var hob := sim.add_unit(data, strike, BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var foe := sim.add_unit(_unit(&"slimebug"), strike, BattleUnit.Team.ENEMY, Vector2(520.0, 400.0))
	foe.move_speed = 0.0
	foe.attack = 0
	var scene: PackedScene = load("res://scenes/battle/unit_view.tscn")
	var view: UnitView = scene.instantiate()
	root.add_child(view)
	view.setup(hob)
	view.set_process(false)
	var sprite := view.get_node("UnitSprite") as UnitBattleSprite
	var planted := is_equal_approx(sprite.position.y, -124.0 * 0.46) and is_equal_approx(sprite.scale.x, 0.46)
	var attack_path := sprite.sprite_frames.get_frame_texture(&"attack", 5).resource_path
	_check(
		"Hobgoblin loads beside Knight and Slimebug without borrowing their frames",
		planted and sprite.sprite_frames != null and attack_path.ends_with("hobgoblin_attack_06.png") and sprite.sprite_frames.get_frame_count(&"idle") == 9 and sprite.sprite_frames.get_frame_count(&"walk") == 13 and sprite.sprite_frames.get_frame_count(&"attack") == 13 and sprite.sprite_frames.get_frame_count(&"hit") == 13 and sprite.sprite_frames.get_frame_count(&"death") == 13 and is_equal_approx(sprite.reference_speed(), 72.0 * 9.0 / 13.0) and is_equal_approx(knight.radius, bug.radius) and is_equal_approx(hob.radius, knight.radius)
	)
	var shadow := view.get_node("Shadow") as Polygon2D
	_check("the Hobgoblin shadow sits under his stance", shadow != null and shadow.polygon.size() == 16 and is_equal_approx(shadow.position.x, 4.0 * 0.46) and is_equal_approx(shadow.color.a, 0.34))
	sprite.sync(hob, 0.1)
	hob.position += Vector2(72.0 * 9.0 / 13.0 * 0.1, 0.0)
	sprite.sync(hob, 0.1)
	var walk_scale := sprite.speed_scale
	var walk_frame := sprite.frame
	hob.position += Vector2(72.0 * 9.0 / 13.0 * 0.2, 0.0)
	sprite.sync(hob, 0.1)
	_check("Hobgoblin walk speed follows distance travelled and keeps the current frame", sprite.animation == &"walk" and sprite.frame == walk_frame and is_equal_approx(walk_scale, 1.0) and is_equal_approx(sprite.speed_scale, 2.0))
	var shown_at := view.position
	view.play_attack()
	_check("a Hobgoblin attack plays the scimitar clip without a lunge", sprite.animation == &"attack" and view.position == shown_at)
	view.play_hit(4)
	_check("a hit does not interrupt the Hobgoblin attack", sprite.animation == &"attack" and hob.health == hob.max_health)
	sprite.emit_signal("animation_finished")
	view.play_hit(4)
	_check("a Hobgoblin hit jolts without replacing locomotion", sprite.animation == &"walk" and sprite.material == null and sprite.modulate == Color(1, 1, 1, 1))
	view.play_death()
	sprite.apply_body(0.4, false, 1.0)
	_check("death plays the Hobgoblin fall without an extra shrink", sprite.animation == &"death" and view.z_index == UnitView.Z_DEAD and is_equal_approx(sprite.scale.x, 0.46))
	var hob_x: float = hob.position.x
	var foe_health := foe.health
	_tick_for(sim, 2.0)
	_check(
		"a Hobgoblin closes and strikes with the shared melee attack",
		hob.position.x > hob_x + 20.0 and foe.health < foe_health and is_equal_approx(hob.attack_cooldown, 1.5 / 1.1) and knight.max_health == 96 and bug.max_health == 40
	)
	view.queue_free()


func _test_business_gobber() -> void:
	print("--- business gobber ---")
	var data := _unit(&"business_gobber")
	var strike := _strike()
	var sheet := UnitBattleSprite.presentation_for(&"business_gobber")
	var loaded := load("res://data/presentation/business_gobber.tres") as UnitPresentation
	var fresh := ArmyState.new()
	var attack_clip: UnitClip = sheet.clip(&"attack") if sheet != null else null
	var walk_clip: UnitClip = sheet.clip(&"walk") if sheet != null else null
	var idle_clip: UnitClip = sheet.clip(&"idle") if sheet != null else null
	var hit_clip: UnitClip = sheet.clip(&"hit") if sheet != null else null
	var death_clip: UnitClip = sheet.clip(&"death") if sheet != null else null
	_check(
		"Business Gobber loads as an unrecruited Goblin melee soldier",
		data != null and data.display_name == "Business Gobber" and data.max_health == 72 and data.attack == 6 and data.defense == 2 and is_equal_approx(data.move_speed, 64.0) and is_equal_approx(data.attack_range, 18.0) and is_equal_approx(data.attack_speed, 1.1) and data.ability_ids == [&"strike"] and data.signature_ability == null and data.family_id == &"goblin_infantry" and data.combat_role == &"infantry" and is_equal_approx(data.body_radius, BattleUnit.DEFAULT_RADIUS) and not fresh.is_available(&"business_gobber") and not ArmyState.AVAILABLE_UNIT_IDS.has(&"business_gobber") and UnitEvolution.recipes_for(_content, &"business_gobber").is_empty() and strike.poison_chance == 0.0
	)
	_check(
		"Business Gobber presentation is discovered with five clips and a frame-14 suitcase contact",
		sheet != null and sheet == loaded and sheet.unit_id == &"business_gobber" and not sheet.mirror_artwork and not sheet.death_holds_frame and is_equal_approx(sheet.visual_scale, 0.46) and is_equal_approx(sheet.ground_offset, 116.0) and sheet.hit_animation_threshold == 10 and is_equal_approx(sheet.melee_lunge_distance, 16.0) and sheet.melee_lunge_lead_frames == 2 and sheet.melee_lunge_hold_frames == 2 and is_equal_approx(sheet.melee_lunge_extend, 1.0 / 13.0) and idle_clip != null and idle_clip.last_frame == 21 and idle_clip.loop and is_equal_approx(idle_clip.fps, 8.0) and walk_clip != null and walk_clip.last_frame == 17 and walk_clip.loop and is_equal_approx(walk_clip.fps, 9.0) and attack_clip != null and attack_clip.last_frame == 17 and attack_clip.contact_frame == 14 and is_equal_approx(attack_clip.fps, 13.0) and not attack_clip.loop and hit_clip != null and hit_clip.last_frame == 17 and is_equal_approx(hit_clip.fps, 14.0) and death_clip != null and death_clip.last_frame == 17 and is_equal_approx(death_clip.fps, 18.0) and not death_clip.loop and is_equal_approx(UnitBattleSprite.attack_contact_seconds(&"business_gobber"), 13.0 / 13.0) and is_equal_approx(UnitBattleSprite.attack_clip_seconds(&"business_gobber"), 17.0 / 13.0)
	)

	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var gobber := sim.add_unit(data, strike, BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var view := UnitView.new()
	root.add_child(view)
	view.setup(gobber)
	view.set_process(false)
	var sprite := view.get_node("UnitSprite") as UnitBattleSprite
	var idle_path := sprite.sprite_frames.get_frame_texture(&"idle", 0).resource_path
	var idle_last := sprite.sprite_frames.get_frame_texture(&"idle", 20).resource_path
	var walk_path := sprite.sprite_frames.get_frame_texture(&"walk", 16).resource_path
	var attack_path := sprite.sprite_frames.get_frame_texture(&"attack", 13).resource_path
	var hit_path := sprite.sprite_frames.get_frame_texture(&"hit", 0).resource_path
	var death_path := sprite.sprite_frames.get_frame_texture(&"death", 16).resource_path
	gobber.facing = Vector2.LEFT
	sprite.sync(gobber, 0.016)
	var faces_left := sprite.flip_h
	gobber.facing = Vector2.RIGHT
	sprite.sync(gobber, 0.016)
	gobber.position += Vector2(4.0, 0.0)
	sprite.sync(gobber, 0.016)
	sprite.apply_body(1.0, false, -1.0)
	var walking := sprite.animation == &"walk" and not sprite.flip_h
	view.play_attack()
	var swinging := sprite.animation == &"attack" and sprite.frame == 0
	sprite.emit_signal("animation_finished")
	view.set_recoil_direction(Vector2.RIGHT)
	view.play_hit(10)
	var ordinary := sprite.animation != &"hit" and is_equal_approx(view.jolt_offset().x, UnitView.JOLT_DISTANCE)
	view.play_hit(1, false, BattleSimulation.Impact.SIGNIFICANT)
	var reacting := sprite.animation == &"hit"
	view.play_death()
	view._process(0.35)
	_check(
		"Business Gobber plays her own idle, walk, suitcase attack, hit and fading death",
		sprite.sprite_frames.get_animation_loop(&"idle") and not sprite.sprite_frames.get_animation_loop(&"attack") and not sprite.sprite_frames.get_animation_loop(&"death") and sprite.sprite_frames.get_frame_count(&"idle") == 21 and sprite.sprite_frames.get_frame_count(&"walk") == 17 and sprite.sprite_frames.get_frame_count(&"attack") == 17 and sprite.sprite_frames.get_frame_count(&"hit") == 17 and sprite.sprite_frames.get_frame_count(&"death") == 17 and idle_path.ends_with("business_gobber_idle_01.png") and idle_last.ends_with("business_gobber_idle_21.png") and walk_path.ends_with("business_gobber_walk_17.png") and attack_path.ends_with("business_gobber_attack_14.png") and hit_path.ends_with("business_gobber_hit_01.png") and death_path.ends_with("business_gobber_death_17.png") and faces_left and walking and swinging and ordinary and reacting and sprite.animation == &"death" and view.z_index == UnitView.Z_DEAD and is_equal_approx(sprite.scale.x, 0.46) and sprite.modulate.a < 1.0 and is_equal_approx(sprite.position.y, -116.0 * 0.46)
	)
	view.queue_free()

	var fight := BattleSimulation.new(BattleSetup.ARENA)
	var attacker := fight.add_unit(data, strike, BattleUnit.Team.FRIENDLY, Vector2(300.0, 300.0))
	var victim := fight.add_unit(_unit(&"knight"), strike, BattleUnit.Team.ENEMY, Vector2(340.0, 300.0))
	victim.attack = 0
	victim.defense = 0
	victim.move_speed = 0.0
	var before := victim.health
	fight.tick()
	var held := victim.health == before and attacker.attack_motion_remaining > 17.0 / 13.0 - 0.02
	_tick_for(fight, UnitBattleSprite.attack_contact_seconds(&"business_gobber"))
	_check(
		"the suitcase hit lands on frame 14 through the shared strike",
		held and victim.health == before - 16 and attacker.attack_motion_remaining > 0.15 and is_equal_approx(attacker.attack_cooldown, 1.5 / 1.1) and is_equal_approx(attacker.attack_range, 18.0)
	)

	var trial: TrialData = _content.get_trial(&"business_gobber_field")
	var field := BattleSetup.create_defined_trial(_content, trial)
	var gobbers := 0
	var knights := 0
	var field_gobber: BattleUnit = null
	var field_knight: BattleUnit = null
	if field != null:
		for soldier in field.units:
			if soldier.data.id == &"business_gobber":
				gobbers += 1
				field_gobber = soldier
			elif soldier.data.id == &"knight":
				knights += 1
				field_knight = soldier
	_check(
		"the Business Gobber field is one of her against one Knight",
		trial != null and trial.display_name == "Business Gobber Field" and gobbers == 1 and knights == 1 and field.units.size() == 2 and data.max_health == 72 and field_gobber.data == data and field_gobber.health == 120 and field_gobber.max_health == 120 and field_knight.health == 96 and field_knight.max_health == 96 and is_equal_approx(field_gobber.charm_chance, 0.3) and is_equal_approx(field_gobber.charm_duration, 6.0) and is_equal_approx(field_knight.charm_chance, 0.0) and not field_knight.charm_immune
	)
	var hit_ticks: Array[int] = []
	var early_charm := false
	var charmed := false
	var knight_blows := 0
	if field != null and field_knight != null and field_gobber != null:
		while field.result == BattleSimulation.Result.ONGOING and field.tick_count < 800 and hit_ticks.size() < 6:
			var knight_health := field_knight.health
			var gobber_health := field_gobber.health
			field.tick()
			if field_gobber.health < gobber_health:
				knight_blows += 1
			if field_knight.health < knight_health:
				hit_ticks.append(field.tick_count)
				if hit_ticks.size() < 6 and (field_knight.team != BattleUnit.Team.ENEMY or field_knight.charm_remaining > 0.0):
					early_charm = true
				elif hit_ticks.size() == 6:
					charmed = field_knight.team == BattleUnit.Team.FRIENDLY and field_knight.home_team == BattleUnit.Team.ENEMY and is_equal_approx(field_knight.charm_remaining, 6.0) and field.result == BattleSimulation.Result.VICTORY and field_gobber.alive and field_gobber.health == 15
	var expected_ticks: Array[int] = [240, 322, 404, 486, 568, 650]
	var rolls_match := not BattleSimulation.charm_proc(240, 0, 1, 0.3) and not BattleSimulation.charm_proc(322, 0, 1, 0.3) and not BattleSimulation.charm_proc(404, 0, 1, 0.3) and not BattleSimulation.charm_proc(486, 0, 1, 0.3) and not BattleSimulation.charm_proc(568, 0, 1, 0.3) and BattleSimulation.charm_proc(650, 0, 1, 0.3)
	var knight_view := UnitView.new()
	root.add_child(knight_view)
	if field_knight != null:
		knight_view.setup(field_knight)
	_check(
		"the field's sixth suitcase hit Charms the Knight, shows the heart, and wins",
		hit_ticks == expected_ticks and not early_charm and charmed and rolls_match and knight_blows == 7 and knight_view.shows_charm() and knight_view.charm_caption() == "♥ 6.0s" and field.alive_count(BattleUnit.Team.ENEMY) == 0 and field.alive_count(BattleUnit.Team.FRIENDLY) == 2,
		"hits %s blows %d gobber %d" % [hit_ticks, knight_blows, field_gobber.health if field_gobber != null else -1]
	)
	knight_view.queue_free()


func _test_blood_rain() -> void:
	print("--- blood rain ---")
	var ability: AbilityData = _content.get_ability(&"blood_rain")
	var data := _unit(&"chieftain")
	var fresh := ArmyState.new()
	var invocation := UnitBattleSprite.presentation_for(&"chieftain")
	var cast: UnitClip = invocation.clip(&"invocation") if invocation != null else null
	var gait: UnitClip = invocation.clip(&"walk") if invocation != null else null
	_check(
		"Blood Rain is a 160px goblin aura on a 30 second cooldown",
		ability != null and ability.display_name == "Blood Rain" and ability.kind == AbilityData.Kind.BLOOD_RAIN and is_equal_approx(ability.area_radius, 160.0) and is_equal_approx(ability.area_duration, 10.0) and is_equal_approx(ability.cooldown, 30.0) and is_equal_approx(ability.attack_speed_bonus, 0.2) and ability.affected_family_id == &"goblin_infantry" and ability.power == 0
	)
	_check(
		"the Chieftain is a Goblin who invokes Blood Rain and is not recruitable",
		data != null and data.display_name == "Goblin Chieftain" and data.family_id == &"goblin_infantry" and data.ability_ids[0] == &"strike" and data.signature_ability == ability and not fresh.is_available(&"chieftain") and UnitEvolution.recipes_for(_content, &"chieftain").is_empty() and cast != null and cast.last_frame == 21 and cast.release_frame == 19 and is_equal_approx(UnitBattleSprite.invocation_release_seconds(&"chieftain"), 1.8) and UnitBattleSprite.invocation_release_seconds(&"chieftain") < UnitBattleSprite.invocation_clip_seconds(&"chieftain") and gait != null and gait.first_frame == 6 and gait.last_frame == 21 and is_equal_approx(gait.fps, 9.0) and gait.loop and is_equal_approx(invocation.visual_scale, 0.5) and is_equal_approx(invocation.ground_offset, 124.0) and is_equal_approx(invocation.stride_length, 70.0)
	)

	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var chief := sim.add_unit(data, _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	chief.move_speed = 0.0
	var keeper := sim.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1100.0, 400.0))
	keeper.move_speed = 0.0
	keeper.attack = 0
	keeper.health = 5000
	keeper.max_health = 5000
	var goblin := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(520.0, 400.0))
	goblin.move_speed = 0.0
	goblin.attack = 0
	var future_data := (_unit(&"hobgoblin") as UnitData).duplicate() as UnitData
	future_data.id = &"future_goblin"
	var future := sim.add_unit(future_data, _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 560.0))
	future.move_speed = 0.0
	var human := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 700.0))
	human.move_speed = 0.0
	human.attack = 0
	var outside := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(820.0, 400.0))
	outside.move_speed = 0.0
	var steps := 0
	var early_rain := false
	while steps < 107:
		sim.tick()
		steps += 1
		if not sim.blood_rains.is_empty():
			early_rain = true
			break
	var before_frame := sim.blood_rains.is_empty() and chief.invoking and chief.invocation_elapsed < 1.8
	sim.tick()
	steps += 1
	var rain: BloodRain = sim.blood_rains[0] if sim.blood_rains.size() == 1 else null
	var planted: Vector2 = chief.position
	_check(
		"the Invocation release starts a 160px rain on the Chieftain without moving him",
		not early_rain and before_frame and steps == 108 and rain != null and rain.active and sim.blood_rains.size() == 1 and chief.invoking and is_equal_approx(chief.invocation_elapsed, 1.8) and is_equal_approx(rain.radius, 160.0) and is_equal_approx(rain.remaining, 10.0) and rain.position.distance_to(planted) < 0.01 and chief.position.distance_to(Vector2(400.0, 400.0)) < 0.01 and chief.attack_speed_bonus > 0.0 and is_equal_approx(chief.blood_rain_cooldown, 30.0)
	)
	var cut := BattleSimulation.new(BattleSetup.ARENA)
	var interrupted := cut.add_unit(data, _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	interrupted.move_speed = 0.0
	var witness := cut.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(1100.0, 400.0))
	witness.move_speed = 0.0
	witness.attack = 0
	witness.health = 5000
	witness.max_health = 5000
	for _beat in 40:
		cut.tick()
	var mid_ritual := interrupted.invoking and cut.blood_rains.is_empty()
	interrupted.cancel_invocation()
	for _after in 68:
		cut.tick()
	_check("Blood Rain does not start when Invocation is cancelled before frame 19", mid_ritual and cut.blood_rains.is_empty())
	goblin.position = planted + Vector2(160.0, 0.0)
	future.position = planted + Vector2(0.0, 160.0)
	outside.position = planted + Vector2(160.5, 0.0)
	human.position = planted + Vector2(60.0, 0.0)
	sim.tick()
	var on_axis := goblin.attack_speed_bonus > 0.0 and is_equal_approx(outside.attack_speed_bonus, 0.0)
	var diagonal := Vector2(160.0, 160.0).normalized()
	goblin.position = planted + diagonal * 159.0
	sim.tick()
	var on_circle: bool = on_axis and goblin.attack_speed_bonus > 0.0
	goblin.position = planted + diagonal * 161.0
	sim.tick()
	var past_circle: bool = is_equal_approx(goblin.attack_speed_bonus, 0.0)
	goblin.position = planted + Vector2(0.0, -160.0)
	sim.tick()
	var damage_before := BattleSimulation.calculate_damage(goblin, human)
	var speed_before := goblin.move_speed
	var attack_before := goblin.attack
	var health_before := goblin.health
	var base_wait := goblin.attack_cooldown
	_check(
		"the circle is exactly 160px and only Goblins, including a future Goblin and the Chieftain, are buffed",
		on_circle and past_circle and is_equal_approx(goblin.attack_speed_bonus, 0.2) and is_equal_approx(future.attack_speed_bonus, 0.2) and is_equal_approx(human.attack_speed_bonus, 0.0) and is_equal_approx(outside.attack_speed_bonus, 0.0) and is_equal_approx(chief.attack_speed_bonus, 0.2)
	)
	var boosted := goblin.effective_attack_cooldown()
	goblin.position = planted + Vector2(40.0, 0.0)
	sim.tick()
	var stacked := is_equal_approx(goblin.attack_speed_bonus, 0.2) and is_equal_approx(goblin.effective_attack_cooldown(), boosted)
	goblin.cooldown_remaining = boosted
	goblin.set_attack_speed_bonus(0.0)
	var restored_wait := goblin.cooldown_remaining
	goblin.position = planted + Vector2(260.0, 0.0)
	sim.tick()
	_check(
		"entering twice does not stack, and leaving restores the original attack wait",
		stacked and is_equal_approx(goblin.attack_speed_bonus, 0.0) and is_equal_approx(restored_wait, base_wait) and is_equal_approx(boosted, base_wait / 1.2) and not is_equal_approx(boosted, base_wait * 0.8) and goblin.attack == attack_before and is_equal_approx(goblin.move_speed, speed_before) and goblin.health == health_before and BattleSimulation.calculate_damage(goblin, human) == damage_before
	)

	var scene: PackedScene = load("res://scenes/battle/unit_view.tscn")
	var view: UnitView = scene.instantiate()
	root.add_child(view)
	view.setup(goblin)
	view.set_process(false)
	var hidden: bool = not view.shows_blood_drop()
	goblin.position = planted + Vector2(40.0, 0.0)
	sim.tick()
	var shown: bool = view.shows_blood_drop()
	goblin.position = planted + Vector2(260.0, 40.0)
	sim.tick()
	var dropped: bool = not view.shows_blood_drop()
	view.queue_free()
	_check("the blood drop is shown only while that Goblin is inside the rain", hidden and shown and dropped)

	chief.position = planted + Vector2(-80.0, 0.0)
	sim.tick()
	var followed: bool = rain.position.distance_to(chief.position) < 0.01 and rain.active
	var shower := BloodRainView.new()
	var cast_rain := BloodRain.new()
	cast_rain.active = true
	cast_rain.id = rain.id
	cast_rain.position = rain.position
	cast_rain.radius = rain.radius
	var pool_ground := BattlefieldProjection.new()
	shower.present(sim.elapsed, [cast_rain], pool_ground)
	var pool_sprite := shower.effect_for(cast_rain.id)
	var pool_span := pool_ground.project_radius(BloodRainView.VISUAL_RADIUS)
	var pool_scale := Vector2(pool_span.x, pool_span.y) / BloodRainView.POOL_REACH * BloodRainView.FIT_SCALE
	var pool_texture: Texture2D = load(BloodRainView.POOL_PATH)
	var pool_centered := false
	var pool_fitted := false
	var pool_tint := false
	var pool_only := false
	var pool_frames := 0
	var pool_loop := false
	var pool_speed := 0.0
	var first_cell: AtlasTexture
	var next_row: AtlasTexture
	var last_cell: AtlasTexture
	var shown_frame := -1
	if pool_sprite != null:
		pool_centered = pool_sprite.centered
		pool_fitted = pool_sprite.scale.is_equal_approx(pool_scale)
		pool_tint = is_equal_approx(pool_sprite.modulate.a, BloodRainView.OPACITY) and pool_sprite.modulate.r == 1.0 and pool_sprite.modulate.g == 1.0 and pool_sprite.modulate.b == 1.0
		pool_frames = pool_sprite.sprite_frames.get_frame_count(&"pool")
		pool_loop = pool_sprite.sprite_frames.get_animation_loop(&"pool")
		pool_speed = pool_sprite.sprite_frames.get_animation_speed(&"pool")
		first_cell = pool_sprite.sprite_frames.get_frame_texture(&"pool", 0) as AtlasTexture
		next_row = pool_sprite.sprite_frames.get_frame_texture(&"pool", BloodRainView.COLUMNS) as AtlasTexture
		last_cell = pool_sprite.sprite_frames.get_frame_texture(&"pool", BloodRainView.FRAME_COUNT - 1) as AtlasTexture
		shown_frame = pool_sprite.frame
		pool_only = shower.get_child_count() == 1
	var pool_id := pool_sprite.get_instance_id() if pool_sprite != null else 0
	shower.present(sim.elapsed + 0.2, [cast_rain], pool_ground)
	var later_frame := pool_sprite.frame if pool_sprite != null else -1
	var pool_held := pool_sprite != null and pool_sprite.get_instance_id() == pool_id and pool_sprite.position.is_equal_approx(pool_ground.project(cast_rain.position)) and shower.get_child_count() == 1
	cast_rain.position = rain.position + Vector2(70.0, 0.0)
	shower.present(sim.elapsed + 0.35, [cast_rain], pool_ground)
	var followed_pool := pool_sprite != null and pool_sprite.position.is_equal_approx(pool_ground.project(cast_rain.position))
	cast_rain.active = false
	shower.present(sim.elapsed + 0.5, [cast_rain], pool_ground)
	var cleared := shower.effect_for(cast_rain.id) == null and shower.get_child_count() == 0
	shower.free()
	_check(
		"the blood pool loops on the gameplay circle, follows the Chieftain, and leaves with the rain",
		followed and pool_only and pool_frames == BloodRainView.FRAME_COUNT and pool_loop and is_equal_approx(pool_speed, BloodRainView.PLAYBACK_FPS) and first_cell != null and first_cell.atlas == pool_texture and first_cell.atlas.get_width() == BloodRainView.FRAME_SIZE * BloodRainView.COLUMNS and first_cell.region == Rect2(0, 0, BloodRainView.FRAME_SIZE, BloodRainView.FRAME_SIZE) and next_row != null and next_row.region == Rect2(0, BloodRainView.FRAME_SIZE, BloodRainView.FRAME_SIZE, BloodRainView.FRAME_SIZE) and last_cell != null and last_cell.region == Rect2(0, BloodRainView.FRAME_SIZE * 4, BloodRainView.FRAME_SIZE, BloodRainView.FRAME_SIZE) and pool_centered and pool_fitted and pool_tint and shown_frame == BloodRainView.frame_index(sim.elapsed) and later_frame == BloodRainView.frame_index(sim.elapsed + 0.2) and pool_held and followed_pool and cleared,
		"frame %d -> %d scale %s" % [shown_frame, later_frame, pool_scale]
	)

	sim.paused = true
	var frozen_remaining := rain.remaining
	var frozen_cooldown := chief.blood_rain_cooldown
	var frozen_elapsed := sim.elapsed
	sim.advance(4.0)
	sim.tick()
	var frozen: bool = is_equal_approx(rain.remaining, frozen_remaining) and is_equal_approx(chief.blood_rain_cooldown, frozen_cooldown) and is_equal_approx(sim.elapsed, frozen_elapsed) and rain.active
	sim.paused = false
	var left := rain.remaining
	var guard := 0
	while rain.active and guard < 700:
		sim.tick()
		guard += 1
	_check(
		"tactical pause freezes the rain, and it ends after 10 simulation seconds",
		frozen and not rain.active and is_equal_approx(goblin.attack_speed_bonus, 0.0) and is_equal_approx(chief.attack_speed_bonus, 0.0) and is_equal_approx(future.attack_speed_bonus, 0.0) and is_equal_approx(float(guard) * BattleSimulation.TICK_SECONDS, left)
	)
	var early := false
	var wait := 0
	while chief.blood_rain_cooldown > 0.0 and wait < 2000:
		sim.tick()
		wait += 1
		if sim.blood_rains.size() > 1:
			early = true
			break
	var before_second := sim.blood_rains.size()
	var release_wait := 0
	while sim.blood_rains.size() < 2 and release_wait < 130:
		sim.tick()
		release_wait += 1
	_check(
		"the cooldown blocks another Blood Rain until it has elapsed",
		not early and before_second == 1 and sim.blood_rains.size() == 2 and sim.blood_rains[1].active and is_equal_approx(sim.blood_rains[1].radius, 160.0)
	)

	var plain := BattleSimulation.new(BattleSetup.ARENA)
	var plain_hob := plain.add_unit(_unit(&"hobgoblin"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var plain_dummy := plain.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(430.0, 400.0))
	plain_dummy.move_speed = 0.0
	plain_dummy.attack = 0
	plain_dummy.health = 500
	plain_dummy.max_health = 500
	var plain_swings: Array[float] = []
	var record_plain := func(attacker_id: int, _target_id: int) -> void:
		if attacker_id == plain_hob.id:
			plain_swings.append(plain.elapsed)
	plain.unit_attacked.connect(record_plain)
	_tick_for(plain, 6.0)
	plain.unit_attacked.disconnect(record_plain)
	var plain_gaps := plain_swings.size() >= 4
	var plain_error := 0.0
	for index in range(1, plain_swings.size()):
		var plain_delta := absf(plain_swings[index] - plain_swings[index - 1] - plain_hob.attack_cooldown)
		plain_error = maxf(plain_error, plain_delta)
		if plain_delta > BattleSimulation.TICK_SECONDS * 1.5:
			plain_gaps = false
	_check(
		"an unbuffed Hobgoblin attacks on Strike's cooldown divided by attack speed 1.1",
		plain_gaps and is_equal_approx(plain_hob.attack_speed_bonus, 0.0) and is_equal_approx(plain_hob.attack_cooldown, _strike().cooldown / 1.1) and is_equal_approx(plain_hob.effective_attack_cooldown(), plain_hob.attack_cooldown),
		"swings=%d err=%.4f wait=%.4f" % [plain_swings.size(), plain_error, plain_hob.attack_cooldown]
	)

	var pace := BattleSimulation.new(BattleSetup.ARENA)
	var swinger := pace.add_unit(_unit(&"hobgoblin"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var dummy := pace.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.ENEMY, Vector2(430.0, 400.0))
	dummy.move_speed = 0.0
	dummy.attack = 0
	dummy.health = 500
	dummy.max_health = 500
	var pace_rain := BloodRain.new()
	pace_rain.active = true
	pace_rain.caster_id = swinger.id
	pace_rain.position = swinger.position
	pace_rain.radius = 200.0
	pace_rain.remaining = 30.0
	pace_rain.duration = 30.0
	pace_rain.family_id = &"goblin_infantry"
	pace_rain.attack_speed_bonus = 0.2
	pace_rain.born_tick = -1
	pace.blood_rains.append(pace_rain)
	var swings: Array[float] = []
	var record_swing := func(attacker_id: int, _target_id: int) -> void:
		if attacker_id == swinger.id:
			swings.append(pace.elapsed)
	pace.unit_attacked.connect(record_swing)
	_tick_for(pace, 6.0)
	pace.unit_attacked.disconnect(record_swing)
	var gaps_match := swings.size() >= 4
	var gap_error := 0.0
	for index in range(1, swings.size()):
		var gap_delta := absf(swings[index] - swings[index - 1] - swinger.effective_attack_cooldown())
		gap_error = maxf(gap_error, gap_delta)
		if gap_delta > BattleSimulation.TICK_SECONDS * 1.5:
			gaps_match = false
	var mean_gap := 0.0
	if swings.size() >= 2:
		mean_gap = (swings[swings.size() - 1] - swings[0]) / float(swings.size() - 1)
	var quicker := swinger.attack_cooldown / 1.2
	var thirty := swinger.attack_cooldown / 1.3
	_check(
		"Blood Rain makes a Hobgoblin attack 20 percent faster, which is the base wait divided by 1.2",
		gaps_match and is_equal_approx(swinger.attack_speed_bonus, 0.2) and is_equal_approx(swinger.effective_attack_cooldown(), quicker) and is_equal_approx(swinger.attack_cooldown, plain_hob.attack_cooldown) and absf(mean_gap - quicker) < absf(mean_gap - thirty) and not is_equal_approx(swinger.effective_attack_cooldown(), swinger.attack_cooldown * 0.8) and not is_equal_approx(swinger.effective_attack_cooldown(), thirty),
		"swings=%d err=%.4f mean=%.4f eff=%.4f base=%.4f bonus=%.2f" % [swings.size(), gap_error, mean_gap, swinger.effective_attack_cooldown(), swinger.attack_cooldown, swinger.attack_speed_bonus]
	)

	var bows := BattleSimulation.new(BattleSetup.ARENA)
	var archer := bows.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	var mark := bows.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(520.0, 400.0))
	mark.move_speed = 0.0
	mark.attack = 0
	var bucket := bows.add_unit(_unit(&"scumbucket"), _content.get_ability(&"sludge"), BattleUnit.Team.FRIENDLY, Vector2(80.0, 80.0))
	var bucket_rain := BloodRain.new()
	bucket_rain.active = true
	bucket_rain.caster_id = bucket.id
	bucket_rain.position = bucket.position
	bucket_rain.radius = 200.0
	bucket_rain.remaining = 30.0
	bucket_rain.duration = 30.0
	bucket_rain.family_id = &"goblin_infantry"
	bucket_rain.attack_speed_bonus = 0.2
	bucket_rain.born_tick = -1
	bows.blood_rains.append(bucket_rain)
	var shot_steps := 0
	while bows.projectiles.is_empty() and shot_steps < 40:
		bows.tick()
		shot_steps += 1
	var shot: Projectile = bows.projectiles[0] if not bows.projectiles.is_empty() else null
	_check(
		"Blood Rain does not change ranged shots",
		shot != null and is_equal_approx(shot.speed, 420.0) and is_equal_approx(archer.attack_speed_bonus, 0.0) and is_equal_approx(archer.attack_cooldown, 1.8) and is_equal_approx(bucket.projectile_speed, 0.0) and bucket.projectile_profile != null and bucket.projectile_profile.impact_damage == 6 and is_equal_approx(bucket.effective_attack_cooldown(), bucket.attack_cooldown / 1.2)
	)


func _test_slimebug_flee() -> void:
	print("--- slimebug flee ---")
	var arena := BattleSetup.ARENA
	var still := _harmless()
	var held := BattleSimulation.new(arena)
	var bug := held.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	bug.move_speed = 0.0
	var threat := held.add_unit(still, null, BattleUnit.Team.ENEMY, Vector2(440.0, 400.0))
	bug.health = 21
	held.tick()
	_check("a Slimebug above half health does not flee", not bug.flee_used and bug.flee_remaining == 0.0 and _slime_count(held) == 0)
	bug.health = 20
	held.tick()
	_check(
		"half health starts one four-second flee",
		bug.flee_used and is_equal_approx(bug.flee_remaining, BattleSimulation.SLIME_FLEE_SECONDS - BattleSimulation.TICK_SECONDS) and is_equal_approx(BattleSimulation.SLIME_FLEE_SECONDS, 4.0) and bug.flee_panic_remaining > 0.0
	)
	var health_before := threat.health
	_tick_for(held, BattleSimulation.SLIME_FLEE_SECONDS - 2.0 * BattleSimulation.TICK_SECONDS)
	_check(
		"fleeing lasts the configured duration without attacking or dropping slime while still",
		bug.flee_remaining > 0.0 and threat.health == health_before and _slime_count(held) == 0
	)
	held.tick()
	var resumed := is_equal_approx(bug.flee_remaining, 0.0) and is_equal_approx(bug.flee_panic_remaining, 0.0) and bug.target_id == threat.id and threat.health == health_before
	var resume_hits := 0
	while threat.health == health_before and held.result == BattleSimulation.Result.ONGOING and resume_hits < 40:
		held.tick()
		resume_hits += 1
	_check(
		"the flee timer hands the Slimebug straight back to combat",
		resumed and threat.health < health_before
	)
	bug.health = 10
	held.tick()
	_check("dropping under half health again does not restart the flee", bug.flee_remaining == 0.0 and bug.flee_used)

	var wounded := BattleSimulation.new(arena)
	var low := wounded.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	low.move_speed = 0.0
	wounded.add_unit(still, null, BattleUnit.Team.ENEMY, Vector2(700.0, 400.0))
	low.health = 19
	wounded.tick()
	_check("health below half also starts the flee", low.flee_used and low.flee_remaining > 0.0)

	var pair := BattleSimulation.new(arena)
	var first := pair.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(360.0, 380.0))
	var second := pair.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(360.0, 460.0))
	pair.add_unit(still, null, BattleUnit.Team.ENEMY, Vector2(700.0, 420.0))
	first.health = 20
	second.health = 8
	pair.tick()
	_check("each Slimebug panics on its own", first.flee_used and second.flee_used and first.flee_remaining > 0.0 and second.flee_remaining > 0.0)

	var knight := BattleSimulation.new(arena)
	var knight_unit := knight.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	knight.add_unit(still, null, BattleUnit.Team.ENEMY, Vector2(700.0, 400.0))
	knight_unit.health = int(knight_unit.max_health * 0.5)
	knight.tick()
	_check("a wounded Knight does not flee or leave slime", not knight_unit.flee_used and knight_unit.flee_remaining == 0.0 and _slime_count(knight) == 0)

	var trail := BattleSimulation.new(arena)
	var runner := trail.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(700.0, 400.0))
	trail.add_unit(still, null, BattleUnit.Team.ENEMY, Vector2(1000.0, 400.0))
	runner.health = 10
	var origin := runner.position
	_tick_for(trail, 1.0)
	var travelled := origin.distance_to(runner.position)
	var patches: Array[EnvironmentalEffect] = []
	for effect in trail.effects:
		if effect.type == EnvironmentalEffect.Type.SLIME:
			patches.append(effect)
	var spaced := patches.size() == int(travelled / BattleSimulation.SLIME_PATCH_INTERVAL)
	var left_behind := patches.size() > 1
	for effect in patches:
		if effect.position.x < runner.position.x - 0.5:
			left_behind = false
	_check(
		"slime is dropped by distance travelled and stays where it landed",
		spaced and left_behind and travelled > BattleSimulation.SLIME_PATCH_INTERVAL,
		"travelled %.2f patches %d" % [travelled, patches.size()]
	)
	var frozen := patches.size()
	var parked: Array[Vector2] = []
	for effect in patches:
		parked.append(effect.position)
	runner.move_speed = 0.0
	_tick_for(trail, 0.5)
	var unmoved := patches.size() == frozen
	for index in patches.size():
		if patches[index].position.distance_to(parked[index]) > 0.01:
			unmoved = false
	_check("a stationary Slimebug adds no patches and old ones stay put", unmoved)
	_tick_for(trail, BattleSimulation.SLIME_PATCH_SECONDS)
	var expired := true
	for effect in patches:
		if effect.active:
			expired = false
	_check("slime patches expire on their own", expired)

	var wall := BattleSimulation.new(arena)
	var pinned := wall.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(arena.position.x + 14.0, 400.0))
	wall.add_unit(still, null, BattleUnit.Team.ENEMY, pinned.position + Vector2(220.0, 0.0))
	pinned.health = 10
	var pinned_y := pinned.position.y
	_tick_for(wall, 0.5)
	_check(
		"a flee against the boundary stays inside and takes the open direction",
		pinned.position.x >= arena.position.x + pinned.radius - 0.01 and not is_equal_approx(pinned.position.y, pinned_y)
	)

	var grouped := BattleSimulation.new(arena)
	var member := grouped.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(500.0, 400.0))
	var dummy := grouped.add_unit(still, null, BattleUnit.Team.ENEMY, Vector2(820.0, 400.0))
	grouped.add_group(_formation(&"line"), Vector2.RIGHT, [member.id])
	member.health = 12
	var grouped_before := dummy.health
	_tick_for(grouped, 0.5)
	_check(
		"a Slimebug in a formation flees instead of holding its attack",
		member.flee_remaining > 0.0 and member.position.x < 500.0 and dummy.health == grouped_before
	)

	var dying := BattleSimulation.new(arena)
	var doomed := dying.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(640.0, 400.0))
	dying.add_unit(still, null, BattleUnit.Team.ENEMY, Vector2(960.0, 400.0))
	doomed.health = 12
	_tick_for(dying, 0.6)
	var dropped := _slime_count(dying)
	dying.inflict_damage(doomed, doomed.health)
	_tick_for(dying, 0.4)
	_check(
		"dying during the flee stops it without removing slime already dropped",
		not doomed.alive and doomed.flee_remaining == 0.0 and doomed.flee_panic_remaining == 0.0 and dropped > 0 and _slime_count(dying) == dropped
	)

	var chase := BattleSimulation.new(arena)
	var chaser := chase.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(640.0, 400.0))
	var quarry := chase.add_unit(still, null, BattleUnit.Team.ENEMY, Vector2(700.0, 400.0))
	chaser.health = 10
	_tick_for(chase, 0.45)
	var fled_x: float = chaser.position.x
	var trail_while_fleeing := _slime_count(chase) > 0 and fled_x < 640.0 and chaser.flee_remaining > 0.0 and chaser.facing.x < 0.0
	_tick_for(chase, BattleSimulation.SLIME_FLEE_SECONDS)
	var turned_x: float = chaser.position.x
	_tick_for(chase, 0.35)
	var step := chaser.position - Vector2(turned_x, chaser.position.y)
	_check(
		"after fleeing the Slimebug drops the old direction and chases again",
		trail_while_fleeing and is_equal_approx(chaser.flee_remaining, 0.0) and is_equal_approx(chaser.flee_panic_remaining, 0.0) and chaser.target_id == quarry.id and chaser.position.x > turned_x + 8.0 and chaser.facing.x > 0.0 and step.dot(chaser.facing) > 0.0 and quarry.health == quarry.max_health,
		"fled %.1f then %.1f facing %s" % [fled_x, chaser.position.x, str(chaser.facing)]
	)
	var closing_x: float = chaser.position.x
	_tick_for(chase, 6.0)
	_check(
		"the chase reaches the enemy and does not flee a second time",
		quarry.health < quarry.max_health and chaser.position.x > closing_x and chaser.flee_remaining == 0.0 and chaser.flee_used
	)
	chaser.health = 1
	chase.tick()
	_check("another wound in the same combat does not restart the flee", chaser.flee_remaining == 0.0 and chaser.flee_used and chaser.target_id == quarry.id)

	var empty := BattleSimulation.new(arena)
	var loner := empty.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(640.0, 400.0))
	var gone := empty.add_unit(still, null, BattleUnit.Team.ENEMY, Vector2(760.0, 400.0))
	var far := empty.add_unit(still, null, BattleUnit.Team.ENEMY, Vector2(640.0, 80.0))
	loner.health = 10
	_tick_for(empty, 0.3)
	var left_the_near_one := loner.position.x < 640.0 and loner.facing.x < 0.0
	empty.inflict_damage(gone, gone.health)
	_tick_for(empty, BattleSimulation.SLIME_FLEE_SECONDS)
	var recovered_at: Vector2 = loner.position
	var gap_before := recovered_at.distance_to(far.position)
	_tick_for(empty, 0.45)
	_check(
		"a dead threat is dropped and the Slimebug chases a living enemy",
		left_the_near_one and not gone.alive and is_equal_approx(loner.flee_remaining, 0.0) and is_equal_approx(loner.flee_panic_remaining, 0.0) and loner.target_id == far.id and loner.position.distance_to(far.position) < gap_before - 8.0 and loner.facing.y < 0.0 and loner.flee_used,
		"target %d facing %s" % [loner.target_id, str(loner.facing)]
	)

	var foot := _unit(&"footman")
	var slowed := BattleSimulation.new(arena)
	var enemy_on := slowed.add_unit(foot, _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 400.0))
	slowed.add_unit(still, null, BattleUnit.Team.FRIENDLY, Vector2(900.0, 400.0))
	slowed.add_slime_patch(enemy_on.position, BattleUnit.Team.FRIENDLY)
	var enemy_from := enemy_on.position
	slowed.tick()
	var enemy_step := enemy_on.position.distance_to(enemy_from)
	_check(
		"one enemy standing in slime is slowed",
		absf(enemy_step - enemy_on.move_speed * BattleSimulation.SLIME_SLOW_SCALE * BattleSimulation.TICK_SECONDS) < 0.02
	)

	var spared := BattleSimulation.new(arena)
	var friend_on := spared.add_unit(foot, _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	spared.add_unit(still, null, BattleUnit.Team.ENEMY, Vector2(900.0, 400.0))
	spared.add_slime_patch(friend_on.position, BattleUnit.Team.FRIENDLY)
	var friend_from := friend_on.position
	spared.tick()
	_check(
		"friendly soldiers are not slowed by their own slime",
		is_equal_approx(friend_on.position.distance_to(friend_from), friend_on.move_speed * BattleSimulation.TICK_SECONDS)
	)

	var split := BattleSimulation.new(arena)
	var touched := split.add_unit(foot, _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 360.0))
	var clear := split.add_unit(foot, _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 520.0))
	split.add_unit(still, null, BattleUnit.Team.FRIENDLY, Vector2(900.0, 440.0))
	split.add_slime_patch(touched.position, BattleUnit.Team.FRIENDLY)
	var touched_from := touched.position
	var clear_from := clear.position
	split.tick()
	_check(
		"slime slows the soldier inside it and not the rest of the side",
		absf(touched.position.distance_to(touched_from) - touched.move_speed * BattleSimulation.SLIME_SLOW_SCALE * BattleSimulation.TICK_SECONDS) < 0.02 and absf(clear.position.distance_to(clear_from) - clear.move_speed * BattleSimulation.TICK_SECONDS) < 0.02
	)

	var column := BattleSimulation.new(arena)
	var front := column.add_unit(foot, _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 380.0))
	var rear := column.add_unit(foot, _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 460.0))
	column.add_unit(still, null, BattleUnit.Team.FRIENDLY, Vector2(980.0, 420.0))
	column.add_group(_formation(&"line"), Vector2.RIGHT, [front.id, rear.id])
	column.add_slime_patch(front.position, BattleUnit.Team.FRIENDLY)
	var front_from := front.position
	var rear_from := rear.position
	column.tick()
	var front_step := front.position.distance_to(front_from)
	var rear_step := rear.position.distance_to(rear_from)
	_check(
		"one soldier in slime does not slow the rest of the formation",
		front_step < rear_step * 0.75 and rear_step > rear.move_speed * BattleSimulation.TICK_SECONDS * 0.8
	)

	var stacked := BattleSimulation.new(arena)
	var buried := stacked.add_unit(foot, _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 400.0))
	stacked.add_unit(still, null, BattleUnit.Team.FRIENDLY, Vector2(900.0, 400.0))
	stacked.add_slime_patch(buried.position, BattleUnit.Team.FRIENDLY)
	stacked.add_slime_patch(buried.position, BattleUnit.Team.FRIENDLY)
	var buried_from := buried.position
	stacked.tick()
	_check(
		"overlapping slime patches do not stack the slow",
		is_equal_approx(buried.position.distance_to(buried_from), enemy_step) and is_equal_approx(buried.slime_slow_remaining, BattleSimulation.SLIME_SLOW_LINGER)
	)

	var worn := BattleSimulation.new(arena)
	var leaver := worn.add_unit(foot, _strike(), BattleUnit.Team.ENEMY, Vector2(400.0, 400.0))
	worn.add_unit(still, null, BattleUnit.Team.FRIENDLY, Vector2(900.0, 400.0))
	worn.add_slime_patch(leaver.position, BattleUnit.Team.FRIENDLY)
	leaver.move_speed = 0.0
	worn.tick()
	_check("standing in slime refreshes the slow instead of stacking time", is_equal_approx(leaver.slime_slow_remaining, BattleSimulation.SLIME_SLOW_LINGER))
	leaver.position = Vector2(80.0, 80.0)
	_tick_for(worn, BattleSimulation.SLIME_SLOW_LINGER)
	leaver.move_speed = foot.move_speed
	var restored_from := leaver.position
	worn.tick()
	_check(
		"the slow expires and movement returns to the soldier's own speed",
		leaver.slime_slow_remaining == 0.0 and is_equal_approx(leaver.position.distance_to(restored_from), foot.move_speed * BattleSimulation.TICK_SECONDS)
	)


func _harmless() -> UnitData:
	var data: UnitData = _unit(&"footman").duplicate()
	data.move_speed = 0.0
	data.attack = 0
	data.attack_range = 0.0
	data.max_health = 500
	return data


func _slime_count(sim: BattleSimulation) -> int:
	var count := 0
	for effect in sim.effects:
		if effect.type == EnvironmentalEffect.Type.SLIME and effect.active:
			count += 1
	return count


func _test_battlefield_presentation() -> void:
	print("--- battlefield presentation ---")
	var settings := BattlefieldViewportSettings.new()
	settings.inset_left = 16.0
	settings.inset_top = 76.0
	settings.inset_right = 16.0
	settings.inset_bottom = 16.0
	settings.frame_margin = 12.0
	settings.min_zoom = 0.85
	settings.max_zoom = 2.0
	var widescreen := settings.available_rect(Vector2(1280.0, 720.0))
	_check("the available battlefield area sits below the top inset", widescreen.position == Vector2(16.0, 76.0) and is_equal_approx(widescreen.size.x, 1248.0) and is_equal_approx(widescreen.size.y, 628.0))
	var with_roster := settings.available_rect(Vector2(1280.0, 720.0), Vector4(210.0, 76.0, 16.0, 16.0))
	_check("a roster inset narrows the battlefield viewport", with_roster.position.x == 210.0 and with_roster.size.x < widescreen.size.x - 100.0)
	var content := Rect2(0.0, 0.0, 1000.0, 400.0)
	settings.frame_mode = BattlefieldViewportSettings.FrameMode.FIT_INSIDE
	var inside := settings.fit_zoom(content, widescreen)
	settings.frame_mode = BattlefieldViewportSettings.FrameMode.FILL
	var filled := settings.fit_zoom(content, widescreen)
	var room := widescreen.size
	_check("fit-inside keeps the whole field visible and fill uses the spare axis", inside <= room.x / content.size.x + 0.001 and inside <= room.y / content.size.y + 0.001 and filled + 0.001 >= room.y / content.size.y and filled > inside)

	var shaped := {
		"1280x720": Vector2i(1280, 720),
		"1680x720": Vector2i(1680, 720),
		"1280x960": Vector2i(1280, 960),
	}
	var previous_zoom := -1.0
	var zooms_differ := false
	for label: String in shaped:
		var size: Vector2i = shaped[label]
		var host := SubViewport.new()
		host.size = size
		host.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(host)
		var field = load("res://scenes/battle/battle_view.tscn").instantiate()
		host.add_child(field)
		await process_frame
		field.reset_view()
		var screen_size: Vector2 = field.presentation_screen_size()
		var available: Rect2 = field.available_viewport()
		var bounds: Rect2 = field.projected_arena_bounds()
		var view_settings: BattlefieldViewportSettings = field.viewport_settings
		var expected: float = view_settings.fit_zoom(bounds, available, false)
		var centre: Vector2 = field.screen_from_logical(BattleSetup.ARENA.get_center(), screen_size)
		var logical := Vector2(420.0, 360.0)
		var screen_point: Vector2 = field.screen_from_logical(logical, screen_size)
		var recovered: Vector2 = field.logical_from_screen(screen_point, screen_size)
		_check("%s frames the composition in the available viewport" % label, is_equal_approx(field.view_zoom(), expected) and centre.distance_to(available.get_center()) <= 2.0 and recovered.distance_to(logical) <= 0.05, "zoom %.3f centre %s available %s" % [field.view_zoom(), centre, available.get_center()])
		if previous_zoom > 0.0 and not is_equal_approx(previous_zoom, field.view_zoom()):
			zooms_differ = true
		previous_zoom = field.view_zoom()
		field.set_view_zoom(1.5)
		field.pan_view(Vector2(36.0, 0.0))
		var held_zoom: float = field.view_zoom()
		var held_custom: bool = field.has_custom_view()
		host.size = Vector2i(size.x + 80, size.y + 40)
		field.call("_update_layout")
		var after_screen: Vector2 = field.presentation_screen_size()
		var after_logical: Vector2 = field.logical_from_screen(field.screen_from_logical(logical, after_screen), after_screen)
		_check("%s keeps a player camera across a resize" % label, held_custom and is_equal_approx(field.view_zoom(), held_zoom) and field.has_custom_view() and after_logical.distance_to(logical) <= 0.05)
		field.free()
		host.free()
	_check("different aspect ratios choose different fit zoom", zooms_differ)

	var outskirts := BattlefieldEnvironments.get_environment(&"village_outskirts")
	var missing := BattlefieldEnvironments.get_environment(&"no_such_environment")
	var obstacle_ids: Array[StringName] = outskirts.obstacle_ids() if outskirts != null else []
	var scenery_ids: Array[StringName] = outskirts.scenery_ids() if outskirts != null else []
	var separated := outskirts != null and outskirts.obstacles.size() > 0 and outskirts.scenery.size() > 0 and missing == null
	for piece_id in scenery_ids:
		if obstacle_ids.has(piece_id):
			separated = false
	for obstacle in outskirts.resolved_obstacles():
		for piece in outskirts.resolved_scenery():
			var footprint := Rect2(piece.foot - piece.footprint * 0.5, piece.footprint)
			if footprint == obstacle.area:
				separated = false
	_check("village outskirts loads as an environment with obstacles kept off the scenery", separated and outskirts.id == &"village_outskirts" and outskirts.terrain_id == &"dry" and scenery_ids.has(&"cottage_mid") and obstacle_ids.has(&"north_wall"))

	var sample: SceneryPiece = outskirts.resolved_scenery()[0]
	var projected := BattlefieldProjection.new()
	var scenery := SceneryView.new()
	root.add_child(scenery)
	scenery.setup(sample, projected)
	var stood: bool = scenery.position.distance_to(projected.project(sample.foot)) <= 0.01
	var upright: Rect2 = scenery.body_rect()
	_check("scenery stands on its projected foot and the body rises without a ground shear", stood and is_equal_approx(upright.position.y, -sample.body_height) and upright.end.y == 0.0 and upright.size.x > 0.0)
	scenery.free()

	var shown = load("res://scenes/battle/battle_view.tscn").instantiate()
	root.add_child(shown)
	await process_frame
	shown.begin_trial(&"village_outskirts")
	shown._start_delay_remaining = 100.0
	await process_frame
	var village_sim: BattleSimulation = shown.get_simulation()
	var twin := BattleSetup.create_first_battle(_content)
	var scenery_count := 0
	var feet_match := true
	var lower_y := -INF
	var upper_y := INF
	for child in shown.get_node("%Units").get_children():
		if child is SceneryView:
			scenery_count += 1
			var view := child as SceneryView
			if view.position.distance_to(shown.projection.project(view.piece.foot)) > 0.01:
				feet_match = false
			lower_y = maxf(lower_y, view.position.y)
			upper_y = minf(upper_y, view.position.y)
	for _step in 90:
		village_sim.tick()
		twin.tick()
	var same_fight := village_sim.units.size() == twin.units.size() and village_sim.units.size() > 0
	for index in village_sim.units.size():
		var left: BattleUnit = village_sim.units[index]
		var right: BattleUnit = twin.units[index]
		if left.position.distance_to(right.position) > 0.001 or left.health != right.health:
			same_fight = false
	var units_sorted: bool = shown.get_node("%Units").y_sort_enabled
	_check("village scenery is projected onto the ground and does not change the fight", scenery_count == outskirts.resolved_scenery().size() and feet_match and lower_y > upper_y and units_sorted and same_fight and shown.current_environment().obstacles.size() == outskirts.obstacles.size())
	shown.begin_trial(&"formation_hazard")
	await process_frame
	var formation_sim: BattleSimulation = shown.get_simulation()
	var formation_scenery := 0
	for child in shown.get_node("%Units").get_children():
		if child is SceneryView:
			formation_scenery += 1
	_check("the formation hazard trial stays free of the village blockout", shown.current_environment() != null and shown.current_environment().id == &"plain_ground" and shown.current_environment().scenery.is_empty() and formation_scenery == 0 and formation_sim.effects.size() > 0 and formation_sim.units.size() > 8)
	shown.free()

	var menu = load("res://scenes/main_menu/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	_check("the main menu can open the village outskirts blockout", menu.get_node("%VillageOutskirtsButton").text == "Dev: Village Outskirts")
	menu.free()


func _scenery_clears_gameplay(environment: BattlefieldEnvironment) -> bool:
	var arena := environment.resolved_arena()
	var meeting_origin := BattlefieldLayout.resolve_point(arena, Vector2(0.33, 0.28))
	var meeting_end := BattlefieldLayout.resolve_point(arena, Vector2(0.67, 0.72))
	var meeting := Rect2(meeting_origin, meeting_end - meeting_origin)
	var lane_start := BattlefieldLayout.resolve_point(arena, Vector2(0.08, 0.5))
	var lane_end := BattlefieldLayout.resolve_point(arena, Vector2(0.92, 0.5))
	var lane := Rect2(lane_start.x, lane_start.y - 36.0, lane_end.x - lane_start.x, 72.0)
	var objectives: Array[Vector2] = [Vector2(200.0, 385.0), Vector2(1100.0, 385.0)]
	for piece in environment.resolved_scenery():
		var rect := Rect2(piece.foot - piece.footprint * 0.5, piece.footprint)
		if rect.intersects(meeting) or rect.intersects(lane):
			return false
		for point in objectives:
			if rect.grow(36.0).has_point(point):
				return false
	return true


func _test_environment_presentation() -> void:
	print("--- environment presentation ---")
	_check(
		"presentation layers stay in paint order",
		EnvironmentPresentation.LAYER_ORDER == [&"background", &"ground", &"terrain", &"scenery", &"entities", &"atmosphere"]
	)
	var plain := BattlefieldEnvironments.plain_ground().resolved_presentation(4, &"camp")
	_check(
		"missing optional layers stay empty",
		not plain.has_background() and not plain.has_atmosphere() and plain.scenery.is_empty() and plain.road_rects.is_empty() and plain.ground_texture == null
	)
	var village := BattlefieldEnvironments.get_environment(&"village_outskirts").resolved_presentation(4, &"north_road")
	var forest := BattlefieldEnvironments.get_environment(&"forest_clearing").resolved_presentation(4, &"north_road")
	var fortress := BattlefieldEnvironments.get_environment(&"ruined_fortress").resolved_presentation(4, &"north_road")
	_check(
		"all three environments resolve a presentation",
		village.scenery.size() > 0 and village.road_rects.size() == 2 and forest.scenery.size() > 0 and forest.road_rects.size() == 1 and fortress.scenery.size() > 0 and fortress.road_rects.is_empty() and village.ground_rect.size.x > 0.0 and not village.has_background() and not forest.has_atmosphere()
	)
	var placed: bool = village.scenery.size() == BattlefieldEnvironments.get_environment(&"village_outskirts").resolved_scenery().size()
	for index in village.scenery.size():
		var authored: SceneryPiece = BattlefieldEnvironments.get_environment(&"village_outskirts").resolved_scenery()[index]
		if village.scenery[index].foot.distance_to(authored.foot) > 0.001 or village.scenery[index].selected_texture != null:
			placed = false
	_check("untextured scenery keeps its foot and the primitive", placed)

	var session := GameSession.new(41)
	var rng_state := session.rng.state
	var cottage_index := EnvironmentPresentation.variant_index(session.run_seed, &"mill", &"cottage_west", 4)
	var base_index := EnvironmentPresentation.variant_index(41, &"mill", &"cottage_west", 9)
	_check(
		"variant choice does not advance the simulation RNG",
		session.rng.state == rng_state and cottage_index == EnvironmentPresentation.variant_index(41, &"mill", &"cottage_west", 4) and cottage_index >= 0 and cottage_index < 4
	)
	var identity_changes := false
	for number in 16:
		if EnvironmentPresentation.variant_index(41, StringName("fight_%d" % number), &"cottage_west", 9) != base_index:
			identity_changes = true
	var piece_changes := false
	for number in 16:
		if EnvironmentPresentation.variant_index(41, &"mill", StringName("piece_%d" % number), 9) != base_index:
			piece_changes = true
	var seed_changes := false
	for number in 16:
		if EnvironmentPresentation.variant_index(100 + number, &"mill", &"cottage_west", 9) != base_index:
			seed_changes = true
	_check("seed, encounter and piece id each change the variant", identity_changes and piece_changes and seed_changes)

	var textures: Array[Texture2D] = [GradientTexture2D.new(), GradientTexture2D.new(), GradientTexture2D.new()]
	var fence := SceneryPiece.new()
	fence.piece_id = &"fence_north"
	fence.kind = SceneryPiece.Kind.FENCE
	fence.anchor = Vector2(0.28, 0.16)
	fence.spacing = Vector2(0.44, 0.0)
	fence.repeat_count = 2
	fence.footprint = Vector2(130.0, 16.0)
	fence.body_height = 22.0
	fence.texture_variants = textures
	var authored_env := BattlefieldEnvironment.new()
	authored_env.scenery = [fence]
	var first := authored_env.resolved_presentation(41, &"mill")
	var second := authored_env.resolved_presentation(41, &"mill")
	var stable := first.scenery.size() == 2 and first.scenery[0].piece_id == &"fence_north_0"
	stable = stable and first.scenery[0].selected_texture == textures[EnvironmentPresentation.variant_index(41, &"mill", &"fence_north_0", 3)]
	stable = stable and first.scenery[1].selected_texture == textures[EnvironmentPresentation.variant_index(41, &"mill", &"fence_north_1", 3)]
	stable = stable and first.scenery[0].selected_texture == second.scenery[0].selected_texture and first.scenery[1].selected_texture == second.scenery[1].selected_texture
	stable = stable and first.scenery[0].foot.distance_to(authored_env.resolved_scenery()[0].foot) <= 0.001
	_check("the same encounter and seed keep the same scenery variants", stable)

	var session_rng := GameSession.new(41)
	var rng_before := session_rng.rng.state
	var varied := SceneryPiece.new()
	varied.piece_id = &"tree_lane"
	varied.anchor = Vector2(0.4, 0.5)
	varied.repeat_count = 2
	varied.spacing = Vector2(0.2, 0.0)
	varied.position_variation = Vector2(12.0, 6.0)
	varied.rotation_variation = 8.0
	varied.scale_variation = 0.1
	var varied_env := BattlefieldEnvironment.new()
	varied_env.scenery = [varied]
	var varied_a := varied_env.resolved_presentation(41, &"mill")
	var varied_b := varied_env.resolved_presentation(41, &"mill")
	var varied_other := varied_env.resolved_presentation(41, &"ford")
	var baseline := varied_env.resolved_scenery()
	var plain_piece := SceneryPiece.new()
	plain_piece.piece_id = &"rock_north_west"
	plain_piece.anchor = Vector2(0.1, 0.2)
	var plain_env := BattlefieldEnvironment.new()
	plain_env.scenery = [plain_piece]
	var plain_resolved := plain_env.resolved_presentation(41, &"mill").scenery[0]
	var authored_foot := BattlefieldLayout.resolve_point(plain_env.resolved_arena(), plain_piece.anchor)
	_check(
		"default scenery variation keeps the authored placement",
		plain_resolved.foot.is_equal_approx(authored_foot) and is_zero_approx(plain_resolved.rotation_degrees) and is_equal_approx(plain_resolved.visual_scale, 1.0)
	)
	_check(
		"the same seed and encounter repeat the scenery variation",
		varied_a.scenery.size() == 2 and varied_a.scenery[0].foot.is_equal_approx(varied_b.scenery[0].foot) and is_equal_approx(varied_a.scenery[0].rotation_degrees, varied_b.scenery[0].rotation_degrees) and is_equal_approx(varied_a.scenery[0].visual_scale, varied_b.scenery[0].visual_scale) and varied_a.scenery[0].foot.distance_to(baseline[0].foot) > 0.1
	)
	var repeat_shift: Vector2 = (varied_a.scenery[0].foot - baseline[0].foot) - (varied_a.scenery[1].foot - baseline[1].foot)
	_check(
		"repeated scenery and different encounters vary independently",
		repeat_shift.length() > 0.1 and varied_a.scenery[0].foot.distance_to(varied_other.scenery[0].foot) > 0.1 and varied_a.scenery[1].foot.distance_to(baseline[1].foot) > 0.1
	)
	var puddle := SurfaceConditionSpec.new()
	puddle.kind = SurfaceCondition.Kind.PUDDLE
	puddle.anchor = Vector2(0.5, 0.6)
	puddle.area_size = Vector2(40.0, 24.0)
	puddle.position_variation = Vector2(10.0, 4.0)
	var surface_arena := BattlefieldLayout.resolve_arena(Vector2.ONE)
	var wet_a := SurfaceCondition.resolve(surface_arena, [puddle], 41, &"mill")
	var wet_b := SurfaceCondition.resolve(surface_arena, [puddle], 41, &"mill")
	var wet_other := SurfaceCondition.resolve(surface_arena, [puddle], 41, &"ford")
	puddle.position_variation = Vector2.ZERO
	var wet_fixed := SurfaceCondition.resolve(surface_arena, [puddle], 9, &"other")
	var fixed_centre := BattlefieldLayout.resolve_point(surface_arena, puddle.anchor)
	_check(
		"surface patches resolve deterministically and can differ by encounter",
		wet_a.size() == 1 and wet_a[0].area.position.is_equal_approx(wet_b[0].area.position) and wet_a[0].kind == SurfaceCondition.Kind.PUDDLE and wet_a[0].covers(wet_a[0].area.get_center()) and wet_a[0].area.position.distance_to(wet_other[0].area.position) > 0.1 and wet_fixed[0].area.get_center().is_equal_approx(fixed_centre)
	)
	var rain := WeatherOption.new()
	rain.kind = WeatherState.Kind.RAIN
	rain.intensity = 0.6
	var fog := WeatherOption.new()
	fog.kind = WeatherState.Kind.FOG
	var weather_a := WeatherState.resolve(41, &"mill", [rain, fog])
	var weather_b := WeatherState.resolve(41, &"mill", [rain, fog])
	var weather_clear := WeatherState.resolve(41, &"mill", [])
	var weather_differs := false
	for number in 16:
		var other_weather := WeatherState.resolve(41, StringName("fight_%d" % number), [rain, fog])
		if other_weather.kind != weather_a.kind:
			weather_differs = true
	_check(
		"weather resolves deterministically and stays clear without options",
		weather_a.kind == weather_b.kind and is_equal_approx(weather_a.intensity, weather_b.intensity) and weather_clear.kind == WeatherState.Kind.CLEAR and weather_differs and session_rng.rng.state == rng_before
	)
	_check(
		"an unconfigured environment adds no surface or weather visuals",
		village.surface_conditions.is_empty() and village.weather.kind == WeatherState.Kind.CLEAR
	)

	var sheared := BattlefieldProjection.new()
	var patch := Rect2(20.0, 40.0, 80.0, 30.0)
	var corners := PackedVector2Array([
		sheared.project(patch.position),
		sheared.project(Vector2(patch.end.x, patch.position.y)),
		sheared.project(patch.end),
		sheared.project(Vector2(patch.position.x, patch.end.y)),
	])
	_check(
		"a ground texture uses the projected footprint",
		corners[0] == sheared.project(patch.position) and not is_equal_approx(corners[0].x, patch.position.x)
	)

	var host := SubViewport.new()
	host.size = Vector2i(1280, 720)
	host.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(host)
	var field = load("res://scenes/battle/battle_view.tscn").instantiate()
	host.add_child(field)
	await process_frame
	var piece := SceneryPiece.new()
	piece.piece_id = &"cottage_west"
	piece.kind = SceneryPiece.Kind.COTTAGE
	piece.anchor = Vector2(0.2, 0.2)
	piece.footprint = Vector2(96.0, 52.0)
	piece.body_height = 74.0
	piece.texture = textures[0]
	var shown := BattlefieldEnvironment.new()
	shown.atmosphere_color = Color(0.7, 0.75, 0.8, 0.15)
	shown.scenery = [piece]
	field.set_environment(shown)
	var units: Node2D = field.get_node("Stage/Units")
	var scenery_view: Node = units.get_child(0)
	var atmosphere: Node = field.get_node_or_null("Stage/Atmosphere")
	var hazards: Node = field.get_node("Stage/Hazards")
	var view := scenery_view as SceneryView
	var expected_foot := BattlefieldLayout.resolve_point(shown.resolved_arena(), piece.anchor)
	_check(
		"scenery stays y-sorted with soldiers and weather stays above the field",
		units.y_sort_enabled and view != null and view.z_index == UnitView.Z_ALIVE and view.piece.selected_texture == textures[0] and view.position.is_equal_approx(field.projection.project(expected_foot)) and is_equal_approx(view.body_rect().size.x, piece.footprint.x) and atmosphere is Node2D and not atmosphere is Control and atmosphere.z_index > hazards.z_index
	)
	field.set_environment(BattlefieldEnvironments.plain_ground())
	_check("a clear atmosphere is not given a node", field.get_node_or_null("Stage/Atmosphere") == null)
	field.free()
	host.free()


func _test_battlefield_layout() -> void:
	print("--- battlefield layout ---")
	var baseline := BattlefieldLayout.resolve_arena(Vector2.ONE)
	_check("the baseline arena is 1440 by 780 at the old centre", baseline == BattleSetup.ARENA and baseline.get_center() == Vector2(640.0, 385.0))
	var wide := BattlefieldLayout.resolve_arena(Vector2(1.15, 1.0))
	var tall := BattlefieldLayout.resolve_arena(Vector2(0.9, 1.1))
	_check(
		"width and height scale independently",
		is_equal_approx(wide.size.x, 1440.0 * 1.15) and is_equal_approx(wide.size.y, 780.0) and is_equal_approx(tall.size.x, 1440.0 * 0.9) and is_equal_approx(tall.size.y, 780.0 * 1.1) and wide.get_center() == baseline.get_center() and tall.get_center() == baseline.get_center()
	)
	var clamped := BattlefieldLayout.resolve_arena(Vector2(0.5, 0.2))
	_check("a scale below the authored points stays on the floor", is_equal_approx(clamped.size.x, 1440.0 * BattlefieldLayout.MIN_SCALE) and is_equal_approx(clamped.size.y, 780.0 * BattlefieldLayout.MIN_SCALE))

	var village := BattlefieldEnvironments.get_environment(&"village_outskirts")
	var forest := BattlefieldEnvironments.get_environment(&"forest_clearing")
	var fortress := BattlefieldEnvironments.get_environment(&"ruined_fortress")
	var village_arena := village.resolved_arena()
	var pad := BattlefieldLayout.resolve_padding(village_arena, village.ground_padding)
	var village_ground := village.resolved_ground()
	_check(
		"village ground padding is a fraction of each arena axis",
		is_equal_approx(pad.x, village_arena.size.x * 0.18) and is_equal_approx(pad.y, village_arena.size.y * 0.14) and is_equal_approx(village_ground.position.x, village_arena.position.x - pad.x) and is_equal_approx(village_ground.end.y, village_arena.end.y + pad.y)
	)
	var margin := village.resolved_margin()
	_check("village composition margin is independent of the ground", is_equal_approx(margin.x, village_arena.size.x * 0.015) and is_equal_approx(margin.y, village_arena.size.y * 0.02) and margin.x < pad.x and margin.y < pad.y)
	var plain := BattlefieldEnvironments.plain_ground()
	_check(
		"plain ground keeps its own padding and margin",
		is_equal_approx(plain.ground_padding.x, 0.29) and is_equal_approx(plain.ground_padding.y, 0.28) and is_equal_approx(plain.composition_margin.x, 0.035) and is_equal_approx(plain.composition_margin.y, 0.06) and plain.scenery.is_empty()
	)

	var cottages := 0
	var cottage_outside := false
	var anchors := {}
	for piece in village.resolved_scenery():
		anchors[String(piece.piece_id)] = piece.anchor
		if String(piece.piece_id).begins_with("cottage"):
			cottages += 1
			if piece.foot.y < village_arena.position.y:
				cottage_outside = true
	_check(
		"village scenery uses the approved normalized anchors",
		cottages == 3 and cottage_outside and anchors["cottage_west"] == Vector2(0.14, 0.10) and anchors["cottage_mid"] == Vector2(0.50, -0.03) and anchors["cottage_east"] == Vector2(0.86, 0.12) and anchors["tree_south"] == Vector2(0.40, 1.04) and anchors["tree_lane"] == Vector2(0.08, 0.78) and anchors["ruin_south"] == Vector2(0.70, 0.88)
	)
	var anchor := BattlefieldLayout.resolve_point(baseline, Vector2(0.2, 1.2))
	var jitter_a := BattlefieldLayout.resolve_point(baseline, Vector2(0.2, 1.2), Vector2.ZERO, Vector2(0.02, 0.01), BattlefieldLayout.seed_for(&"jittered", 0))
	var jitter_b := BattlefieldLayout.resolve_point(baseline, Vector2(0.2, 1.2), Vector2.ZERO, Vector2(0.02, 0.01), BattlefieldLayout.seed_for(&"jittered", 0))
	_check("coordinates outside the arena resolve past its edge", anchor.y > baseline.end.y and anchor.x > baseline.position.x and jitter_a.distance_to(anchor) > 0.1 and jitter_a.distance_to(jitter_b) <= 0.001)

	var fences: Array[Vector2] = []
	for piece in village.resolved_scenery():
		if String(piece.piece_id).begins_with("fence_north"):
			fences.append(piece.foot)
	_check("repeated scenery keeps its fractional spacing", fences.size() == 2 and is_equal_approx(fences[1].x - fences[0].x, village_arena.size.x * 0.44) and is_equal_approx(fences[0].y, fences[1].y))
	var first := village.resolved_scenery()
	var second := village.resolved_scenery()
	var stable := first.size() == second.size()
	for index in first.size():
		if first[index].foot.distance_to(second[index].foot) > 0.001:
			stable = false
	_check("layout resolution is deterministic", stable and first.size() > village.scenery.size())

	var roads := village.resolved_roads()
	var road := village.resolved_road()
	var spur: Rect2 = roads[1]
	var wall: Rect2 = village.resolved_obstacles()[0].area
	_check(
		"the village has a centre road and a west spur",
		roads.size() == 2 and road == roads[0] and road.has_point(village_arena.get_center()) and is_equal_approx(road.size.x, village_arena.size.x) and is_equal_approx(road.size.y, village_arena.size.y * 0.07) and is_equal_approx(spur.size.x, village_arena.size.x * 0.025) and is_equal_approx(spur.size.y, village_arena.size.y * 0.36) and spur.get_center().is_equal_approx(BattlefieldLayout.resolve_point(village_arena, Vector2(0.14, 0.28)))
	)
	_check("the north wall sits outside the arena", wall.end.y < village_arena.position.y and wall.size == Vector2(150.0, 24.0) and village.resolved_obstacles()[0].anchor == Vector2(0.5, -0.03))
	_check("village scenery footprints stay off the meeting ground and the objectives", _scenery_clears_gameplay(village))
	_check("forest and fortress scenery stay off the meeting ground and the objectives", _scenery_clears_gameplay(forest) and _scenery_clears_gameplay(fortress))

	var forest_trees := 0
	var forest_inside := 0
	var forest_outside := 0
	var forest_cottage := false
	var forest_arena := forest.resolved_arena()
	for piece in forest.resolved_scenery():
		if piece.kind == SceneryPiece.Kind.TREE:
			forest_trees += 1
			if forest_arena.has_point(piece.foot):
				forest_inside += 1
			else:
				forest_outside += 1
		if piece.kind == SceneryPiece.Kind.COTTAGE:
			forest_cottage = true
	var forest_margin := forest.resolved_margin()
	_check(
		"the forest is a wider clearing with four corner trees",
		forest_arena.size.x > baseline.size.x and is_equal_approx(forest_arena.size.y, baseline.size.y) and is_equal_approx(forest.ground_padding.x, 0.42) and is_equal_approx(forest.ground_padding.y, 0.36) and is_equal_approx(forest_margin.x, forest_arena.size.x * 0.03) and is_equal_approx(forest_margin.y, forest_arena.size.y * 0.035) and forest_inside == 4 and forest_outside >= 8 and forest_trees == forest_inside + forest_outside and not forest_cottage and forest.resolved_roads().size() == 1 and forest.resolved_road().size.y < road.size.y
	)

	var gate_open := true
	var towers := 0
	var on_perimeter := true
	var fortress_arena := fortress.resolved_arena()
	var fortress_margin := fortress.resolved_margin()
	for piece in fortress.resolved_scenery():
		if piece.zone == &"towers":
			towers += 1
		if piece.zone == &"north_gate" and absf(piece.foot.x - fortress_arena.get_center().x) < piece.footprint.x * 0.5:
			gate_open = false
		var nx := (piece.foot.x - fortress_arena.position.x) / fortress_arena.size.x
		var ny := (piece.foot.y - fortress_arena.position.y) / fortress_arena.size.y
		if minf(nx, 1.0 - nx) > 0.06 and minf(ny, 1.0 - ny) > 0.06:
			on_perimeter = false
	_check(
		"the fortress courtyard is narrower and taller, with a northern gate",
		fortress_arena.size.x < baseline.size.x and fortress_arena.size.y > baseline.size.y and is_equal_approx(fortress.ground_padding.x, 0.12) and is_equal_approx(fortress.ground_padding.y, 0.08) and is_equal_approx(fortress_margin.x, fortress_arena.size.x * 0.025) and is_equal_approx(fortress_margin.y, fortress_arena.size.y * 0.025) and fortress.resolved_roads().is_empty() and towers == 4 and gate_open and on_perimeter
	)

	var relic := Vector2(1100.0, 385.0)
	var watched := Vector2(200.0, 385.0)
	_check(
		"authored objectives stay inside every approved arena",
		village_arena.has_point(relic) and village_arena.has_point(watched) and forest_arena.has_point(relic) and forest_arena.has_point(watched) and fortress_arena.has_point(relic) and fortress_arena.has_point(watched)
	)
	var forest_edge := BattleSetup.reinforcement_positions(5, forest_arena)
	var forest_min := forest_edge[0].x
	for point in forest_edge:
		forest_min = minf(forest_min, point.x)
	var inside := Vector2(forest_arena.position.x + 30.0, forest_arena.get_center().y)
	var outside_point := Vector2(forest_arena.position.x, forest_arena.get_center().y)
	_check("deployment and reinforcements follow the resolved arena", is_equal_approx(forest_min, forest_arena.position.x + BattleUnit.DEFAULT_RADIUS) and BattleSetup.in_friendly_half(inside, forest_arena) and not BattleSetup.in_friendly_half(outside_point, forest_arena))

	for layout_size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		var host := SubViewport.new()
		host.size = layout_size
		host.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(host)
		var field = load("res://scenes/battle/battle_view.tscn").instantiate()
		host.add_child(field)
		await process_frame
		field.reset_view()
		var fitted: float = field.view_zoom()
		field.set_view_zoom(fitted * 0.5)
		var held_floor: bool = is_equal_approx(field.view_zoom(), fitted)
		var stepped: float = fitted * field.viewport_settings.zoom_step
		field.set_view_zoom(stepped)
		var stepped_up: bool = is_equal_approx(field.view_zoom(), stepped) and field.view_zoom() > fitted + 0.01 and not is_equal_approx(field.view_zoom(), 0.85)
		field.set_view_zoom(9.0)
		var capped: bool = is_equal_approx(field.view_zoom(), field.viewport_settings.max_zoom)
		field.reset_view()
		var screen: Vector2 = field.presentation_screen_size()
		var available: Rect2 = field.available_viewport()
		_check(
			"%dx%d zoom starts at the fit and steps without a snap" % [layout_size.x, layout_size.y],
			held_floor and stepped_up and capped and not field.has_custom_view() and is_equal_approx(field.view_zoom(), fitted) and _arena_inside(field, screen, available),
			"fit %.3f step %.3f" % [fitted, stepped]
		)
		field.set_environment(forest)
		field.reset_view()
		_check("%dx%d forest frame keeps its arena inside" % [layout_size.x, layout_size.y], field.battle_arena() == forest_arena and _arena_inside(field, field.presentation_screen_size(), field.available_viewport()) and _ground_covers_window(field, field.presentation_screen_size()))
		field.set_environment(fortress)
		field.reset_view()
		_check("%dx%d fortress frame keeps its courtyard inside" % [layout_size.x, layout_size.y], field.battle_arena() == fortress_arena and _arena_inside(field, field.presentation_screen_size(), field.available_viewport()))
		field.free()
		host.free()


func _test_battlefield_framing() -> void:
	print("--- battlefield framing ---")
	var loaded: BattlefieldViewportSettings = load("res://resources/presentation/default_battlefield_viewport.tres")
	_check("the default frame shows the whole projected arena", loaded.frame_mode == BattlefieldViewportSettings.FrameMode.FIT_INSIDE)
	var radius := BattleUnit.DEFAULT_RADIUS
	var arena := BattleSetup.ARENA
	var playable := Rect2(arena.position + Vector2(radius, radius), arena.size - Vector2(radius, radius) * 2.0)
	var corners: Array[Vector2] = [
		playable.position,
		Vector2(playable.end.x, playable.position.y),
		playable.end,
		Vector2(playable.position.x, playable.end.y),
	]
	var edges: Array[Vector2] = [
		Vector2(playable.position.x, playable.get_center().y),
		Vector2(playable.end.x, playable.get_center().y),
		Vector2(playable.get_center().x, playable.position.y),
		Vector2(playable.get_center().x, playable.end.y),
	]
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		var host := SubViewport.new()
		host.size = size
		host.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(host)
		var field = load("res://scenes/battle/battle_view.tscn").instantiate()
		host.add_child(field)
		await process_frame
		field.reset_view()
		var screen: Vector2 = field.presentation_screen_size()
		var view_rect := Rect2(Vector2.ZERO, screen)
		var corner_detail := _offscreen_bodies(field, screen, corners, radius)
		var edge_detail := _offscreen_bodies(field, screen, edges, radius)
		_check("%dx%d shows every corner of the playable arena" % [size.x, size.y], corner_detail == "" and screen.distance_to(Vector2(size)) <= 1.0, corner_detail)
		_check("%dx%d keeps a soldier on screen at every arena edge" % [size.x, size.y], edge_detail == "" and view_rect.size.x > 0.0, edge_detail)
		var fitted_zoom: float = field.view_zoom()
		var available: Rect2 = field.available_viewport()
		var covered := _ground_covers_window(field, screen)
		var margin_inside := _arena_inside(field, screen, available)
		_check("%dx%d ground covers the window and keeps the arena inside" % [size.x, size.y], covered and margin_inside and fitted_zoom > 0.2, "zoom %.3f" % fitted_zoom)
		var fitted_camera: Vector2 = field.camera_position()
		var closer: float = minf(fitted_zoom * 1.15, field.viewport_settings.max_zoom)
		field.set_view_zoom(closer)
		field.pan_view(Vector2(48.0, -20.0))
		var moved: bool = field.has_custom_view() and field.view_zoom() > fitted_zoom + 0.01 and field.camera_position().distance_to(fitted_camera) > 1.0
		_check("%dx%d zoom and pan still move the camera" % [size.x, size.y], moved, "zoom %.3f -> %.3f camera %s -> %s" % [fitted_zoom, field.view_zoom(), fitted_camera, field.camera_position()])
		field.reset_view()
		var restored_corners := _offscreen_bodies(field, field.presentation_screen_size(), corners, radius)
		_check("%dx%d reset restores the full arena" % [size.x, size.y], not field.has_custom_view() and is_equal_approx(field.view_zoom(), fitted_zoom) and field.camera_position().distance_to(fitted_camera) <= 0.5 and restored_corners == "", restored_corners)
		field.free()
		host.free()


func _test_environment_composition() -> void:
	print("--- environment composition ---")
	var settings := BattlefieldViewportSettings.new()
	var resting := BattlefieldProjection.new()
	var arena := BattleSetup.ARENA
	var plain := BattlefieldEnvironments.plain_ground()
	var screen_1280 := settings.available_rect(Vector2(1280.0, 720.0))
	var screen_1920 := settings.available_rect(Vector2(1920.0, 1080.0))
	var wide := settings.available_rect(Vector2(2100.0, 900.0))
	var plain_frame := settings.composed_frame(plain.resolved_arena(), plain.resolved_margin(), plain.resolved_ground(), resting, screen_1280)
	var arena_visual := BattlefieldViewportSettings.projected_bounds(arena, resting)
	var plain_ground_visual := BattlefieldViewportSettings.projected_bounds(plain.resolved_ground(), resting)
	var plain_aspect := plain_frame.size.x / plain_frame.size.y
	var target_aspect := screen_1280.size.x / screen_1280.size.y
	_check(
		"plain ground composition contains the arena and matches the viewport",
		plain.id == &"plain_ground" and plain.scenery.is_empty() and plain.composition_margin.x > 0.0 and _rect_contains(plain_frame, arena_visual) and _rect_contains(plain_ground_visual, plain_frame) and absf(plain_aspect - target_aspect) < 0.02,
		"aspect %.3f target %.3f" % [plain_aspect, target_aspect]
	)
	var outskirts := BattlefieldEnvironments.get_environment(&"village_outskirts")
	var village_frame := settings.composed_frame(outskirts.resolved_arena(), outskirts.resolved_margin(), outskirts.resolved_ground(), resting, screen_1920)
	var village_ground := BattlefieldViewportSettings.projected_bounds(outskirts.resolved_ground(), resting)
	var cottages := true
	for piece in outskirts.resolved_scenery():
		if piece.piece_id.begins_with("cottage") and not village_frame.has_point(resting.project(piece.foot)):
			cottages = false
	_check(
		"village outskirts composition keeps the arena and the northern cottages",
		outskirts.composition_margin.y > 0.0 and _rect_contains(village_frame, arena_visual) and _rect_contains(village_ground, village_frame) and cottages,
		"margin %s" % outskirts.composition_margin
	)
	var tight := arena.grow(8.0)
	var limited := settings.composed_frame(arena, Vector2(400.0, 400.0), tight, resting, wide)
	var tight_visual := BattlefieldViewportSettings.projected_bounds(tight, resting)
	_check("composition stops at the environment ground", _rect_contains(limited, arena_visual) and _rect_contains(tight_visual.grow(1.0), limited))
	var round_trip: Vector2 = resting.unproject(resting.project(Vector2(480.0, 360.0)))
	_check("projection and pointer conversion are unchanged", is_equal_approx(resting.y_scale, 0.96) and is_equal_approx(resting.shear, 0.08) and round_trip.distance_to(Vector2(480.0, 360.0)) <= 0.01 and BattleSetup.ARENA == arena)

	for size in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2100, 900)]:
		var host := SubViewport.new()
		host.size = size
		host.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(host)
		var field = load("res://scenes/battle/battle_view.tscn").instantiate()
		host.add_child(field)
		await process_frame
		field.reset_view()
		var screen: Vector2 = field.presentation_screen_size()
		var available: Rect2 = field.available_viewport()
		var protected: Rect2 = field.projected_arena_bounds()
		var fitted: float = field.viewport_settings.fit_zoom(protected, available, false)
		var arena_inside := _arena_inside(field, screen, available)
		_check(
			"%dx%d keeps the arena inside and covers the window" % [size.x, size.y],
			field.current_environment().id == &"plain_ground" and is_equal_approx(field.view_zoom(), fitted) and arena_inside and _ground_covers_window(field, screen),
			"zoom %.3f" % field.view_zoom()
		)
		var home: Vector2 = field.camera_position()
		field.pan_view(Vector2(4000.0, -3000.0))
		var panned_inside := _arena_inside(field, screen, available)
		var ground: Rect2 = field.projected_ground_bounds()
		_check("%dx%d pan stays on the ground and keeps the arena visible" % [size.x, size.y], panned_inside and ground.grow(1.0).has_point(field.camera_position()) and field.camera_position().distance_to(home + Vector2(4000.0, -3000.0)) > 100.0)
		field.reset_view()
		_check("%dx%d reset restores the composition" % [size.x, size.y], not field.has_custom_view() and field.camera_position().distance_to(home) <= 0.5 and is_equal_approx(field.view_zoom(), fitted))
		var before_zoom: float = field.view_zoom()
		host.size = Vector2i(size.x + 240, size.y + 180)
		field.call("_update_layout")
		var resized_screen: Vector2 = field.presentation_screen_size()
		var resized_available: Rect2 = field.available_viewport()
		var resized_zoom: float = field.viewport_settings.fit_zoom(field.projected_arena_bounds(), resized_available, false)
		_check("%dx%d resize rebuilds the frame" % [size.x, size.y], not field.has_custom_view() and is_equal_approx(field.view_zoom(), resized_zoom) and not is_equal_approx(field.view_zoom(), before_zoom) and _arena_inside(field, resized_screen, resized_available))
		field.free()
		host.free()

	for village_size in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2100, 900)]:
		var village_host := SubViewport.new()
		village_host.size = village_size
		village_host.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(village_host)
		var village_field = load("res://scenes/battle/battle_view.tscn").instantiate()
		village_host.add_child(village_field)
		await process_frame
		village_field.begin_trial(&"village_outskirts")
		village_field.reset_view()
		var village_screen: Vector2 = village_field.presentation_screen_size()
		var village_available: Rect2 = village_field.available_viewport()
		var village_fitted: float = village_field.viewport_settings.fit_zoom(village_field.projected_arena_bounds(), village_available, false)
		var village_home: Vector2 = village_field.camera_position()
		_check(
			"village framing holds at %dx%d" % [village_size.x, village_size.y],
			village_field.current_environment().id == &"village_outskirts" and is_equal_approx(village_field.view_zoom(), village_fitted) and _arena_inside(village_field, village_screen, village_available)
		)
		village_field.pan_view(Vector2(4000.0, -3000.0))
		_check(
			"village pan and reset hold at %dx%d" % [village_size.x, village_size.y],
			_arena_inside(village_field, village_screen, village_available) and village_field.camera_position().distance_to(village_home + Vector2(4000.0, -3000.0)) > 100.0
		)
		village_field.reset_view()
		var zoom_before: float = village_field.view_zoom()
		village_field.set_view_zoom(zoom_before * 1.4)
		var zoomed: bool = village_field.view_zoom() > zoom_before + 0.01 and village_field.view_zoom() <= village_field.viewport_settings.max_zoom
		village_field.reset_view()
		_check(
			"village zoom and reset hold at %dx%d" % [village_size.x, village_size.y],
			zoomed and not village_field.has_custom_view() and village_field.camera_position().distance_to(village_home) <= 0.5 and is_equal_approx(village_field.view_zoom(), village_fitted)
		)
		village_field.free()
		village_host.free()

	var wide_host := SubViewport.new()
	wide_host.size = Vector2i(int(round(2048.0 * 720.0 / 1037.0)), 720)
	wide_host.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(wide_host)
	var wide_field = load("res://scenes/battle/battle_view.tscn").instantiate()
	wide_host.add_child(wide_field)
	await process_frame
	wide_field.set_screen_insets(Vector4(16.0, 82.0, 16.0, 16.0))
	wide_field.begin_trial(&"village_outskirts")
	wide_field.reset_view()
	var wide_screen: Vector2 = wide_field.presentation_screen_size()
	var wide_available: Rect2 = wide_field.available_viewport()
	_check(
		"a 2048x1037 fullscreen fit stays near 0.83 and keeps the arena visible",
		wide_field.view_zoom() > 0.81 and wide_field.view_zoom() < 0.85 and _arena_inside(wide_field, wide_screen, wide_available),
		"zoom %.3f" % wide_field.view_zoom()
	)
	wide_field.free()
	wide_host.free()

	var choice = load("res://scenes/battle/battle_view.tscn").instantiate()
	root.add_child(choice)
	await process_frame
	var encounter := MapNodeData.new()
	encounter.terrain_id = &"snow"
	encounter.environment_id = &""
	choice._encounter = encounter
	choice._trial_id = &""
	choice._apply_environment_choice()
	var plain_selected: bool = choice.current_environment().id == &"plain_ground" and encounter.terrain_id == &"snow"
	encounter.environment_id = &"village_outskirts"
	choice._apply_environment_choice()
	var named: bool = choice.current_environment().id == &"village_outskirts" and encounter.terrain_id == &"snow"
	choice.begin_trial(&"snow")
	var snow_sim: BattleSimulation = choice.get_simulation()
	_check(
		"encounters choose an environment without replacing terrain",
		plain_selected and named and snow_sim.terrain.data.kind == TerrainData.Kind.SNOW and choice.current_environment().id == &"plain_ground",
		"env %s" % choice.current_environment().id
	)
	choice.free()

	_gm().ensure_session()
	var army_snapshot: Dictionary = _gm().session.army.to_dict()
	_gm().session.army.set_owned(&"footman", 3)
	_gm().session.army.set_owned(&"slimebug", 5)
	var call_host := SubViewport.new()
	call_host.size = Vector2i(1280, 720)
	call_host.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(call_host)
	var call_field = load("res://scenes/battle/battle_view.tscn").instantiate()
	call_host.add_child(call_field)
	await process_frame
	var called_drop := Vector2(400.0, 385.0)
	_check("an owned type can be called in without a reserve gesture", call_field.drop_from_roster(&"footman", called_drop) and not call_field.is_type_selected(&"slimebug") and call_field.start_battle())
	_check("call in waits during the opening delay", not call_field.can_reinforce(&"slimebug"))
	call_field.advance_battle(call_field.START_DELAY)
	var before_call: int = call_field.get_simulation().units.size()
	var called_in: bool = call_field.reinforce(&"slimebug")
	_check("calling in an owned type uses the reinforcement path once", called_in and call_field.get_simulation().units.size() == before_call + 5 and call_field.has_type_entered(&"slimebug") and not call_field.can_reinforce(&"slimebug") and not call_field.can_reinforce(&"footman"))
	call_field.free()
	call_host.free()
	_gm().session.army = ArmyState.from_dict(army_snapshot)


func _ground_covers_window(field, screen: Vector2) -> bool:
	var ground: Rect2 = field.projected_ground_bounds().grow(2.0)
	var corners: Array[Vector2] = [Vector2.ZERO, Vector2(screen.x, 0.0), screen, Vector2(0.0, screen.y)]
	for corner in corners:
		var logical: Vector2 = field.logical_from_screen(corner, screen)
		if not ground.has_point(field.projection.project(logical)):
			return false
	return true


func _padded_arena_inside(field, screen: Vector2, available: Rect2) -> bool:
	var environment: BattlefieldEnvironment = field.current_environment()
	var padded := BattlefieldLayout.grow(environment.resolved_arena(), environment.resolved_margin())
	var corners: Array[Vector2] = [padded.position, Vector2(padded.end.x, padded.position.y), padded.end, Vector2(padded.position.x, padded.end.y)]
	for corner in corners:
		if not available.grow(1.5).has_point(field.screen_from_logical(corner, screen)):
			return false
	return true


func _rect_contains(outer: Rect2, inner: Rect2) -> bool:
	return outer.grow(1.0).encloses(inner)


func _arena_inside(field, screen: Vector2, available: Rect2) -> bool:
	var arena: Rect2 = field.battle_arena()
	var corners: Array[Vector2] = [arena.position, Vector2(arena.end.x, arena.position.y), arena.end, Vector2(arena.position.x, arena.end.y)]
	for corner in corners:
		if not available.grow(1.5).has_point(field.screen_from_logical(corner, screen)):
			return false
	return true


func _offscreen_bodies(field, screen: Vector2, points: Array[Vector2], radius: float) -> String:
	var zoom: float = field.view_zoom()
	var reach := radius * zoom
	for point in points:
		var at: Vector2 = field.screen_from_logical(point, screen)
		if at.x - reach < 0.0 or at.y - reach < 0.0 or at.x + reach > screen.x or at.y + reach > screen.y:
			return "point %s screen %s reach %.1f" % [point, at, reach]
	return ""


func _test_defined_trial_session() -> void:
	print("--- defined trial session ---")
	_gm().return_to_main_menu()
	for _frame in 3:
		await process_frame
	_gm().start_development_trial(&"not_a_trial")
	for _frame in 3:
		await process_frame
	_check("an unknown trial id does not open a battle", current_scene.name == "MainMenu" and _gm().session == null and _gm().development_trial == &"")
	_gm().start_development_trial(&"loader_fixture")
	for _frame in 3:
		await process_frame
	var game := current_scene
	var view = game.get_node("%BattleView")
	var sim: BattleSimulation = view.get_simulation()
	var fresh := BattleSetup.create_defined_trial(_content, _content.get_trial(&"loader_fixture"))
	var same_opening := sim != null and sim.units.size() == fresh.units.size() and sim.groups.size() == fresh.groups.size() and sim.objective != null and sim.objective.id == &"loader_relic" and sim.terrain.data.id == &"dry"
	for index in mini(sim.units.size(), fresh.units.size()):
		if sim.units[index].position.distance_to(fresh.units[index].position) > 0.01 or sim.units[index].data.id != fresh.units[index].data.id:
			same_opening = false
	_check("a data trial opens through the battle view", game.name == "Game" and view.running_trial() == &"loader_fixture" and _gm().development_trial == &"loader_fixture" and same_opening and view.current_environment().id == &"village_outskirts")
	var kept: BattleSimulation = sim
	view.begin_trial(&"not_a_trial")
	_check("a bad id does not replace the running trial", view.get_simulation() == kept and view.running_trial() == &"loader_fixture")
	sim.units[0].position += Vector2(40.0, 0.0)
	sim.objective.health = 1
	game.get_node("%RestartButton").pressed.emit()
	await process_frame
	var restarted: BattleSimulation = view.get_simulation()
	var rebuilt: bool = restarted != sim and restarted.tick_count == 0 and restarted.units.size() == fresh.units.size() and restarted.objective.health == restarted.objective.max_health and view.current_environment().id == &"village_outskirts"
	for index in mini(restarted.units.size(), fresh.units.size()):
		if restarted.units[index].position.distance_to(fresh.units[index].position) > 0.01 or not restarted.units[index].alive:
			rebuilt = false
	_check("restart rebuilds the data trial from its definition", rebuilt and view.running_trial() == &"loader_fixture")
	game.get_node("%BackButton").pressed.emit()
	for _frame in 3:
		await process_frame
	_check("leaving a data trial clears the trial and the session", current_scene.name == "MainMenu" and _gm().session == null and _gm().development_trial == &"")

	_gm().start_development_trial(&"plain_fixture")
	for _frame in 3:
		await process_frame
	var plain_game := current_scene
	var plain_view = plain_game.get_node("%BattleView")
	var plain: BattleSimulation = plain_view.get_simulation()
	_check("a trial without an environment uses plain ground", plain_view.current_environment().id == &"plain_ground" and plain.units.size() == 2 and plain.objective == null)
	var army_before: int = _gm().session.army.get_owned(&"footman")
	var provisions_before: int = _gm().session.provisions
	for unit in plain.units:
		if unit.team == BattleUnit.Team.FRIENDLY:
			plain.inflict_damage(unit, unit.health)
	plain.tick()
	await process_frame
	_check("finishing a trial does not commit casualties, pay Provisions, or resolve a node", plain.result == BattleSimulation.Result.DEFEAT and _gm().session.army.get_owned(&"footman") == army_before and _gm().session.provisions == provisions_before and _gm().session.campaign.get_current_node() == null and _gm().session.campaign.region == null and not plain_game.get_node("%ContinueButton").visible and plain_game.get_node("%RestartButton").visible)
	plain_game.get_node("%RestartButton").pressed.emit()
	await process_frame
	var prepared: BattlePreparation = _gm().session.preparation
	_check("restarting the plain trial restores both soldiers and leaves preparation empty", plain_view.get_simulation() != plain and plain_view.get_simulation().units.size() == 2 and plain_view.get_simulation().units[0].alive and plain_view.get_simulation().units[1].alive and prepared.unit_ids().is_empty())

	_gm().start_development_trial(&"knight_battle")
	for _frame in 3:
		await process_frame
	var knight_game := current_scene
	var knight_view = knight_game.get_node("%BattleView")
	var knight_sim: BattleSimulation = knight_view.get_simulation()
	var knight_friends := 0
	var knight_foes := 0
	var knight_sprites := 0
	var knight_facing := true
	if knight_sim != null:
		for unit in knight_sim.units:
			if unit.data != _unit(&"knight"):
				knight_facing = false
			if unit.team == BattleUnit.Team.FRIENDLY:
				knight_friends += 1
				if unit.facing.x <= 0.0:
					knight_facing = false
			else:
				knight_foes += 1
				if unit.facing.x >= 0.0:
					knight_facing = false
		var knight_units: Node = knight_view.get_node("%Units")
		for child in knight_units.get_children():
			if child.get_node_or_null("UnitSprite") != null:
				knight_sprites += 1
	_check(
		"the knight trial launches through the battle view and stays out of the campaign",
		knight_game.name == "Game" and knight_view.running_trial() == &"knight_battle" and knight_view.current_environment().id == &"plain_ground" and knight_friends == 8 and knight_foes == 8 and knight_sprites == 16 and knight_facing and _gm().development_trial == &"knight_battle" and _gm().session.army.get_owned(&"knight") == 0 and _gm().session.army.get_owned(&"footman") == 3 and _gm().session.provisions == 60 and _gm().session.campaign.get_current_node() == null and _gm().session.campaign.region == null
	)

	_gm().start_development_trial(&"goblin_field")
	for _frame in 3:
		await process_frame
	var field_game := current_scene
	var field_view = field_game.get_node("%BattleView")
	var field_sim: BattleSimulation = field_view.get_simulation()
	var field_knights := 0
	var field_bugs := 0
	var field_buckets := 0
	var field_foes := 0
	var field_sprites := 0
	if field_sim != null:
		for unit in field_sim.units:
			if unit.data.id == &"knight" and unit.team == BattleUnit.Team.FRIENDLY:
				field_knights += 1
			elif unit.data.id == &"slimebug" and unit.team == BattleUnit.Team.FRIENDLY:
				field_bugs += 1
			elif unit.data.id == &"scumbucket" and unit.team == BattleUnit.Team.FRIENDLY:
				field_buckets += 1
			elif unit.data.id == &"slimebug" and unit.team == BattleUnit.Team.ENEMY:
				field_foes += 1
		var field_units: Node = field_view.get_node("%Units")
		for child in field_units.get_children():
			if child.get_node_or_null("UnitSprite") != null:
				field_sprites += 1
	_check(
		"the goblin field trial launches through the battle view and stays out of the campaign",
		field_game.name == "Game" and field_view.running_trial() == &"goblin_field" and field_knights == 1 and field_bugs == 4 and field_buckets == 3 and field_foes == 5 and field_sprites == 13 and not field_game.get_node("%Roster").visible and _gm().development_trial == &"goblin_field" and _gm().session.army.get_owned(&"scumbucket") == 0 and _gm().session.campaign.get_current_node() == null and _gm().session.campaign.region == null
	)
	field_game.get_node("%RestartButton").pressed.emit()
	await process_frame
	var field_again: BattleSimulation = field_view.get_simulation()
	var rebuilt_buckets := 0
	if field_again != null:
		for unit in field_again.units:
			if unit.data.id == &"scumbucket" and unit.alive:
				rebuilt_buckets += 1
	_check("restart rebuilds the goblin field without a campaign node", field_again != field_sim and field_again.units.size() == 13 and rebuilt_buckets == 3 and field_again.tick_count == 0 and field_view.running_trial() == &"goblin_field" and _gm().session.campaign.get_current_node() == null)

	_gm().start_development_trial(&"hobgoblin_field")
	for _frame in 3:
		await process_frame
	var hob_game := current_scene
	var hob_view = hob_game.get_node("%BattleView")
	var hob_sim: BattleSimulation = hob_view.get_simulation()
	var hob_friends := 0
	var hob_slimes := 0
	var hob_knights := 0
	var hob_foes := 0
	var hob_sprites := 0
	if hob_sim != null:
		for unit in hob_sim.units:
			if unit.data.id == &"hobgoblin" and unit.team == BattleUnit.Team.FRIENDLY:
				hob_friends += 1
			elif unit.data.id == &"slimebug" and unit.team == BattleUnit.Team.FRIENDLY:
				hob_slimes += 1
			elif unit.data.id == &"knight" and unit.team == BattleUnit.Team.ENEMY:
				hob_knights += 1
			elif unit.data.id == &"slimebug" and unit.team == BattleUnit.Team.ENEMY:
				hob_foes += 1
		var hob_units: Node = hob_view.get_node("%Units")
		for child in hob_units.get_children():
			if child.get_node_or_null("UnitSprite") != null:
				hob_sprites += 1
	_check(
		"the hobgoblin field trial launches through the battle view and stays out of the campaign",
		hob_game.name == "Game" and hob_view.running_trial() == &"hobgoblin_field" and hob_friends == 4 and hob_slimes == 3 and hob_knights == 3 and hob_foes == 4 and hob_sprites == 14 and not hob_game.get_node("%Roster").visible and _gm().development_trial == &"hobgoblin_field" and _gm().session.army.get_owned(&"hobgoblin") == 0 and _gm().session.campaign.get_current_node() == null
	)

	_gm().start_development_trial(&"chieftain_field")
	for _frame in 3:
		await process_frame
	var chief_game := current_scene
	var chief_view = chief_game.get_node("%BattleView")
	var chief_sim: BattleSimulation = chief_view.get_simulation()
	var chiefs := 0
	var chief_hobs := 0
	var chief_bugs := 0
	var chief_knights := 0
	var chief_foes := 0
	var chief_ready := false
	if chief_sim != null:
		for unit in chief_sim.units:
			if unit.data.id == &"chieftain":
				chiefs += 1
				chief_ready = unit.has_blood_rain and is_equal_approx(unit.blood_rain_radius, 160.0)
			elif unit.data.id == &"hobgoblin" and unit.team == BattleUnit.Team.FRIENDLY:
				chief_hobs += 1
			elif unit.data.id == &"slimebug" and unit.team == BattleUnit.Team.FRIENDLY:
				chief_bugs += 1
			elif unit.data.id == &"knight":
				chief_knights += 1
			elif unit.data.id == &"slimebug" and unit.team == BattleUnit.Team.ENEMY:
				chief_foes += 1
	var rain_layer: Node2D = chief_view.get_node_or_null("Stage/BloodRain")
	_check(
		"the chieftain field trial launches through the battle view and stays out of the campaign",
		chief_game.name == "Game" and chief_view.running_trial() == &"chieftain_field" and chiefs == 1 and chief_ready and chief_hobs == 4 and chief_bugs == 3 and chief_knights == 3 and chief_foes == 2 and not chief_game.get_node("%Roster").visible and _gm().development_trial == &"chieftain_field" and _gm().session.army.get_owned(&"chieftain") == 0 and _gm().session.campaign.get_current_node() == null and rain_layer != null and rain_layer.z_index == 0 and rain_layer.z_index < UnitView.Z_ALIVE
	)

	_gm().start_new_game()
	for _frame in 3:
		await process_frame
	_gm().select_node(&"start")
	for _frame in 3:
		await process_frame
	var campaign_game := current_scene
	var dropped := _drag_roster(campaign_game, &"footman", Vector2(420.0, 400.0))
	await _begin_fight(campaign_game)
	var campaign_view = campaign_game.get_node("%BattleView")
	var campaign_sim: BattleSimulation = campaign_view.get_simulation()
	var friendlies := 0
	if campaign_sim != null:
		for unit in campaign_sim.units:
			if unit.team == BattleUnit.Team.FRIENDLY:
				friendlies += 1
				campaign_sim.inflict_damage(unit, unit.health)
		campaign_sim.tick()
	await process_frame
	_check("a campaign defeat still commits casualties and does not pay or resolve the node", dropped and friendlies == 3 and campaign_view.running_trial() == &"" and campaign_sim.result == BattleSimulation.Result.DEFEAT and _gm().session.army.get_owned(&"footman") == 0 and _gm().session.provisions == 60 and _gm().session.campaign.get_current_node().id == &"start" and _gm().session.campaign.get_completed_ids().is_empty() and not campaign_game.get_node("%ContinueButton").visible)
	_gm().return_to_main_menu()
	for _frame in 3:
		await process_frame


func _test_development_trials() -> void:
	print("--- development trials ---")
	_gm().return_to_main_menu()
	for _frame in 3:
		await process_frame
	var menu := current_scene
	_check("the main menu offers the development trials", menu.name == "MainMenu" and menu.get_node("%HazardTrialButton").text == "Dev: Hazard Trial" and menu.get_node("%EnvironmentTrialButton").text == "Dev: Environment Trial" and menu.get_node("%SnowTrialButton").text == "Dev: Snow Trial" and menu.get_node("%FormationHazardTrialButton").text == "Dev: Formation & Hazard Trial" and _gm().session == null)
	menu.get_node("%HazardTrialButton").pressed.emit()
	for _frame in 3:
		await process_frame
	var game := current_scene
	var view = game.get_node("%BattleView")
	var sim: BattleSimulation = view.get_simulation()
	var campaign: CampaignState = _gm().session.campaign
	_check("the hazard trial starts with a bomb and no campaign node", game.name == "Game" and sim != null and sim.bombs.size() == 1 and sim.terrain.data.kind == TerrainData.Kind.DRY and sim.effects.is_empty() and campaign.get_current_node() == null and campaign.region == null and not game.get_node("%ArmyButton").visible and not game.get_node("%Roster").visible)
	var launched: Vector2 = sim.bombs[0].position
	view.advance_battle(view.START_DELAY)
	view.advance_battle(0.3)
	await process_frame
	var markers: Array[Dictionary] = view.hazard_markers()
	_check("the hazard bomb is drawn on its projected position while it travels", markers.size() == 1 and markers[0]["position"].distance_to(view.projection.project(sim.bombs[0].position)) <= 0.01 and markers[0]["position"].distance_to(view.projection.project(launched)) > 15.0 and markers[0]["radius"] >= 12.0 and markers[0]["impact"].distance_to(view.projection.project(sim.bombs[0].impact)) <= 0.01)
	var seen: Vector2 = markers[0]["position"]
	view.advance_battle(0.3)
	await process_frame
	markers = view.hazard_markers()
	_check("the drawn bomb follows the next simulation step", markers.size() == 1 and markers[0]["position"].distance_to(view.projection.project(sim.bombs[0].position)) <= 0.01 and markers[0]["position"].distance_to(seen) > 8.0)
	var first: BattleSimulation = sim
	game.get_node("%RestartButton").pressed.emit()
	await process_frame
	var restarted: BattleSimulation = view.get_simulation()
	_check("restart rebuilds the hazard trial without selecting a node", restarted != first and restarted.bombs.size() == 1 and restarted.tick_count == 0 and _gm().development_trial == &"hazard" and _gm().session.campaign.get_current_node() == null and not game.get_node("%ResultLabel").visible and not game.get_node("%ContinueButton").visible)
	game.get_node("%BackButton").pressed.emit()
	for _frame in 3:
		await process_frame
	_check("Main Menu leaves the trial and the campaign", current_scene.name == "MainMenu" and _gm().session == null and _gm().development_trial == &"")
	current_scene.get_node("%EnvironmentTrialButton").pressed.emit()
	for _frame in 3:
		await process_frame
	var field = current_scene.get_node("%BattleView")
	var cloud: BattleSimulation = field.get_simulation()
	var friendlies := 0
	for unit in cloud.units:
		if unit.team == BattleUnit.Team.FRIENDLY:
			friendlies += 1
	_check("the environment trial adds the friendly line and the poison cloud", current_scene.name == "Game" and cloud.bombs.size() == 1 and cloud.effects.size() == 1 and friendlies == 4 and _gm().development_trial == &"environment" and _gm().session.campaign.region == null)
	current_scene.get_node("%BackButton").pressed.emit()
	for _frame in 3:
		await process_frame
	_check("leaving the environment trial restores the menu", current_scene.name == "MainMenu" and _gm().session == null and _gm().development_trial == &"")
	current_scene.get_node("%SnowTrialButton").pressed.emit()
	for _frame in 3:
		await process_frame
	var snow_view = current_scene.get_node("%BattleView")
	var snow: BattleSimulation = snow_view.get_simulation()
	_check("the snow trial uses snow terrain and the same bomb", current_scene.name == "Game" and _gm().development_trial == &"snow" and snow.terrain.data.id == &"snow" and snow.terrain.data.kind == TerrainData.Kind.SNOW and snow.bombs.size() == 1 and not snow.bombs[0].persistent_fire and snow.effects.is_empty())
	while snow.bombs[0].telegraphed() and snow.tick_count < 400:
		snow.tick()
	var burning := false
	for effect in snow.effects:
		if effect.type == EnvironmentalEffect.Type.BURNING_GROUND:
			burning = true
	_check("the snow trial slides, fuses and leaves no burning ground", snow.bombs[0].phase == FireBomb.Phase.EXPLODED and not burning)
	current_scene.get_node("%BackButton").pressed.emit()
	for _frame in 3:
		await process_frame
	_check("leaving the snow trial restores the menu", current_scene.name == "MainMenu" and _gm().session == null and _gm().development_trial == &"")
	current_scene.get_node("%FormationHazardTrialButton").pressed.emit()
	for _frame in 3:
		await process_frame
	var formed_view = current_scene.get_node("%BattleView")
	var formed: BattleSimulation = formed_view.get_simulation()
	var formed_friends := 0
	var formed_foes := 0
	var friend_flexible := false
	var friend_disciplined := false
	var foe_flexible := false
	var foe_disciplined := false
	var shapes := {}
	for group in formed.groups:
		if group.member_ids.is_empty():
			continue
		var sample: BattleUnit = formed.units[group.member_ids[0]]
		shapes[group.formation.id] = true
		var flexible := group.doctrine == EngagementDoctrine.Kind.FLEXIBLE
		if sample.team == BattleUnit.Team.FRIENDLY:
			friend_flexible = friend_flexible or flexible
			friend_disciplined = friend_disciplined or not flexible
		else:
			foe_flexible = foe_flexible or flexible
			foe_disciplined = foe_disciplined or not flexible
	for unit in formed.units:
		if unit.team == BattleUnit.Team.FRIENDLY:
			formed_friends += 1
		else:
			formed_foes += 1
	var poison := false
	var friend_in_cloud := false
	var foe_in_cloud := false
	for effect in formed.effects:
		if effect.type != EnvironmentalEffect.Type.POISON_CLOUD or not effect.active:
			continue
		poison = true
		for unit in formed.units:
			if unit.position.distance_to(effect.position) > effect.radius:
				continue
			if unit.team == BattleUnit.Team.FRIENDLY:
				friend_in_cloud = true
			else:
				foe_in_cloud = true
	var near_bomb: FireBomb = formed.bombs[0]
	var far_bomb: FireBomb = formed.bombs[1]
	if far_bomb.position.distance_to(far_bomb.impact) < near_bomb.position.distance_to(near_bomb.impact):
		var swap: FireBomb = near_bomb
		near_bomb = far_bomb
		far_bomb = swap
	_check("the formation trial fields both doctrines and both hazards", current_scene.name == "Game" and _gm().development_trial == &"formation_hazard" and _gm().session.campaign.get_current_node() == null and _gm().session.provisions == GameSession.STARTING_PROVISIONS and _gm().session.army.get_owned(&"footman") == 3 and formed.terrain.data.kind == TerrainData.Kind.DRY and formed_friends == 20 and formed_foes == 20 and friend_flexible and friend_disciplined and foe_flexible and foe_disciplined and shapes.size() >= 4 and formed.bombs.size() == 2 and near_bomb.persistent_fire and poison and friend_in_cloud and foe_in_cloud)
	while near_bomb.telegraphed() and formed.tick_count < 400:
		formed.tick()
	var burned := false
	for effect in formed.effects:
		if effect.type == EnvironmentalEffect.Type.BURNING_GROUND and effect.active:
			burned = true
	_check("the first bomb lights the ground while the second is still inbound", burned and near_bomb.phase == FireBomb.Phase.EXPLODED and far_bomb.telegraphed() and far_bomb.phase == FireBomb.Phase.FLIGHT)
	var formed_first: BattleSimulation = formed
	current_scene.get_node("%RestartButton").pressed.emit()
	await process_frame
	var formed_again: BattleSimulation = formed_view.get_simulation()
	_check("restart rebuilds the formation trial", formed_again != formed_first and formed_again.bombs.size() == 2 and formed_again.alive_count(BattleUnit.Team.FRIENDLY) == 20 and formed_again.alive_count(BattleUnit.Team.ENEMY) == 20 and formed_again.tick_count == 0 and _gm().development_trial == &"formation_hazard")
	current_scene.get_node("%BackButton").pressed.emit()
	for _frame in 3:
		await process_frame
	_check("leaving the formation trial restores the menu", current_scene.name == "MainMenu" and _gm().session == null and _gm().development_trial == &"")


func _test_ranged_combat() -> void:
	print("--- ranged combat ---")
	var line := _formation(&"line")
	var shoot: AbilityData = _content.get_ability(&"shoot")
	var sample := BattleUnit.new(0, _unit(&"archer"), shoot, BattleUnit.Team.FRIENDLY, Vector2.ZERO)
	_check("an archer copies ranged timing and reach", is_equal_approx(sample.attack_cooldown, 1.8) and is_equal_approx(sample.projectile_speed, 420.0) and is_equal_approx(sample.preferred_distance, 180.0) and sample.ability_kind == AbilityData.Kind.RANGED and sample.max_health == 35)

	var melee := BattleSimulation.new(BattleSetup.ARENA)
	var footman := melee.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var melee_goblin := melee.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(430.0, 400.0))
	var melee_health := melee_goblin.health
	melee.tick()
	var melee_committed := melee_goblin.health == melee_health and melee.projectiles.is_empty()
	_through_contact(melee, 20)
	_check("melee damage waits for contact and creates no projectile", melee_committed and melee.projectiles.is_empty() and melee_goblin.health == melee_health - (footman.attack + footman.ability_power) and melee_goblin.alive)

	var parked := _ranged_field(0.0, 0.0, Vector2(400.0, 400.0), Vector2(628.0, 400.0), EngagementDoctrine.Kind.DISCIPLINED, 1)
	var parked_archer: BattleUnit = parked.units[0]
	var parked_goblin: BattleUnit = parked.units[1]
	var parked_health := parked_goblin.health
	parked.tick()
	var first_shot: Projectile = parked.projectiles[0]
	_check("a ranged attack in range launches one projectile and does not damage yet", parked.projectiles.size() == 1 and first_shot.id == 0 and first_shot.source_id == parked_archer.id and first_shot.target_id == parked_goblin.id and first_shot.active and parked_goblin.health == parked_health and is_equal_approx(parked_archer.cooldown_remaining, 1.8))
	var launched_at := first_shot.position
	parked.tick()
	var travelled := first_shot.position.distance_to(launched_at)
	_check("a projectile moves on the fixed tick", is_equal_approx(travelled, 420.0 / 60.0) and first_shot.active and parked_goblin.health == parked_health, "moved %.3f" % travelled)
	var guard := 0
	while first_shot.active and guard < 80:
		parked.tick()
		guard += 1
	_check("damage is applied only when the shot arrives", first_shot.arrived and first_shot.hit and parked_goblin.health == parked_health - 8 and parked_goblin.alive)
	var before_second := parked.projectiles.size()
	_tick_for(parked, 1.8)
	_check("projectile ids stay sequential", parked.projectiles.size() > before_second and parked.projectiles[before_second].id == before_second)

	var twin_a := _ranged_field(0.0, 0.0, Vector2(400.0, 400.0), Vector2(628.0, 400.0), EngagementDoctrine.Kind.DISCIPLINED, 1)
	var twin_b := _ranged_field(0.0, 0.0, Vector2(400.0, 400.0), Vector2(628.0, 400.0), EngagementDoctrine.Kind.DISCIPLINED, 1)
	_tick_for(twin_a, 1.0)
	_tick_for(twin_b, 1.0)
	var same_ids := twin_a.projectiles.size() == twin_b.projectiles.size() and twin_a.projectiles.size() > 0
	if same_ids:
		for index in twin_a.projectiles.size():
			var left: Projectile = twin_a.projectiles[index]
			var right: Projectile = twin_b.projectiles[index]
			if left.id != right.id or left.position.distance_to(right.position) > 0.01 or left.hit != right.hit:
				same_ids = false
	_check("two ranged battles assign the same projectile ids and positions", same_ids)

	var distant := _ranged_field(0.0, 0.0, Vector2(300.0, 400.0), Vector2(900.0, 400.0), EngagementDoctrine.Kind.DISCIPLINED, 1)
	var distant_health: int = distant.units[1].health
	_tick_for(distant, 3.0)
	_check("an archer does not shoot past weapon range", distant.projectiles.is_empty() and distant.units[1].health == distant_health and distant.units[0].position.distance_to(Vector2(300.0, 400.0)) < 1.0)

	var blocked := _ranged_field(0.0, 0.0, Vector2(400.0, 400.0), Vector2(628.0, 400.0), EngagementDoctrine.Kind.DISCIPLINED, 1)
	blocked.units[0].cooldown_remaining = 100.0
	var path_target: BattleUnit = blocked.units[1]
	var bystander := blocked.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(500.0, 400.0))
	var through := Projectile.new()
	through.target_id = path_target.id
	through.team = BattleUnit.Team.FRIENDLY
	through.position = blocked.units[0].position
	through.aim = path_target.position
	through.speed = 420.0
	through.damage = 8
	through.remaining_lifetime = 2.0
	blocked.projectiles.append(through)
	var bystander_health := bystander.health
	var target_health := path_target.health
	var path_steps := 0
	while through.active and path_steps < 80:
		blocked.tick()
		path_steps += 1
	_check("a soldier standing on the flight path is not damaged", through.hit and path_target.health == target_health - 8 and bystander.health == bystander_health and bystander.alive)

	var missed := _ranged_field(0.0, 0.0, Vector2(400.0, 400.0), Vector2(628.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE, 1)
	missed.tick()
	var doomed: BattleUnit = missed.units[1]
	var witness := missed.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(500.0, 400.0))
	_kill(missed, doomed)
	var shot: Projectile = missed.projectiles[0]
	var steps := 0
	while shot.active and steps < 80:
		missed.tick()
		steps += 1
	_check("a target that dies before impact is not damaged again and nobody else is", not shot.hit and not shot.active and doomed.health == 0 and witness.health == witness.max_health)

	var expired := _ranged_field(0.0, 0.0, Vector2(400.0, 400.0), Vector2(628.0, 400.0), EngagementDoctrine.Kind.DISCIPLINED, 1)
	expired.tick()
	var fading: Projectile = expired.projectiles[0]
	fading.aim = fading.position + Vector2(400.0, 0.0)
	fading.remaining_lifetime = 0.0001
	var fading_health: int = expired.units[1].health
	expired.tick()
	_check("a projectile that runs out of lifetime does no damage", not fading.active and not fading.arrived and not fading.hit and expired.units[1].health == fading_health)

	var ending := BattleSimulation.new(BattleSetup.ARENA)
	var end_archer := ending.add_unit(_unit(&"archer"), shoot, BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var end_goblin := ending.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(628.0, 400.0))
	end_goblin.health = 8
	var killer := Projectile.new()
	killer.id = 0
	killer.source_id = end_archer.id
	killer.team = BattleUnit.Team.FRIENDLY
	killer.target_id = end_goblin.id
	killer.position = end_goblin.position
	killer.aim = end_goblin.position
	killer.speed = 420.0
	killer.damage = 8
	killer.remaining_lifetime = 1.0
	var revenge := Projectile.new()
	revenge.id = 1
	revenge.source_id = end_goblin.id
	revenge.team = BattleUnit.Team.ENEMY
	revenge.target_id = end_archer.id
	revenge.position = end_archer.position
	revenge.aim = end_archer.position
	revenge.speed = 420.0
	revenge.damage = 80
	revenge.remaining_lifetime = 1.0
	ending.projectiles.append(killer)
	ending.projectiles.append(revenge)
	var archer_health := end_archer.health
	ending.tick()
	_check("a killing shot ends the battle and a later shot does not land", ending.result == BattleSimulation.Result.VICTORY and killer.hit and not revenge.hit and not revenge.active and end_archer.health == archer_health and end_goblin.health == 0)
	ending.tick()
	_check("no projectile damages anyone after the battle has ended", ending.result == BattleSimulation.Result.VICTORY and end_archer.health == archer_health and ending.tick_count == 1)

	var approach := _ranged_field(75.0, 0.0, Vector2(300.0, 400.0), Vector2(760.0, 400.0), EngagementDoctrine.Kind.DISCIPLINED, 1)
	_tick_for(approach, 6.0)
	var approach_edge := _pair_edge(approach.units[0], approach.units[1])
	_check("a disciplined archer closes to the preferred distance and fires", approach.projectiles.size() > 0 and approach_edge > 150.0 and approach_edge < 220.0 and approach.units[1].health < approach.units[1].max_health, "edge %.1f shots %d" % [approach_edge, approach.projectiles.size()])
	var flexible := _ranged_field(75.0, 0.0, Vector2(300.0, 400.0), Vector2(760.0, 400.0), EngagementDoctrine.Kind.FLEXIBLE, 1)
	_tick_for(flexible, 6.0)
	var flexible_edge := _pair_edge(flexible.units[0], flexible.units[1])
	_check("a flexible archer also holds the preferred distance and fires", flexible.groups[0].doctrine == EngagementDoctrine.Kind.FLEXIBLE and flexible.projectiles.size() > 0 and flexible_edge > 150.0 and flexible_edge < 220.0, "edge %.1f" % flexible_edge)

	var retreat := _ranged_field(75.0, 0.0, Vector2(520.0, 400.0), Vector2(588.0, 400.0), EngagementDoctrine.Kind.DISCIPLINED, 4)
	var retreat_before := _pair_edge(retreat.units[0], retreat.units[4])
	var span_before := retreat.units[0].position.distance_to(retreat.units[3].position)
	var anchor_before: float = retreat.groups[0].anchor.x
	_tick_for(retreat, 2.2)
	var retreat_after := _pair_edge(retreat.units[0], retreat.units[4])
	var span_after := retreat.units[0].position.distance_to(retreat.units[3].position)
	var slot_error := _mean_slot_error(retreat, retreat.groups[0])
	_check("archers back away from a close enemy without dropping the formation", retreat_after > retreat_before + 80.0 and retreat_after < 230.0 and retreat.groups[0].anchor.x < anchor_before - 50.0 and absf(span_after - span_before) < 24.0 and slot_error < 40.0, "edge %.1f -> %.1f span %.1f slot %.1f" % [retreat_before, retreat_after, span_after, slot_error])

	var screen := _ranged_field(0.0, 0.0, Vector2(200.0, 400.0), Vector2(428.0, 400.0), EngagementDoctrine.Kind.DISCIPLINED, 1)
	var foot_data: UnitData = _unit(&"footman").duplicate()
	foot_data.move_speed = 0.0
	var screen_foot := screen.add_unit(foot_data, _strike(), BattleUnit.Team.FRIENDLY, Vector2(340.0, 400.0))
	var screen_enemy: BattleUnit = screen.units[1]
	_tick_for(screen, 1.2)
	var aimed_at_enemy := false
	for launched in screen.projectiles:
		if launched.target_id == screen_enemy.id:
			aimed_at_enemy = true
	_check("an archer fires at the enemy while a friendly soldier is closer", aimed_at_enemy and screen_enemy.health < screen_enemy.max_health and screen_foot.health == screen_foot.max_health)

	var cloud := BattleSimulation.new(BattleSetup.ARENA)
	var cloud_archer: UnitData = _unit(&"archer").duplicate()
	cloud_archer.move_speed = 0.0
	var cloud_enemy: UnitData = _unit(&"slimebug").duplicate()
	cloud_enemy.move_speed = 0.0
	var poisoned := cloud.add_unit(cloud_archer, shoot, BattleUnit.Team.FRIENDLY, Vector2(420.0, 360.0))
	cloud.add_unit(cloud_enemy, _strike(), BattleUnit.Team.ENEMY, Vector2(1100.0, 360.0))
	cloud.add_poison_cloud(poisoned.position, 36.0, 2.0, 4, 0.5)
	var poisoned_health := poisoned.health
	_tick_for(cloud, 1.0)
	_check("poison still damages an archer and does not invent a shot", poisoned.health < poisoned_health and cloud.projectiles.is_empty() and cloud.effects.size() == 1)
	var waved := _waved_battle(1, [_enemy_wave(0.5, &"line", 2, Vector2.ZERO)])
	_keep_alive(waved)
	var before_wave := waved.units.size()
	_tick_for(waved, 1.0)
	_check("reinforcement waves still arrive during a tick that can advance projectiles", waved.units.size() > before_wave)

	var support := BattleSetup.create_archer_support_trial(_content)
	var support_archers := 0
	var support_footmen := 0
	var support_goblins := 0
	for unit in support.units:
		if unit.data.id == &"archer":
			support_archers += 1
		elif unit.data.id == &"footman":
			support_footmen += 1
		elif unit.data.id == &"slimebug":
			support_goblins += 1
	var ranged_only := BattleSetup.create_ranged_formation_trial(_content)
	var wedge_trial := BattleSetup.create_enemy_wedge_trial(_content)
	var wedge_shape := false
	var wedge_archers := 0
	for group in wedge_trial.groups:
		if group.formation != null and group.formation.shape == FormationData.Shape.WEDGE:
			wedge_shape = true
	for unit in wedge_trial.units:
		if unit.data.id == &"archer":
			wedge_archers += 1
	_check("the three ranged trials stay outside the campaign", support.objective == null and support_archers == 4 and support_footmen == 6 and support_goblins == 6 and ranged_only.units.size() == 12 and wedge_shape and wedge_archers == 4)

	_gm().return_to_main_menu()
	for _frame in 3:
		await process_frame
	var menu := current_scene
	_check("the main menu offers the ranged trials", menu.name == "MainMenu" and menu.get_node("%ArcherSupportButton").text == "Dev: Archer Support" and menu.get_node("%RangedFormationButton").text == "Dev: Ranged Formation" and menu.get_node("%EnemyWedgeButton").text == "Dev: Enemy Wedge")
	menu.get_node("%ArcherSupportButton").pressed.emit()
	for _frame in 3:
		await process_frame
	var game := current_scene
	var view = game.get_node("%BattleView")
	var sim: BattleSimulation = view.get_simulation()
	var opened_archer := false
	for unit in sim.units:
		if unit.data.id == &"archer":
			opened_archer = true
	_check("Archer Support opens as a development trial", game.name == "Game" and _gm().development_trial == &"archer_support" and _gm().session.campaign.get_current_node() == null and opened_archer and sim.objective == null)
	view.advance_battle(view.START_DELAY)
	for _step in 80:
		view.advance_battle(0.1)
	await process_frame
	_check("archer support fires placeholder shots during the trial", sim.projectiles.size() > 0, "shots %d result %s" % [sim.projectiles.size(), sim.result])
	game.get_node("%BackButton").pressed.emit()
	for _frame in 3:
		await process_frame
	_check("leaving Archer Support restores the menu", current_scene.name == "MainMenu" and _gm().session == null and _gm().development_trial == &"")


func _test_persistent_pursuit() -> void:
	print("--- persistent pursuit ---")
	var centre := BattleSetup.ARENA.get_center()
	var line := _formation(&"line")
	var column := _formation(&"column")
	var retreat := _pursuit_battle(line, column, centre + Vector2(-80.0, 0.0), centre + Vector2(160.0, 0.0), 70.0, 85.0, EngagementDoctrine.Kind.FLEXIBLE)
	var archers: FormationGroup = retreat["archers"]
	var hunters: FormationGroup = retreat["hunters"]
	var sim: BattleSimulation = retreat["sim"]
	var archer_start: float = archers.anchor.x
	var hunter_start: float = hunters.anchor.x
	var locked := true
	for _step in 132:
		sim.tick()
		if hunters.strategic_group_id != archers.id:
			locked = false
	var retreat_distance: float = archer_start - archers.anchor.x
	var followed: bool = locked and retreat_distance > 25.0 and hunters.anchor.x < hunter_start - 40.0
	archers.anchor = hunters.anchor + Vector2(280.0, 0.0)
	for member_id in archers.member_ids:
		var archer: BattleUnit = sim.units[member_id]
		archer.move_speed = 0.0
		archer.position = archers.slot_position(archer.home_offset)
	var turned_at: float = hunters.anchor.x
	var still_locked := true
	for _step in 220:
		sim.tick()
		if hunters.strategic_group_id != archers.id:
			still_locked = false
	_check("pursuers follow archers through a retreat and a return", followed and still_locked and hunters.anchor.x > turned_at + 20.0, "retreat %.1f then %.1f -> %.1f" % [retreat_distance, turned_at, hunters.anchor.x])

	var press := _pursuit_battle(line, column, centre + Vector2(-40.0, 0.0), centre + Vector2(220.0, 0.0), 15.0, 95.0, EngagementDoctrine.Kind.DISCIPLINED)
	var press_archers: FormationGroup = press["archers"]
	var press_hunters: FormationGroup = press["hunters"]
	var press_sim: BattleSimulation = press["sim"]
	var saw_contact := false
	var others_behind := false
	var anchor_at_contact := press_hunters.anchor
	var gap_at_contact := INF
	for _step in 240:
		press_sim.tick()
		var nearest := INF
		var furthest := 0.0
		var touching := false
		for member_id in press_hunters.member_ids:
			var member: BattleUnit = press_sim.units[member_id]
			if not member.alive:
				continue
			var edge := _nearest_enemy_edge(press_sim, member)
			nearest = minf(nearest, edge)
			furthest = maxf(furthest, edge)
			if edge <= member.attack_range:
				touching = true
		if touching and furthest > nearest + 30.0:
			saw_contact = true
			others_behind = true
			anchor_at_contact = press_hunters.anchor
			gap_at_contact = press_hunters.anchor.distance_to(_living_centroid(press_sim, press_archers))
			break
	var chase_locked := press_hunters.strategic_group_id == press_archers.id
	for _step in 60:
		press_sim.tick()
		if press_hunters.strategic_group_id != press_archers.id:
			chase_locked = false
	var gap_later: float = press_hunters.anchor.distance_to(_living_centroid(press_sim, press_archers))
	_check("contact by one soldier does not stop the pursuit", saw_contact and others_behind and chase_locked and gap_later < gap_at_contact - 12.0, "gap %.1f -> %.1f" % [gap_at_contact, gap_later])

	var hazard := _pursuit_battle(line, line, centre + Vector2(-180.0, 0.0), centre + Vector2(180.0, 0.0), 0.0, 80.0, EngagementDoctrine.Kind.DISCIPLINED)
	var hazard_archers: FormationGroup = hazard["archers"]
	var hazard_hunters: FormationGroup = hazard["hunters"]
	var hazard_sim: BattleSimulation = hazard["sim"]
	hazard_sim.terrain.data = _content.get_terrain(&"snow")
	_tick_for(hazard_sim, 0.8)
	var closing: float = hazard_hunters.anchor.x
	var profile := _warning_bomb()
	profile.travel_speed = 3600.0
	profile.fuse_duration = 1.8
	profile.explosion_damage = 0
	profile.burn_damage = 0
	hazard_sim.launch_fire_bomb(hazard_hunters.anchor + Vector2(360.0, 0.0), hazard_hunters.anchor, profile)
	_tick_for(hazard_sim, 0.7)
	var interrupted: bool = hazard_hunters.anchor.x > closing - 8.0 and hazard_hunters.strategic_group_id == hazard_archers.id
	_tick_for(hazard_sim, 2.4)
	_check("pursuit resumes after a hazard", interrupted and hazard_hunters.strategic_group_id == hazard_archers.id and hazard_hunters.anchor.x < closing - 20.0, "held %.1f now %.1f" % [closing, hazard_hunters.anchor.x])


func _test_slot_recovery_pursuit() -> void:
	print("--- slot recovery during pursuit ---")
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var archer_data: UnitData = _unit(&"archer").duplicate()
	archer_data.attack = 0
	archer_data.move_speed = 0.0
	archer_data.max_health = 40
	var goblin_data: UnitData = _unit(&"slimebug").duplicate()
	goblin_data.attack = 0
	goblin_data.max_health = 400
	var line := _formation(&"line")
	var shoot: AbilityData = _content.get_ability(&"shoot")
	var doomed := sim.add_unit(archer_data, shoot, BattleUnit.Team.FRIENDLY, Vector2(188.0, 385.0))
	var survivor := sim.add_unit(archer_data, shoot, BattleUnit.Team.FRIENDLY, Vector2(230.0, 450.0))
	var archer_ids: Array[int] = [doomed.id, survivor.id]
	sim.add_group(line, Vector2.RIGHT, archer_ids, EngagementDoctrine.Kind.DISCIPLINED)
	var hunter_ids: Array[int] = []
	for point in FormationLayout.positions(line, 4, Vector2.LEFT, Vector2(520.0, 385.0)):
		hunter_ids.append(sim.add_unit(goblin_data, _strike(), BattleUnit.Team.ENEMY, point).id)
	var hunters := sim.add_group(line, Vector2.LEFT, hunter_ids, EngagementDoctrine.Kind.FLEXIBLE)
	sim.tick()
	var ahead: BattleUnit = sim.units[hunter_ids[0]]
	ahead.position = Vector2(250.0, 385.0)
	ahead.target_id = BattleUnit.NO_TARGET
	ahead.flexible_commit = false
	var release_edge: float = ahead.position.distance_to(doomed.position) - ahead.radius - doomed.radius
	var anchor_at: float = hunters.anchor.x
	_tick_for(sim, 0.35)
	var gained: float = anchor_at - hunters.anchor.x
	var slot_x: float = hunters.slot_position(ahead.home_offset).x
	_check(
		"goblins ahead of their slots do not slow the pursuit",
		hunters.strategic_active and release_edge > ahead.attack_range and release_edge <= ahead.attack_range + 24.0 and gained > 20.0 and ahead.position.x < slot_x - 40.0 and ahead.target_id == doomed.id,
		"gained %.1f edge %.1f x %.1f slot %.1f target %d" % [gained, release_edge, ahead.position.x, slot_x, ahead.target_id]
	)
	var before_kill: float = ahead.position.distance_to(survivor.position)
	doomed.alive = false
	doomed.health = 0
	while ahead.attack_motion_remaining > 0.0 and sim.tick_count < 400:
		sim.tick()
	_tick_for(sim, 0.35)
	var survivor_edge: float = ahead.position.distance_to(survivor.position) - ahead.radius - survivor.radius
	_check(
		"a goblin whose target dies takes the archer still within release range",
		ahead.target_id == survivor.id and survivor_edge <= ahead.attack_range + 24.0 and ahead.position.distance_to(survivor.position) < before_kill - 4.0 and ahead.position.x < hunters.slot_position(ahead.home_offset).x - 40.0,
		"target %d edge %.1f gap %.1f -> %.1f" % [ahead.target_id, survivor_edge, before_kill, ahead.position.distance_to(survivor.position)]
	)

	var home := BattleSimulation.new(BattleSetup.ARENA)
	var trailer_data: UnitData = _unit(&"footman").duplicate()
	trailer_data.attack = 0
	var far_enemy := home.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(1100.0, 400.0))
	far_enemy.attack = 0
	far_enemy.move_speed = 0.0
	var ids: Array[int] = []
	for point in FormationLayout.positions(line, 3, Vector2.RIGHT, Vector2(400.0, 400.0)):
		ids.append(home.add_unit(trailer_data, _strike(), BattleUnit.Team.FRIENDLY, point).id)
	var trail_group := home.add_group(line, Vector2.RIGHT, ids, EngagementDoctrine.Kind.FLEXIBLE)
	home.tick()
	var trailer: BattleUnit = home.units[ids[0]]
	var home_slot: Vector2 = trail_group.slot_position(trailer.home_offset)
	trailer.position = home_slot - Vector2(120.0, 0.0)
	var gap_before: float = trailer.position.distance_to(trail_group.slot_position(trailer.home_offset))
	_tick_for(home, 0.6)
	var gap_after: float = trailer.position.distance_to(trail_group.slot_position(trailer.home_offset))
	_check("a soldier recovers a home slot that is ahead of them", gap_after < gap_before - 15.0, "gap %.1f -> %.1f" % [gap_before, gap_after])


func _pursuit_battle(archer_shape: FormationData, hunter_shape: FormationData, archer_at: Vector2, hunter_at: Vector2, archer_speed: float, hunter_speed: float, doctrine: int) -> Dictionary:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var archer_data: UnitData = _unit(&"archer").duplicate()
	archer_data.attack = 0
	archer_data.max_health = 800
	archer_data.move_speed = archer_speed
	var hunter_data: UnitData = _unit(&"slimebug").duplicate()
	hunter_data.attack = 0
	hunter_data.max_health = 800
	hunter_data.move_speed = hunter_speed
	var archer_ids: Array[int] = []
	for point in FormationLayout.positions(archer_shape, 4, Vector2.RIGHT, archer_at):
		archer_ids.append(sim.add_unit(archer_data, _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, point).id)
	var archers := sim.add_group(archer_shape, Vector2.RIGHT, archer_ids, EngagementDoctrine.Kind.DISCIPLINED)
	var hunter_ids: Array[int] = []
	var hunter_facing := Vector2.LEFT
	for point in FormationLayout.positions(hunter_shape, 6, hunter_facing, hunter_at):
		hunter_ids.append(sim.add_unit(hunter_data, _strike(), BattleUnit.Team.ENEMY, point).id)
	var hunters := sim.add_group(hunter_shape, hunter_facing, hunter_ids, doctrine)
	return {"sim": sim, "archers": archers, "hunters": hunters}


func _nearest_enemy_edge(sim: BattleSimulation, unit: BattleUnit) -> float:
	var best := INF
	for other in sim.units:
		if not other.alive or other.team == unit.team:
			continue
		best = minf(best, unit.position.distance_to(other.position) - unit.radius - other.radius)
	return best


func _living_centroid(sim: BattleSimulation, group: FormationGroup) -> Vector2:
	var total := Vector2.ZERO
	var count := 0
	for member_id in group.member_ids:
		var member: BattleUnit = sim.units[member_id]
		if not member.alive:
			continue
		total += member.position
		count += 1
	if count == 0:
		return group.anchor
	return total / float(count)


func _test_strategic_turn() -> void:
	print("--- strategic turn ---")
	var line := _formation(&"line")
	var centre := BattleSetup.ARENA.get_center()
	var reversed := _turn_battle(line, Vector2.RIGHT, centre, centre + Vector2(-280.0, 0.0), &"slimebug", false)
	var reversed_group: FormationGroup = reversed["group"]
	var reversed_start: Vector2 = reversed_group.anchor
	var reversed_target: Vector2 = reversed["target"]
	_tick_for(reversed["sim"], 1.0)
	var still_there: float = reversed_group.anchor.distance_to(reversed_start)
	var turned: float = reversed_group.facing.dot((reversed_target - reversed_group.anchor).normalized())
	_tick_for(reversed["sim"], 2.0)
	_check("a formation facing away from its target turns before it advances", still_there < 8.0 and turned > -0.2 and reversed_group.anchor.distance_to(reversed_target) < reversed_start.distance_to(reversed_target) - 30.0)

	var nudge := _turn_battle(line, Vector2.LEFT.rotated(0.25), centre, centre + Vector2(-240.0, 0.0), &"slimebug", false)
	var nudge_group: FormationGroup = nudge["group"]
	var nudge_start: float = nudge_group.anchor.x
	_tick_for(nudge["sim"], 0.8)
	_check("a small heading correction does not stop the march", nudge_group.anchor.x < nudge_start - 20.0)

	var ranged := _turn_battle(line, Vector2.RIGHT, centre + Vector2(180.0, 0.0), centre + Vector2(-80.0, 0.0), &"archer", true)
	var ranged_group: FormationGroup = ranged["group"]
	var ranged_start: Vector2 = ranged_group.anchor
	var ranged_target: Vector2 = ranged["target"]
	_tick_for(ranged["sim"], 1.0)
	var ranged_held: float = ranged_group.anchor.distance_to(ranged_start)
	_tick_for(ranged["sim"], 2.2)
	_check("a formation facing away from a ranged target turns before it advances", ranged_held < 8.0 and ranged_group.strategic_group_id == ranged["target_group"] and ranged_group.anchor.distance_to(ranged_target) < ranged_start.distance_to(ranged_target) - 30.0)

	var wall_target := Vector2(BattleSetup.ARENA.position.x + BattleUnit.DEFAULT_RADIUS + 8.0, centre.y)
	var walled := _turn_battle(line, Vector2.RIGHT, wall_target + Vector2(260.0, 0.0), wall_target, &"slimebug", false)
	var walled_group: FormationGroup = walled["group"]
	var walled_start: Vector2 = walled_group.anchor
	_tick_for(walled["sim"], 1.0)
	var walled_held: float = walled_group.anchor.x - walled_start.x
	_tick_for(walled["sim"], 2.2)
	var walled_inside := true
	for unit in walled["sim"].units:
		if unit.alive and unit.bounds_entered and not _on_battlefield(unit.position, unit.radius):
			walled_inside = false
	_check("a formation facing away from a target on the boundary turns in place and then closes", walled_held < 8.0 and walled_inside and walled_group.anchor.x < walled_start.x - 30.0)


func _turn_battle(line: FormationData, facing: Vector2, at: Vector2, target_at: Vector2, target_id: StringName, ranged_target: bool) -> Dictionary:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var mover: UnitData = _unit(&"footman").duplicate()
	mover.attack = 0
	var quarry: UnitData = _unit(target_id).duplicate()
	quarry.attack = 0
	quarry.move_speed = 0.0
	var ids: Array[int] = []
	for point in FormationLayout.positions(line, 4, facing, at):
		ids.append(sim.add_unit(mover, _strike(), BattleUnit.Team.ENEMY, point).id)
	var group := sim.add_group(line, facing, ids, EngagementDoctrine.Kind.DISCIPLINED)
	var quarry_ability: AbilityData = _content.get_ability(&"shoot") if ranged_target else _strike()
	var quarry_ids: Array[int] = []
	for point in FormationLayout.positions(line, 4, Vector2.LEFT, target_at):
		quarry_ids.append(sim.add_unit(quarry, quarry_ability, BattleUnit.Team.FRIENDLY, point).id)
	var quarry_group := sim.add_group(line, Vector2.LEFT, quarry_ids, EngagementDoctrine.Kind.DISCIPLINED)
	return {"sim": sim, "group": group, "target": quarry_group.anchor, "target_group": quarry_group.id}


func _melee_commitment(unit_id: StringName, clip: float, hit: int) -> Dictionary:
	var far := BattleSimulation.new(BattleSetup.ARENA)
	var chaser := far.add_unit(_unit(unit_id), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	var distant := far.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 400.0))
	distant.move_speed = 0.0
	distant.attack = 0
	var start_x: float = chaser.position.x
	_tick_for(far, 0.4)
	var pursued := chaser.position.x > start_x + 12.0 and chaser.attack_motion_remaining == 0.0 and distant.health == distant.max_health

	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var fighter := sim.add_unit(_unit(unit_id), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var foe := sim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(430.0, 400.0))
	var crowd := sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(382.0, 400.0))
	foe.move_speed = 0.0
	foe.attack = 0
	crowd.move_speed = 0.0
	crowd.attack = 0
	var at := fighter.position
	sim.tick()
	var committed := fighter.position == at and is_equal_approx(fighter.attack_motion_remaining, clip) and foe.health == foe.max_health and is_equal_approx(fighter.cooldown_remaining, fighter.attack_cooldown)
	while foe.health == foe.max_health and fighter.attack_motion_remaining > 0.0 and sim.tick_count < 120:
		sim.tick()
	var still := fighter.position == at and foe.health == foe.max_health - hit and fighter.attack_motion_remaining > 0.0
	foe.position = Vector2(700.0, 400.0)
	var held := true
	var parked := fighter.position
	while fighter.attack_motion_remaining > 0.0 and sim.tick_count < 400:
		parked = fighter.position
		sim.tick()
		if fighter.attack_motion_remaining > 0.0 and fighter.position != parked:
			held = false
	_tick_for(sim, 0.25)
	return {
		"pursued": pursued,
		"still": committed and still and held and fighter.attack_motion_remaining == 0.0,
		"separated": fighter.position.distance_to(at) > 4.0 or parked == at,
		"resumed": fighter.position.x > parked.x + 4.0,
		"one_hit": foe.health == foe.max_health - hit,
		"cooldown_kept": committed and is_equal_approx(fighter.attack_cooldown, 1.5 / fighter.data.attack_speed),
	}


func _test_ranged_attack_hold() -> void:
	print("--- ranged attack hold ---")
	var scum_clip := UnitBattleSprite.attack_clip_seconds(&"scumbucket")
	_check("a ranged hold uses the attack clip and ignores a unit with no clip", UnitBattleSprite.attack_clip_seconds(&"archer") == 0.0 and is_equal_approx(scum_clip, 13.0 / 11.0) and UnitBattleSprite.attack_clip_seconds(&"knight") > 0.0)

	var bows := BattleSimulation.new(BattleSetup.ARENA)
	var bow := bows.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 400.0))
	var bow_mark := bows.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(480.0, 400.0))
	bow_mark.move_speed = 0.0
	bow_mark.attack = 0
	bow_mark.attack_range = 0.0
	var bow_at := bow.position
	bows.tick()
	_check("an Archer stops and releases the arrow when the attack starts", bow.position == bow_at and bows.projectiles.size() == 1 and bow.attack_motion_remaining > 0.0 and is_equal_approx(bow.projectile_speed, 420.0))
	_tick_for(bows, 0.1)
	_check("an Archer stays still for the attack and does not shoot again", bow.position == bow_at and bows.projectiles.size() == 1)
	_tick_for(bows, 0.25)
	_check("an Archer retreats again after the attack finishes", bow.position.x < bow_at.x - 4.0 and bows.projectiles.size() == 1 and bow.attack_motion_remaining == 0.0)

	var throws := BattleSimulation.new(BattleSetup.ARENA)
	var bucket := throws.add_unit(_unit(&"scumbucket"), _content.get_ability(&"sludge"), BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	var bucket_mark := throws.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(460.0, 400.0))
	bucket_mark.move_speed = 0.0
	bucket_mark.attack = 0
	bucket_mark.attack_range = 0.0
	var bucket_at := bucket.position
	var thrown := 0
	while throws.projectiles.is_empty() and thrown < 80:
		throws.tick()
		thrown += 1
	_check("a Scumbucket stays put until the sludge leaves on the release tick", thrown == 56 and bucket.position == bucket_at and throws.projectiles.size() == 1 and bucket.attack_motion_remaining > 0.0)
	var still := bucket.position
	while bucket.attack_motion_remaining > 0.0 and thrown < 100:
		still = bucket.position
		throws.tick()
		thrown += 1
	_check("a Scumbucket does not step during the rest of the attack", still == bucket_at and throws.projectiles.size() == 1)
	var resumed := bucket.position
	_tick_for(throws, 0.55)
	_check("a Scumbucket retreats once the attack animation is over", bucket.attack_motion_remaining == 0.0 and bucket.position.x < resumed.x - 4.0 and throws.projectiles.size() == 1)

	var melee := BattleSimulation.new(BattleSetup.ARENA)
	var knight := melee.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	var knight_mark := melee.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(700.0, 400.0))
	knight_mark.move_speed = 0.0
	knight_mark.attack = 0
	var knight_x: float = knight.position.x
	_tick_for(melee, 0.6)
	var closed := knight.position.x > knight_x + 20.0 and knight.attack_motion_remaining == 0.0
	var knight_clip := UnitBattleSprite.attack_clip_seconds(&"knight")
	var hob_clip := UnitBattleSprite.attack_clip_seconds(&"hobgoblin")
	var planted := _melee_commitment(&"knight", knight_clip, 17)
	var hob_planted := _melee_commitment(&"hobgoblin", hob_clip, 16)
	var plain := _melee_commitment(&"footman", UnitView.LUNGE_DURATION, 16)
	_check(
		"a melee soldier pursues before the swing, then stays planted for the whole attack",
		closed and planted["pursued"] and planted["still"] and planted["separated"] and planted["resumed"] and planted["one_hit"] and planted["cooldown_kept"] and hob_planted["still"] and hob_planted["separated"] and hob_planted["resumed"] and hob_planted["one_hit"] and hob_planted["cooldown_kept"] and plain["still"] and plain["one_hit"] and is_equal_approx(knight_clip, 9.0 / 11.0) and is_equal_approx(hob_clip, 13.0 / 13.0)
	)

	var scene: PackedScene = load("res://scenes/battle/unit_view.tscn")
	var shown := BattleSimulation.new(BattleSetup.ARENA)
	var shown_bucket := shown.add_unit(_unit(&"scumbucket"), _content.get_ability(&"sludge"), BattleUnit.Team.FRIENDLY, Vector2(300.0, 400.0))
	var shown_knight := shown.add_unit(_unit(&"knight"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	var bucket_view: UnitView = scene.instantiate()
	var knight_view: UnitView = scene.instantiate()
	root.add_child(bucket_view)
	root.add_child(knight_view)
	bucket_view.setup(shown_bucket)
	knight_view.setup(shown_knight)
	bucket_view.set_process(false)
	knight_view.set_process(false)
	bucket_view.play_attack()
	var bucket_sprite := bucket_view.get_node("UnitSprite") as UnitBattleSprite
	bucket_sprite.frame = 6
	bucket_view.play_attack()
	knight_view.play_attack()
	var knight_sprite := knight_view.get_node("UnitSprite") as UnitBattleSprite
	knight_sprite.frame = 4
	var knight_at := knight_view.position
	knight_view.play_attack()
	_check(
		"neither a ranged nor a melee attack lunges or restarts the clip",
		bucket_sprite.frame == 6 and bucket_sprite.is_striking() and knight_sprite.frame == 4 and knight_sprite.is_striking() and knight_view.position == knight_at
	)
	bucket_view.queue_free()
	knight_view.queue_free()


func _test_battlefield_bounds() -> void:
	print("--- battlefield bounds ---")
	var arena := BattleSetup.ARENA
	var radius := BattleUnit.DEFAULT_RADIUS
	var centre := arena.get_center()
	var edges: Array[Vector2] = [
		Vector2(-1.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(0.0, 1.0),
	]
	for outward in edges:
		var wall := _wall_point(arena, outward, radius)
		var melee := BattleSimulation.new(arena)
		var chaser_data := _unit(&"footman").duplicate()
		chaser_data.attack = 0
		chaser_data.move_speed = 140.0
		var lure_data := _unit(&"slimebug").duplicate()
		lure_data.attack = 0
		lure_data.move_speed = 0.0
		var chaser := melee.add_unit(chaser_data, _strike(), BattleUnit.Team.FRIENDLY, wall - outward * 40.0)
		var lure := melee.add_unit(lure_data, _strike(), BattleUnit.Team.ENEMY, wall + outward * 120.0)
		_tick_for(melee, 1.5)
		_check("a melee soldier stops at the %s edge" % _edge_name(outward), chaser.bounds_entered and _on_battlefield(chaser.position, chaser.radius) and (chaser.position - wall).dot(outward) <= 1.0 and not lure.bounds_entered and not _on_battlefield(lure.position, lure.radius))

		var retreat := _ranged_field(75.0, 0.0, wall - outward * 36.0, wall - outward * 200.0, EngagementDoctrine.Kind.DISCIPLINED, 1)
		var archer: BattleUnit = retreat.units[0]
		var before: Vector2 = archer.position
		_tick_for(retreat, 2.5)
		var pinned: Vector2 = archer.position
		_tick_for(retreat, 2.0)
		var retreated: float = (pinned - before).dot(outward)
		var drift: float = archer.position.distance_to(pinned)
		_check("an archer stops retreating at the %s edge and keeps firing" % _edge_name(outward), archer.bounds_entered and _on_battlefield(archer.position, archer.radius) and retreated > 8.0 and drift < 6.0 and retreat.projectiles.size() > 0, "moved %.1f drift %.1f shots %d" % [retreated, drift, retreat.projectiles.size()])

		var hunt := BattleSimulation.new(arena)
		var bait_data := _unit(&"footman").duplicate()
		bait_data.attack = 0
		bait_data.move_speed = 0.0
		var hunter_data := _unit(&"slimebug").duplicate()
		hunter_data.attack = 0
		hunter_data.move_speed = 110.0
		var bait := hunt.add_unit(bait_data, _strike(), BattleUnit.Team.FRIENDLY, wall - outward * 8.0)
		var hunters: Array[BattleUnit] = []
		var hunter_ids: Array[int] = []
		for index in 3:
			var across := Vector2(-outward.y, outward.x) * float(index - 1) * 36.0
			var hunter := hunt.add_unit(hunter_data, _strike(), BattleUnit.Team.ENEMY, wall - outward * 220.0 + across)
			hunters.append(hunter)
			hunter_ids.append(hunter.id)
		hunt.add_group(_formation(&"line"), outward, hunter_ids)
		var hunter_start: float = hunters[0].position.dot(outward)
		_tick_for(hunt, 3.0)
		var pursuit_held := bait.bounds_entered and _on_battlefield(bait.position, bait.radius)
		for hunter in hunters:
			pursuit_held = pursuit_held and hunter.bounds_entered and _on_battlefield(hunter.position, hunter.radius) and hunter.position.dot(outward) > hunter_start + 40.0
		_check("enemies pursuing toward the %s edge stay on the battlefield" % _edge_name(outward), pursuit_held)

	var line := _formation(&"line")
	var column_span := 0.0
	var formed := BattleSimulation.new(arena)
	var formed_data := _unit(&"footman").duplicate()
	formed_data.attack = 0
	var formed_ids: Array[int] = []
	for point in FormationLayout.positions(line, 6, Vector2.LEFT, Vector2(520.0, centre.y)):
		formed_ids.append(formed.add_unit(formed_data, _strike(), BattleUnit.Team.FRIENDLY, point).id)
	var formed_group := formed.add_group(line, Vector2.LEFT, formed_ids)
	var low_y := INF
	var high_y := -INF
	for member_id in formed_group.member_ids:
		var member: BattleUnit = formed.units[member_id]
		low_y = minf(low_y, member.position.y)
		high_y = maxf(high_y, member.position.y)
	column_span = high_y - low_y
	var statue_data := _unit(&"slimebug").duplicate()
	statue_data.attack = 0
	statue_data.move_speed = 0.0
	formed.add_unit(statue_data, _strike(), BattleUnit.Team.ENEMY, Vector2(arena.position.x + radius + 4.0, centre.y))
	_tick_for(formed, 6.0)
	var span_low := INF
	var span_high := -INF
	var formed_inside := true
	for member_id in formed_group.member_ids:
		var member: BattleUnit = formed.units[member_id]
		span_low = minf(span_low, member.position.y)
		span_high = maxf(span_high, member.position.y)
		formed_inside = formed_inside and member.bounds_entered and _on_battlefield(member.position, member.radius)
	_check("a formation pressed against the boundary keeps its shape", formed_inside and absf((span_high - span_low) - column_span) < 36.0 and formed_group.anchor.x < 200.0)

	var crowded := BattleSimulation.new(arena)
	var crowded_data := _unit(&"footman").duplicate()
	crowded_data.attack = 0
	crowded_data.move_speed = 90.0
	var crowded_ids: Array[int] = []
	for _index in 3:
		crowded_ids.append(crowded.add_unit(crowded_data, _strike(), BattleUnit.Team.FRIENDLY, centre).id)
	var local_line := line.duplicate()
	local_line.engage = FormationData.EngageMode.LOCAL
	var crowded_group := crowded.add_group(local_line, Vector2.RIGHT, crowded_ids)
	var crowded_enemy := _unit(&"slimebug").duplicate()
	crowded_enemy.attack = 0
	crowded_enemy.move_speed = 0.0
	crowded.add_unit(crowded_enemy, _strike(), BattleUnit.Team.ENEMY, centre + Vector2(360.0, 0.0))
	crowded.units[crowded_ids[0]].home_offset = Vector2(0.0, -400.0)
	crowded.units[crowded_ids[2]].home_offset = Vector2(0.0, 400.0)
	_tick_for(crowded, 6.0)
	var crowded_inside := true
	for member_id in crowded_group.member_ids:
		var member: BattleUnit = crowded.units[member_id]
		crowded_inside = crowded_inside and member.bounds_entered and _on_battlefield(member.position, member.radius)
	var outer: BattleUnit = crowded.units[crowded_ids[2]]
	_check("a formation wider than the battlefield stays centred and its soldiers stop at the edge", crowded_inside and absf(crowded_group.anchor.y - centre.y) < 8.0 and outer.position.y >= arena.end.y - outer.radius - 2.0)

	var inbound := BattleSimulation.new(arena)
	_friendly_body(inbound, &"line", 3, Vector2(360.0, centre.y))
	var outside := Vector2(arena.end.x + 110.0, centre.y)
	var arrival := BattleSimulation.PendingEnemyWave.new()
	arrival.arrival_time = 0.0
	arrival.formation = line
	arrival.doctrine = EngagementDoctrine.Kind.DISCIPLINED
	arrival.positions.append(outside)
	arrival.unit_data.append(_unit(&"slimebug"))
	arrival.abilities.append(_strike())
	arrival.multipliers.append(1.0)
	inbound.add_enemy_wave(arrival)
	inbound.tick()
	var entrant: BattleUnit = inbound.units[inbound.units.size() - 1]
	var still_out := entrant.position.x > arena.end.x and not entrant.bounds_entered
	_tick_for(inbound, 4.0)
	var crossed := entrant.bounds_entered and _on_battlefield(entrant.position, entrant.radius)
	var crossed_at: float = entrant.position.x
	_tick_for(inbound, 1.5)
	_check("a reinforcement spawned outside the arena walks in and then stays inside", still_out and crossed and _on_battlefield(entrant.position, entrant.radius) and entrant.position.x < crossed_at - 20.0)

	var reserve_sim := _counter_encounter(1, [_reserve_stack(3)], 0.0)
	_player_group(reserve_sim, &"line", 4, Vector2(320.0, centre.y))
	reserve_sim.elapsed = 0.0
	reserve_sim.release_counter_reinforcement()
	var reserve_group: FormationGroup = reserve_sim.groups[reserve_sim.groups.size() - 1]
	var reserve_inside := reserve_group.member_ids.size() == 3
	for member_id in reserve_group.member_ids:
		var member: BattleUnit = reserve_sim.units[member_id]
		reserve_inside = reserve_inside and member.bounds_entered and _on_battlefield(member.position, member.radius)
	var reserve_start: float = reserve_sim.units[reserve_group.member_ids[0]].position.x
	_tick_for(reserve_sim, 1.5)
	var reserve_moved := reserve_sim.units[reserve_group.member_ids[0]].position.x < reserve_start - 15.0
	for member_id in reserve_group.member_ids:
		var member: BattleUnit = reserve_sim.units[member_id]
		reserve_inside = reserve_inside and member.alive and _on_battlefield(member.position, member.radius)
	_check("a counter reserve enters from the edge and remains inside while it advances", reserve_inside and reserve_moved)

	for outward in [Vector2(-1.0, 0.0), Vector2(0.0, 1.0)]:
		var evade_sim := BattleSimulation.new(arena)
		evade_sim.terrain.data = _content.get_terrain(&"snow")
		var evade_data := _unit(&"footman").duplicate()
		evade_data.attack = 0
		var stand: Vector2 = _wall_point(arena, outward, radius) - outward * 12.0
		var evader := evade_sim.add_unit(evade_data, _strike(), BattleUnit.Team.FRIENDLY, stand)
		var bystander := _unit(&"slimebug").duplicate()
		bystander.attack = 0
		bystander.move_speed = 0.0
		evade_sim.add_unit(bystander, _strike(), BattleUnit.Team.ENEMY, arena.get_center())
		var evade_profile := _warning_bomb()
		evade_profile.fuse_duration = 2.2
		evade_profile.snow_slide_distance = 0.0
		evade_sim.launch_fire_bomb(stand - outward * 90.0, stand - outward * 20.0, evade_profile)
		_tick_for(evade_sim, 0.8)
		var fled: float = (evader.position - stand).dot(outward)
		_check("hazard evasion near the %s edge cannot leave the battlefield" % _edge_name(outward), evader.bounds_entered and _on_battlefield(evader.position, evader.radius) and fled > 2.0)

	for outward in edges:
		var chase := BattleSimulation.new(arena)
		var tough_archer: UnitData = _unit(&"archer").duplicate()
		tough_archer.max_health = 500
		var tough_goblin: UnitData = _unit(&"slimebug").duplicate()
		tough_goblin.max_health = 500
		var near := arena.get_center()
		if outward.x < 0.0:
			near.x = arena.position.x + 160.0
		elif outward.x > 0.0:
			near.x = arena.end.x - 160.0
		if outward.y < 0.0:
			near.y = arena.position.y + 160.0
		elif outward.y > 0.0:
			near.y = arena.end.y - 160.0
		var archer_ids: Array[int] = []
		for point in FormationLayout.positions(line, 6, Vector2.RIGHT, near):
			archer_ids.append(chase.add_unit(tough_archer, _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, point).id)
		var archers := chase.add_group(line, Vector2.RIGHT, archer_ids, EngagementDoctrine.Kind.DISCIPLINED)
		var goblin_ids: Array[int] = []
		for point in FormationLayout.positions(line, 6, Vector2.LEFT, near - outward * 220.0):
			goblin_ids.append(chase.add_unit(tough_goblin, _strike(), BattleUnit.Team.ENEMY, point).id)
		var hunters := chase.add_group(line, -outward, goblin_ids, EngagementDoctrine.Kind.DISCIPLINED)
		var held := archers.anchor
		var armed := false
		var drift := 0.0
		var pursuit_near := INF
		var pursuit_grew := 0.0
		var inside := true
		var saw_lock := false
		var stayed_locked := true
		for _step in 60 * 8:
			if chase.result != BattleSimulation.Result.ONGOING:
				break
			chase.tick()
			if hunters.strategic_group_id == archers.id:
				saw_lock = true
			elif saw_lock:
				stayed_locked = false
			for unit in chase.units:
				if unit.alive and unit.bounds_entered and not _on_battlefield(unit.position, unit.radius):
					inside = false
			if not armed and _nearest_margin(chase, BattleUnit.Team.FRIENDLY) < 2.0:
				armed = true
				held = archers.anchor
				pursuit_near = hunters.anchor.distance_to(archers.anchor)
			elif armed:
				drift = maxf(drift, archers.anchor.distance_to(held))
				var gap: float = hunters.anchor.distance_to(archers.anchor)
				pursuit_near = minf(pursuit_near, gap)
				pursuit_grew = maxf(pursuit_grew, gap - pursuit_near)
		_check("archers stay on the %s edge and the pursuit does not fall back" % _edge_name(outward), armed and inside and saw_lock and stayed_locked and drift < 30.0 and pursuit_grew < 30.0, "drift %.1f pursuit %.1f" % [drift, pursuit_grew])


func _wall_point(arena: Rect2, outward: Vector2, radius: float) -> Vector2:
	var point := arena.get_center()
	if outward.x < 0.0:
		point.x = arena.position.x + radius
	elif outward.x > 0.0:
		point.x = arena.end.x - radius
	if outward.y < 0.0:
		point.y = arena.position.y + radius
	elif outward.y > 0.0:
		point.y = arena.end.y - radius
	return point


func _edge_name(outward: Vector2) -> String:
	if outward.x < 0.0:
		return "left"
	if outward.x > 0.0:
		return "right"
	if outward.y < 0.0:
		return "top"
	return "bottom"


func _nearest_margin(sim: BattleSimulation, team: BattleUnit.Team) -> float:
	var nearest := INF
	var arena := sim.arena
	for unit in sim.units:
		if not unit.alive or unit.team != team:
			continue
		var left: float = unit.position.x - (arena.position.x + unit.radius)
		var right: float = arena.end.x - unit.radius - unit.position.x
		var top: float = unit.position.y - (arena.position.y + unit.radius)
		var bottom: float = arena.end.y - unit.radius - unit.position.y
		nearest = minf(nearest, minf(minf(left, right), minf(top, bottom)))
	return nearest


func _on_battlefield(point: Vector2, body_radius: float) -> bool:
	var arena := BattleSetup.ARENA
	return point.x >= arena.position.x + body_radius - 0.05 \
		and point.x <= arena.end.x - body_radius + 0.05 \
		and point.y >= arena.position.y + body_radius - 0.05 \
		and point.y <= arena.end.y - body_radius + 0.05


func _park_ranged(unit_id: StringName, ability_id: StringName, at: Vector2, grouped: bool) -> Dictionary:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var data: UnitData = _unit(unit_id).duplicate()
	data.move_speed = 0.0
	var shooter := sim.add_unit(data, _content.get_ability(ability_id), BattleUnit.Team.FRIENDLY, at)
	var group: FormationGroup = null
	if grouped:
		group = sim.add_group(_formation(&"line"), Vector2.RIGHT, [shooter.id], EngagementDoctrine.Kind.DISCIPLINED)
	return {"sim": sim, "shooter": shooter, "group": group}


func _anchor_shift(unit_id: StringName, ability_id: StringName, at: Vector2, enemy_at: Vector2, seconds: float) -> float:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var shooter := sim.add_unit(_unit(unit_id), _content.get_ability(ability_id), BattleUnit.Team.FRIENDLY, at)
	shooter.cooldown_remaining = 30.0
	var group := sim.add_group(_formation(&"line"), Vector2.RIGHT, [shooter.id], EngagementDoctrine.Kind.DISCIPLINED)
	_still_goblin(sim, enemy_at)
	var before := group.anchor.x
	_tick_for(sim, seconds)
	return group.anchor.x - before


func _still_goblin(sim: BattleSimulation, at: Vector2) -> BattleUnit:
	var data: UnitData = _unit(&"slimebug").duplicate()
	data.move_speed = 0.0
	return sim.add_unit(data, _strike(), BattleUnit.Team.ENEMY, at)


func _test_ranged_weapon_choice() -> void:
	print("--- ranged weapon choice ---")
	var behind := _park_ranged(&"archer", &"shoot", Vector2(400.0, 400.0), true)
	var behind_sim: BattleSimulation = behind["sim"]
	var behind_archer: BattleUnit = behind["shooter"]
	var behind_far := _still_goblin(behind_sim, Vector2(800.0, 400.0))
	var behind_near := _still_goblin(behind_sim, Vector2(280.0, 400.0))
	behind_archer.target_id = behind_far.id
	behind_sim.tick()
	_check(
		"an archer whose target leaves range takes the enemy already in reach behind them",
		behind_archer.target_id == behind_near.id and behind_far.alive
	)

	var aside := _park_ranged(&"archer", &"shoot", Vector2(400.0, 400.0), true)
	var aside_sim: BattleSimulation = aside["sim"]
	var aside_archer: BattleUnit = aside["shooter"]
	var aside_far := _still_goblin(aside_sim, Vector2(900.0, 400.0))
	var aside_flank := _still_goblin(aside_sim, Vector2(520.0, 600.0))
	aside_archer.target_id = aside_far.id
	aside_sim.tick()
	_check(
		"an in-range enemy outside the lane is eligible",
		aside_archer.target_id == aside_flank.id
	)

	var kept := _park_ranged(&"archer", &"shoot", Vector2(400.0, 400.0), true)
	var kept_sim: BattleSimulation = kept["sim"]
	var kept_archer: BattleUnit = kept["shooter"]
	var kept_mark := _still_goblin(kept_sim, Vector2(620.0, 400.0))
	_still_goblin(kept_sim, Vector2(470.0, 400.0))
	kept_archer.target_id = kept_mark.id
	_tick_for(kept_sim, 2.0)
	_check(
		"an archer keeps a target that is still in range when a closer enemy approaches",
		kept_archer.target_id == kept_mark.id
	)

	var open := BattleSimulation.new(BattleSetup.ARENA)
	var open_data: UnitData = _unit(&"archer").duplicate()
	open_data.move_speed = 75.0
	var open_archer := open.add_unit(open_data, _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	var open_group := open.add_group(_formation(&"line"), Vector2.RIGHT, [open_archer.id], EngagementDoctrine.Kind.DISCIPLINED)
	var open_enemy := _still_goblin(open, Vector2(1100.0, 400.0))
	var open_anchor := open_group.anchor.x
	_tick_for(open, 1.0)
	var open_slot := open_archer.position.distance_to(open_group.slot_position(open_archer.home_offset))
	_check(
		"with nobody in range the archer keeps the far target and the formation still closes",
		open_archer.target_id == open_enemy.id and open.projectiles.is_empty() and open_group.anchor.x > open_anchor + 40.0 and open_slot < 36.0
	)

	var engine := _park_ranged(&"ballista", &"ballista_shot", Vector2(300.0, 400.0), true)
	var engine_sim: BattleSimulation = engine["sim"]
	var engine_unit: BattleUnit = engine["shooter"]
	var engine_far := _still_goblin(engine_sim, Vector2(1400.0, 400.0))
	var engine_near := _still_goblin(engine_sim, Vector2(150.0, 400.0))
	engine_unit.target_id = engine_far.id
	engine_sim.tick()
	var engine_kept := _park_ranged(&"ballista", &"ballista_shot", Vector2(300.0, 400.0), true)
	var engine_kept_sim: BattleSimulation = engine_kept["sim"]
	var engine_kept_unit: BattleUnit = engine_kept["shooter"]
	var engine_mark := _still_goblin(engine_kept_sim, Vector2(700.0, 400.0))
	var engine_closer := _still_goblin(engine_kept_sim, Vector2(420.0, 400.0))
	engine_kept_unit.target_id = engine_mark.id
	engine_kept_unit.cooldown_remaining = 30.0
	engine_kept_sim.tick()
	var crowded := _park_ranged(&"ballista", &"ballista_shot", Vector2(400.0, 400.0), true)
	var crowded_sim: BattleSimulation = crowded["sim"]
	var crowded_engine: BattleUnit = crowded["shooter"]
	var crowded_far := _still_goblin(crowded_sim, Vector2(642.0, 400.0))
	var crowded_near := _still_goblin(crowded_sim, Vector2(627.0, 400.0))
	var crowded_mate := crowded_sim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(100.0, 400.0))
	crowded_mate.move_speed = 0.0
	crowded_mate.target_id = crowded_near.id
	crowded_engine.target_id = crowded_far.id
	crowded_engine.cooldown_remaining = 30.0
	crowded_sim.tick()
	_check(
		"a Ballista switches to a meaningfully closer enemy inside weapon reach",
		engine_unit.target_id == engine_near.id and engine_kept_unit.target_id == engine_closer.id and crowded_engine.target_id == crowded_far.id
	)

	var fallen := _park_ranged(&"ballista", &"ballista_shot", Vector2(400.0, 400.0), true)
	var fallen_sim: BattleSimulation = fallen["sim"]
	var fallen_engine: BattleUnit = fallen["shooter"]
	var fallen_mark := _still_goblin(fallen_sim, Vector2(700.0, 400.0))
	var fallen_flank := _still_goblin(fallen_sim, Vector2(520.0, 600.0))
	_still_goblin(fallen_sim, Vector2(1400.0, 400.0))
	fallen_engine.target_id = fallen_mark.id
	fallen_engine.cooldown_remaining = 30.0
	fallen_engine.attack_motion_remaining = 0.5
	_kill(fallen_sim, fallen_mark)
	fallen_sim.tick()
	var waited := fallen_engine.target_id != fallen_flank.id and fallen_engine.attack_motion_remaining > 0.0
	fallen_engine.attack_motion_remaining = 0.0
	fallen_sim.tick()
	_check(
		"a Ballista takes an in-range enemy on the tick its target dies",
		waited and fallen_engine.target_id == fallen_flank.id
	)

	var loose := _park_ranged(&"archer", &"shoot", Vector2(400.0, 400.0), false)
	var loose_sim: BattleSimulation = loose["sim"]
	var loose_archer: BattleUnit = loose["shooter"]
	var loose_far := _still_goblin(loose_sim, Vector2(800.0, 400.0))
	var loose_near := _still_goblin(loose_sim, Vector2(280.0, 400.0))
	loose_archer.target_id = loose_far.id
	loose_sim.tick()
	_check(
		"an ungrouped archer also takes the enemy already in reach",
		loose_archer.target_id == loose_near.id and loose_archer.group_id == BattleUnit.NO_GROUP
	)

	var ordered := _park_ranged(&"archer", &"shoot", Vector2(200.0, 400.0), true)
	var ordered_sim: BattleSimulation = ordered["sim"]
	var ordered_archer: BattleUnit = ordered["shooter"]
	BattleSetup.attach_objective(ordered_sim, _objective_data(100, Vector2(1000.0, 400.0)))
	_still_goblin(ordered_sim, Vector2(450.0, 400.0))
	ordered_sim.tick()
	var wagon := Vector2(400.0, 385.0)
	var guard := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(guard, _protect_data(80, wagon, 30.0))
	var raider := _still_goblin(guard, wagon + Vector2(40.0, 0.0))
	var guard_archer := guard.add_unit(_unit(&"archer"), _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, Vector2(200.0, 400.0))
	var guard_group := guard.add_group(_formation(&"line"), Vector2.RIGHT, [guard_archer.id], EngagementDoctrine.Kind.DISCIPLINED)
	guard.tick()
	var siege_order := _park_ranged(&"ballista", &"ballista_shot", Vector2(200.0, 400.0), true)
	var siege_order_sim: BattleSimulation = siege_order["sim"]
	var siege_order_unit: BattleUnit = siege_order["shooter"]
	BattleSetup.attach_objective(siege_order_sim, _objective_data(100, Vector2(1000.0, 400.0)))
	_still_goblin(siege_order_sim, Vector2(450.0, 400.0))
	siege_order_sim.tick()
	_check(
		"a destroy objective and a protect order are not replaced by the weapon-reach search",
		ordered_archer.target_id == BattleUnit.OBJECTIVE_TARGET and raider.target_id == BattleUnit.OBJECTIVE_TARGET and guard_group.strategic_defend and guard_group.strategic_point == wagon and siege_order_unit.target_id == BattleUnit.OBJECTIVE_TARGET
	)

	var held_anchor := _anchor_shift(&"ballista", &"ballista_shot", Vector2(220.0, 400.0), Vector2(662.0, 400.0), 1.0)
	var closing_anchor := _anchor_shift(&"ballista", &"ballista_shot", Vector2(200.0, 400.0), Vector2(1142.0, 400.0), 1.0)
	var reach_stop := _anchor_shift(&"ballista", &"ballista_shot", Vector2(200.0, 400.0), Vector2(1052.0, 400.0), 1.0)
	var retreat_anchor := _anchor_shift(&"ballista", &"ballista_shot", Vector2(500.0, 400.0), Vector2(622.0, 400.0), 1.0)
	var archer_close := _anchor_shift(&"archer", &"shoot", Vector2(200.0, 400.0), Vector2(448.0, 400.0), 1.0)
	var bucket_close := _anchor_shift(&"scumbucket", &"sludge", Vector2(200.0, 400.0), Vector2(418.0, 400.0), 1.0)
	var queen_close := _anchor_shift(&"scumqueen", &"scumqueen_throw", Vector2(200.0, 400.0), Vector2(456.0, 400.0), 1.0)
	_check(
		"a Ballista holds while an enemy is inside weapon reach and advances only beyond it",
		absf(held_anchor) < 1.0 and closing_anchor > 30.0 and closing_anchor < 50.0 and reach_stop > 6.0 and reach_stop < 14.0
	)
	_check(
		"a Ballista still retreats inside its preferred-distance band",
		retreat_anchor < -25.0
	)
	_check(
		"archers, Scumbucket, and Scumqueen still close to their preferred distance",
		archer_close > 20.0 and bucket_close > 20.0 and queen_close > 20.0,
		"archer %.1f bucket %.1f queen %.1f" % [archer_close, bucket_close, queen_close]
	)


func _ranged_field(archer_speed: float, enemy_speed: float, archer_at: Vector2, enemy_at: Vector2, doctrine: int, count: int) -> BattleSimulation:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	var archer_data: UnitData = _unit(&"archer").duplicate()
	archer_data.move_speed = archer_speed
	var goblin_data: UnitData = _unit(&"slimebug").duplicate()
	goblin_data.move_speed = enemy_speed
	var ids: Array = []
	for point in FormationLayout.positions(_formation(&"line"), count, Vector2.RIGHT, archer_at):
		ids.append(sim.add_unit(archer_data, _content.get_ability(&"shoot"), BattleUnit.Team.FRIENDLY, point).id)
	sim.add_group(_formation(&"line"), Vector2.RIGHT, ids, doctrine)
	var enemy := sim.add_unit(goblin_data, _strike(), BattleUnit.Team.ENEMY, enemy_at)
	sim.add_group(_formation(&"line"), Vector2.LEFT, [enemy.id], EngagementDoctrine.Kind.DISCIPLINED)
	return sim


func _pair_edge(left: BattleUnit, right: BattleUnit) -> float:
	return left.position.distance_to(right.position) - left.radius - right.radius


func _test_army_casualties() -> void:
	print("--- persistent army casualties ---")
	var session := GameSession.new(1)
	var before := session.army.to_dict()
	var preview := BattleSetup.create_battle(_content, session.army, _field(session.army, [&"footman"]), &"goblin", 2)
	_check("building a battle does not change the army", session.army.to_dict() == before and preview.friendly_survivors().get(&"footman", 0) == 3 and not preview.friendly_survivors().has(&"slimebug"))

	var footmen: Array[BattleUnit] = []
	var enemies: Array[BattleUnit] = []
	for unit in preview.units:
		if unit.team == BattleUnit.Team.FRIENDLY:
			footmen.append(unit)
		else:
			enemies.append(unit)
	_kill(preview, footmen[0])
	for enemy in enemies:
		_kill(preview, enemy)
	_finish(preview, BattleSimulation.Result.VICTORY)
	var survivors: Dictionary = preview.friendly_survivors()
	var entered: Dictionary = preview.friendly_entered()
	_check("the report counts living friendlies and keeps a wiped type's key only when that type fought", survivors[&"footman"] == 2 and entered[&"footman"] == 3 and not survivors.has(&"slimebug"))
	_check("enemy soldiers are absent from the friendly report", enemies.size() == 2 and not survivors.has(&"goblin"))
	var gm = _gm()
	var saved_session: GameSession = gm.session
	gm.session = session
	_check("an ongoing battle is not committed", not gm.commit_finished_battle(BattleSetup.create_battle(_content, session.army, _field(session.army, [&"footman"]), &"goblin", 1)) and session.army.get_owned(&"footman") == 3)
	_check("victory writes the survivors once", gm.commit_finished_battle(preview) and session.army.get_owned(&"footman") == 2 and session.army.get_owned(&"slimebug") == 5)
	_check("a repeated completion does not subtract again", not gm.commit_finished_battle(preview) and session.army.get_owned(&"footman") == 2)
	var next := BattleSetup.create_battle(_content, session.army, _field(session.army, [&"footman"]), &"goblin", 1)
	var full_health := true
	for unit in next.units:
		if unit.team == BattleUnit.Team.FRIENDLY and (unit.health != unit.max_health or unit.data.id != &"footman"):
			full_health = false
	_check("the next battle fields the reconciled army at full health", next.alive_count(BattleUnit.Team.FRIENDLY) == 2 and full_health)
	_kill(next, next.units[0])
	_finish(next, BattleSimulation.Result.VICTORY)
	_check("a later battle commits only its own losses", gm.commit_finished_battle(next) and session.army.get_owned(&"footman") == 1)
	_check("the earlier battle cannot change the army again", not gm.commit_finished_battle(preview) and session.army.get_owned(&"footman") == 1 and session.army.get_owned(&"slimebug") == 5)

	var mixed := GameSession.new(2)
	var both := BattleSetup.create_battle(_content, mixed.army, _field(mixed.army, [&"footman", &"slimebug"]), &"goblin", 1)
	var killed_foot := false
	var killed_goblins := 0
	for unit in both.units:
		if unit.team == BattleUnit.Team.ENEMY:
			_kill(both, unit)
		elif unit.data.id == &"footman" and not killed_foot:
			_kill(both, unit)
			killed_foot = true
		elif unit.data.id == &"slimebug" and killed_goblins < 2:
			_kill(both, unit)
			killed_goblins += 1
	_finish(both, BattleSimulation.Result.VICTORY)
	gm.session = mixed
	_check("each type loses only its own dead", gm.commit_finished_battle(both) and mixed.army.get_owned(&"footman") == 2 and mixed.army.get_owned(&"slimebug") == 3)

	var wiped := GameSession.new(3)
	wiped.army.set_owned(&"slimebug", 4)
	var wipe := BattleSetup.create_battle(_content, wiped.army, _field(wiped.army, [&"footman"]), &"goblin", 1)
	for unit in wipe.units:
		if unit.team == BattleUnit.Team.FRIENDLY:
			_kill(wipe, unit)
		else:
			_kill(wipe, unit)
	_check("a wiped friendly side is still reported, at zero", wipe.friendly_survivors()[&"footman"] == 0 and wipe.friendly_entered()[&"footman"] == 3 and not wipe.friendly_survivors().has(&"slimebug"))
	_finish(wipe, BattleSimulation.Result.DEFEAT)
	gm.session = wiped
	_check("defeat removes the dead and leaves the reserve", gm.commit_finished_battle(wipe) and wiped.army.get_owned(&"footman") == 0 and wiped.army.get_owned(&"slimebug") == 4)
	_check("defeat does not pay or close the node", wiped.provisions == GameSession.STARTING_PROVISIONS and not wiped.campaign.resolved)
	_check("committing that defeat again changes nothing", not gm.commit_finished_battle(wipe) and wiped.army.get_owned(&"slimebug") == 4)

	var reinforced := GameSession.new(4)
	reinforced.army.set_owned(&"slimebug", 3)
	var field := BattleSetup.create_battle(_content, reinforced.army, _field(reinforced.army, [&"footman"]), &"goblin", 1)
	var added: int = BattleSetup.add_reinforcements(field, _content, reinforced.army, &"slimebug")
	var dropped := 0
	for unit in field.units:
		if unit.team == BattleUnit.Team.ENEMY:
			_kill(field, unit)
		elif unit.data.id == &"slimebug" and dropped < 1:
			_kill(field, unit)
			dropped += 1
	_finish(field, BattleSimulation.Result.VICTORY)
	_check("reinforcements are part of who entered", added == 3 and field.friendly_entered()[&"slimebug"] == 3 and field.friendly_survivors()[&"slimebug"] == 2)
	gm.session = reinforced
	var owned_before_commit := reinforced.army.get_owned(&"slimebug")
	_check("reinforcement casualties reduce only the soldiers who entered", owned_before_commit == 3 and gm.commit_finished_battle(field) and reinforced.army.get_owned(&"slimebug") == 2 and reinforced.army.get_owned(&"footman") == 3)

	var hiring := GameSession.new(5)
	hiring.provisions = 100
	var hire_fight := BattleSetup.create_battle(_content, hiring.army, _field(hiring.army, [&"footman"]), &"goblin", 1)
	var hire_dead := 0
	for unit in hire_fight.units:
		if unit.team == BattleUnit.Team.ENEMY:
			_kill(hire_fight, unit)
		elif unit.data.id == &"slimebug" and hire_dead < 2:
			_kill(hire_fight, unit)
			hire_dead += 1
	# Goblins are the reserve, so put two of them on the field as reinforcements.
	_check("the hiring fight has not touched the army yet", hiring.army.get_owned(&"slimebug") == 5)
	var hire_added: int = BattleSetup.add_reinforcements(hire_fight, _content, hiring.army, &"slimebug")
	hire_dead = 0
	for unit in hire_fight.units:
		if unit.data.id == &"slimebug" and unit.alive and hire_dead < 2:
			_kill(hire_fight, unit)
			hire_dead += 1
	_finish(hire_fight, BattleSimulation.Result.VICTORY)
	gm.session = hiring
	_check("two dead recruits-to-be leave three goblins", hire_added == 5 and gm.commit_finished_battle(hire_fight) and hiring.army.get_owned(&"slimebug") == 3)
	var bought: GameSession.TradeResult = hiring.trade(_offer(&"slimebug", 2, 10))
	_check("recruiting two after the loss returns the population to five", bought == GameSession.TradeResult.OK and hiring.army.get_owned(&"slimebug") == 5 and hiring.provisions == 90)
	var refused: GameSession.TradeResult = hiring.trade(_offer(&"slimebug", 40, 10))
	_check("the population cap still rejects a bundle that would not fit", refused == GameSession.TradeResult.WOULD_EXCEED_CAP and hiring.army.get_owned(&"slimebug") == 5 and hiring.provisions == 90)

	var paid := GameSession.new(6)
	var start := _map_node(&"start", MapNodeData.Type.BATTLE, [])
	start.enemy_count = 1
	paid.campaign.enter_region(_region(&"start", [start]))
	paid.campaign.select_node(&"start")
	var won := BattleSetup.create_encounter_battle(_content, paid.army, paid.campaign.get_current_node(), _field(paid.army, [&"footman"]))
	for unit in won.units:
		if unit.team == BattleUnit.Team.ENEMY or unit.id == 0:
			_kill(won, unit)
	_finish(won, BattleSimulation.Result.VICTORY)
	gm.session = paid
	_check("a campaign victory records casualties and still pays once", gm.commit_finished_battle(won) and paid.army.get_owned(&"footman") == 2 and paid.resolve_current_encounter() == 15 and paid.resolve_current_encounter() == 0 and paid.provisions == 75)
	gm.session = saved_session


func _test_battle_release() -> void:
	print("--- battle release ---")
	var released := 0
	for _i in 20:
		var sim := BattleSetup.create_first_battle(_content)
		var seen := {}
		sim.unit_died.connect(func(unit_id): seen[unit_id] = true)
		sim.tick()
		var watcher: WeakRef = weakref(sim)
		sim = null
		if watcher.get_ref() == null:
			released += 1
	_check("finished battle objects are released after the simulation is dropped", released == 20)


func _test_battle_objectives() -> void:
	print("--- battle objectives ---")
	var army := GameSession.new().army
	var plain := MapNodeData.new()
	plain.enemy_id = &"goblin"
	plain.enemy_count = 1
	var elimination := BattleSetup.create_encounter_battle(_content, army, plain, _field(army, [&"footman"]))
	_check("encounters without an objective default to Elimination", elimination.objective == null)
	var named := MapNodeData.new()
	named.enemy_id = &"goblin"
	named.enemy_count = 1
	var elimination_data := BattleObjectiveData.new()
	elimination_data.kind = BattleObjectiveData.Kind.ELIMINATION
	named.objective = elimination_data
	_check("an Elimination definition adds no objective entity", BattleSetup.create_encounter_battle(_content, army, named, _field(army, [&"footman"])).objective == null)
	_run_to_end(elimination)
	_check("Elimination still wins by defeating every enemy", elimination.result == BattleSimulation.Result.VICTORY)

	var loaded := _objective_battle(48, Vector2(1100, 385), 1)
	_check("a Destroy Objective loads with its health and position", loaded.objective != null and loaded.objective.id == &"relic" and loaded.objective.display_name == "Relic" and loaded.objective.health == 48 and loaded.objective.max_health == 48 and loaded.objective.position == Vector2(1100, 385) and not loaded.objective.destroyed)

	var damage_log: Array[int] = []
	var destroyed_log: Array[int] = []
	var ended_log: Array[int] = []
	var at := Vector2(700, 385)
	var fight := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(fight, _objective_data(80, at))
	var soldier := fight.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, at + Vector2(-50, 0))
	fight.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(200, 160))
	fight.objective_damaged.connect(func(_id, amount, _health): damage_log.append(amount))
	fight.objective_destroyed.connect(func(_id): destroyed_log.append(1))
	fight.battle_ended.connect(func(_r): ended_log.append(1))
	var hit: int = soldier.attack + soldier.ability_power
	_through_contact(fight, 20)
	_check("a soldier targets and damages the objective while enemies live", soldier.target_id == BattleUnit.OBJECTIVE_TARGET and fight.objective.health == 80 - hit and fight.alive_count(BattleUnit.Team.ENEMY) == 1 and fight.result == BattleSimulation.Result.ONGOING)
	_check("objective damage is signalled and destruction is not", damage_log.size() == 1 and damage_log[0] == hit and destroyed_log.is_empty() and ended_log.is_empty())

	var grouped := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(grouped, _objective_data(80, at))
	var member := grouped.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, at + Vector2(-50, 0))
	grouped.add_group(_content.get_formation(&"line"), Vector2.RIGHT, [member.id])
	grouped.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(200, 160))
	_through_contact(grouped, 20)
	_check("a formed soldier can attack the objective", member.target_id == BattleUnit.OBJECTIVE_TARGET and grouped.objective.health < grouped.objective.max_health)

	var watcher := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(watcher, _objective_data(80, Vector2(1100, 385)))
	watcher.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(440, 385))
	var friendly := watcher.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400, 385))
	watcher.tick()
	var enemy_unit: BattleUnit = watcher.units[0]
	_check("enemy soldiers do not target the objective", enemy_unit.team == BattleUnit.Team.ENEMY and enemy_unit.target_id != BattleUnit.OBJECTIVE_TARGET and friendly.target_id != BattleUnit.OBJECTIVE_TARGET)

	var closing := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(closing, _objective_data(hit, at))
	var breaker := closing.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, at + Vector2(-50, 0))
	closing.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(200, 160))
	var broke: Array[int] = []
	closing.objective_destroyed.connect(func(_id): broke.append(1))
	_through_contact(closing, 20)
	_check("destroying the objective wins while enemies remain", closing.objective.destroyed and closing.objective.health == 0 and closing.alive_count(BattleUnit.Team.ENEMY) == 1 and closing.result == BattleSimulation.Result.VICTORY and broke.size() == 1 and breaker.alive)

	var held := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(held, _objective_data(200, Vector2(1100, 385)))
	held.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400, 385))
	var frail: UnitData = _unit(&"slimebug").duplicate()
	frail.max_health = 1
	held.add_unit(frail, _strike(), BattleUnit.Team.ENEMY, Vector2(430, 385))
	_through_contact(held, 20)
	_check("killing every enemy does not win while the objective lives", held.alive_count(BattleUnit.Team.ENEMY) == 0 and not held.objective.destroyed and held.result == BattleSimulation.Result.ONGOING)

	var sealed := MapNodeData.new()
	sealed.enemy_id = &"goblin"
	sealed.enemy_count = 1
	sealed.counter_response_delay = 0.5
	var reserves: Array[ReinforcementStack] = [_reserve_stack(3)]
	sealed.reserve_stacks = reserves
	sealed.objective = _objective_data(hit, at)
	var wave := _enemy_wave(2.0, &"line", 4, Vector2.ZERO)
	var waves: Array[ReinforcementWaveData] = [wave]
	sealed.reinforcement_waves = waves
	var sealed_fight := BattleSetup.create_encounter_battle(_content, army, sealed, _field(army, [&"footman"]))
	var opener: BattleUnit = sealed_fight.units.filter(func(u): return u.team == BattleUnit.Team.FRIENDLY)[0]
	opener.position = at + Vector2(-50, 0)
	opener.target_id = BattleUnit.NO_TARGET
	sealed_fight.objective.health = opener.attack + opener.ability_power
	_through_contact(sealed_fight, 20)
	var frozen: int = sealed_fight.units.size()
	_check("objective victory is immediate", sealed_fight.result == BattleSimulation.Result.VICTORY and sealed_fight.alive_count(BattleUnit.Team.ENEMY) > 0)
	_tick_for(sealed_fight, 8.0)
	_check("no wave or counter reserve spawns after objective victory", sealed_fight.units.size() == frozen and sealed_fight.release_due_waves() == 0 and sealed_fight.release_counter_reinforcement() == 0)

	var lost := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(lost, _objective_data(200, Vector2(1100, 200)))
	var fragile: UnitData = _unit(&"footman").duplicate()
	fragile.max_health = 1
	var brute: UnitData = _unit(&"slimebug").duplicate()
	brute.attack = 40
	lost.add_unit(fragile, _strike(), BattleUnit.Team.FRIENDLY, Vector2(500, 385))
	lost.add_unit(brute, _strike(), BattleUnit.Team.ENEMY, Vector2(530, 385))
	var defeats: Array[int] = []
	lost.battle_ended.connect(func(result):
		if result == BattleSimulation.Result.DEFEAT:
			defeats.append(1)
	)
	_through_contact(lost, 40)
	_check("defeat is unchanged while an objective still stands", lost.result == BattleSimulation.Result.DEFEAT and not lost.objective.destroyed and defeats.size() == 1)

	var region: RegionData = _content.get_region(&"region_1")
	var lich := region.find_node(&"lich")
	var phylactery := lich.objective
	var line: FormationData = _content.get_formation(&"line")
	var placed := BattleSetup.enemy_formation_positions(line, lich.enemy_count)
	var clear := true
	var in_front := true
	for point in placed:
		var gap: float = point.distance_to(phylactery.position)
		if gap <= phylactery.radius + BattleUnit.DEFAULT_RADIUS:
			clear = false
		if point.x >= phylactery.position.x:
			in_front = false
	var arena := BattleSetup.ARENA
	var inside: bool = phylactery.position.x > arena.get_center().x and phylactery.position.x + phylactery.radius < arena.end.x and phylactery.position.y - phylactery.radius > arena.position.y and phylactery.position.y + phylactery.radius < arena.end.y
	_check("the Lich encounter loads a Phylactery objective", lich != null and lich.type == MapNodeData.Type.BATTLE and lich.display_name == "The Lich's Phylactery" and phylactery.kind == BattleObjectiveData.Kind.DESTROY and phylactery.id == &"phylactery" and phylactery.display_name == "Phylactery")
	_check("the Phylactery sits in the enemy half, inside the arena", inside, str(phylactery.position))
	_check("enemy formations stand in front of the Phylactery without overlapping it", clear and in_front and placed.size() == lich.enemy_count)
	var reserve_total := 0
	for stack in lich.reserve_stacks:
		reserve_total += stack.count
	_check("the Lich has a finite reserve pool and a counter delay", lich.reserve_stacks.size() == 2 and reserve_total == 4 and lich.counter_response_delay == 10.0)
	var lich_sim := BattleSetup.create_encounter_battle(_content, army, lich, _field(army, [&"footman"]))
	_check("the opening army excludes the Phylactery from the soldier count", lich_sim.alive_count(BattleUnit.Team.ENEMY) == lich.enemy_count and lich_sim.objective.position == phylactery.position and lich_sim.objective.health == phylactery.max_health)
	var friendly_ids: Array[int] = []
	for unit in lich_sim.units:
		if unit.team == BattleUnit.Team.FRIENDLY:
			friendly_ids.append(unit.id)
	lich_sim.add_group(line, Vector2.RIGHT, friendly_ids)
	lich_sim.elapsed = lich.counter_response_delay
	var before: int = lich_sim.units.size()
	var first_wave: int = lich_sim.release_counter_reinforcement()
	lich_sim.elapsed += lich.counter_response_delay
	var second_wave: int = lich_sim.release_counter_reinforcement()
	var third_wave: int = lich_sim.release_counter_reinforcement()
	_check("Lich reserves are consumed once and then stop", first_wave == 2 and second_wave == 2 and third_wave == 0 and lich_sim.units.size() == before + reserve_total)
	var spent: int = lich_sim.units.size()
	lich_sim.objective.health = 1
	var striker: BattleUnit = lich_sim.units[friendly_ids[0]]
	striker.group_id = BattleUnit.NO_GROUP
	striker.position = lich_sim.objective.position + Vector2(-50, 0)
	striker.target_id = BattleUnit.NO_TARGET
	_through_contact(lich_sim, 20)
	_check("destroying the Phylactery stops any further reserves", lich_sim.result == BattleSimulation.Result.VICTORY and lich_sim.units.size() == spent)
	_check("the original first battle is unchanged", region.find_node(&"start").enemy_count == 2 and region.find_node(&"start").objective == null and region.find_node(&"start").next_ids.size() == 3)

	var payer := GameSession.new()
	payer.campaign.enter_region(region)
	for node_id: StringName in [&"start", &"a1", &"a2", &"merge", &"camp", &"gate", &"lich"]:
		payer.campaign.select_node(node_id)
		if node_id != &"lich":
			payer.resolve_current_encounter()
	var paid: int = payer.resolve_current_encounter()
	var again: int = payer.resolve_current_encounter()
	_check("the Lich pays its battle reward exactly once", payer.reward_for(lich) == 15 and paid == 15 and again == 0 and payer.campaign.resolved)


func _protect_data(health: int, at: Vector2, duration: float) -> BattleObjectiveData:
	var data := BattleObjectiveData.new()
	data.id = &"wagon"
	data.display_name = "Wagon"
	data.kind = BattleObjectiveData.Kind.PROTECT
	data.max_health = health
	data.radius = 26.0
	data.position = at
	data.survival_duration = duration
	return data


func _test_protect_objective() -> void:
	print("--- protect objective ---")
	var at := Vector2(400.0, 385.0)
	var step := BattleSimulation.TICK_SECONDS
	var guard := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(guard, _protect_data(80, at, 2.0))
	var raider := guard.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, at + Vector2(40.0, 0.0))
	guard.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(980.0, 200.0))
	var escort := guard.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(600.0, 385.0))
	var soldier := guard.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(630.0, 385.0))
	var hits: Array[int] = []
	guard.objective_damaged.connect(func(_id, amount, _health): hits.append(amount))
	_through_contact(guard, 40)
	var strike: int = raider.attack + raider.ability_power
	_check("a protect objective keeps its health, place and duration", guard.objective.id == &"wagon" and guard.objective.display_name == "Wagon" and guard.objective.kind == BattleObjectiveData.Kind.PROTECT and guard.objective.max_health == 80 and guard.objective.survival_duration == 2.0 and guard.objective.position == at)
	_check("an enemy in reach attacks the objective and a nearer soldier is fought instead", raider.target_id == BattleUnit.OBJECTIVE_TARGET and guard.objective.health == 80 - strike and hits.size() == 1 and hits[0] == strike and escort.target_id == soldier.id and soldier.alive)

	var held := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(held, _protect_data(200, at, 10.0))
	var lone := held.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(900.0, 385.0))
	held.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(200.0, 160.0))
	_kill(held, lone)
	held.tick()
	_check("killing every enemy does not win before the timer", held.alive_count(BattleUnit.Team.ENEMY) == 0 and held.objective.health == 200 and held.result == BattleSimulation.Result.ONGOING and is_equal_approx(held.elapsed, step))

	var timed := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(timed, _protect_data(200, at, step * 2.0))
	timed.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(900.0, 200.0))
	timed.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(220.0, 160.0))
	timed.tick()
	_check("one tick is not enough survival", timed.result == BattleSimulation.Result.ONGOING and timed.tick_count == 1)
	timed.tick()
	_check("the survival timer wins on the tick it expires", timed.result == BattleSimulation.Result.VICTORY and timed.tick_count == 2 and is_equal_approx(timed.elapsed, step * 2.0) and not timed.objective.destroyed)

	var broken := BattleSimulation.new(BattleSetup.ARENA)
	var contact_ticks := 22
	BattleSetup.attach_objective(broken, _protect_data(strike, at, step * contact_ticks))
	broken.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, at + Vector2(40.0, 0.0))
	broken.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(980.0, 160.0))
	_through_contact(broken, contact_ticks)
	_check("destruction on the timer's tick is a defeat", broken.objective.destroyed and broken.result == BattleSimulation.Result.DEFEAT and broken.tick_count == contact_ticks)

	var fallen := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(fallen, _protect_data(200, Vector2(200.0, 200.0), 30.0))
	var fragile: UnitData = _unit(&"footman").duplicate()
	fragile.max_health = 1
	var brute: UnitData = _unit(&"slimebug").duplicate()
	brute.attack = 40
	fallen.add_unit(fragile, _strike(), BattleUnit.Team.FRIENDLY, Vector2(700.0, 400.0))
	fallen.add_unit(brute, _strike(), BattleUnit.Team.ENEMY, Vector2(730.0, 400.0))
	_through_contact(fallen, 40)
	_check("the player army dying is still a defeat while the objective stands", fallen.result == BattleSimulation.Result.DEFEAT and not fallen.objective.destroyed)

	var sealed := MapNodeData.new()
	sealed.enemy_id = &"goblin"
	sealed.enemy_count = 1
	sealed.counter_response_delay = 0.5
	sealed.objective = _protect_data(200, at, step * 2.0)
	var late := _enemy_wave(5.0, &"line", 3, Vector2.ZERO)
	var late_waves: Array[ReinforcementWaveData] = [late]
	sealed.reinforcement_waves = late_waves
	var stacks: Array[ReinforcementStack] = [_reserve_stack(2)]
	sealed.reserve_stacks = stacks
	var closed := BattleSetup.create_encounter_battle(_content, GameSession.new().army, sealed, _field(GameSession.new().army, [&"footman"]))
	closed.tick()
	closed.tick()
	var frozen: int = closed.units.size()
	_check("protect victory is immediate", closed.result == BattleSimulation.Result.VICTORY)
	_tick_for(closed, 8.0)
	_check("no wave or reserve spawns after a protect battle ends", closed.units.size() == frozen and closed.release_due_waves() == 0 and closed.release_counter_reinforcement() == 0)

	var region: RegionData = _content.get_region(&"region_1")
	var caravan := region.find_node(&"caravan")
	var wagon := caravan.objective
	var line: FormationData = _content.get_formation(&"line")
	var placed := BattleSetup.enemy_formation_positions(line, caravan.enemy_count)
	var clear := true
	for point in placed:
		if point.distance_to(wagon.position) <= wagon.radius + BattleUnit.DEFAULT_RADIUS:
			clear = false
	var arena := BattleSetup.ARENA
	var on_the_friendly_side: bool = wagon.position.x < arena.get_center().x and wagon.position.x - wagon.radius > arena.position.x
	_check("the Pilgrim Caravan encounter loads", caravan.display_name == "The Pilgrim Caravan" and region.find_node(&"lich").next_ids == [&"caravan"] and caravan.next_ids == [&"boss"] and wagon.kind == BattleObjectiveData.Kind.PROTECT and wagon.id == &"caravan" and wagon.survival_duration == 90.0 and wagon.max_health == 160)
	_check("the caravan stands in the friendly half and clear of the enemy line", on_the_friendly_side and clear and placed.size() == caravan.enemy_count, str(wagon.position))
	var reserve_total := 0
	for stack in caravan.reserve_stacks:
		reserve_total += stack.count
	_check("the caravan has one finite reserve stack", caravan.reserve_stacks.size() == 1 and reserve_total == 2 and caravan.counter_response_delay == 12.0)
	var live := BattleSetup.create_prepared_battle(_content, GameSession.new().army, {&"footman": Vector2(400.0, 385.0)}, caravan.enemy_id, caravan.enemy_count, caravan.enemy_stat_multiplier, {&"footman": line}, caravan.enemy_formation_id, caravan.reinforcement_waves, caravan.reserve_stacks, caravan.counter_response_delay, caravan.objective, caravan.terrain_id)
	var opening_size := live.units.size()
	var spawned_at := -1.0
	var ended: Array[int] = []
	live.battle_ended.connect(func(result: BattleSimulation.Result) -> void: ended.append(result))
	while live.result == BattleSimulation.Result.ONGOING and live.elapsed < 20.0:
		live.tick()
		if live.units.size() > opening_size and spawned_at < 0.0:
			spawned_at = live.elapsed
	for unit in live.units:
		if unit.team == BattleUnit.Team.ENEMY and unit.alive:
			_kill(live, unit)
	var cleared := live.alive_count(BattleUnit.Team.ENEMY)
	while live.result == BattleSimulation.Result.ONGOING and live.tick_count < MAX_TICKS:
		live.tick()
	_check("the prepared caravan sends its reserve at 12s and wins at 90s", is_equal_approx(spawned_at, 12.0) and cleared == 0 and live.result == BattleSimulation.Result.VICTORY and is_equal_approx(live.elapsed, 90.0) and ended.size() == 1 and ended[0] == BattleSimulation.Result.VICTORY)

	var victory := GameSession.new(7)
	var won := BattleSetup.create_encounter_battle(_content, victory.army, caravan, _field(victory.army, [&"footman"]))
	var friendly: BattleUnit = won.units.filter(func(u): return u.team == BattleUnit.Team.FRIENDLY)[0]
	_kill(won, friendly)
	for unit in won.units:
		if unit.team == BattleUnit.Team.ENEMY and unit.alive:
			_kill(won, unit)
	won.objective.survival_duration = won.elapsed + step
	won.tick()
	_check("surviving the caravan battle is a victory", won.result == BattleSimulation.Result.VICTORY and won.objective.health == wagon.max_health)
	_check("victory commits the dead footman and pays the node once", victory.commit_battle_population(won.population_token, won.friendly_survivors(), won.friendly_entered()) and victory.army.get_owned(&"footman") == 2 and victory.army.get_owned(&"slimebug") == 5 and victory.campaign.select_node(&"caravan") == false)
	victory.campaign.enter_region(region)
	for node_id: StringName in [&"start", &"b1", &"b2", &"merge", &"camp", &"gate", &"lich", &"caravan"]:
		victory.campaign.select_node(node_id)
	_check("the caravan pays its battle reward exactly once", victory.resolve_current_encounter() == 15 and victory.resolve_current_encounter() == 0 and victory.campaign.resolved)

	var defeat := GameSession.new(8)
	defeat.campaign.enter_region(region)
	defeat.campaign.select_node(&"start")
	defeat.campaign.resolve_current()
	for node_id: StringName in [&"b1", &"b2", &"merge", &"camp", &"gate", &"lich", &"caravan"]:
		defeat.campaign.select_node(node_id)
		if node_id != &"caravan":
			defeat.campaign.resolve_current()
	var lost := BattleSetup.create_encounter_battle(_content, defeat.army, caravan, _field(defeat.army, [&"footman"]))
	var lost_friend: BattleUnit = lost.units.filter(func(u): return u.team == BattleUnit.Team.FRIENDLY)[0]
	_kill(lost, lost_friend)
	lost.objective.health = strike
	var wrecker: BattleUnit = lost.units.filter(func(u): return u.team == BattleUnit.Team.ENEMY)[0]
	wrecker.position = lost.objective.position + Vector2(40.0, 0.0)
	wrecker.target_id = BattleUnit.NO_TARGET
	_through_contact(lost, 40)
	_check("losing the caravan is a defeat and does not resolve the node", lost.result == BattleSimulation.Result.DEFEAT and lost.objective.destroyed and not defeat.campaign.resolved)
	_check("defeat commits that battle's casualties and pays nothing", defeat.commit_battle_population(lost.population_token, lost.friendly_survivors(), lost.friendly_entered()) and defeat.army.get_owned(&"footman") == 2 and defeat.provisions == GameSession.STARTING_PROVISIONS and not defeat.campaign.resolved)


func _test_objective_targeting() -> void:
	print("--- objective targeting ---")
	var at := Vector2(980.0, 380.0)
	var march := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(march, _objective_data(200, at))
	var walker := march.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(420.0, 380.0))
	var march_group := march.add_group(_content.get_formation(&"line"), Vector2.RIGHT, [walker.id])
	var march_anchor := march_group.anchor
	var march_offset := walker.home_offset
	_tick_for(march, 1.0)
	_check("a formation advances on the objective when no enemy is close", march_group.anchor.x > march_anchor.x and march_group.anchor.distance_to(at) < march_anchor.distance_to(at))
	_check("that soldier keeps the objective as the march target", walker.target_id == BattleUnit.OBJECTIVE_TARGET and walker.group_id == march_group.id and walker.home_offset == march_offset)

	var split := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(split, _objective_data(400, at))
	var threatened := split.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 280.0))
	var steady := split.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 480.0))
	var parked: UnitData = _unit(&"slimebug").duplicate()
	parked.move_speed = 0.0
	var blocker := split.add_unit(parked, _strike(), BattleUnit.Team.ENEMY, Vector2(430.0, 280.0))
	var split_group := split.add_group(_content.get_formation(&"line"), Vector2.RIGHT, [threatened.id, steady.id])
	var split_anchor := split_group.anchor
	var threatened_offset := threatened.home_offset
	var steady_offset := steady.home_offset
	split.tick()
	_check("a soldier engages an enemy inside threat range", threatened.target_id == blocker.id and threatened.target_id != BattleUnit.OBJECTIVE_TARGET)
	_check("another soldier in the same formation keeps marching", steady.target_id == BattleUnit.OBJECTIVE_TARGET)
	var switched := false
	for _step in 40:
		split.tick()
		if threatened.target_id != blocker.id or steady.target_id != BattleUnit.OBJECTIVE_TARGET:
			switched = true
	_check("they do not swap between the enemy and the objective while the threat remains", not switched and blocker.alive)
	_check("the formation keeps moving toward the objective during that fight", split_group.anchor.x > split_anchor.x and split_group.anchor.distance_to(at) < split_anchor.distance_to(at))
	threatened.health = 500
	steady.health = 500
	blocker.health = 1
	while blocker.alive and split.tick_count < 400:
		split.tick()
	while threatened.attack_motion_remaining > 0.0 and split.tick_count < 500:
		split.tick()
	split.tick()
	_check("the soldier resumes the objective after the threat is gone", not blocker.alive and threatened.alive and threatened.target_id == BattleUnit.OBJECTIVE_TARGET and steady.target_id == BattleUnit.OBJECTIVE_TARGET)
	var pulled: float = threatened.position.distance_to(split_group.slot_position(threatened.home_offset))
	_tick_for(split, 2.0)
	var settled: float = threatened.position.distance_to(split_group.slot_position(threatened.home_offset))
	_check("the formation stays intact and the fighter comes back toward the slot", threatened.group_id == split_group.id and steady.group_id == split_group.id and split_group.member_ids.size() == 2 and split_group.member_ids.has(threatened.id) and split_group.member_ids.has(steady.id) and threatened.home_offset == threatened_offset and steady.home_offset == steady_offset and settled < pulled)

	var strike_at := Vector2(700.0, 385.0)
	var reach := BattleSimulation.new(BattleSetup.ARENA)
	BattleSetup.attach_objective(reach, _objective_data(80, strike_at))
	var striker := reach.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, strike_at + Vector2(-50.0, 0.0))
	reach.add_group(_content.get_formation(&"line"), Vector2.RIGHT, [striker.id])
	var before: int = reach.objective.health
	_through_contact(reach, 20)
	_check("a soldier attacks the objective once it is in range", striker.target_id == BattleUnit.OBJECTIVE_TARGET and reach.objective.health < before)

	var plain := BattleSimulation.new(BattleSetup.ARENA)
	var ordinary := plain.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(400.0, 385.0))
	var quarry := plain.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(560.0, 385.0))
	var plain_group := plain.add_group(_content.get_formation(&"line"), Vector2.RIGHT, [ordinary.id])
	plain.tick()
	_check("an elimination fight still targets the enemy", plain.objective == null and ordinary.target_id == quarry.id and ordinary.group_id == plain_group.id)


func _timed_bomb() -> FireBombProfile:
	var profile := FireBombProfile.new()
	profile.travel_speed = 3600.0
	profile.roll_distance = 48.0
	profile.roll_speed = 2880.0
	profile.snow_slide_distance = 0.0
	profile.fuse_duration = 2.0 * BattleSimulation.TICK_SECONDS
	profile.explosion_radius = 40.0
	profile.explosion_damage = 5
	profile.burn_radius = 40.0
	profile.burn_duration = 2.0 * BattleSimulation.TICK_SECONDS
	profile.burn_damage = 3
	profile.evade_margin = 16.0
	profile.cast_range = 180.0
	return profile


func _bomb_field(ground: TerrainData.Kind, profile: FireBombProfile) -> BattleSimulation:
	var sim := BattleSimulation.new(BattleSetup.ARENA)
	if ground == TerrainData.Kind.SNOW:
		sim.terrain.data = _content.get_terrain(&"snow")
	var landing := Vector2(700.0, 385.0)
	var extra: float = 0.0 if ground == TerrainData.Kind.SNOW else profile.roll_distance
	var burst := landing + Vector2(extra, 0.0)
	var friend := _unit(&"footman").duplicate()
	var foe := _unit(&"slimebug").duplicate()
	var watcher := _unit(&"slimebug").duplicate()
	friend.move_speed = 0.0
	foe.move_speed = 0.0
	watcher.move_speed = 0.0
	friend.attack_range = 0.0
	foe.attack_range = 0.0
	watcher.attack_range = 0.0
	sim.add_unit(friend, null, BattleUnit.Team.FRIENDLY, burst + Vector2(-20.0, 0.0))
	sim.add_unit(foe, null, BattleUnit.Team.ENEMY, burst + Vector2(20.0, 0.0))
	sim.add_unit(watcher, null, BattleUnit.Team.ENEMY, Vector2(220.0, 160.0))
	sim.launch_fire_bomb(landing + Vector2(-60.0, 0.0), landing, profile)
	return sim


func _test_terrain_and_fire() -> void:
	print("--- terrain and fire ---")
	var region: RegionData = _content.get_region(&"region_1")
	var dry: TerrainData = _content.get_terrain(&"dry")
	var snow: TerrainData = _content.get_terrain(&"snow")
	var start := region.find_node(&"start")
	var lich := region.find_node(&"lich")
	_check("Dry and Snow terrain load", dry != null and dry.kind == TerrainData.Kind.DRY and snow != null and snow.kind == TerrainData.Kind.SNOW)
	_check("existing encounters leave terrain unset", start.terrain_id == &"" and lich.terrain_id == &"" and lich.objective != null)
	var plain := MapNodeData.new()
	plain.enemy_id = &"goblin"
	plain.enemy_count = 2
	var army := GameSession.new().army
	var configured := BattleSetup.create_encounter_battle(_content, army, plain, _field(army, [&"footman"]))
	var bare := BattleSetup.create_battle(_content, army, _field(army, [&"footman"]), &"goblin", 2, 1.0, BattleSetup.resolve_enemy_formation(_content, &""))
	_tick_for(configured, 0.5)
	_tick_for(bare, 0.5)
	_check("an encounter without terrain matches one that never mentions it", configured.terrain.data == null and configured.terrain_at(Vector2(800.0, 400.0)) == TerrainData.Kind.DRY and _fingerprint(configured) == _fingerprint(bare))
	configured.terrain.data = snow
	_check("a terrain query follows the battlefield", configured.terrain_at(Vector2(100.0, 100.0)) == TerrainData.Kind.SNOW and configured.terrain_at(Vector2(900.0, 500.0)) == TerrainData.Kind.SNOW)

	var profile := _timed_bomb()
	var left := _bomb_field(TerrainData.Kind.DRY, profile)
	var right := _bomb_field(TerrainData.Kind.DRY, profile)
	left.tick()
	right.tick()
	_check("bomb flight is deterministic", left.bombs[0].position == right.bombs[0].position and left.bombs[0].phase == FireBomb.Phase.ROLL)
	left.tick()
	var burst: FireBomb = left.bombs[0]
	var friend: BattleUnit = left.units[0]
	var foe: BattleUnit = left.units[1]
	var bystander: BattleUnit = left.units[2]
	_check("dry ground rolls, then bursts and lights a fire", burst.phase == FireBomb.Phase.EXPLODED and burst.impact == Vector2(748.0, 385.0) and left.effects.size() == 1 and left.effects[0].type == EnvironmentalEffect.Type.BURNING_GROUND and left.effects[0].active)
	var after_burst: int = friend.health
	_check("the burst hits both armies and misses anyone outside it", friend.health == friend.max_health - 5 and foe.health == foe.max_health - 5 and bystander.health == bystander.max_health)
	var outside_before: int = bystander.health
	left.tick()
	var burned: int = friend.health
	_check("burning ground hurts whoever is standing in it, once", after_burst - burned == 3 and foe.health == foe.max_health - 8 and bystander.health == outside_before)
	left.tick()
	var at_end: int = friend.health
	_check("the fire expires on its duration", not left.effects[0].active and at_end == burned - 3)
	left.tick()
	_check("an expired fire deals nothing more", friend.health == at_end and bystander.health == outside_before)

	var cold := _bomb_field(TerrainData.Kind.SNOW, profile)
	cold.tick()
	_check("snow stops the bomb instead of rolling it onward", cold.bombs[0].phase == FireBomb.Phase.SLIDE and cold.bombs[0].impact == Vector2(700.0, 385.0))
	cold.tick()
	_check("snow waits out a fuse", cold.bombs[0].phase == FireBomb.Phase.FUSE and cold.effects.is_empty())
	cold.tick()
	_check("the fuse has not burned down yet", cold.bombs[0].phase == FireBomb.Phase.FUSE)
	cold.tick()
	_check("snow bursts without leaving a fire", cold.bombs[0].phase == FireBomb.Phase.EXPLODED and cold.effects.is_empty() and cold.units[0].health == cold.units[0].max_health - 5)
	cold.tick()
	_check("snow still deals no ground damage after the burst", cold.units[0].health == cold.units[0].max_health - 5 and cold.units[2].health == cold.units[2].max_health)

	var held := _bomb_field(TerrainData.Kind.DRY, profile)
	held.tick()
	held.result = BattleSimulation.Result.VICTORY
	held.tick()
	_check("a finished battle does not burst a bomb", held.bombs[0].phase == FireBomb.Phase.ROLL and held.effects.is_empty() and held.tick_count == 1)

	var thrown := BattleSimulation.new(BattleSetup.ARENA)
	var caster := thrown.add_unit(_unit(&"footman"), _content.get_ability(&"fire_bomb"), BattleUnit.Team.FRIENDLY, Vector2(400.0, 385.0))
	var quarry := thrown.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(520.0, 385.0))
	var quarry_health: int = quarry.health
	thrown.tick()
	_check("the Fire Bomb ability launches instead of striking", caster.ability_kind == AbilityData.Kind.FIRE_BOMB and thrown.bombs.size() == 1 and thrown.bombs[0].telegraphed() and quarry.health == quarry_health)

	var impact := Vector2(640.0, 385.0)
	var dodge := BattleSimulation.new(BattleSetup.ARENA)
	var slow: UnitData = _unit(&"slimebug").duplicate()
	slow.move_speed = 0.0
	var mover: UnitData = _unit(&"footman").duplicate()
	mover.attack_range = 0.0
	var runner_data: UnitData = _unit(&"slimebug").duplicate()
	runner_data.attack_range = 0.0
	dodge.add_unit(mover, _strike(), BattleUnit.Team.FRIENDLY, impact + Vector2(0.0, 22.0))
	var runner := dodge.add_unit(runner_data, _strike(), BattleUnit.Team.ENEMY, impact + Vector2(20.0, 0.0))
	var witness := dodge.add_unit(slow, _strike(), BattleUnit.Team.ENEMY, Vector2(200.0, 160.0))
	var group := dodge.add_group(_content.get_formation(&"line"), Vector2.LEFT, [runner.id])
	var anchor_before := group.anchor
	var offset_before := runner.home_offset
	var groups_before: int = dodge.groups.size()
	var evade_profile := _timed_bomb()
	evade_profile.fuse_duration = 1.2
	evade_profile.explosion_damage = 1
	evade_profile.explosion_radius = 36.0
	dodge.terrain.data = snow
	dodge.launch_fire_bomb(impact + Vector2(-60.0, 0.0), impact, evade_profile)
	dodge.tick()
	_check("the anchor holds while a soldier is still inside the warning", group.anchor.distance_to(anchor_before) < 0.01 and runner.evading)
	var saw_evade := false
	var left_mark := false
	var friend_left := false
	var friend_evaded := false
	for _step in 50:
		dodge.tick()
		if runner.evading:
			saw_evade = true
		if dodge.units[0].evading:
			friend_evaded = true
		if runner.position.distance_to(dodge.bombs[0].impact) > evade_profile.explosion_radius:
			left_mark = true
		if dodge.units[0].position.distance_to(dodge.bombs[0].impact) > evade_profile.explosion_radius:
			friend_left = true
	_check("both armies leave a telegraphed burst and bystanders do not", saw_evade and friend_evaded and left_mark and friend_left and not witness.evading and dodge.bombs[0].telegraphed())
	_check("evading keeps the formation and its slots", runner.group_id == group.id and group.member_ids.has(runner.id) and dodge.groups.size() == groups_before and runner.home_offset == offset_before and runner.rank == 0)
	while dodge.bombs[0].telegraphed() and dodge.tick_count < 200:
		dodge.tick()
	_kill(dodge, witness)
	dodge.units[0].position = Vector2(200.0, 500.0)
	dodge.units[0].move_speed = 0.0
	var before_gap: float = runner.position.distance_to(group.slot_position(runner.home_offset))
	_tick_for(dodge, 1.5)
	var after_gap: float = runner.position.distance_to(group.slot_position(runner.home_offset))
	_check("soldiers walk back to their slots once the burst has passed", not runner.evading and not dodge.bombs[0].telegraphed() and before_gap > 12.0 and after_gap < before_gap)

	var melee := BattleSimulation.new(BattleSetup.ARENA)
	var attacker := melee.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(500.0, 385.0))
	var defender := melee.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(560.0, 385.0))
	var gap_before: float = attacker.position.distance_to(defender.position)
	_tick_for(melee, 0.3)
	_check("ordinary attacks are not telegraphed and nobody dodges them", not attacker.evading and not defender.evading and melee.bombs.is_empty() and attacker.position.distance_to(defender.position) < gap_before)

	var dry_trial := BattleSetup.create_hazard_trial(_content, &"dry", _content.get_ability(&"fire_bomb").fire_bomb, Vector2(760.0, 385.0))
	var snow_trial := BattleSetup.create_hazard_trial(_content, &"snow", _content.get_ability(&"fire_bomb").fire_bomb, Vector2(760.0, 385.0))
	_check("the dry trial arms a rolling bomb over both armies", dry_trial.terrain_at(Vector2(760.0, 385.0)) == TerrainData.Kind.DRY and dry_trial.bombs.size() == 1 and dry_trial.bombs[0].persistent_fire and dry_trial.alive_count(BattleUnit.Team.FRIENDLY) == 1 and dry_trial.alive_count(BattleUnit.Team.ENEMY) == 2)
	_check("the snow trial arms a fusing bomb and no campaign node changed", snow_trial.terrain.data.kind == TerrainData.Kind.SNOW and not snow_trial.bombs[0].persistent_fire and start.enemy_count == 2 and lich.enemy_count == 4)


func _test_environment_hazards() -> void:
	print("--- environmental hazards ---")
	var step := BattleSimulation.TICK_SECONDS
	var at := Vector2(640.0, 385.0)
	var field := BattleSimulation.new(BattleSetup.ARENA)
	var line: FormationData = _content.get_formation(&"line")
	var ids: Array[int] = []
	for index in 3:
		var soldier := field.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, at + Vector2(-16.0, (index - 1) * 20.0))
		ids.append(soldier.id)
	var group := field.add_group(line, Vector2.RIGHT, ids)
	var lone := field.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, at + Vector2(18.0, 6.0))
	var offsets: Array[Vector2] = []
	for member_id in group.member_ids:
		offsets.append(field.get_unit(member_id).home_offset)
	var profile := _timed_bomb()
	profile.fuse_duration = 1.0
	profile.explosion_damage = 1
	profile.explosion_radius = 48.0
	profile.evade_margin = 20.0
	field.terrain.data = _content.get_terrain(&"snow")
	field.launch_fire_bomb(at + Vector2(-80.0, 0.0), at, profile)
	var anchor_before := group.anchor
	field.tick()
	var spread := false
	var fleeing := true
	for member_id in ids:
		var member := field.get_unit(member_id)
		if not member.evading or member.group_id != group.id or member.home_offset != offsets[member_id]:
			fleeing = false
	if field.get_unit(ids[0]).position.distance_to(field.get_unit(ids[1]).position) > 18.0:
		spread = true
	_check("grouped friendlies and an ungrouped enemy evade a telegraphed bomb", fleeing and lone.evading and lone.group_id == BattleUnit.NO_GROUP and spread)
	_check("the anchor holds and membership stays put while they evade", group.anchor.distance_to(anchor_before) < 0.01 and group.member_ids.size() == 3)
	var frozen := field.get_unit(ids[0]).position
	field.result = BattleSimulation.Result.VICTORY
	field.tick()
	_check("a finished battle does not keep dodging", field.get_unit(ids[0]).position == frozen and field.tick_count == 1)
	field.result = BattleSimulation.Result.ONGOING
	while field.bombs[0].telegraphed() and field.tick_count < 120:
		field.tick()
	var before_return: float = field.get_unit(ids[0]).position.distance_to(group.slot_position(offsets[0]))
	_tick_for(field, 1.5)
	var after_return: float = field.get_unit(ids[0]).position.distance_to(group.slot_position(offsets[0]))
	_check("the line walks back toward its slots after the bomb resolves", not field.get_unit(ids[0]).evading and not field.bombs[0].telegraphed() and after_return < before_return)

	var cloud_at := Vector2(500.0, 300.0)
	var dry := BattleSimulation.new(BattleSetup.ARENA)
	var poison := dry.add_poison_cloud(cloud_at, 80.0, 1.0, 6, step * 2.0)
	var still: UnitData = _unit(&"footman").duplicate()
	still.move_speed = 0.0
	still.attack = 0
	still.attack_range = 0.0
	var still_enemy: UnitData = _unit(&"slimebug").duplicate()
	still_enemy.move_speed = 0.0
	still_enemy.attack = 0
	still_enemy.attack_range = 0.0
	var inside_friend := dry.add_unit(still, null, BattleUnit.Team.FRIENDLY, cloud_at)
	var inside_enemy := dry.add_unit(still_enemy, null, BattleUnit.Team.ENEMY, cloud_at + Vector2(50.0, 0.0))
	var outside := dry.add_unit(still_enemy, null, BattleUnit.Team.ENEMY, cloud_at + Vector2(200.0, 0.0))
	var hurt: Array[int] = []
	var died: Array[int] = []
	dry.unit_damaged.connect(func(unit_id, _amount, _attacker_id, _impact): hurt.append(unit_id))
	dry.unit_died.connect(func(unit_id): died.append(unit_id))
	_check("a poison cloud spawns with its area and pulse", poison.type == EnvironmentalEffect.Type.POISON_CLOUD and poison.active and poison.radius == 80.0 and is_equal_approx(poison.duration, 1.0) and is_equal_approx(poison.damage_interval, step * 2.0))
	dry.tick()
	_check("the cloud waits out its damage interval", inside_friend.health == inside_friend.max_health and hurt.is_empty() and not inside_friend.evading)
	dry.tick()
	_check("both armies inside the cloud take damage and outsiders do not", inside_friend.health == inside_friend.max_health - 6 and inside_enemy.health == inside_enemy.max_health - 6 and outside.health == outside.max_health and hurt.size() == 2)
	inside_friend.position = cloud_at + Vector2(0.0, 220.0)
	var left_health: int = inside_friend.health
	dry.tick()
	dry.tick()
	_check("leaving the cloud stops the damage", inside_friend.health == left_health and inside_enemy.health == inside_enemy.max_health - 12)
	var frail := dry.add_unit(still, null, BattleUnit.Team.FRIENDLY, cloud_at)
	frail.health = 6
	dry.tick()
	dry.tick()
	_check("a lethal pulse kills through the normal death signal", not frail.alive and died.has(frail.id))
	while poison.active and dry.tick_count < 200:
		dry.tick()
	var settled: int = inside_enemy.health
	dry.tick()
	_check("an expired cloud deals nothing more", not poison.active and inside_enemy.health == settled)

	var snow := BattleSimulation.new(BattleSetup.ARENA)
	snow.terrain.data = _content.get_terrain(&"snow")
	var shortened := snow.add_poison_cloud(cloud_at, 40.0, 1.0, 4, 1.0)
	_check("snow shortens the poison cloud", is_equal_approx(shortened.duration, 0.5) and is_equal_approx(shortened.remaining, 0.5) and dry.terrain.duration_scale(EnvironmentalEffect.Type.POISON_CLOUD) == 1.0)

	var trial := BattleSetup.create_environment_trial(_content, &"dry", _content.get_ability(&"fire_bomb").fire_bomb, Vector2(760.0, 385.0))
	var has_poison := false
	for effect in trial.effects:
		if effect.type == EnvironmentalEffect.Type.POISON_CLOUD and effect.active:
			has_poison = true
	_check("the environment trial fields a bomb, a cloud and both armies without a campaign node", has_poison and trial.bombs.size() == 1 and trial.bombs[0].telegraphed() and trial.alive_count(BattleUnit.Team.FRIENDLY) == 4 and trial.alive_count(BattleUnit.Team.ENEMY) == 2 and trial.groups.size() == 2 and _content.get_region(&"region_1").nodes.size() == 13)


func _warning_bomb() -> FireBombProfile:
	var profile := _timed_bomb()
	profile.roll_distance = 0.0
	profile.roll_speed = 3600.0
	profile.snow_slide_distance = 0.0
	profile.fuse_duration = 1.2
	profile.explosion_radius = 70.0
	profile.explosion_damage = 0
	profile.burn_radius = 70.0
	profile.burn_duration = 2.0
	profile.burn_damage = 0
	profile.evade_margin = 24.0
	return profile


func _test_evasion_recovery() -> void:
	print("--- evasion recovery ---")
	var line: FormationData = _content.get_formation(&"line")
	var impact := Vector2(640.0, 400.0)
	var profile := _warning_bomb()
	var danger := profile.explosion_radius + profile.evade_margin
	var rim := BattleSimulation.new(BattleSetup.ARENA)
	rim.terrain.data = _content.get_terrain(&"snow")
	var rim_soldier := rim.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, impact + Vector2(danger - 10.0, 0.0))
	var bystander := rim.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, impact + Vector2(0.0, -(danger + 90.0)))
	bystander.move_speed = 0.0
	var rim_group := rim.add_group(line, Vector2.RIGHT, [rim_soldier.id], EngagementDoctrine.Kind.FLEXIBLE)
	var rim_offset := rim_soldier.home_offset
	var rim_anchor := rim_group.anchor
	var bystander_start := bystander.position
	rim.launch_fire_bomb(impact + Vector2(-40.0, 0.0), impact, profile)
	var reversals := 0
	var previous := rim_soldier.position
	var previous_delta := Vector2.ZERO
	var saw_evade := false
	var left_warning := false
	while rim.bombs[0].telegraphed() and rim.bombs[0].phase != FireBomb.Phase.FUSE and rim.tick_count < 30:
		rim.tick()
	while rim.bombs[0].phase == FireBomb.Phase.FUSE and rim.tick_count < 200:
		rim.tick()
		if rim_soldier.evading:
			saw_evade = true
		if rim_soldier.position.distance_to(rim.bombs[0].impact) > danger:
			left_warning = true
		var delta := rim_soldier.position - previous
		if previous_delta.length_squared() > 0.25 and delta.length_squared() > 0.25 and previous_delta.dot(delta) < 0.0:
			reversals += 1
		previous_delta = delta
		previous = rim_soldier.position
		if left_warning and rim.bombs[0].fuse_remaining > 0.4:
			break
	_check("a soldier evades an active fire bomb without reversing on the warning edge", saw_evade and left_warning and reversals <= 2 and rim_soldier.evading and rim_soldier.evade_bomb_id == rim.bombs[0].id)
	_check("soldiers outside the warning stay put and the formation keeps its slot", not bystander.evading and bystander.position.distance_to(bystander_start) < 0.01 and rim_group.anchor.distance_to(rim_anchor) < 0.01 and rim_soldier.home_offset == rim_offset and rim_soldier.rank == 0 and rim_soldier.group_id == rim_group.id)
	while rim.bombs[0].telegraphed() and rim.tick_count < 400:
		rim.tick()
	_check("evasion stops when the bomb detonates", not rim.bombs[0].telegraphed() and not rim_soldier.evading and rim_soldier.evade_bomb_id == -1 and rim.effects.is_empty())

	for doctrine in [EngagementDoctrine.Kind.FLEXIBLE, EngagementDoctrine.Kind.DISCIPLINED]:
		for team in [BattleUnit.Team.FRIENDLY, BattleUnit.Team.ENEMY]:
			var sim := BattleSimulation.new(BattleSetup.ARENA)
			sim.terrain.data = _content.get_terrain(&"snow")
			var facing := Vector2.RIGHT if team == BattleUnit.Team.FRIENDLY else Vector2.LEFT
			var origin := Vector2(520.0, 420.0)
			var evader := sim.add_unit(_unit(&"footman"), _strike(), team, origin)
			var foe_team := BattleUnit.Team.ENEMY if team == BattleUnit.Team.FRIENDLY else BattleUnit.Team.FRIENDLY
			var foe := sim.add_unit(_unit(&"slimebug"), _strike(), foe_team, origin + facing * 170.0)
			foe.move_speed = 0.0
			foe.attack = 0
			var group := sim.add_group(line, facing, [evader.id], doctrine)
			var offset := evader.home_offset
			var bomb_at := origin + Vector2(0.0, -50.0)
			sim.launch_fire_bomb(bomb_at + Vector2(-30.0, 0.0), bomb_at, _warning_bomb())
			while sim.bombs[0].telegraphed() and sim.tick_count < 250:
				sim.tick()
			var foe_start := foe.position
			var gap_after := evader.position.distance_to(foe.position)
			var anchor_after := group.anchor
			var acquired_far := false
			var approached := false
			var foe_held := true
			var steps := 0
			while steps < 500 and foe.health == foe.max_health and sim.result == BattleSimulation.Result.ONGOING:
				sim.tick()
				steps += 1
				var edge := evader.position.distance_to(foe.position) - evader.radius - foe.radius
				if evader.target_id == foe.id and not acquired_far:
					acquired_far = edge > evader.attack_range
				if evader.target_id == foe.id and evader.position.distance_to(foe.position) < gap_after - 4.0:
					approached = true
				if foe.position.distance_to(foe_start) > 0.01 and edge > evader.attack_range:
					foe_held = false
			var doctrine_name := "flexible" if doctrine == EngagementDoctrine.Kind.FLEXIBLE else "disciplined"
			var team_name := "friendly" if team == BattleUnit.Team.FRIENDLY else "enemy"
			var anchor_shift: float = group.anchor.distance_to(anchor_after)
			# The anchor keeps closing on a living target after the warning.
			var anchor_ok := anchor_shift > 1.0
			_check("%s %s soldiers resume the fight after the warning without waiting for melee" % [team_name, doctrine_name], not evader.evading and evader.evade_bomb_id == -1 and acquired_far and approached and foe.health < foe.max_health and foe_held and evader.home_offset == offset and anchor_ok)

	var home := BattleSimulation.new(BattleSetup.ARENA)
	home.terrain.data = _content.get_terrain(&"snow")
	var home_soldier := home.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, impact + Vector2(36.0, 0.0))
	var watcher := home.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(200.0, 180.0))
	watcher.move_speed = 0.0
	watcher.attack = 0
	var watcher_start := watcher.position
	var home_group := home.add_group(line, Vector2.RIGHT, [home_soldier.id], EngagementDoctrine.Kind.FLEXIBLE)
	home.launch_fire_bomb(impact + Vector2(-30.0, 0.0), impact, _warning_bomb())
	while home.result == BattleSimulation.Result.ONGOING and home.bombs[0].telegraphed() and home.tick_count < 250:
		home.tick()
	var home_gap: float = home_soldier.position.distance_to(home_group.slot_position(home_soldier.home_offset))
	_tick_for(home, 1.2)
	var home_after: float = home_soldier.position.distance_to(home_group.slot_position(home_soldier.home_offset))
	_check("soldiers return toward their home slots when no nearby enemy remains", not home_soldier.evading and watcher.position.distance_to(watcher_start) < 0.01 and home_gap > 12.0 and home_after < home_gap - 6.0)

	var march := BattleSimulation.new(BattleSetup.ARENA)
	march.terrain.data = _content.get_terrain(&"snow")
	var marcher := march.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(420.0, 400.0))
	var distant := march.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(980.0, 400.0))
	distant.move_speed = 0.0
	distant.attack = 0
	var march_group := march.add_group(line, Vector2.RIGHT, [marcher.id], EngagementDoctrine.Kind.FLEXIBLE)
	var march_bomb := Vector2(420.0, 380.0)
	var march_profile := _warning_bomb()
	march_profile.fuse_duration = 2.2
	march.launch_fire_bomb(march_bomb + Vector2(-30.0, 0.0), march_bomb, march_profile)
	while march.bombs[0].phase != FireBomb.Phase.FUSE and march.tick_count < 30:
		march.tick()
	var anchor_during := march_group.anchor
	_tick_for(march, 0.4)
	_check("the anchor stays put while the warning is still active", march.bombs[0].telegraphed() and marcher.evading and march_group.anchor.distance_to(anchor_during) < 0.01)
	while march.bombs[0].telegraphed() and march.tick_count < 300:
		march.tick()
	var returning := march_group.anchor
	var slot_gap: float = marcher.position.distance_to(march_group.slot_position(marcher.home_offset))
	_tick_for(march, 0.3)
	var still_out: float = marcher.position.distance_to(march_group.slot_position(marcher.home_offset))
	_check("a flexible anchor keeps marching while a soldier is still walking home", slot_gap > 20.0 and still_out > 12.0 and march_group.anchor.x > returning.x + 4.0 and march_group.strategic_unit_id == distant.id and not marcher.evading, "gap %.1f still %.1f moved %.2f evading %s" % [slot_gap, still_out, march_group.anchor.x - returning.x, str(marcher.evading)])
	_tick_for(march, 0.8)
	var nearer: float = marcher.position.distance_to(march_group.slot_position(marcher.home_offset))
	var before_resume := march_group.anchor
	_tick_for(march, 0.5)
	_check("the anchor resumes once the formation has regrouped", nearer < slot_gap - 8.0 and march_group.anchor.x > before_resume.x + 1.0 and distant.alive and not marcher.evading)

	var column := BattleSimulation.new(BattleSetup.ARENA)
	column.terrain.data = _content.get_terrain(&"snow")
	var holder := column.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(860.0, 400.0))
	var quarry := column.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(620.0, 400.0))
	quarry.move_speed = 0.0
	quarry.attack = 0
	var column_group := column.add_group(line, Vector2.LEFT, [holder.id], EngagementDoctrine.Kind.DISCIPLINED)
	var column_bomb := Vector2(860.0, 340.0)
	column.launch_fire_bomb(column_bomb + Vector2(30.0, 0.0), column_bomb, _warning_bomb())
	while column.bombs[0].phase != FireBomb.Phase.FUSE and column.tick_count < 30:
		column.tick()
	var column_anchor := column_group.anchor
	_tick_for(column, 0.35)
	var held_during := column_group.anchor.distance_to(column_anchor) < 0.01 and column.bombs[0].telegraphed() and holder.evading
	while column.bombs[0].telegraphed() and column.tick_count < 300:
		if column.bombs[0].phase == FireBomb.Phase.FUSE and column.bombs[0].fuse_remaining <= BattleSimulation.TICK_SECONDS:
			break
		column.tick()
	var column_after := column_group.anchor
	while column.bombs[0].telegraphed() and column.tick_count < 360:
		column.tick()
	_tick_for(column, 0.5)
	_check("a disciplined anchor holds through the warning and then marches again", held_during and column_after.distance_to(column_anchor) < 0.01 and column_group.anchor.x < column_after.x - 1.0 and not holder.evading)

	var burn := BattleSimulation.new(BattleSetup.ARENA)
	burn.terrain.data = _content.get_terrain(&"dry")
	var burn_profile := _warning_bomb()
	burn_profile.travel_speed = 240.0
	burn_profile.roll_distance = 48.0
	burn_profile.roll_speed = 120.0
	var burn_impact := Vector2(700.0, 400.0)
	var burn_soldier := burn.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, burn_impact + Vector2(-20.0, 30.0))
	var burn_witness := burn.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(220.0, 180.0))
	burn_witness.move_speed = 0.0
	burn_witness.attack = 0
	burn.add_group(line, Vector2.RIGHT, [burn_soldier.id], EngagementDoctrine.Kind.DISCIPLINED)
	burn.launch_fire_bomb(burn_impact + Vector2(-180.0, 0.0), burn_impact + Vector2(-48.0, 0.0), burn_profile)
	var saw_burn_evade := false
	while burn.result == BattleSimulation.Result.ONGOING and burn.bombs[0].telegraphed() and burn.tick_count < 400:
		burn.tick()
		if burn_soldier.evading:
			saw_burn_evade = true
	var burning := false
	for effect in burn.effects:
		if effect.type == EnvironmentalEffect.Type.BURNING_GROUND and effect.active and effect.radius == burn_profile.burn_radius:
			burning = true
	_check("burning ground stays after the incoming threat is cleared", saw_burn_evade and not burn_soldier.evading and burn_soldier.evade_bomb_id == -1 and burning and burn.bombs[0].phase == FireBomb.Phase.EXPLODED)

	var chain := BattleSimulation.new(BattleSetup.ARENA)
	chain.terrain.data = _content.get_terrain(&"snow")
	var first := chain.add_unit(_unit(&"footman"), _strike(), BattleUnit.Team.FRIENDLY, Vector2(420.0, 280.0))
	var second := chain.add_unit(_unit(&"slimebug"), _strike(), BattleUnit.Team.ENEMY, Vector2(980.0, 520.0))
	first.attack = 0
	second.attack = 0
	chain.add_group(line, Vector2.RIGHT, [first.id], EngagementDoctrine.Kind.FLEXIBLE)
	chain.add_group(line, Vector2.LEFT, [second.id], EngagementDoctrine.Kind.DISCIPLINED)
	var early := _warning_bomb()
	early.fuse_duration = 0.4
	var later := _warning_bomb()
	later.travel_speed = 160.0
	later.fuse_duration = 0.3
	chain.launch_fire_bomb(Vector2(380.0, 280.0), Vector2(420.0, 280.0), early)
	chain.launch_fire_bomb(Vector2(300.0, 520.0), Vector2(980.0, 520.0), later)
	while chain.bombs[0].telegraphed() and chain.tick_count < 200:
		chain.tick()
	var stale := false
	var second_evaded := false
	while chain.result == BattleSimulation.Result.ONGOING and chain.bombs[1].telegraphed() and chain.tick_count < 900:
		chain.tick()
		if first.evading or first.evade_bomb_id != -1:
			stale = true
		if second.evading:
			second_evaded = true
	_check("a later fire bomb does not leave the earlier soldiers evading", not stale and second_evaded and not chain.bombs[1].telegraphed() and not first.evading and not second.evading and first.evade_bomb_id == -1 and second.evade_bomb_id == -1)

	var cloud := BattleSimulation.new(BattleSetup.ARENA)
	var cloud_at := Vector2(500.0, 300.0)
	var poison := cloud.add_poison_cloud(cloud_at, 80.0, 1.0, 6, BattleSimulation.TICK_SECONDS * 2.0)
	var still: UnitData = _unit(&"footman").duplicate()
	still.move_speed = 0.0
	still.attack = 0
	var poisoned := cloud.add_unit(still, null, BattleUnit.Team.FRIENDLY, cloud_at)
	var cloud_enemy: UnitData = _unit(&"slimebug").duplicate()
	cloud_enemy.move_speed = 0.0
	cloud_enemy.attack = 0
	cloud.add_unit(cloud_enemy, null, BattleUnit.Team.ENEMY, cloud_at + Vector2(220.0, 0.0))
	cloud.tick()
	cloud.tick()
	_check("a poison cloud still damages without making soldiers evade", poison.active and poisoned.health == poisoned.max_health - 6 and not poisoned.evading and poisoned.evade_bomb_id == -1 and cloud.bombs.is_empty())

func _test_battle_preparation() -> void:
	print("--- battle preparation ---")
	var session := GameSession.new(4)
	var recipe: EvolutionRecipe = _content.get_evolution(&"footman_to_knight")
	var centre := Vector2(280, 390)
	session.preparation.encounter_id = &"start"
	session.preparation.place(&"footman", centre, &"wedge")
	session.preparation.place(&"slimebug", centre + Vector2(0, 70), &"line")
	session.evolve_all(recipe)
	var kept := session.preparation.get_entry(&"slimebug")
	_check("evolving a prepared type away removes it and does not add the destination", session.army.get_owned(&"footman") == 0 and session.army.get_owned(&"knight") == 1 and not session.preparation.has(&"footman") and not session.preparation.has(&"knight") and kept.formation_id == &"line" and kept.center == centre + Vector2(0, 70))

	var wounded := GameSession.new(5)
	wounded.preparation.encounter_id = &"start"
	wounded.preparation.place(&"footman", centre, &"phalanx")
	var battle := BattleSetup.create_battle(_content, wounded.army, wounded.preparation, &"goblin", 1)
	var dead := 0
	for unit in battle.units:
		if unit.team == BattleUnit.Team.ENEMY:
			_kill(battle, unit)
		elif dead < 1:
			_kill(battle, unit)
			dead += 1
	_finish(battle, BattleSimulation.Result.VICTORY)
	wounded.commit_battle_population(battle.population_token, battle.friendly_survivors(), battle.friendly_entered())
	var survived := wounded.preparation.get_entry(&"footman")
	_check("a prepared type that survives casualties keeps its formation and centre", wounded.army.get_owned(&"footman") == 2 and survived.formation_id == &"phalanx" and survived.center == centre and not wounded.preparation.has(&"knight"))

	var empty_army := ArmyState.new()
	var blank := MapNodeData.new()
	blank.enemy_id = &"goblin"
	blank.enemy_count = 2
	var from_battle := BattleSetup.create_battle(_content, empty_army, _none(), &"goblin", 2)
	var from_encounter := BattleSetup.create_encounter_battle(_content, empty_army, blank, _none())
	_check("an empty preparation fields no friendly soldiers from either builder", from_battle.alive_count(BattleUnit.Team.FRIENDLY) == 0 and from_encounter.alive_count(BattleUnit.Team.FRIENDLY) == 0 and from_battle.alive_count(BattleUnit.Team.ENEMY) == 2)

	var staged := GameSession.new()
	var previous := staged.preparation.duplicate_plan()
	staged.preparation.place(&"footman", centre, &"line")
	staged.preparation.encounter_id = &"start"
	previous = staged.preparation.duplicate_plan()
	staged.adopt_encounter(&"a1")
	_check("a different encounter starts from an empty preparation", staged.preparation.encounter_id == &"a1" and staged.preparation.unit_ids().is_empty())
	staged.preparation = previous
	staged.adopt_encounter(&"start")
	_check("the same encounter keeps its preparation", staged.preparation.encounter_id == &"start" and staged.preparation.get_entry(&"footman").center == centre)
	staged.campaign.enter_region(_content.get_region(&"region_1"))
	staged.campaign.select_node(&"start")
	staged.preparation = previous.duplicate_plan()
	staged.preparation.encounter_id = &"start"
	_check("resolving the current encounter clears the preparation", staged.resolve_current_encounter() == 15 and staged.preparation.unit_ids().is_empty() and staged.preparation.encounter_id == &"")
	var restarted := GameSession.new()
	restarted.adopt_encounter(&"start")
	restarted.preparation.place(&"footman", centre, &"line")
	restarted.clear_preparation()
	_check("restart clears the entries and keeps the encounter", restarted.preparation.unit_ids().is_empty() and restarted.preparation.encounter_id == &"start")
	var fresh := GameSession.new()
	_check("a new game session starts with an empty preparation", fresh.preparation.unit_ids().is_empty() and fresh.preparation.encounter_id == &"")

	var gm = _gm()
	var saved_session: GameSession = gm.session
	var keeper := GameSession.new()
	keeper.preparation.encounter_id = &"start"
	keeper.preparation.place(&"footman", centre, &"line")
	gm.session = keeper
	var unbound = load("res://scenes/battle/battle_view.tscn").instantiate()
	unbound._exit_tree()
	_check("an unbound battle view cannot overwrite a preparation", keeper.preparation.get_entry(&"footman").center == centre and keeper.preparation.get_entry(&"footman").formation_id == &"line")
	keeper.preparation = BattlePreparation.new(&"")
	unbound._preparation_bound = true
	unbound._bound_encounter = &"start"
	unbound._centers[&"slimebug"] = Vector2(10, 10)
	unbound._exit_tree()
	_check("a view bound to another encounter cannot restore a cleared preparation", keeper.preparation.unit_ids().is_empty() and keeper.preparation.encounter_id == &"")
	unbound._preparation_bound = false
	unbound.free()
	gm.session = saved_session

	_gm().start_new_game()
	for i in 4:
		await process_frame
	var live: GameSession = _gm().session
	await _goto(_button(current_scene, "Node_start"))
	var game := current_scene
	_place_for_battle(game, [&"footman"])
	var saved_centre: Vector2 = live.preparation.get_entry(&"footman").center
	var saved_formation: StringName = live.preparation.get_entry(&"footman").formation_id
	await _goto(game.get_node("%ArmyButton"))
	await _goto(current_scene.get_node("%BackToMapButton"))
	await _goto(_button(current_scene, "Node_start"))
	game = current_scene
	var view = game.get_node("%BattleView")
	_check("visiting Army Management keeps the same encounter's preparation", live.preparation.encounter_id == &"start" and live.preparation.get_entry(&"footman").center == saved_centre and live.preparation.get_entry(&"footman").formation_id == saved_formation and view.is_placed(&"footman"))
	game.get_node("%RestartButton").pressed.emit()
	for i in 3:
		await process_frame
	_check("restarting the encounter clears the preparation", live.preparation.unit_ids().is_empty() and live.preparation.encounter_id == &"start" and not view.is_placed(&"footman"))
	_place_for_battle(game, [&"footman"])
	_gm().start_new_game()
	for i in 4:
		await process_frame
	var begun: GameSession = _gm().session
	_check("starting a new game replaces the preparation", begun != live and begun.preparation.unit_ids().is_empty())
	await _goto(_button(current_scene, "Node_start"))
	_place_for_battle(current_scene, [&"footman"])
	var reward := begun.resolve_current_encounter()
	_check("resolving the live encounter clears its preparation", reward == 15 and begun.preparation.unit_ids().is_empty() and begun.preparation.encounter_id == &"")
	_gm().open_map()
	for i in 4:
		await process_frame
	await _goto(_button(current_scene, "Node_a1"))
	var next: GameSession = _gm().session
	_check("selecting another encounter opens an empty preparation", next.preparation.encounter_id == &"a1" and next.preparation.unit_ids().is_empty() and not current_scene.get_node("%BattleView").is_placed(&"footman"))


